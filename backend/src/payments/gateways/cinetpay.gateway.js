import axios from 'axios';

const CINETPAY_API_KEY  = process.env.CINETPAY_API_KEY  || '';
const CINETPAY_SITE_ID  = process.env.CINETPAY_SITE_ID  || '';
const CINETPAY_BASE_URL = 'https://api-checkout.cinetpay.com/v2';

export async function createCinetpayCheckout({ order, user, method }) {
  const transactionId = `ZOVA_${order.id.substring(0, 8)}_${Date.now()}`;

  const { data } = await axios.post(`${CINETPAY_BASE_URL}/payment`, {
    apikey: CINETPAY_API_KEY,
    site_id: CINETPAY_SITE_ID,
    transaction_id: transactionId,
    amount: Math.round(Number(order.total_amount)),
    currency: 'XOF',
    description: `Commande ZOVA #${order.id.substring(0, 8).toUpperCase()}`,
    return_url: `${process.env.FRONTEND_URL}/orders/${order.id}?payment=done`,
    notify_url: `${process.env.APP_URL}/api/v1/payments/webhook/cinetpay`,
    customer_name: user.display_name || 'Client ZOVA',
    customer_email: user.email,
    channels: method === 'card' ? 'CREDIT_CARD' : 'MOBILE_MONEY',
    metadata: JSON.stringify({ order_id: order.id }),
  });

  if (data.code !== '201') {
    throw new Error('Erreur initialisation CinetPay');
  }

  return { checkoutUrl: data.data.payment_url, reference: transactionId };
}

// Ne jamais faire confiance au body du webhook : on revérifie le statut réel via l'API CinetPay
export async function verifyCinetpayTransaction(transactionId) {
  const { data } = await axios.post(`${CINETPAY_BASE_URL}/payment/check`, {
    apikey: CINETPAY_API_KEY,
    site_id: CINETPAY_SITE_ID,
    transaction_id: transactionId,
  });
  return data.data?.status;
}
