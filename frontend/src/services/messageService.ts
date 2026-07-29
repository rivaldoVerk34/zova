export interface DirectMessage {
  id: string;
  senderId: string;
  senderName: string;
  senderAvatar: string;
  text: string;
  timestamp: number;
  isMe: boolean;
  productAttachment?: {
    title: string;
    price: number;
    imageUrl: string;
  };
  tipAmount?: number;
}

export interface Conversation {
  id: string;
  participantName: string;
  participantAvatar: string;
  isOnline: boolean;
  unreadCount: number;
  lastMessage: string;
  lastTimestamp: number;
}

class MessageService {
  private conversations: Conversation[] = [
    {
      id: 'conv-1',
      participantName: 'Elena Vance (Creator Studio)',
      participantAvatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80',
      isOnline: true,
      unreadCount: 2,
      lastMessage: 'Merci pour le cadeau durant le Live ! 🎁',
      lastTimestamp: Date.now() - 1000 * 60 * 5
    },
    {
      id: 'conv-2',
      participantName: 'ProCamera Store Official',
      participantAvatar: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100&auto=format&fit=crop&q=80',
      isOnline: false,
      unreadCount: 0,
      lastMessage: 'Votre commande #ZV-9841 est expédiée ! 🚚',
      lastTimestamp: Date.now() - 1000 * 60 * 60 * 3
    },
    {
      id: 'conv-3',
      participantName: 'Alexandre_Paris',
      participantAvatar: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=100&auto=format&fit=crop&q=80',
      isOnline: true,
      unreadCount: 0,
      lastMessage: 'Tu as vu l\'enchère sur les sneakers Off-White ?',
      lastTimestamp: Date.now() - 1000 * 60 * 60 * 12
    }
  ];

  private messagesMap: Record<string, DirectMessage[]> = {
    'conv-1': [
      {
        id: 'msg-101',
        senderId: 'elena',
        senderName: 'Elena Vance',
        senderAvatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80',
        text: 'Bonjour ! Merci beaucoup d\'avoir rejoint mon Live Shopping aujourd\'hui.',
        timestamp: Date.now() - 1000 * 60 * 20,
        isMe: false
      },
      {
        id: 'msg-102',
        senderId: 'me',
        senderName: 'Vous',
        senderAvatar: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80',
        text: 'Super présentation du casque ANC ! J\'ai adoré la démo.',
        timestamp: Date.now() - 1000 * 60 * 15,
        isMe: true
      },
      {
        id: 'msg-103',
        senderId: 'elena',
        senderName: 'Elena Vance',
        senderAvatar: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100&auto=format&fit=crop&q=80',
        text: 'Merci pour le cadeau durant le Live ! 🎁 N\'hésite pas si tu as des questions.',
        timestamp: Date.now() - 1000 * 60 * 5,
        isMe: false,
        productAttachment: {
          title: 'Casque Studio ANC Ultra HD',
          price: 189.0,
          imageUrl: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400&auto=format&fit=crop&q=80'
        }
      }
    ]
  };

  private listeners: Array<() => void> = [];

  public getConversations(): Conversation[] {
    return this.conversations;
  }

  public getMessages(conversationId: string): DirectMessage[] {
    return this.messagesMap[conversationId] || [];
  }

  public sendMessage(conversationId: string, text: string, tipAmount?: number): void {
    if (!this.messagesMap[conversationId]) {
      this.messagesMap[conversationId] = [];
    }

    const newMsg: DirectMessage = {
      id: 'msg-' + Date.now(),
      senderId: 'me',
      senderName: 'Vous',
      senderAvatar: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=100&auto=format&fit=crop&q=80',
      text: text,
      timestamp: Date.now(),
      isMe: true,
      tipAmount: tipAmount
    };

    this.messagesMap[conversationId].push(newMsg);

    const conv = this.conversations.find(c => c.id === conversationId);
    if (conv) {
      conv.lastMessage = text;
      conv.lastTimestamp = Date.now();
    }

    this.notify();
  }

  public subscribe(fn: () => void): () => void {
    this.listeners.push(fn);
    return () => {
      this.listeners = this.listeners.filter(l => l !== fn);
    };
  }

  private notify(): void {
    this.listeners.forEach(fn => fn());
  }
}

export const messageService = new MessageService();
