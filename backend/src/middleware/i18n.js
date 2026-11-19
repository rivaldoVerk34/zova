const TRANSLATIONS = {
  fr: {
    UNAUTHORIZED: 'Accès non autorisé. Veuillez vous connecter.',
    FORBIDDEN: 'Accès interdit.',
    NOT_FOUND: 'Ressource introuvable.',
    INTERNAL_ERROR: 'Erreur interne du serveur.',
    ONE_SWIPE_SUCCESS: 'Achat instantané One-Swipe validé avec succès !',
    WATCH_REWARD_SUCCESS: '🎉 Bravo ! Vous avez gagné des ZOVA Coins !',
    WATCH_REWARD_ALREADY: 'Récompense déjà obtenue pour cette vidéo.',
  },
  en: {
    UNAUTHORIZED: 'Unauthorized access. Please log in.',
    FORBIDDEN: 'Access forbidden.',
    NOT_FOUND: 'Resource not found.',
    INTERNAL_ERROR: 'Internal server error.',
    ONE_SWIPE_SUCCESS: 'One-Swipe instant purchase successful!',
    WATCH_REWARD_SUCCESS: '🎉 Congratulations! You earned ZOVA Coins!',
    WATCH_REWARD_ALREADY: 'Reward already claimed for this video.',
  },
  es: {
    UNAUTHORIZED: 'Acceso no autorizado. Por favor inicie sesión.',
    FORBIDDEN: 'Acceso prohibido.',
    NOT_FOUND: 'Recurso no encontrado.',
    INTERNAL_ERROR: 'Error interno del servidor.',
    ONE_SWIPE_SUCCESS: '¡Compra instantánea One-Swipe realizada con éxito!',
    WATCH_REWARD_SUCCESS: '🎉 ¡Felicidades! ¡Has ganado ZOVA Coins!',
    WATCH_REWARD_ALREADY: 'Recompensa ya reclamada para este video.',
  },
  ar: {
    UNAUTHORIZED: 'دخول غير مصرح به. يرجى تسجيل الدخول.',
    FORBIDDEN: 'الوصول ممنوع.',
    NOT_FOUND: 'المورد غير موجود.',
    INTERNAL_ERROR: 'خطأ داخلي في الخادم.',
    ONE_SWIPE_SUCCESS: 'تم الشراء الفوري بنجاح!',
    WATCH_REWARD_SUCCESS: '🎉 مبروك! لقد حصلت على عملات ZOVA!',
    WATCH_REWARD_ALREADY: 'تم المطالبة بالمكافأة بالفعل لهذا الفيديو.',
  },
};

export function i18nMiddleware(req, res, next) {
  const headerLang = req.headers['accept-language']?.split(',')[0]?.substring(0, 2)?.toLowerCase();
  const userLang = req.user?.language_code || headerLang || 'fr';
  const selectedLang = TRANSLATIONS[userLang] ? userLang : 'fr';

  req.lang = selectedLang;
  req.t = (key) => TRANSLATIONS[selectedLang][key] || TRANSLATIONS['fr'][key] || key;

  next();
}
