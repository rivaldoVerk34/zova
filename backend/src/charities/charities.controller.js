import * as charitiesService from './charities.service.js';
import { ok } from '../core/http/respond.js';

export async function list(req, res, next) {
  try {
    const data = await charitiesService.listActive(req.query.category);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function getDetail(req, res, next) {
  try {
    const data = await charitiesService.getDetail(req.params.id);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function donate(req, res, next) {
  try {
    const result = await charitiesService.donate(req.params.id, req.user.id, req.body);
    res.json({ success: true, data: { ...result, message: 'Don enregistré avec succès. Merci !' } });
  } catch (err) { next(err); }
}
