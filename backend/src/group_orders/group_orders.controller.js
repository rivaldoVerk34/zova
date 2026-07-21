import * as groupOrdersService from './group_orders.service.js';
import { ok } from '../core/http/respond.js';

export async function list(req, res, next) {
  try {
    const data = await groupOrdersService.listOpen();
    ok(res, data);
  } catch (err) { next(err); }
}

export async function getDetail(req, res, next) {
  try {
    const data = await groupOrdersService.getDetail(req.params.id);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function create(req, res, next) {
  try {
    const data = await groupOrdersService.create(req.user.id, req.body);
    ok(res, data);
  } catch (err) { next(err); }
}

export async function join(req, res, next) {
  try {
    const result = await groupOrdersService.join(req.params.id, req.user.id, req.body.paymentMethod);

    const io = req.app.get('io');
    if (io) {
      io.to(`group:${req.params.id}`).emit('group:member_joined', {
        groupId: req.params.id,
        username: req.user.username,
        currentMembers: result.currentMembers,
        amountCollected: result.amountCollected,
        status: result.status,
      });
    }

    res.json({ success: true, data: result });
  } catch (err) { next(err); }
}
