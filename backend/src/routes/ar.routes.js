// backend/src/routes/ar.routes.js
const express = require('express');
const router = express.Router();
const arController = require('../controllers/ar.controller');
const auth = require('../middleware/auth');

// Effets disponibles
router.get('/effects', auth, arController.getEffects);

// Achats
router.post('/purchase', auth, arController.purchaseEffect);
router.post('/purchase-bundle', auth, arController.purchaseBundle);
router.post('/gift', auth, arController.giftEffect);
router.post('/refund', auth, arController.requestRefund);

// Possessions utilisateur
router.get('/users/:userId/effects', auth, arController.getUserEffects);

// Analytics
router.post('/analytics/event', auth, arController.logEvent);

module.exports = router;