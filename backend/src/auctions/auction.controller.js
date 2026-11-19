import * as auctionService from './auction.service.js';
import { ok } from '../core/http/respond.js';

export async function list(req, res, next) {
  try {
    ok(res, await auctionService.listActive());
  } catch (err) { next(err); }
}

export async function getDetail(req, res, next) {
  try {
    ok(res, await auctionService.getDetail(req.params.id));
  } catch (err) { next(err); }
}

export async function placeBid(req, res, next) {
  try {
    const data = await auctionService.placeBid(
      req.params.id,
      { id: req.user.id, username: req.user.username },
      req.body.amount
    );

    const io = req.app.get('io');
    if (io) {
      io.to(`auction:${req.params.id}`).emit('auction:bid', {
        auctionId: req.params.id,
        amount: data.currentPrice,
        bidder: req.user.username,
        currentPrice: data.currentPrice,
        bidCount: data.bidCount,
        endsAt: data.endsAt,
        extended: data.extended,
        timestamp: new Date().toISOString(),
      });
    }

    ok(res, data);
  } catch (err) { next(err); }
}

export async function create(req, res, next) {
  try {
    const data = await auctionService.create(req.user.id, req.body);

    const io = req.app.get('io');
    if (io) io.emit('auction:new', data);

    ok(res, data);
  } catch (err) { next(err); }
}
