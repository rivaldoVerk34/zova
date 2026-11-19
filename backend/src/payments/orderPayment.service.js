import * as paymentRepo from './orderPayment.repository.js';
import { createFedapayCheckout, verifyFedapayTransaction } from './gateways/fedapay.gateway.js';
import { createCinetpayCheckout, verifyCinetpayTransaction } from './gateways/cinetpay.gateway.js';
import { createCryptoCheckout, listAvailableCurrencies, verifyIpnSignature } from './gateways/nowpayments.gateway.js';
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

// Le body du webhook sert uniquement à savoir QUELLE transaction vérifier —
// jamais à décider directement du statut. Le vrai statut vient toujours de l'API FedaPay.
export async function handleFedapayWebhook(event) {
  const transactionId = String(event?.transaction?.id || event?.data?.id || '');
  if (!transactionId) return;

  const payment = await paymentRepo.findPaymentByReference(transactionId);
  if (!payment) {
    // Vérifier s'il s'agit d'un achat de ZOVA Coins
    const coinTxn = await paymentRepo.findCoinTransactionByReference(transactionId);
    if (coinTxn) {
      const realStatus = await verifyFedapayTransaction(transactionId);
      const newStatus = FEDAPAY_STATUS_MAP[realStatus];
      if (newStatus === 'approved') {
        await paymentRepo.approveCoinPurchase(coinTxn, event, 'FedaPay Mobile Money');
      } else if (newStatus) {
        await paymentRepo.declineCoinPurchase(coinTxn.id, event);
      }
    }
    return;
  }

  const realStatus = await verifyFedapayTransaction(transactionId);
  const newStatus = FEDAPAY_STATUS_MAP[realStatus];
  if (!newStatus) return;

  if (newStatus === 'approved') {
    const order = await paymentRepo.findOrderById(payment.order_id);
    if (order) await paymentRepo.approvePaymentAndOrder(payment, order, event, 'FedaPay');
  } else {
    await paymentRepo.declinePayment(payment.id, event);
  }
}

// Idem : le cpm_trans_id du body sert à identifier la transaction, le vrai statut vient de l'API CinetPay
export async function handleCinetpayWebhook(body) {
  const { cpm_trans_id } = body;
  if (!cpm_trans_id) return;

  const payment = await paymentRepo.findPaymentByReference(cpm_trans_id);

  if (!payment) {
    // Vérifier s'il s'agit d'un achat de ZOVA Coins via CinetPay
    const coinTxn = await paymentRepo.findCoinTransactionByReference(cpm_trans_id);
    if (coinTxn) {
      const realStatus = await verifyCinetpayTransaction(cpm_trans_id);
      if (realStatus === 'ACCEPTED') {
        await paymentRepo.approveCoinPurchase(coinTxn, body, 'CinetPay');
      } else if (realStatus === 'REFUSED') {
        await paymentRepo.declineCoinPurchase(coinTxn.id, body);
      }
    }
    return;
  }

  const realStatus = await verifyCinetpayTransaction(cpm_trans_id);

  if (realStatus === 'ACCEPTED') {
    const order = await paymentRepo.findOrderById(payment.order_id);
    if (order) await paymentRepo.approvePaymentAndOrder(payment, order, body, 'CinetPay');
  } else if (realStatus === 'REFUSED') {
    await paymentRepo.declinePayment(payment.id, body);
  }
  // autres statuts CinetPay (en attente...) : pas d'action
}

// NOWPayments : statuts possibles = waiting, confirming, confirmed, sending, partially_paid, finished, failed, refunded, expired
const NOWPAYMENTS_APPROVED_STATUSES = ['finished', 'confirmed'];
const NOWPAYMENTS_FAILED_STATUSES = ['failed', 'expired', 'refunded'];

// Ici la signature HMAC est vérifiée en amont, dans le controller, avant d'appeler cette fonction
export async function handleNowpaymentsWebhook(body) {
  const paymentId = String(body?.payment_id || '');
  const status = body?.payment_status || '';
  if (!paymentId) return;

  const payment = await paymentRepo.findPaymentByReference(paymentId);
  if (!payment) {
    // Vérifier s'il s'agit d'un achat de ZOVA Coins
    const coinTxn = await paymentRepo.findCoinTransactionByReference(paymentId);
    if (coinTxn) {
      if (NOWPAYMENTS_APPROVED_STATUSES.includes(status)) {
        await paymentRepo.approveCoinPurchase(coinTxn, body, 'NOWPayments Crypto');
      } else if (NOWPAYMENTS_FAILED_STATUSES.includes(status)) {
        await paymentRepo.declineCoinPurchase(coinTxn.id, body);
      }
    }
    return;
  }

  if (NOWPAYMENTS_APPROVED_STATUSES.includes(status)) {
    const order = await paymentRepo.findOrderById(payment.order_id);
    if (order) await paymentRepo.approvePaymentAndOrder(payment, order, body, 'NOWPayments (Crypto)');
  } else if (NOWPAYMENTS_FAILED_STATUSES.includes(status)) {
    await paymentRepo.declinePayment(payment.id, body);
  }
}
