import * as methodsRepo from './paymentMethods.repository.js';
import { toPaymentMethodDTO, toWalletDTO, toTransactionDTO } from './paymentMethods.mapper.js';
import { AppError, NotFoundError, ValidationError } from '../core/errors/AppError.js';

let stripeInstance = null;
async function getStripe() {
  if (!process.env.STRIPE_SECRET_KEY) throw new AppError('Stripe non configuré', 503, 'STRIPE_NOT_CONFIGURED');
  if (!stripeInstance) {
    const Stripe = await import('stripe');
    stripeInstance = new Stripe.default(process.env.STRIPE_SECRET_KEY);
  }
  return stripeInstance;
}

export async function listMethods(userId) {
  const rows = await methodsRepo.findMethodsByUser(userId);
  return rows.map(toPaymentMethodDTO);
}

export async function addCardMethod(userId, userCountryCode, { paymentMethodId, isDefault }) {
  const stripe = await getStripe();
  const pm = await stripe.paymentMethods.retrieve(paymentMethodId);

  if (pm.type !== 'card') throw new ValidationError('Type de paiement invalide');

  return methodsRepo.insertCardMethod(userId, {
    stripePmId: pm.id,
    lastFour: pm.card.last4,
    cardBrand: pm.card.brand,
    countryCode: pm.card.country || userCountryCode || 'US',
    isDefault: isDefault || false,
  });
}

export async function addMobileMoneyMethod(userId, data) {
  if (data.isDefault) {
    await methodsRepo.resetDefaultMethods(userId);
  }
  return methodsRepo.insertMobileMoneyMethod(userId, data);
}

export async function removeMethod(id, userId) {
  const deleted = await methodsRepo.deleteMethod(id, userId);
  if (!deleted) throw new NotFoundError('Méthode introuvable');
}

export async function getWalletOverview(userId) {
  const wallet = await methodsRepo.findWallet(userId);
  const transactions = await methodsRepo.findRecentTransactions(userId);
  return {
    wallet: toWalletDTO(wallet),
    transactions: transactions.map(toTransactionDTO),
  };
}

export async function listTransactions(userId, query) {
  const limit = Math.min(50, Number(query.limit) || 20);
  const page = Math.max(1, Number(query.page) || 1);
  const offset = (page - 1) * limit;

  const rows = await methodsRepo.findTransactionsFiltered(userId, {
    type: query.type, status: query.status, limit, offset,
  });

  const total = rows[0]?.total_count ?? 0;

  return {
    data: rows.map(({ total_count, ...r }) => toTransactionDTO(r)),
    meta: { total: Number(total), page, limit },
  };
}

export async function requestWithdrawal(userId, { amount, paymentMethodId, isExpress = false }) {
  // Filtre UX rapide seulement — évite d'ouvrir une transaction pour un cas évident.
  // La vraie protection contre deux retraits simultanés est le verrou de ligne +
  // revérification DANS processWithdrawal (repository), pas ce check-ci.
  const wallet = await methodsRepo.findRawWallet(userId);
  if (!wallet || parseFloat(wallet.available_balance) < parseFloat(amount)) {
    throw new ValidationError('Solde insuffisant');
  }

  const method = await methodsRepo.findMethodById(paymentMethodId, userId);
  if (!method) throw new NotFoundError('Méthode de paiement introuvable');

  const result = await methodsRepo.processWithdrawal(
    userId,
    wallet.id,
    amount,
    wallet.currency_code,
    method,
    Boolean(isExpress)
  );

  return {
    amount,
    currencyCode: wallet.currency_code,
    isExpress: Boolean(isExpress),
    ...result,
  };
}

export async function listCoinPackages() {
  const cached = await methodsRepo.findCachedCoinPackages();
  if (cached) return cached;
  const rows = await methodsRepo.findActiveCoinPackages();
  await methodsRepo.cacheCoinPackages(rows);
  return rows;
}

export async function getCoinBalance(userId) {
  return methodsRepo.findCoinBalance(userId);
}

export async function buyCoins(userId, { packageId, provider = 'fedapay', payCurrency }) {
  if (!packageId) throw new ValidationError('packageId est requis');
  const pkg = await methodsRepo.findCoinPackageById(packageId);
  if (!pkg) throw new NotFoundError('Pack de pièces introuvable');

  const user = await methodsRepo.findUserContact(userId);
  const totalCoins = (pkg.coins_amount || 0) + (pkg.bonus_coins || 0);

  let checkoutUrl = null;
  let reference = null;
  let cryptoDetails = null;

  if (provider === 'fedapay') {
    const { createFedapayCoinCheckout } = await import('./gateways/fedapay.gateway.js');
    ({ checkoutUrl, reference } = await createFedapayCoinCheckout({ pkg, user }));
  } else if (provider === 'crypto') {
    if (!payCurrency) throw new ValidationError('payCurrency requis pour un paiement crypto (ex: usdttrc20, btc)');
    const { createCryptoCheckout } = await import('./gateways/nowpayments.gateway.js');
    const result = await createCryptoCheckout({
      order: {
        id: `COIN-${userId.substring(0, 8)}-${Date.now()}`,
        total_amount: pkg.price_usd,
      },
      payCurrency,
    });
    reference = result.reference;
    cryptoDetails = {
      payAddress: result.payAddress,
      payAmount: result.payAmount,
      payCurrency: result.payCurrency,
    };
  } else {
    throw new ValidationError('Provider non supporté pour les pièces (choisir fedapay ou crypto)');
  }

  const finalAmount = provider === 'crypto' ? pkg.price_usd : (pkg.price_xof || Math.round(pkg.price_usd * 655));
  const finalCurrency = provider === 'crypto' ? 'USD' : 'XOF';

  await methodsRepo.insertCoinTransaction({
    userId,
    reference,
    amount: finalAmount,
    currencyCode: finalCurrency,
    gatewayName: provider,
    metadata: { packageId, totalCoins, userId },
  });

  return {
    reference,
    checkout_url: checkoutUrl,
    provider,
    coins_amount: totalCoins,
    amount: finalAmount,
    currency: finalCurrency,
    crypto: cryptoDetails,
    message: 'Session de paiement pour vos ZOVA Coins initiée avec succès !',
  };
}
