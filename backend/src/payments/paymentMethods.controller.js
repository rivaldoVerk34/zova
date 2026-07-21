import * as methodsService from './paymentMethods.service.js';
import { ok, created } from '../core/http/respond.js';

export async function listMethods(req, res, next) {
  try {
    ok(res, await methodsService.listMethods(req.user.id));
  } catch (err) { next(err); }
}

export async function addCard(req, res, next) {
  try {
    const data = await methodsService.addCardMethod(req.user.id, req.user.country_code, req.body);
    created(res, data);
  } catch (err) { next(err); }
}

export async function addMobileMoney(req, res, next) {
  try {
    const data = await methodsService.addMobileMoneyMethod(req.user.id, req.body);
    res.status(201).json({ success: true, data, message: 'Mobile Money ajouté. Vérification en cours.' });
  } catch (err) { next(err); }
}

export async function removeMethod(req, res, next) {
  try {
    await methodsService.removeMethod(req.params.id, req.user.id);
    res.json({ success: true, message: 'Méthode de paiement supprimée' });
  } catch (err) { next(err); }
}

export async function getWallet(req, res, next) {
  try {
    ok(res, await methodsService.getWalletOverview(req.user.id));
  } catch (err) { next(err); }
}

export async function listTransactions(req, res, next) {
  try {
    const result = await methodsService.listTransactions(req.user.id, req.query);
    res.json({ success: true, ...result });
  } catch (err) { next(err); }
}

export async function withdraw(req, res, next) {
  try {
    const { amount, currencyCode } = await methodsService.requestWithdrawal(req.user.id, req.body);
    res.json({ success: true, message: `Retrait de ${amount} ${currencyCode} en cours. Traitement sous 24-48h.` });
  } catch (err) { next(err); }
}

export async function listCoinPackages(req, res, next) {
  try {
    ok(res, await methodsService.listCoinPackages());
  } catch (err) { next(err); }
}

export async function getCoinBalance(req, res, next) {
  try {
    ok(res, await methodsService.getCoinBalance(req.user.id));
  } catch (err) { next(err); }
}

// Bloquée volontairement : cet endpoint créditait des pièces virtuelles sans
// jamais appeler de passerelle de paiement réelle (bug de sécurité identifié
// pendant le refactor). Reste désactivée tant qu'elle n'est pas branchée sur
// FedaPay/CinetPay avec un vrai flux de paiement + webhook dédié.
export async function buyCoinsBlocked(req, res) {
  res.status(503).json({
    success: false,
    error: {
      message: "L'achat de pièces n'est pas encore disponible. Cette fonctionnalité est en cours d'intégration avec un système de paiement réel.",
      code: 'COIN_PURCHASE_NOT_READY',
    },
  });
}
