import axios from 'axios';
import crypto from 'crypto';

const NOWPAYMENTS_API_KEY = process.env.NOWPAYMENTS_API_KEY || '';
const NOWPAYMENTS_IPN_SECRET = process.env.NOWPAYMENTS_IPN_SECRET || '';
const NOWPAYMENTS_BASE_URL = process.env.NOWPAYMENTS_SANDBOX === 'true'
  ? 'https://api-sandbox.nowpayments.io/v1'
  : 'https://api.nowpayments.io/v1';

function client() {
  return axios.create({
    baseURL: NOWPAYMENTS_BASE_URL,
    headers: { 'x-api-key': NOWPAYMENTS_API_KEY, 'Content-Type': 'application/json' },
  });
}

export async function createCryptoCheckout({ order, payCurrency }) {
  const { data } = await client().post('/payment', {
    price_amount: Number(order.total_amount),
    price_currency: (order.currency_code || 'USD').toLowerCase(),
    pay_currency: payCurrency,
    order_id: order.id,
    order_description: `Commande ZOVA #${order.id.substring(0, 8).toUpperCase()}`,
    ipn_callback_url: `${process.env.APP_URL}/api/v1/payments/webhook/nowpayments`,
  });

  return {
    reference: String(data.payment_id),
    checkoutUrl: null, // pas de page hébergée : le client affiche l'adresse + montant directement
    payAddress: data.pay_address,
    payAmount: data.pay_amount,
    payCurrency: data.pay_currency,
    paymentStatus: data.payment_status,
  };
}

export async function listAvailableCurrencies() {
  const { data } = await client().get('/currencies');
  return data.currencies || [];
}

export async function getPaymentStatus(paymentId) {
  const { data } = await client().get(`/payment/${paymentId}`);
  return data;
}

// Vérifie la signature HMAC-SHA512 du webhook IPN NOWPayments
export function verifyIpnSignature(rawBody, signatureHeader) {
  if (!NOWPAYMENTS_IPN_SECRET || !signatureHeader) return false;

  const sortedBody = JSON.stringify(sortObjectKeys(rawBody));
  const expectedSignature = crypto
    .createHmac('sha512', NOWPAYMENTS_IPN_SECRET)
    .update(sortedBody)
    .digest('hex');

  // Comparaison à temps constant : évite qu'un attaquant déduise la signature
  // correcte octet par octet en mesurant les micro-différences de temps de réponse
  const expectedBuf = Buffer.from(expectedSignature, 'hex');
  const receivedBuf = Buffer.from(signatureHeader, 'hex');
  if (expectedBuf.length !== receivedBuf.length) return false;
  return crypto.timingSafeEqual(expectedBuf, receivedBuf);
}

function sortObjectKeys(obj) {
  if (Array.isArray(obj)) return obj.map(sortObjectKeys);
  if (obj !== null && typeof obj === 'object') {
    return Object.keys(obj).sort().reduce((acc, key) => {
      acc[key] = sortObjectKeys(obj[key]);
      return acc;
    }, {});
  }
  return obj;
}
