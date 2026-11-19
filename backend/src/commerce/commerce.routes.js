import { Router }                 from 'express';
import { body, validationResult } from 'express-validator';
import { authenticate }           from '../middleware/authenticate.js';
import * as commerceController    from './commerce.controller.js';
import { handleVisualSearch }     from './visualSearch.controller.js';
import * as escrowQrController    from './escrowQr.controller.js';
import { uploadImages } from './productImage.gateway.js';

const router   = Router();
const validate = (req, res, next) => {
  const errors = validationResult(req);
  if (!errors.isEmpty()) return res.status(422).json({ success: false, errors: errors.array() });
  next();
};

// ── RECHERCHE VISUELLE IA ──────────────────────────────────────
router.post('/visual-search', handleVisualSearch);

// ── CATÉGORIES ────────────────────────────────────────────────
router.get('/categories', commerceController.listCategories);

// ── PRODUITS ──────────────────────────────────────────────────
router.get('/products', commerceController.listProducts);
router.get('/products/:id', commerceController.getProduct);

router.put('/products/:id', authenticate, commerceController.updateProduct);
router.delete('/products/:id', authenticate, commerceController.deleteProduct);
router.post('/products', authenticate,
  [
    body('title').trim().notEmpty().isLength({ max: 300 }).withMessage('Titre requis'),
    body('basePrice').isFloat({ min: 0.01 }).withMessage('Prix invalide'),
    body('currencyCode').isLength({ min: 3, max: 3 }).withMessage('Devise requise'),
  ],
  validate,
  commerceController.createProduct
);

router.post('/products/:id/images', authenticate, uploadImages.array('images', 8), commerceController.uploadImages);
router.post('/products/:id/variants', authenticate,
  [
    body('sku').notEmpty().withMessage('SKU requis'),
    body('stockQuantity').isInt({ min: 0 }).withMessage('Stock invalide'),
  ],
  validate,
  commerceController.createVariant
);

router.post('/products/:id/reviews', authenticate,
  [
    body('rating').isInt({ min: 1, max: 5 }).withMessage('Note entre 1 et 5'),
    body('body').optional().isLength({ max: 1000 }),
  ],
  validate,
  commerceController.submitReview
);

// ── PANIER ────────────────────────────────────────────────────
router.get('/cart', authenticate, commerceController.getCart);

router.post('/cart/add', authenticate,
  [
    body('productId').isUUID().withMessage('Product ID invalide'),
    body('qty').isInt({ min: 1, max: 99 }).withMessage('Quantité invalide'),
  ],
  validate,
  commerceController.addToCart
);

router.delete('/cart/remove/:productId', authenticate, commerceController.removeFromCart);
router.put('/cart/update', authenticate,
  [
    body('productId').isUUID().withMessage('Product ID invalide'),
    body('qty').isInt({ min: 1, max: 99 }).withMessage('Quantité invalide'),
  ],
  validate,
  commerceController.updateCartItem
);
router.delete('/cart', authenticate, commerceController.clearCart);

router.post('/cart/promo', authenticate,
  [body('code').notEmpty().withMessage('Code promo requis')],
  validate,
  commerceController.applyCoupon
);

// ── COMMANDES ─────────────────────────────────────────────────
router.post('/orders', authenticate,
  [
    body('shippingAddressId').isUUID().withMessage('Adresse de livraison requise'),
    body('items').isArray({ min: 1 }).withMessage('Panier vide'),
    body('items.*.productId').isUUID(),
    body('items.*.qty').isInt({ min: 1 }),
  ],
  validate,
  commerceController.createOrder
);

router.get('/orders', authenticate, commerceController.listMyOrders);
router.get('/orders/:id', authenticate, commerceController.getOrder);
router.delete('/orders/:id', authenticate, commerceController.cancelOrder);
router.post('/orders/:id/confirm-receipt', authenticate, commerceController.confirmReceipt);
router.post('/orders/:id/dispute', authenticate, commerceController.fileDispute);
router.post('/escrow/generate-qr', authenticate, commerceController.generateEscrowQr);
router.post('/escrow/verify-scan', authenticate, commerceController.verifyEscrowQrScan);

// ── FLASH SALES ───────────────────────────────────────────────
router.get('/flash-sales', commerceController.listFlashSales);
router.post('/flash-sales', authenticate, commerceController.createFlashSale);

// ── SÉQUESTRE P2P QR CODE ──────────────────────────────────────
router.post('/escrow/generate-qr', authenticate, escrowQrController.generateQr);
router.post('/escrow/verify-scan', authenticate, escrowQrController.verifyScan);

export default router;
