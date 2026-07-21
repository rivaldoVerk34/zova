import * as groupOrdersRepo from './group_orders.repository.js';
import {
  toGroupOrderListItemDTO,
  toGroupOrderDetailDTO,
} from './group_orders.mapper.js';
import { NotFoundError, ValidationError } from '../core/errors/AppError.js';

export async function listOpen() {
  const rows = await groupOrdersRepo.findOpen();
  return rows.map(toGroupOrderListItemDTO);
}

export async function getDetail(id) {
  const go = await groupOrdersRepo.findById(id);
  if (!go) throw new NotFoundError('Tontine introuvable');
  const members = await groupOrdersRepo.findMembers(id);
  return toGroupOrderDetailDTO(go, members);
}

export async function create(organizerId, data) {
  const { productId, variantId, targetMembers = 2, durationHours = 48 } = data;
  if (targetMembers < 2 || targetMembers > 20) {
    throw new ValidationError('Entre 2 et 20 membres');
  }

  const product = await groupOrdersRepo.findProduct(productId);
  if (!product) throw new NotFoundError('Produit introuvable');

  const amountPerMember = Math.ceil(parseFloat(product.base_price) / targetMembers);

  const groupOrder = await groupOrdersRepo.create({
    productId, variantId: variantId || null, organizerId,
    title: `🤝 Tontine — ${product.title}`,
    totalAmount: product.base_price,
    targetMembers, amountPerMember, durationHours,
  });

  await groupOrdersRepo.addOrganizerAsMember(groupOrder.id, organizerId, amountPerMember);

  return toGroupOrderListItemDTO({ ...groupOrder, product_title: product.title, organizer_username: null, paid_members: 0 });
}

export async function join(id, userId, paymentMethod) {
  const go = await groupOrdersRepo.findActiveById(id);
  if (!go) throw new ValidationError('Tontine fermée ou expirée');
  if (go.current_members >= go.target_members) throw new ValidationError('Tontine complète');

  const ref = `TON-${Date.now()}-${Math.random().toString(36).substring(7).toUpperCase()}`;

  await groupOrdersRepo.upsertMemberPaid(id, userId, go.amount_per_member, paymentMethod, ref);
  const updated = await groupOrdersRepo.incrementMembersAndAmount(id, go.amount_per_member);

  return {
    ref,
    status: updated.status,
    currentMembers: updated.current_members,
    amountCollected: updated.amount_collected,
    message: updated.status === 'funded' ? '🎉 Tontine complète ! Commande passée.' : 'Paiement confirmé !',
  };
}
