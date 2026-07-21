import { Router }                    from 'express';
import { body, validationResult }    from 'express-validator';
import { authenticate }              from '../middleware/authenticate.js';
import { db }                        from '../config/database.js';
import * as authController           from './auth.controller.js';
import * as auth                     from './auth.service.js';
import * as oauthController          from './oauth.controller.js';

const router   = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

// POST /api/v1/auth/register
router.post('/register',
  [
    body('username').trim().isLength({ min: 3, max: 30 }).matches(/^[a-zA-Z0-9._]+$/)
      .withMessage('Username: 3-30 caractères, lettres/chiffres/._'),
    body('password').isLength({ min: 8 }).matches(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)/)
      .withMessage('Mot de passe: 8+ chars, 1 majuscule, 1 minuscule, 1 chiffre'),
    body('email').optional().isEmail().normalizeEmail().withMessage('Email invalide'),
    body('phoneNumber').optional().matches(/^\+[1-9]\d{6,14}$/)
      .withMessage('Téléphone format: +22961234567'),
    body().custom((_, { req }) => {
      if (!req.body.email && !req.body.phoneNumber)
        throw new Error('Email ou numéro de téléphone requis');
      return true;
    }),
  ],
  validate,
  authController.register
);

// POST /api/v1/auth/login
router.post('/login',
  [
    body('identifier').notEmpty().withMessage('Email ou téléphone requis'),
    body('password').notEmpty().withMessage('Mot de passe requis'),
  ],
  validate,
  authController.login
);

// POST /api/v1/auth/refresh
router.post('/refresh', authController.refresh);

// POST /api/v1/auth/logout
router.post('/logout', authenticate, authController.logout);

// POST /api/v1/auth/otp/send
router.post('/otp/send',
  [
    body('identifier').notEmpty().withMessage('Email ou téléphone requis'),
    body('purpose').isIn(['verify_account', 'reset_password', '2fa']).withMessage('Purpose invalide'),
  ],
  validate,
  authController.sendOtp
);

// POST /api/v1/auth/otp/verify
router.post('/otp/verify',
  [
    body('identifier').notEmpty(),
    body('code').isLength({ min: 6, max: 6 }).isNumeric().withMessage('Code 6 chiffres requis'),
    body('purpose').notEmpty(),
  ],
  validate,
  authController.verifyOtp
);

// POST /api/v1/auth/password/change
router.post('/password/change', authenticate,
  [
    body('currentPassword').notEmpty(),
    body('newPassword').isLength({ min: 8 }).matches(/^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)/)
      .withMessage('8+ chars, 1 majuscule, 1 minuscule, 1 chiffre'),
  ],
  validate,
  authController.changePassword
);

// GET /api/v1/auth/sessions
router.get('/sessions', authenticate, authController.getSessions);

// GET /api/v1/auth/me
router.get('/me', authenticate, authController.getMe);

// POST /api/v1/auth/fcm-token
router.post('/fcm-token', authenticate, authController.saveFcmToken);


// POST /api/v1/auth/google
router.post('/google',
  [body('idToken').notEmpty().withMessage('idToken requis')],
  validate,
  oauthController.loginWithGoogle
);

// POST /api/v1/auth/password/reset
router.post('/password/reset',
  [
    body('identifier').notEmpty(),
    body('otp').notEmpty(),
    body('newPassword').isLength({ min: 8 }),
  ],
  validate,
  oauthController.resetPassword
);

// POST /api/v1/auth/facebook
router.post('/facebook',
  [body('accessToken').notEmpty().withMessage('accessToken requis')],
  validate,
  oauthController.loginWithFacebook
);

export default router;
