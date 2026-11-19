import * as escrowQrService from './escrowQr.service.js';

export async function generateQr(req, res, next) {
  try {
    const sellerId = req.user.id;
    const { escrowId } = req.body;

    const result = await escrowQrService.generateDeliveryQrToken(escrowId, sellerId);
    return res.status(201).json({
      success: true,
      data: result,
    });
  } catch (err) {
    next(err);
  }
}

export async function verifyScan(req, res, next) {
  try {
    const buyerId = req.user.id;
    const { qrToken } = req.body;

    const result = await escrowQrService.verifyAndReleaseEscrowQr(qrToken, buyerId);
    return res.status(result.success ? 200 : 400).json(result);
  } catch (err) {
    next(err);
  }
}
