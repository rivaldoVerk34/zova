// Devises supportées et arithmétique monétaire exacte (en unités mineures entières).
// Seules les devises à 0 ou 2 décimales sont gérées (XOF/XAF : 0 ; USD/EUR/... : 2).
import { AppError, ValidationError } from '../core/errors/AppError.js';

const EXPONENTS = { XOF: 0, XAF: 0, USD: 2, EUR: 2, GBP: 2, CAD: 2, GHS: 2, NGN: 2, MAD: 2, CHF: 2 };
const MIN_WITHDRAWAL_DEFAULT = { 0: 1000, 2: 5 };

const SUPPORTED = new Set(
  (process.env.SUPPORTED_CURRENCIES || 'XOF,USD,EUR')
    .split(',').map((c) => c.trim().toUpperCase()).filter(Boolean)
);
for (const c of SUPPORTED) {
  if (!(c in EXPONENTS)) throw new Error(`[currency] Devise non gérée dans SUPPORTED_CURRENCIES : ${c}`);
}

export const supportedCurrencies = () => [...SUPPORTED];

/** Normalise ("usd " -> "USD") et refuse toute devise non supportée. */
export function normalizeCurrency(currency) {
  const c = String(currency ?? '').trim().toUpperCase();
  if (!SUPPORTED.has(c)) throw new AppError(`Devise non supportée : ${currency}`, 400, 'UNSUPPORTED_CURRENCY');
  return c;
}

export const exponentOf = (currency) => EXPONENTS[normalizeCurrency(currency)];
const factorOf = (currency) => 10 ** exponentOf(currency);

/** Montant (nombre) -> unités mineures entières. */
export const toMinor = (amount, currency) => Math.round(Number(amount) * factorOf(currency));
/** Unités mineures -> montant (nombre). */
export const fromMinor = (minor, currency) => minor / factorOf(currency);
/** Arrondit un montant à la précision de la devise. */
export const roundMoney = (amount, currency) => fromMinor(toMinor(amount, currency), currency);

/**
 * Commission en points de base (500 = 5 %), calculée en entiers donc sans dérive
 * de virgule flottante, arrondie à l'unité mineure (moitié vers le haut).
 */
export function feeOf(amount, bps, currency) {
  const minor = toMinor(amount, currency);
  return fromMinor(Math.round((minor * bps) / 10000), currency);
}

export const rateToBps = (rate) => Math.round(Number(rate) * 10000);

/** Montant strictement positif, avec au plus autant de décimales que la devise. */
export function assertAmount(amount, currency) {
  const n = Number(amount);
  if (amount === null || amount === '' || !Number.isFinite(n) || n <= 0) throw new ValidationError('Montant invalide');
  const f = factorOf(currency);
  if (Math.abs(n * f - Math.round(n * f)) > 1e-6) {
    const d = exponentOf(currency);
    throw new ValidationError(d === 0 ? `Le montant doit être un nombre entier de ${currency}` : `Le montant ne peut avoir que ${d} décimales en ${currency}`);
  }
  return n;
}

export function minWithdrawal(currency) {
  const c = normalizeCurrency(currency);
  const fromEnv = Number(process.env[`MIN_WITHDRAWAL_${c}`]);
  return Number.isFinite(fromEnv) && fromEnv > 0 ? fromEnv : MIN_WITHDRAWAL_DEFAULT[EXPONENTS[c]];
}
