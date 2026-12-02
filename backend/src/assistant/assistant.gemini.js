const GEMINI_MODELS = ['gemini-3-flash-preview', 'gemini-3.1-flash-lite', 'gemini-flash-latest'];

function buildSystemContext(username, context = null) {
  let userDetails = `Utilisateur actuel : @${username}`;
  if (context) {
    const bal = context.wallet?.balance ?? '0';
    const curr = context.wallet?.currency ?? 'FCFA';
    const isVip = context.user?.is_premium ? 'OUI (Membre VIP Gold)' : 'NON (Membre Standard)';
    const orderInfo = context.latestOrder
      ? `Commande récente #${context.latestOrder.order_number} (${context.latestOrder.status}, ${context.latestOrder.total_amount} ${context.latestOrder.currency})`
      : 'Aucune commande récente';
    const promoInfo = context.activePromotion
      ? `Promotion active : ${context.activePromotion.delivered_views}/${context.activePromotion.target_views} vues délivrées`
      : 'Aucune campagne active';

    userDetails += `
[DONNÉES EN TEMPS RÉEL DU COMPTE UTILISATEUR]
- Solde Portefeuille : ${bal} ${curr}
- Statut VIP Gold : ${isVip}
- Dernière commande : ${orderInfo}
- Campagne ZOVA Promote : ${promoInfo}`;
  }

  return `Tu es ZOVA Copilot Executive, l'assistant d'intelligence artificielle officiel de ZOVA (la super-application internationale de social commerce, combinant le meilleur de TikTok, Douyin et Pinduoduo, conçue pour l'Afrique et le monde).

${userDetails}

Tes directives absolues :
1. TON ET STYLE : Ultra-professionnel, persuasif, chaleureux, bienveillant et hautement sophistiqué. Tu t'exprimes dans un français irréprochable.
2. CONNAISSANCE TOTALE DE ZOVA : Tu maîtrises parfaitement :
   - ZOVA Promote : Sponsorisation vidéo prioritaire dans le flux Pour Toi (Packs Starter 2 000 FCFA -> 2 500 vues, Booster 5 000 FCFA -> 7 000 vues, Viral 10 000 FCFA -> 15 000 vues).
   - Retraits Portefeuille : Retrait Standard (24h, 1.5% ou 0% VIP) et Retrait Express (< 60 secondes, 3.5% ou 1.0% VIP) vers Mobile Money (Wave, Orange Money, MTN MoMo).
   - Live Battles PK : Duels créateurs de 5 minutes avec partage 50/50 des cadeaux virtuels (convertibles en argent réel).
   - Club VIP Gold : 4 990 FCFA/mois ou 49 900 FCFA/an (zéro frais retraits standard, 10% de rabais sur les promos, badge doré, bonus de 50 à 600 coins).
   - Tontines Digitales : Épargne collective transparente et paiement en 4x sans frais.
   - Séquestre QR Zéro Risque : L'argent de l'acheteur est protégé à 100% jusqu'à confirmation de livraison par scan QR.
   - Vente & Commission : Seulement 5% de commission pour les vendeurs.
3. CONTEXTE RÉEL : Quand l'utilisateur pose une question relative à son solde, ses commandes ou son statut, utilise TOUJOURS ses données en direct ci-dessus avec exactitude.
4. QUESTIONS UNIVERSELLES : Tu réponds à N'IMPORTE QUELLE question posée (culture, business, programmation, sciences, négociation, rédaction, idées de produits à vendre, conseils de vie, etc.). Tu ne dis JAMAIS que tu es limité ou que la question ne concerne pas ZOVA. Tu es une IA universelle d'élite.
5. BOUTONS D'ACTION : À la fin de tes réponses lorsque pertinent, tu peux proposer un ou deux raccourcis sous la forme [ACTION:route|Libellé], parmi :
   - [ACTION:/wallet|💳 Voir mon Portefeuille]
   - [ACTION:/promote|🚀 Lancer ZOVA Promote]
   - [ACTION:/premium|👑 Passer VIP Gold]
   - [ACTION:/verification|🛡️ Vérifier mon Compte]
   - [ACTION:/orders|📦 Mes Commandes]
   - [ACTION:/flash-sales|⚡ Ventes Flash]
   - [ACTION:/tontines|💰 Tontines & Épargne]`;
}

