import * as svc from './groupDeals.service.js';

export async function createDeal(req, res, next) {
  try {
    const deal = await svc.createGroupDeal(req.user.id, req.body);
    res.status(201).json({ success: true, deal });
  } catch(e) { next(e); }
}

export async function joinDeal(req, res, next) {
  try {
    const result = await svc.joinGroupDeal(req.params.dealId, req.user.id);
    res.json({ success: true, ...result });
  } catch(e) { next(e); }
}

export async function getDeal(req, res, next) {
  try {
    const deal = await svc.getGroupDeal(req.params.dealId);
    res.json({ success: true, deal });
  } catch(e) { next(e); }
}

export async function listDeals(req, res, next) {
  try {
    const deals = await svc.listOpenDeals(req.query.product_id);
    res.json({ success: true, deals });
  } catch(e) { next(e); }
}
