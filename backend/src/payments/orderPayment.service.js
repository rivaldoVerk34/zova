import * as paymentRepo from './orderPayment.repository.js';
import { createFedapayCheckout } from './gateways/fedapay.gateway.js';
import { createCinetpayCheckout } from './gateways/cinetpay.gateway.js';
import { createCryptoCheckout, listAvailableCurrencies } from './gateways/nowpayments.gateway.js';
import { AppError, NotFoundError, ValidationError } from '../core/errors/AppError.js';

const VALID_PROVIDERS = ['fedapay', 'cinetpay', 'crypto'];

export async function initiatePayment(userId, { orderId, provider, method, payCurrency }) {
  if (!orderId || !provider) throw new ValidationError('order_id et provider sont requis');
  if (!VALID_PROVIDERS.includes(provider)) throw new ValidationError('Provider invalide');

  const order = await paymentRepo.findOrderForPayment(orderId, userId);
  if (!order) throw new NotFoundError('Commande introuvable');
  if (order.status !== 'pending') throw new ValidationError('Cette commande ne peut plus être payée');

  const existing = await paymentRepo.findApprovedPayment(orderId);
  if (existing) throw new ValidationError('Cette commande est déjà payée');

  const user = await paymentRepo.findUserContact(userId);

  let checkoutUrl, reference, cryptoDetails = null;

  if (provider === 'fedapay') {
    ({ checkoutUrl, reference } = await createFedapayCheckout({ order, user }));
  } else if (provider === 'cinetpay') {
    ({ checkoutUrl, reference } = await createCinetpayCheckout({ order, user, method }));
  } else {
    if (!payCurrency) throw new ValidationError('payCurrency requis pour un paiement crypto (ex: btc, eth, usdttrc20)');
    const result = await createCryptoCheckout({ order, payCurrency });
    reference = result.reference;
    checkoutUrl = null;
    cryptoDetails = {
      payAddress: result.payAddress,
      payAmount: result.payAmount,
      payCurrency: result.payCurrency,
    };
  }

  const dbProvider = provider === 'crypto' ? 'nowpayments' : provider;
  const payment = await paymentRepo.insertPayment(orderId, dbProvider, method || payCurrency || null, order.total_amount, reference, checkoutUrl);

  return {
    payment_id: payment.id,
    checkout_url: checkoutUrl,
    reference,
    provider,
    amount: order.total_amount,
    crypto: cryptoDetails,
  };
}

export async function listCryptoCurrencies() {
  return listAvailableCurrencies();
}

export async function getPaymentStatus(orderId, userId) {
  const order = await paymentRepo.findOrderForPayment(orderId, userId);
  if (!order) throw new NotFoundError('Commande introuvable');
  const payments = await paymentRepo.findPaymentsForOrder(orderId);
  return { payments, orderStatus: order.status };
}

const FEDAPAY_STATUS_MAP = {
  approved: 'approved',
  declined: 'declined',
  cancelled: 'cancelled',
  refunded: 'refunded',
};

export async function handleFedapayWebhook(event) {
  const transactionId = String(event?.transaction?.id || event?.data?.id || '');
  const status = event?.transaction?.status || event?.data?.status || '';
  if (!transactionId) return;

  const payment = await paymentRepo.findPaymentByReference(transactionId);
  if (!payment) return;

  const newStatus = FEDAPAY_STATUS_MAP[status];
  if (!newStatus) return;

  if (newStatus === 'approved') {
    const order = await paymentRepo.findOrderById(payment.order_id);
    if (order) await paymentRepo.approvePaymentAndOrder(payment, order, event, 'FedaPay');
  } else {
    await paymentRepo.declinePayment(payment.id, event);
  }
}

export async function handleCinetpayWebhook(body) {
  const { cpm_trans_id, cpm_result } = body;
  if (!cpm_trans_id) return;

  const payment = await paymentRepo.findPaymentByReference(cpm_trans_id);
  if (!payment) return;

  if (cpm_result === '00') {
    const order = await paymentRepo.findOrderById(payment.order_id);
    if (order) await paymentRepo.approvePaymentAndOrder(payment, order, body, 'CinetPay');
  } else {
    await paymentRepo.declinePayment(payment.id, body);
  }
}

// NOWPayments : statuts possibles = waiting, confirming, confirmed, sending, partially_paid, finished, failed, refunded, expired
const NOWPAYMENTS_APPROVED_STATUSES = ['finished', 'confirmed'];
const NOWPAYMENTS_FAILED_STATUSES = ['failed', 'expired', 'refunded'];

export async function handleNowpaymentsWebhook(body) {
  const paymentId = String(body?.payment_id || '');
  const status = body?.payment_status || '';
  if (!paymentId) return;

  const payment = await paymentRepo.findPaymentByReference(paymentId);
  if (!payment) return;

  if (NOWPAYMENTS_APPROVED_STATUSES.includes(status)) {
    const order = await paymentRepo.findOrderById(payment.order_id);
    if (order) await paymentRepo.approvePaymentAndOrder(payment, order, body, 'NOWPayments (Crypto)');
  } else if (NOWPAYMENTS_FAILED_STATUSES.includes(status)) {
    await paymentRepo.declinePayment(payment.id, body);
  }
  // autres statuts (waiting, confirming, sending) : pas d'action, en attente de confirmation blockchain
}