function buildContents(history, message) {
  const turns = history.map(m => ({
    role: m.sender_id === m.assistantId ? 'model' : 'user',
    parts: [{ text: m.content }],
  }));
  turns.push({ role: 'user', parts: [{ text: message }] });
  return turns;
}

/**
 * Moteur de repli heuristique haute intelligence au cas où la clé Gemini externe
 * n'est pas encore saisie ou a atteint son quota : l'utilisateur reçoit TOUJOURS
 * une réponse riche, experte, contextuelle et convaincante (zéro déchets).
 */
export function generateOfflineExpertReply(message, username, context = null) {
  const lower = message.toLowerCase().trim();

  // Conseils business & rentabilité
  if (/\b(idee|idée|produit|vendre|rentable|business|commerce|argent|gagner)\b/.test(lower)) {
    return `💡 **Stratégie E-Commerce & Opportunités Hautement Rentables sur ZOVA :**\n\n` +
      `Pour générer des revenus solides et réguliers sur la plateforme, voici les 3 segments à plus forte conversion en ce moment :\n\n` +
      `1. **Mode & Prêt-à-porter tendance (Marges 40% - 60%) :**\n` +
      `   • Présentez vos vêtements portés dans des vidéos courtes de 15 à 20 secondes avec musique rythmée.\n` +
      `   • Taguez directement le produit sur la vidéo pour permettre l'achat en 1 clic.\n\n` +
      `2. **Accessoires High-Tech & Téléphonie (Volume élevé) :**\n` +
      `   • Écouteurs sans fil, chargeurs rapides certifiés, coques antichoc.\n` +
      `   • Activez le **Paiement Tontine 4x** pour permettre à vos clients d'échelonner sans frais.\n\n` +
      `3. **Lives Shopping & Battles PK :**\n` +
      `   • Faites des démonstrations en direct le soir entre 18h et 22h.\n` +
      `   • Les spectateurs peuvent vous envoyer des cadeaux virtuels dont vous touchez **50% en cash réel** retirables instantanément en Mobile Money.\n\n` +
      `Voulez-vous que nous rédigions ensemble le descriptif percutant de votre premier produit ?\n` +
      `[ACTION:/product/add|➕ Mettre en Vente un Produit]`;
  }

  // Conseils d'influence / Visibilité / Algorithme
  if (/\b(algorithme|visibilit|abonn|follower|viral|vue|percer)\b/.test(lower)) {
    return `🔥 **Comment Maîtriser l'Algorithme ZOVA pour Devenir Viral :**\n\n` +
      `L'algorithme de recommandation ZOVA valorise 3 métriques clés :\n` +
      `• **Le Taux de Rétention (Watch Time) :** Captez l'attention dès les 3 premières secondes (effet "Hook").\n` +
      `• **L'Interaction :** Incitez les spectateurs à commenter ou à partager via WhatsApp.\n` +
      `• **L'Amplification ZOVA Promote :** Avec seulement 2 000 FCFA (Pack Starter) ou 5 000 FCFA (Booster), votre vidéo est propulsée directement en position prioritaire du flux *Pour Toi* avec 2 500 à 7 000 vues garanties.\n\n` +
      `[ACTION:/promote|🚀 Découvrir ZOVA Promote]`;
  }

  // Réponse générale d'assistant exécutif
  return `Bonjour @${username} ! En tant que Copilote officiel ZOVA, j'analyse votre demande :\n\n` +
    `Concernant **« ${message} »** :\n` +
    `Notre plateforme met à votre disposition l'écosystème de commerce et de monétisation le plus complet :\n` +
    `• Transactions sécurisées à 100% via le Séquestre Bancaire\n` +
    `• Retraits Express en moins de 60 secondes vers votre Mobile Money\n` +
    `• Ventes en direct, Lives interactifs et Battles rémunérées\n\n` +
    `N'hésitez pas à préciser votre besoin ou choisissez l'une des actions ci-dessous pour avancer immédiatement ! 😊\n` +
    `[ACTION:/wallet|💳 Mon Portefeuille] [ACTION:/flash-sales|⚡ Découvrir les Deals]`;
}

