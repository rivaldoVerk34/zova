import rateLimit from 'express-rate-limit';
const make = (max, windowMs, message) =>
  rateLimit({ windowMs, max, standardHeaders: true, legacyHeaders: false,
    message: { success: false, error: message },
    skip: () => process.env.NODE_ENV === 'test' });
export const rateLimiter = {
  general: make(300,  60_000,      'Trop de requêtes'),
  auth:    make(10,   900_000,     'Trop de tentatives'),
  otp:     make(5,    900_000,     'Trop de demandes OTP'),
  payment: make(10,   60_000,      'Trop de requêtes paiement'),
  bid:     make(20,   60_000,      'Trop d\'enchères. Patiente un instant.'),
  upload:  make(5,    600_000,     'Trop d\'uploads vidéo. Réessaie dans quelques minutes.'),
};
