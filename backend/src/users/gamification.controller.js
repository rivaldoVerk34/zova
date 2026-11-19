import * as gamificationService from './gamification.service.js';

export async function getStatus(req, res, next) {
  try {
    const userId = req.user.id;
    const data = await gamificationService.getGamificationStatus(userId);
    return res.status(200).json({ success: true, data });
  } catch (err) {
    next(err);
  }
}

export async function claimDaily(req, res, next) {
  try {
    const userId = req.user.id;
    const result = await gamificationService.claimDailyReward(userId);
    return res.status(result.success ? 200 : 400).json(result);
  } catch (err) {
    next(err);
  }
}

export async function spinWheel(req, res, next) {
  try {
    const userId = req.user.id;
    const result = await gamificationService.spinWheel(userId);
    return res.status(200).json(result);
  } catch (err) {
    next(err);
  }
}
