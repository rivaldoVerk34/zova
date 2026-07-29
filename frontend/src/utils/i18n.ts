/**
 * Internationalization (i18n) & Localization Engine v2.0
 * Supports 9 languages: FR, EN, ES, AR (RTL), Fon, Yoruba, Wolof, Swahili, Lingala.
 */

export type LanguageCode = 'fr' | 'en' | 'es' | 'ar' | 'fon' | 'yoruba' | 'wolof' | 'swahili' | 'lingala';
export type CurrencyCode = 'EUR' | 'USD' | 'GBP' | 'JPY' | 'AED' | 'XOF' | 'NGN' | 'KES';

export interface Translations {
  appName: string;
  tagline: string;
  searchPlaceholder: string;
  feedTitle: string;
  architectureTitle: string;
  componentsTitle: string;
  themeToggle: string;
  langSelect: string;
  currencySelect: string;
  inStock: string;
  lowStock: string;
  outOfStock: string;
  orderBtn: string;
  outOfStockBtn: string;
  orderSuccessToast: string;
  commandPalettePlaceholder: string;
  commandPaletteHint: string;
  liveFeedControl: string;
  stateSuccess: string;
  stateLoading: string;
  stateEmpty: string;
  stateError: string;
  emptyTitle: string;
  emptyDesc: string;
  errorTitle: string;
  retryBtn: string;
  currencyLabel: string;
  tontineLabel: string;
  escrowLabel: string;
  relaisLabel: string;
  coAchatLabel: string;
}

const BASE_FR: Translations = {
  appName: "ZOVA Global",
  tagline: "Social Commerce & Tontine Digitale Communautaire",
  searchPlaceholder: "Rechercher un produit, marque ou catégorie (Ctrl+K)...",
  feedTitle: "🛍 Feed Produit & Live Commerce",
  architectureTitle: "🏗 Infrastructure Scalable (10M+)",
  componentsTitle: "🧩 Design System & Ergonomie",
  themeToggle: "Thème",
  langSelect: "Langue",
  currencySelect: "Devise",
  inStock: "En Stock",
  lowStock: "Stock Limité",
  outOfStock: "Rupture",
  orderBtn: "Acheter maintenant",
  outOfStockBtn: "Indisponible",
  orderSuccessToast: "Commande validée avec succès !",
  commandPalettePlaceholder: "Que souhaitez-vous faire ? (Naviguer, Changer de langue, Thème...)",
  commandPaletteHint: "Appuyez sur Échap pour fermer",
  liveFeedControl: "Contrôleur d'États & Ergonomie Live",
  stateSuccess: "Données Live",
  stateLoading: "Squelette / Loading",
  stateEmpty: "Liste Vide",
  stateError: "Erreur Réseau (503)",
  emptyTitle: "Aucun produit disponible",
  emptyDesc: "Aucun résultat ne correspond à votre recherche actuelle.",
  errorTitle: "Connexion au microservice interrompue",
  retryBtn: "Rétablir la connexion",
  currencyLabel: "Devise principale",
  tontineLabel: "Payer par Tontine Digitale (4x sans frais)",
  escrowLabel: "🔒 Argent Sécurisé en Séquestre",
  relaisLabel: "📍 Point Relais Quartier",
  coAchatLabel: "👥 Co-Achat Groupé (-30%)"
};

