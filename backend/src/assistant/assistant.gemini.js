const SYSTEM_CONTEXT = (username) =>
  `Tu es l'Assistant ZOVA, l'assistant intelligent intégré à l'application ZOVA (application de social commerce africaine : shopping, live shopping, enchères, tontine digitale, dons, programme ambassadeur). Tu parles à ${username}.

Tu réponds à DEUX types de questions :
1. Les questions sur ZOVA et ses fonctionnalités (Tontine Digitale, Enchères, Programme Ambassadeur, Dons, paiements, commandes, shopping).
2. N'IMPORTE QUELLE autre question générale, même sans rapport avec ZOVA (culture générale, conseils, aide à la rédaction, actualité, etc.) — comme un assistant généraliste complet.

Réponds en français, de façon naturelle et chaleureuse, avec la longueur adaptée à la question (concis pour une question simple, plus développé si la question l'exige — pas de limite arbitraire de phrases). Utilise le contexte de la conversation précédente pour donner des réponses cohérentes avec ce qui a déjà été dit. Si tu ne sais vraiment pas répondre à une question précise sur un compte ZOVA (comme une commande spécifique), dis-le et suggère de contacter le support humain — mais ne refuse jamais de répondre à une question générale sous prétexte qu'elle ne concerne pas ZOVA.`;

const GEMINI_MODEL = 'gemini-flash-latest';

function buildContents(history, message) {
  // Format multi-tours attendu par l'API Gemini : alterne role 'user'/'model'.
  // Important : la conversation doit toujours se terminer par un tour 'user' (contrainte API).
  const turns = history.map(m => ({
    role: m.sender_id === m.assistantId ? 'model' : 'user',
    parts: [{ text: m.content }],
  }));
  turns.push({ role: 'user', parts: [{ text: message }] });
  return turns;
}

export async function askGemini(message, username, history = [], assistantId = null) {
  if (!process.env.GEMINI_API_KEY) {
    return "Je ne suis pas encore configuré pour répondre à ce type de question. Un membre de l'équipe ZOVA te répondra bientôt !";
  }

  try {
    const historyWithRole = history.map(m => ({ ...m, assistantId }));
    const contents = buildContents(historyWithRole, message);

    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${process.env.GEMINI_API_KEY}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: SYSTEM_CONTEXT(username) }] },
          contents,
          generationConfig: { maxOutputTokens: 800 },
        }),
      }
    );
    const data = await res.json();
    if (data.error) {
      console.error('Gemini API error:', data.error.message);
      return "Je rencontre un souci technique. Réessaie dans quelques instants !";
    }
    return data?.candidates?.[0]?.content?.parts?.[0]?.text
      || "Désolé, je n'ai pas pu traiter ta demande. Peux-tu reformuler ?";
  } catch (err) {
    console.error('Gemini error:', err.message);
    return "Je rencontre un souci technique. Réessaie dans quelques instants !";
  }
}

// Version streaming : lit le flux SSE de Gemini en direct, appelle onDelta(text)
// pour chaque morceau reçu, et retourne le texte complet accumulé à la fin.
export async function streamGemini(message, username, history, assistantId, onDelta) {
  if (!process.env.GEMINI_API_KEY) {
    const fallback = "Je ne suis pas encore configuré pour répondre à ce type de question. Un membre de l'équipe ZOVA te répondra bientôt !";
    onDelta(fallback);
    return fallback;
  }

  const historyWithRole = history.map(m => ({ ...m, assistantId }));
  const contents = buildContents(historyWithRole, message);
  let fullText = '';

  try {
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:streamGenerateContent?alt=sse&key=${process.env.GEMINI_API_KEY}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: SYSTEM_CONTEXT(username) }] },
          contents,
          generationConfig: { maxOutputTokens: 800 },
        }),
      }
    );

    if (!res.body) throw new Error('Pas de corps de réponse (streaming non supporté)');

    const reader = res.body.getReader();
    const decoder = new TextDecoder();
    let buffer = '';

    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      buffer += decoder.decode(value, { stream: true });

      const lines = buffer.split('\n');
      buffer = lines.pop(); // dernière ligne potentiellement incomplète, on la garde pour le prochain tour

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
        } catch {
          // Ligne SSE incomplète ou malformée : on l'ignore plutôt que de faire planter tout le flux
        }
      }
    }

    if (!fullText) {
      const fallback = "Désolé, je n'ai pas pu traiter ta demande. Peux-tu reformuler ?";
      onDelta(fallback);
      return fallback;
    }
    return fullText;
  } catch (err) {
    console.error('Gemini streaming error:', err.message);
    const fallback = "Je rencontre un souci technique. Réessaie dans quelques instants !";
    onDelta(fallback);
    return fallback;
  }
}

export async function askGeminiSmartReplies(lastMessage, username) {
  if (!process.env.GEMINI_API_KEY || !lastMessage) return [];

  const prompt = `Tu génères des suggestions de réponse rapide pour une messagerie (comme les "smart replies").
Message reçu : "${lastMessage}"
Génère exactement 3 réponses courtes (5 mots maximum chacune), naturelles, variées en ton (une brève, une plus détaillée, une qui pose une question si pertinent).
Réponds UNIQUEMENT avec un tableau JSON de 3 chaînes, sans texte autour. Exemple: ["D'accord, merci !", "Je regarde ça", "Tu es sûr ?"]`;

  try {
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${process.env.GEMINI_API_KEY}`,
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
    return Array.isArray(parsed) ? parsed.slice(0, 3).map(String) : [];
  } catch (err) {
    console.error('Gemini smart-replies error:', err.message);
    return [];
  }
}
