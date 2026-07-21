import { db } from '../config/database.js';

const STATUS_LABELS = {
  pending: 'en attente de paiement',
  paid: 'payée, en préparation',
  shipped: 'expédiée',
  delivered: 'livrée',
  cancelled: 'annulée',
};

async function replyOrderStatus(userId) {
  const { rows } = await db.query(`
    SELECT order_number, status, estimated_delivery, tracking_number
    FROM orders WHERE buyer_id = $1 ORDER BY created_at DESC LIMIT 1
  `, [userId]);

  if (!rows[0]) {
    return "Je ne trouve pas de commande récente sur ton compte. Tu peux vérifier dans l'onglet Commandes de ton profil.";
  }

  const o = rows[0];
  let reply = `Ta commande ${o.order_number} est actuellement : ${STATUS_LABELS[o.status] || o.status}.`;
  if (o.tracking_number) reply += ` Numéro de suivi : ${o.tracking_number}.`;
  if (o.estimated_delivery) reply += ` Livraison estimée : ${new Date(o.estimated_delivery).toLocaleDateString('fr-FR')}.`;
  return reply;
}

export async function tryRuleBasedReply(userId, message) {
  const lower = message.toLowerCase();

  if (/commande|colis|livraison|où est/.test(lower)) {
    return replyOrderStatus(userId);
  }

  if (/rembours/.test(lower)) {
    return "Pour une demande de remboursement, contacte directement le vendeur via la fiche de ta commande, ou signale un litige dans les 7 jours suivant la livraison. Veux-tu que je t'aide à retrouver ta commande ?";
  }

  if (/mobile money|mtn|orange money|wave|paiement/.test(lower)) {
    return "ZOVA accepte les paiements via MTN Mobile Money, Orange Money, Wave et carte bancaire. Le paiement est sécurisé et confirmé instantanément dans la plupart des cas.";
  }

  if (/vendre|devenir vendeur|ouvrir boutique/.test(lower)) {
    return "Pour commencer à vendre sur ZOVA, va dans ton Profil → onglet Boutique → bouton \"+\" pour ajouter ton premier produit. Aucune inscription supplémentaire n'est nécessaire !";
  }

  return null;
}
