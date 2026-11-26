import * as repo from './groupDeals.repository.js';
import { ValidationError } from '../core/errors/AppError.js';

export async function createGroupDeal(sellerId, { productId, originalPrice, price2, price3plus }) {
  if (!productId) throw new ValidationError('product_id requis');
  if (price2 >= originalPrice || price3plus >= price2) {
    throw new ValidationError('Les prix groupés doivent être inférieurs au prix original');
  }
  return repo.createDeal({ productId, sellerId, originalPrice, price2, price3plus });
}

export async function joinGroupDeal(dealId, userId) {
  if (!dealId) throw new ValidationError('deal_id requis');
  return repo.joinDeal(dealId, userId);
}

export async function getGroupDeal(dealId) {
  const deal = await repo.getDeal(dealId);
  if (!deal) throw new ValidationError('Deal introuvable');
  return deal;
}

export async function listOpenDeals(productId) {
  return repo.getOpenDeals(productId);
}
