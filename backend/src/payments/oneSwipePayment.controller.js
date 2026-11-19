import * as oneSwipeService from './oneSwipePayment.service.js';

export async function handleOneSwipeCheckout(req, res, next) {
  try {
    const userId = req.user.id;
    const { productId, variantId, quantity, useCoins } = req.body;

    const result = await oneSwipeService.executeOneSwipeCheckout(userId, {
      productId,
      variantId,
      quantity: parseInt(quantity || 1, 10),
      useCoins: useCoins !== false,
    });

    return res.status(201).json({
      success: true,
      data: result,
    });
  } catch (err) {
    next(err);
  }
}
