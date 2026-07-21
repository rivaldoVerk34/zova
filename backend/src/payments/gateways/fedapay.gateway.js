import { FedaPay, Transaction } from 'fedapay';

try {
  FedaPay.setApiKey(process.env.FEDAPAY_SECRET_KEY || '');
  FedaPay.setEnvironment(process.env.NODE_ENV === 'production' ? 'live' : 'sandbox');
  console.log('✅ FedaPay initialisé (clé + environnement configurés)');
} catch (error) {
  console.error('❌ Erreur FedaPay:', error.message);
}

export async function createFedapayCheckout({ order, user }) {
  const customer = {
    firstname: user.display_name?.split(' ')[0] || 'Client',
    lastname: user.display_name?.split(' ')[1] || 'ZOVA',
    email: user.email,
  };

  if (user.phone_number) {
    customer.phone_number = { number: user.phone_number, country: 'BJ' };
  }

  const payload = {
    description: `Commande ZOVA #${order.id.substring(0, 8).toUpperCase()}`,
    amount: Math.round(Number(order.total_amount)),
    currency: { iso: 'XOF' },
    callback_url: `${process.env.APP_URL}/api/v1/payments/webhook/fedapay`,
    return_url: `${process.env.FRONTEND_URL}/orders/${order.id}?payment=done`,
    customer,
  };

  try {
    const transaction = await Transaction.create(payload);
    const token = await transaction.generateToken();
    return { checkoutUrl: token.url, reference: String(transaction.id) };
  } catch (error) {
    console.error('❌ Erreur FedaPay Transaction:', JSON.stringify({ message: error?.message, errorMessage: error?.errorMessage, errors: error?.errors, httpStatus: error?.httpStatus }, null, 2));
    throw error;
  }
}

// Ne jamais faire confiance au body du webhook : on revérifie le statut réel via l'API FedaPay
export async function verifyFedapayTransaction(transactionId) {
  const transaction = await Transaction.retrieve(transactionId);
  return transaction.status;
}
