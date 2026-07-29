import { ChatMessage } from '../types';

class AiAssistantService {
  private messages: ChatMessage[] = [
    {
      id: 'msg_1',
      sender: 'assistant',
      text: 'Bonjour ! Je suis ZOVA AI, votre assistant intelligent. Comment puis-je vous aider aujourd\'hui ? (Questions sur le portefeuille, les dons, les produits ou l\'infrastructure ?)',
      timestamp: new Date().toISOString()
    }
  ];

  public getMessages(): ChatMessage[] {
    return this.messages;
  }

  public async sendMessage(userText: string): Promise<ChatMessage> {
    const userMsg: ChatMessage = {
      id: `msg_${Date.now()}`,
      sender: 'user',
      text: userText,
      timestamp: new Date().toISOString()
    };
    this.messages.push(userMsg);

    // Simulate AI response delay
    await new Promise((r) => setTimeout(r, 600));

    let replyText = 'Je comprends votre demande ! Notre plateforme utilise une architecture distribuée capable d\'exécuter des transactions sécurisées instantanées. Souhaitez-vous explorer notre catalogue ou recharger votre portefeuille ?';

    const q = userText.toLowerCase();

    if (q.includes('solde') || q.includes('portefeuille') || q.includes('argent') || q.includes('wallet')) {
      replyText = 'Vous pouvez consulter et recharger votre portefeuille dans l\'onglet **Portefeuille**. Toutes vos transactions sont protégées par le chiffrement AES-256 et les verrous distribués Redis !';
    } else if (q.includes('don') || q.includes('association') || q.includes('cause')) {
      replyText = 'Dans l\'onglet **Dons & Causes**, vous trouverez nos campagnes actives (Reforestation, Éducation, Eau Potable). Vos dons sont directement enregistrés dans un registre auditatoire immuable.';
    } else if (q.includes('live') || q.includes('stream') || q.includes('direct')) {
      replyText = 'L\'onglet **Live Direct** vous permet de suivre des livestreams en temps réel, d\'interagir avec le chat WebSocket et d\'envoyer des cadeaux ou dons aux créateurs !';
    } else if (q.includes('bonjour') || q.includes('salut') || q.includes('hello')) {
      replyText = 'Ravi de vous voir ! Je suis disponible 24/7 pour vous guider à travers toutes les fonctionnalités révolutionnaires de ZOVA Global.';
    }

    const aiMsg: ChatMessage = {
      id: `msg_ai_${Date.now()}`,
      sender: 'assistant',
      text: replyText,
      timestamp: new Date().toISOString()
    };

    this.messages.push(aiMsg);
    return aiMsg;
  }
}

export const aiAssistantService = new AiAssistantService();
