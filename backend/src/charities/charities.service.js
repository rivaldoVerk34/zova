import * as charitiesRepo from './charities.repository.js';
import {
  toCharityListItemDTO,
  toCharityDetailDTO,
} from './charities.mapper.js';
import { AppError, NotFoundError, ValidationError } from '../core/errors/AppError.js';

export async function listActive(category) {
  const rows = await charitiesRepo.findActive(category);
  return rows.map(toCharityListItemDTO);
}

export async function getDetail(id) {
  const charity = await charitiesRepo.findById(id);
  if (!charity) throw new NotFoundError('Association introuvable');

  const [updates, topDonors] = await Promise.all([
    charitiesRepo.findUpdates(id),
    charitiesRepo.findTopDonors(id),
  ]);

  return toCharityDetailDTO(charity, updates, topDonors);
}

export async function donate(charityId, donorId, data) {
  // Désactivé : aucun paiement n'est encore branché, un don ne doit jamais être compté sans argent reçu.
  throw new AppError('Les dons en ligne ne sont pas encore disponibles', 503, 'DONATIONS_UNAVAILABLE');
  const amount = parseFloat(data.amount);
  if (!amount || amount < 100) {
    throw new ValidationError('Montant minimum: 100 FCFA');
  }

  const charity = await charitiesRepo.findById(charityId);
  if (!charity) throw new NotFoundError('Association introuvable');

  const ref = `DON-${Date.now()}-${Math.random().toString(36).substring(7).toUpperCase()}`;

  await charitiesRepo.insertDonation(charityId, donorId, {
    amount,
    paymentMethod: data.paymentMethod,
    message: data.message,
    isAnonymous: data.isAnonymous || false,
  }, ref);

  await charitiesRepo.incrementTotals(charityId, amount);

  return { ref, amount };
}
