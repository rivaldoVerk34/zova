import { db } from '../config/database.js';

const STATUS_LABELS = {
  pending: 'En attente de paiement',
  paid: 'Payée, en cours de préparation',
  shipped: 'Expédiée, en cours de livraison',
  delivered: 'Livrée avec succès',
  cancelled: 'Annulée',
};

/**
 * Moteur décisionnel conversationnel haute précision de ZOVA.
 * Analyse l'intention de l'utilisateur, intègre son contexte réel en direct
 * et formule des réponses percutantes, complètes et actionnables.
 */
export async function tryRuleBasedReply(user, message, context = null) {
  const lower = message.toLowerCase().trim();
  const userId = user.id;

  // 1. SOLDE, PORTEFEUILLE, RETRAITS & RETRAITS EXPRESS
  if (/\b(solde|portefeuille|wallet|retrait|argent|fonds|payer|depot|dépôt|recharge)\b/.test(lower)) {
    const bal = context?.wallet?.balance ?? '0.00';
    const curr = context?.wallet?.currency ?? 'FCFA';
    const isVip = context?.user?.is_premium;

    return `💳 **Votre Portefeuille ZOVA en temps réel :**\n\n` +
      `• **Solde disponible :** ${bal} ${curr}\n` +
      `• **Statut Compte :** ${isVip ? '👑 Membre VIP Gold' : 'Standard'}\n\n` +
      `**Options de Retrait disponibles :**\n` +
      `• **Retrait Express (< 60 secondes ⚡) :** Virement instantané vers Wave, Orange Money ou MTN MoMo (frais : ${isVip ? '1,0%' : '3,5%'}).\n` +
      `• **Retrait Standard (24h) :** Frais réduits de ${isVip ? '0% (Gratuit VIP)' : '1,5%'}.\n\n` +
      `Que souhaitez-vous faire ?\n` +
      `[ACTION:/wallet|💳 Accéder à mon Portefeuille]`;
  }

  // 2. SUIVI DE COMMANDE, COLIS, LIVRAISON
  if (/\b(commande|colis|livraison|livrer|ou est|où est|suivi|tracking|expédié|expedie)\b/.test(lower)) {
    if (context?.latestOrder) {
      const o = context.latestOrder;
      const statusFr = STATUS_LABELS[o.status] || o.status;
      let reply = `📦 **Suivi en direct de votre dernière commande :**\n\n` +
        `• **Numéro de commande :** #${o.order_number}\n` +
        `• **Statut actuel :** ${statusFr}\n` +
        `• **Montant :** ${o.total_amount} ${o.currency || 'FCFA'}\n`;
      if (o.tracking_number) reply += `• **Numéro de suivi :** ${o.tracking_number}\n`;
      reply += `\n🛡️ **Protection Acheteur Séquestre :** Vos fonds restent protégés par ZOVA jusqu'à ce que vous validiez la réception conforme de votre colis par scan du code QR.\n` +
        `[ACTION:/orders|📦 Voir le Détail de mes Commandes]`;
      return reply;
    }

    return `📦 **Vos Commandes & Livraisons :**\n\n` +
      `Vous n'avez pas de commande en cours enregistrée sur ce compte.\n` +
      `Toutes les commandes passées sur ZOVA bénéficient de notre **Garantie Zéro Risque** avec fonds bloqués sous séquestre jusqu'à la livraison complète.\n\n` +
      `[ACTION:/flash-sales|⚡ Découvrir les Ventes Flash]`;
  }

  // 3. SPONSORISATION VIDÉO, ZOVA PROMOTE, REACH & VUES
  if (/\b(promote|booster|sponsoriser|sponsor|vues|audience|visibilité|visibilite|viral|reach)\b/.test(lower)) {
    const activePromo = context?.activePromotion;
    let extra = '';
    if (activePromo) {
      extra = `\n🔥 **Campagne en cours détectée :** ${activePromo.delivered_views} / ${activePromo.target_views} vues délivrées en temps réel.\n`;
    }

    return `🚀 **ZOVA Promote — Boostez votre Visibilité :**${extra}\n\n` +
      `Propulsez vos vidéos en tête du flux *Pour Toi* avec notre algorithme prioritaire à reach garanti :\n` +
      `• **Starter (2 000 FCFA) :** 2 500 vues réelles garanties\n` +
      `• **Booster Populaire (5 000 FCFA) :** 7 000 vues ciblées\n` +
      `• **Viral (10 000 FCFA) :** 15 000 vues massives\n` +
      `• **VIP Entreprise (25 000 FCFA) :** 40 000 vues prioritaires\n\n` +
      `Activation instantanée en 1 tap avec votre solde portefeuille ou Mobile Money.\n` +
      `[ACTION:/promote|🚀 Lancer une Campagne Promote]`;
  }

  // 4. CLUB VIP GOLD & AVANTAGES EXCLUSIFS
  if (/\b(vip|premium|abonnement|gold|passer vip|club)\b/.test(lower)) {
    const isVip = context?.user?.is_premium;
    return `👑 **Club VIP Gold ZOVA :**\n\n` +
      (isVip ? `✨ Vous êtes actuellement membre VIP Gold actif ! Félicitations !\n\n` : `Passez au niveau supérieur pour 4 990 FCFA/mois (ou 49 900 FCFA/an) :\n\n`) +
      `• **0% de frais** sur tous vos retraits standard vers Mobile Money\n` +
      `• **1,0% seulement** sur les retraits Express (< 60s) au lieu de 3,5%\n` +
      `• **10% de réduction permanente** sur toutes vos campagnes ZOVA Promote\n` +
      `• **Badge Doré Officiel** affiché fièrement sur votre profil et vos vidéos\n` +
      `• **50 à 600 Coins bonus** crédités chaque mois pour envoyer des cadeaux en direct\n\n` +
      `[ACTION:/premium|👑 Voir l'Abonnement VIP Gold]`;
  }

  // 5. VÉRIFICATION D'IDENTITÉ & BADGE BLEU (KYC)
  if (/\b(vérifier|verifier|badge bleu|kyc|certifier|certification|authentique|identite|identité)\b/.test(lower)) {
    const kycStatus = context?.kyc?.status;
    let kycMsg = '';
    if (kycStatus === 'pending') kycMsg = `\n⏳ Votre demande de vérification est actuellement en cours d'examen par notre équipe conformité.\n`;
    if (kycStatus === 'approved') kycMsg = `\n✅ Votre compte est officiellement vérifié avec le badge bleu officiel.\n`;

    return `🛡️ **Vérification Officielle & Badge Bleu ZOVA :**${kycMsg}\n\n` +
      `Gagnez la confiance absolue de vos acheteurs et de votre communauté :\n` +
      `• Examen sécurisé sous 24h par notre équipe de conformité\n` +
      `• Téléversement simple d'une pièce d'identité ou d'un registre de commerce\n` +
      `• Priorité algorithmique dans les résultats de recherche et la recommandation de produits\n\n` +
      `[ACTION:/verification|🛡️ Déposer ma Demande de Vérification]`;
  }

  // 6. LIVE BATTLES PK & CADEAUX VIRTUELS
  if (/\b(battle|duel|pk|cadeau|cadeaux|stream|coins|pièces|pieces)\b/.test(lower)) {
    return `⚔️ **Live Battles PK & Cadeaux Virtuels :**\n\n` +
      `Les Lives sur ZOVA intègrent des duels interactifs en temps réel de 5 minutes entre créateurs :\n` +
      `• **Partage 50/50 des Cadeaux :** Chaque fois qu'un viewer vous envoie une Rose, Flamme, Couronne Royale ou Lion Majestueux, vous recevez **50% de la valeur nette** convertie en argent réel sur votre portefeuille !\n` +
      `• **Jauge dynamique en direct :** Les points s'affichent sous forme de barre de tir à la corde bicolore animée en direct sur la vidéo.\n` +
      `• **Retrait immédiat :** Vos gains de Live sont retirables dès 5 000 FCFA.\n\n` +
      `Lancez votre stream depuis le menu Créateur et défiez un créateur en direct !`;
  }

  // 7. TONTINES DIGITALES & PAIEMENT 4X
  if (/\b(tontine|cotisation|epargne|épargne|cagnotte|4x)\b/.test(lower)) {
    return `💰 **Tontine Digitale & Paiement en 4x :**\n\n` +
      `La finance collaborative africaine réinventée avec une sécurité militaire :\n` +
      `• **Groupes sécurisés :** Rejoignez un cercle de 5 à 20 personnes vérifiées\n` +
      `• **Cagnotte rotative :** Chacun cotise à date fixe et reçoit la cagnotte intégrale à son tour\n` +
      `• **Paiement 4x sans frais :** Échelonnez vos achats majeurs en toute sérénité\n\n` +
      `[ACTION:/tontines|💰 Explorer les Tontines Actives]`;
  }

  // 8. ENCHÈRES EN DIRECT
  if (/\b(enchère|enchere|encheres|encherir|adjudication)\b/.test(lower)) {
    return `🔨 **Enchères Live & Bonnes Affaires :**\n\n` +
      `Participez à des ventes aux enchères palpitantes en temps réel :\n` +
      `• Décompte visuel dynamique et surenchère en 1 clic\n` +
      `• Produits authentifiés et garantie de conformité\n` +
      `• Paiement sécurisé avec Séquestre jusqu'à validation à la livraison\n\n` +
      `[ACTION:/auctions|🔨 Voir les Enchères en Cours]`;
  }

  // 9. VENDRE SUR ZOVA, OUVRIR UNE BOUTIQUE
  if (/\b(vendre|boutique|vendeur|commerce|produit|commission)\b/.test(lower)) {
    return `🛍️ **Vendre sur ZOVA — Développez votre Business :**\n\n` +
      `ZOVA est la plateforme de social commerce numéro 1 conçue pour maximiser vos ventes :\n` +
      `• **Seulement 5% de commission** sur les ventes réussies (bien inférieur aux places de marché traditionnelles)\n` +
      `• **Vendez directement dans vos vidéos et en Live** en taguant vos produits\n` +
      `• **Paiements garantis :** Aucun risque d'impayé, l'argent est bloqué par séquestre avant expédition\n` +
      `• **Logistique simplifiée :** Réseau de Points Relais Quartier partout en ville\n\n` +
      `[ACTION:/product/add|➕ Mettre en Vente un Produit]`;
  }

  // 10. REMBOURSEMENT & LITIGES
  if (/\b(rembours|litige|plainte|probleme|problème|arnaque)\b/.test(lower)) {
    return `🛡️ **Politique de Protection Acheteur & Remboursement :**\n\n` +
      `Sur ZOVA, **votre argent est 100% protégé** :\n` +
      `1. Le vendeur n'est payé que lorsque vous confirmez avoir reçu le bon article.\n` +
      `2. En cas de non-réception ou de produit non conforme, vous disposez de 7 jours pour ouvrir un litige depuis votre commande.\n` +
      `3. Notre équipe d'arbitrage intervient sous 24h ouvrées et procède au remboursement direct sur votre portefeuille si nécessaire.\n\n` +
      `[ACTION:/orders|📦 Gérer un Litige sur mes Commandes]`;
  }

  // 11. SALUTATIONS ET PRÉSENTATION
  if (/^(bonjour|salut|hello|bonsoir|coucou|hi|hey)\b/i.test(lower)) {
    const name = user.username ? `@${user.username}` : 'cher membre';
    return `👋 **Bonjour ${name} ! Je suis votre Copilote IA ZOVA.**\n\n` +
      `Je suis disponible 24h/24 pour propulser votre expérience sur ZOVA et répondre à **absolument toutes vos questions** :\n\n` +
      `• 💳 **Finances :** Solde, dépôts Mobile Money, retraits Express < 60s\n` +
      `• 📦 **E-Commerce :** Suivi de commandes, protection séquestre, ventes flash\n` +
      `• 🚀 **Croissance :** Sponsorisation vidéo ZOVA Promote, Live Battles PK\n` +
      `• 👑 **Privilèges :** Club VIP Gold, badge officiel vérifié\n` +
      `• 💡 **Conseils Business & Stratégie :** Conseils de vente, idées produits, rédaction d'annonces\n\n` +
      `Que puis-je accomplir pour vous en ce moment ?`;
  }

  return null;
}
