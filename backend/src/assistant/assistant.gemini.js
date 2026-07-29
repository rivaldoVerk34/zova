const SYSTEM_CONTEXT = (username) =>
  `Tu es l'Assistant ZOVA, l'assistant officiel de l'application ZOVA (application de social commerce africaine : shopping, live shopping, enchères, tontine digitale, dons, programme ambassadeur). Tu parles à ${username}. Réponds en français, de façon chaleureuse, concise (max 3-4 phrases), et utile. Tu aides pour : trouver des produits, comprendre les fonctionnalités ZOVA (Tontine Digitale, Enchères, Programme Ambassadeur, Dons), rédiger des messages aux vendeurs, ou des questions générales sur le shopping. Si tu ne sais vraiment pas, dis-le simplement et suggère de contacter le support humain.`;

export async function askGemini(message, username) {
  if (!process.env.GEMINI_API_KEY) {
    return "Je ne suis pas encore configuré pour répondre à ce type de question. Un membre de l'équipe ZOVA te répondra bientôt !";
  }

  try {
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent?key=${process.env.GEMINI_API_KEY}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [{ parts: [{ text: `${SYSTEM_CONTEXT(username)}\n\nMessage de l'utilisateur : ${message}` }] }],
          generationConfig: { maxOutputTokens: 200, temperature: 0.7 },
        }),
      }
    );
    const data = await res.json();
    return data?.candidates?.[0]?.content?.parts?.[0]?.text
      || "Désolé, je n'ai pas pu traiter ta demande. Peux-tu reformuler ?";
  } catch (err) {
    console.error('Gemini error:', err.message);
    return "Je rencontre un souci technique. Réessaie dans quelques instants !";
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
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent?key=${process.env.GEMINI_API_KEY}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { maxOutputTokens: 100, temperature: 0.8 },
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