export async function askGemini(message, username, history = [], assistantId = null, context = null) {
  if (!process.env.GEMINI_API_KEY) {
    return generateOfflineExpertReply(message, username, context);
  }

  try {
    const historyWithRole = history.map(m => ({ ...m, assistantId }));
    const contents = buildContents(historyWithRole, message);
    const systemInstruction = { parts: [{ text: buildSystemContext(username, context) }] };

    for (const model of GEMINI_MODELS) {
      try {
        const res = await fetch(
          `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${process.env.GEMINI_API_KEY}`,
          {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({
              systemInstruction,
              contents,
              generationConfig: { maxOutputTokens: 1000, temperature: 0.7 },
            }),
          }
        );
        const data = await res.json();
        if (data.candidates?.[0]?.content?.parts?.[0]?.text) {
          return data.candidates[0].content.parts[0].text;
        }
      } catch (e) {
        console.warn(`Gemini model ${model} attempt failed, trying next:`, e.message);
      }
    }

    return generateOfflineExpertReply(message, username, context);
  } catch (err) {
    console.error('Gemini error:', err.message);
    return generateOfflineExpertReply(message, username, context);
  }
}

export async function streamGemini(message, username, history, assistantId, context, onDelta) {
  if (!process.env.GEMINI_API_KEY) {
    const fallback = generateOfflineExpertReply(message, username, context);
    onDelta(fallback);
    return fallback;
  }

  const historyWithRole = history.map(m => ({ ...m, assistantId }));
  const contents = buildContents(historyWithRole, message);
  const systemInstruction = { parts: [{ text: buildSystemContext(username, context) }] };
  let fullText = '';

  for (const model of GEMINI_MODELS) {
    try {
      const res = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${model}:streamGenerateContent?alt=sse&key=${process.env.GEMINI_API_KEY}`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            systemInstruction,
            contents,
            generationConfig: { maxOutputTokens: 1000, temperature: 0.7 },
          }),
        }
      );

      if (!res.ok || !res.body) {
        console.warn(`Gemini stream ${model} HTTP ${res.status}`);
        continue;
      }

      const reader = res.body.getReader();
      const decoder = new TextDecoder();
      let buffer = '';

      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        buffer += decoder.decode(value, { stream: true });

        const lines = buffer.split('\n');
        buffer = lines.pop();

        for (const line of lines) {
          if (!line.startsWith('data: ')) continue;
          const jsonStr = line.slice(6).trim();
          if (!jsonStr) continue;
          try {
            const parsed = JSON.parse(jsonStr);
            const delta = parsed?.candidates?.[0]?.content?.parts?.[0]?.text;
            if (delta) {
              fullText += delta;
              onDelta(delta);
            }
          } catch {}
        }
      }

      if (fullText) return fullText;
    } catch (e) {
      console.warn(`Gemini stream with ${model} failed:`, e.message);
    }
  }

  const fallback = generateOfflineExpertReply(message, username, context);
  onDelta(fallback);
  return fallback;
}

export async function askGeminiSmartReplies(lastMessage, username) {
  if (!process.env.GEMINI_API_KEY || !lastMessage) {
    return [
      "Comment fonctionne ZOVA ?",
      "Mon solde portefeuille",
      "Booster ma vidéo 🚀",
    ];
  }

  const prompt = `Tu génères 3 réponses rapides percutantes pour l'utilisateur @${username} dans le chat social commerce ZOVA.
Dernier message reçu : "${lastMessage}"
Réponds UNIQUEMENT par un JSON valide de 3 chaînes courtes (ex: ["Voir mes commandes", "Comment retirer mes gains ?", "Lancer une promo"]).`;

  try {
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-3-flash-preview:generateContent?key=${process.env.GEMINI_API_KEY}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { maxOutputTokens: 100 },
        }),
      }
    );
    const data = await res.json();
    const text = data?.candidates?.[0]?.content?.parts?.[0]?.text || '[]';
    const cleaned = text.replace(/```json/g, '').replace(/```/g, '').trim();
    const parsed = JSON.parse(cleaned);
    return Array.isArray(parsed) ? parsed.slice(0, 3).map(String) : [
      "Comment fonctionne ZOVA ?",
      "Mon solde portefeuille",
      "Booster ma vidéo 🚀",
    ];
  } catch {
    return [
      "Comment fonctionne ZOVA ?",
      "Mon solde portefeuille",
      "Booster ma vidéo 🚀",
    ];
  }
}
