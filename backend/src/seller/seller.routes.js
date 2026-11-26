import { Router } from 'express';
import { authenticate } from '../middleware/authenticate.js';
import { requireIdempotency } from '../middleware/idempotency.js';
import { subscribeGold, getSellerStatus } from './sellerPro.service.js';

const router = Router();
router.post('/subscribe-gold', authenticate, requireIdempotency, async (req,res,next) => {
  try { const r = await subscribeGold(req.user.id); res.json({success:true,subscription:r}); } catch(e){next(e);}
});
router.get('/status', authenticate, async (req,res,next) => {
  try { const r = await getSellerStatus(req.user.id); res.json({success:true,status:r}); } catch(e){next(e);}
});
export default router;
