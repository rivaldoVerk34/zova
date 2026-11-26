// ============================================================
// ZOVA Frontend — src/services/messageService.ts
// Messagerie réelle connectée à /api/v1/messages (aucune donnée fictive).
// ============================================================

import { api } from './api';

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
  private conversations: Conversation[] = [];
  private messagesMap: Record<string, DirectMessage[]> = {};
  private listeners: Array<() => void> = [];

  public getConversations(): Conversation[] {
    return this.conversations;
  }

  public getMessages(conversationId: string): DirectMessage[] {
    return this.messagesMap[conversationId] || [];
  }

  public async fetchConversations(): Promise<Conversation[]> {
    try {
      const res = await api.get<{ success?: boolean; data?: any[] }>('/api/v1/messages');
      const rows = Array.isArray(res?.data) ? res.data : [];
      this.conversations = rows.map((c: any) => ({
        id: String(c.id),
        participantName: c.other_username || c.participant_name || 'Utilisateur',
        participantAvatar: c.other_avatar_url || '',
        isOnline: Boolean(c.is_online),
        unreadCount: Number(c.unread_count ?? 0),
        lastMessage: c.last_message ?? '',
        lastTimestamp: c.last_message_at ? new Date(c.last_message_at).getTime() : Date.now(),
      }));
      this.notify();
    } catch {
      // Hors-ligne ou non authentifié : liste vide propre
    }
    return this.conversations;
  }

  public async fetchMessages(conversationId: string): Promise<DirectMessage[]> {
    if (!conversationId) return [];
    try {
      const res = await api.get<{ success?: boolean; data?: any[] }>(`/api/v1/messages/${encodeURIComponent(conversationId)}`);
      const rows = Array.isArray(res?.data) ? res.data : [];
      this.messagesMap[conversationId] = rows.map((m: any) => ({
        id: String(m.id),
        senderId: String(m.sender_id ?? ''),
        senderName: m.sender_username ?? '',
        senderAvatar: m.sender_avatar_url ?? '',
        text: m.content ?? '',
        timestamp: m.created_at ? new Date(m.created_at).getTime() : Date.now(),
        isMe: Boolean(m.is_me),
      }));
      this.notify();
    } catch {
      // ignore
    }
    return this.getMessages(conversationId);
  }

  public sendMessage(conversationId: string, text: string, tipAmount?: number): void {
    if (!conversationId || !text.trim()) return;
    if (!this.messagesMap[conversationId]) {
      this.messagesMap[conversationId] = [];
    }

    const newMsg: DirectMessage = {
      id: `msg-${Date.now()}`,
      senderId: 'me',
      senderName: 'Vous',
      senderAvatar: '',
      text,
      timestamp: Date.now(),
      isMe: true,
      tipAmount,
    };

    this.messagesMap[conversationId].push(newMsg);
    const conv = this.conversations.find(c => c.id === conversationId);
    if (conv) {
      conv.lastMessage = text;
      conv.lastTimestamp = Date.now();
    }
    this.notify();

    api.post(`/api/v1/messages/${encodeURIComponent(conversationId)}`, { content: text }).catch(() => {/* */});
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