const TRANSLATIONS: Record<LanguageCode, Translations> = {
  fr: BASE_FR,
  en: {
    ...BASE_FR,
    tagline: "Social Commerce & Community Digital Tontine",
    searchPlaceholder: "Search product, brand or category (Ctrl+K)...",
    feedTitle: "🛍 Product Feed & Live Commerce",
    orderBtn: "Buy Now",
    outOfStockBtn: "Unavailable",
    orderSuccessToast: "Order confirmed successfully!",
    tontineLabel: "Pay via Digital Tontine (4 installments)",
    escrowLabel: "🔒 Funds Held in Escrow",
    relaisLabel: "📍 Local Neighborhood Pickup",
    coAchatLabel: "👥 Group Buying Discount (-30%)"
  },
  es: {
    ...BASE_FR,
    tagline: "Comercio Social y Tontina Digital Comunitaria",
    orderBtn: "Comprar Ahora",
    tontineLabel: "Pagar con Tontina Digital",
    escrowLabel: "🔒 Fondos en Depósito de Garantía",
    relaisLabel: "📍 Punto de Recogida Barrio",
    coAchatLabel: "👥 Compra Grupal (-30%)"
  },
  ar: {
    ...BASE_FR,
    appName: "ZOVA التجارة العالمية",
    tagline: "التجارة الاجتماعية والجمعية الرقمية المباشرة",
    searchPlaceholder: "ابحث عن منتج أو علامة تجارية (Ctrl+K)...",
    orderBtn: "اشترِ الآن",
    tontineLabel: "الدفع عبر الجمعية الرقمية (التونتين)",
    escrowLabel: "🔒 أموالك محمية في حساب الضمان",
    relaisLabel: "📍 نقطة استلام حي قريبة",
    coAchatLabel: "👥 شراء جماعي مخصم (-30%)"
  },
  fon: {
    ...BASE_FR,
    appName: "ZOVA Fon",
    tagline: "Nu axɔ̀ ɖɔ gbé ji kpo Tontine ɖagbe kpo",
    searchPlaceholder: "Ba nu e a jlo na xɔ̀ e...",
    orderBtn: "Xɔ̀ din víví",
    tontineLabel: "Su kpo Tontine Digitale kpo (Azan 4)",
    escrowLabel: "🔒 Akwɛ to we glɔ (Escrow)",
    relaisLabel: "📍 Fi e a na yí nu te mɛ",
    coAchatLabel: "👥 Xɔ̀ mɛ gégé kpo (-30%)"
  },
  yoruba: {
    ...BASE_FR,
    appName: "ZOVA Yoruba",
    tagline: "Oja lori ayelujara ati Egbe Tontine ti Agbegbe",
    searchPlaceholder: "Waworan awon oja ati ami...",
    orderBtn: "Rajesinu nisisiyi",
    tontineLabel: "San pẹlu Tontine Digitale",
    escrowLabel: "🔒 Owo wa ni Aabo Escrow",
    relaisLabel: "📍 Oji ti Agbegbe",
    coAchatLabel: "👥 Ra papo pẹlu awọn miiran (-30%)"
  },
  wolof: {
    ...BASE_FR,
    appName: "ZOVA Wolof",
    tagline: "Jënd ak njaay ci internet ak Tontine bu yomb",
    searchPlaceholder: "Wër lu nga bëgg jënd...",
    orderBtn: "Jënd ko leegi",
    tontineLabel: "Feyal ci Tontine Digitale",
    escrowLabel: "🔒 Khaliss bi mo ngi aartu ci Escrow",
    relaisLabel: "📍 Barab bu jege fi nga dëkk",
    coAchatLabel: "👥 Jëndandoo mbolo (-30%)"
  },
  swahili: {
    ...BASE_FR,
    appName: "ZOVA Swahili",
    tagline: "Biashara ya Mtandaoni na Tontine ya Kidijitali",
    searchPlaceholder: "Tafuta bidhaa au kitengo...",
    orderBtn: "Nunua Sasa",
    tontineLabel: "Lipa kwa Tontine ya Kidijitali",
    escrowLabel: "🔒 Pesa Zimehifadhiwa kwa Salama",
    relaisLabel: "📍 Kituo cha Utoaji cha Mtaani",
    coAchatLabel: "👥 Nunua kwa Pamoja (-30%)"
  },
  lingala: {
    ...BASE_FR,
    appName: "ZOVA Lingala",
    tagline: "Sombela mpe teka na internet na Tontine ya sika",
    searchPlaceholder: "Luka eloko olingi kosomba...",
    orderBtn: "Somba Sikoyo",
    tontineLabel: "Futa na Tontine Digitale",
    escrowLabel: "🔒 Mbongo eza kobatela malamamu (Escrow)",
    relaisLabel: "📍 Esika ya kozwa biloko pene na ndako",
    coAchatLabel: "👥 Somba na bato ebele (-30%)"
  }
};

const CURRENCY_RATES: Record<CurrencyCode, { symbol: string; rate: number; locale: string }> = {
  EUR: { symbol: '€', rate: 1.0, locale: 'fr-FR' },
  USD: { symbol: '$', rate: 1.09, locale: 'en-US' },
  GBP: { symbol: '£', rate: 0.85, locale: 'en-GB' },
  JPY: { symbol: '¥', rate: 165.5, locale: 'ja-JP' },
  AED: { symbol: 'AED', rate: 4.01, locale: 'ar-AE' },
  XOF: { symbol: 'FCFA', rate: 655.95, locale: 'fr-BJ' },
  NGN: { symbol: '₦', rate: 1650.0, locale: 'en-NG' },
  KES: { symbol: 'KSh', rate: 140.0, locale: 'sw-KE' }
};

const LANG_STORAGE_KEY = 'zova_i18n_lang';
const CURRENCY_STORAGE_KEY = 'zova_i18n_currency';

export function getStoredLanguage(): LanguageCode {
  return (localStorage.getItem(LANG_STORAGE_KEY) as LanguageCode) || 'fr';
}

export function setLanguage(lang: LanguageCode): void {
  localStorage.setItem(LANG_STORAGE_KEY, lang);
  document.documentElement.setAttribute('lang', lang);
  if (lang === 'ar') {
    document.documentElement.setAttribute('dir', 'rtl');
  } else {
    document.documentElement.setAttribute('dir', 'ltr');
  }
}

export function getStoredCurrency(): CurrencyCode {
  return (localStorage.getItem(CURRENCY_STORAGE_KEY) as CurrencyCode) || 'EUR';
}

export function setCurrency(currency: CurrencyCode): void {
  localStorage.setItem(CURRENCY_STORAGE_KEY, currency);
}

export function t(): Translations {
  return TRANSLATIONS[getStoredLanguage()] || BASE_FR;
}

export function formatPrice(amountInEur: number): string {
  const currentCurrency = getStoredCurrency();
  const meta = CURRENCY_RATES[currentCurrency] || CURRENCY_RATES.EUR;
  const converted = amountInEur * meta.rate;

  return new Intl.NumberFormat(meta.locale, {
    style: 'currency',
    currency: currentCurrency
  }).format(converted);
}
