import { Router }                 from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate }           from '../middleware/authenticate.js';
import { rateLimiter }            from '../middleware/rateLimiter.js';
import { requireIdempotency }     from '../middleware/idempotency.js';
import * as methodsController     from './paymentMethods.controller.js';
import * as orderPaymentController from './orderPayment.controller.js';

const router   = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

import * as oneSwipeController  from './oneSwipePayment.controller.js';

// ── MÉTHODES DE PAIEMENT ──────────────────────────────────────
router.post('/one-swipe', authenticate, rateLimiter.payment, requireIdempotency, oneSwipeController.handleOneSwipeCheckout);
router.get('/methods', authenticate, methodsController.listMethods);

router.post('/methods/card', authenticate,
  [body('paymentMethodId').notEmpty().withMessage('Stripe Payment Method ID requis')],
  validate,
  methodsController.addCard
);

router.post('/methods/mobile-money', authenticate,
  [
    body('mobileNumber').matches(/^\+[1-9]\d{6,14}$/).withMessage('Numéro format international: +22961234567'),
    body('mobileProvider').isIn(['mtn', 'orange', 'wave', 'moov', 'airtel', 'mpesa', 'celtiis']).withMessage('Opérateur invalide'),
  ],
  validate,
  methodsController.addMobileMoney
);

router.delete('/methods/:id', authenticate, methodsController.removeMethod);

// ── PAIEMENT D'UNE COMMANDE (FedaPay / CinetPay) ───────────────
router.get('/wallet', authenticate, methodsController.getWallet);
router.post('/initiate', authenticate, rateLimiter.payment, requireIdempotency, orderPaymentController.initiate);
router.get('/:orderId', authenticate, orderPaymentController.getStatus);
router.post('/webhook/fedapay', orderPaymentController.fedapayWebhook);
router.post('/webhook/cinetpay', orderPaymentController.cinetpayWebhook);
router.post('/webhook/nowpayments', orderPaymentController.nowpaymentsWebhook);
router.get('/crypto/currencies', authenticate, orderPaymentController.listCryptoCurrencies);

// ── PORTEFEUILLE CRÉATEUR ─────────────────────────────────────
router.get('/wallet/transactions', authenticate, methodsController.listTransactions);

router.post('/wallet/withdraw', authenticate, rateLimiter.payment, requireIdempotency,
  [
    body('amount').isFloat({ min: 5 }).withMessage('Montant minimum 5$'),
    body('paymentMethodId').isUUID().withMessage('Méthode de paiement requise'),
  ],
  validate,
  methodsController.withdraw
);

// ── PIÈCES VIRTUELLES ─────────────────────────────────────────
router.get('/coins/packages', methodsController.listCoinPackages);
router.get('/coins/balance', authenticate, methodsController.getCoinBalance);
router.post('/coins/buy', authenticate, rateLimiter.payment, requireIdempotency, methodsController.buyCoins);

export default router;
