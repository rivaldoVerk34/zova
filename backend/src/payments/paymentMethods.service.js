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

export async function requestWithdrawal(userId, { amount, paymentMethodId }) {
  const wallet = await methodsRepo.findRawWallet(userId);
  if (!wallet || parseFloat(wallet.available_balance) < parseFloat(amount)) {
    throw new ValidationError('Solde insuffisant');
  }

  const method = await methodsRepo.findMethodById(paymentMethodId, userId);
  if (!method) throw new NotFoundError('Méthode de paiement introuvable');

  await methodsRepo.processWithdrawal(userId, wallet.id, amount, wallet.currency_code, method);

  return { amount, currencyCode: wallet.currency_code };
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
