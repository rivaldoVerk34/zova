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
  // On a besoin du montant par membre avant la transaction (juste pour le générer
  // dans le message d'erreur si besoin) ; la vraie validation (statut, seuil,
  // double-membre) se fait de façon atomique dans joinGroupOrderAtomic.
  const preCheck = await groupOrdersRepo.findActiveById(id);
  if (!preCheck) throw new ValidationError('Tontine fermée ou expirée');

  const ref = `TON-${Date.now()}-${Math.random().toString(36).substring(7).toUpperCase()}`;

  const result = await groupOrdersRepo.joinGroupOrderAtomic(id, userId, preCheck.amount_per_member, paymentMethod, ref);
  if (!result.found) throw new ValidationError('Tontine fermée ou expirée');
  if (result.full) throw new ValidationError('Tontine complète');

  const go = result.groupOrder;
  return {
    ref,
    status: go.status,
    currentMembers: go.current_members,
    amountCollected: go.amount_collected,
    message: result.alreadyMember
      ? 'Tu as déjà rejoint cette tontine.'
      : go.status === 'funded' ? '🎉 Tontine complète ! Commande passée.' : 'Paiement confirmé !',
  };
}
