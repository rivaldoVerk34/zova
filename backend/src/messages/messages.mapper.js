export function toConversationDTO(c) {
  return {
    id: c.id,
    lastMessage: c.last_message,
    lastMessageAt: c.last_message_at,
    updatedAt: c.updated_at,
    unreadCount: Number(c.unread_count) || 0,
    otherUser: {
      id: c.other_user_id,
      username: c.other_username,
      isVerified: c.other_verified,
    },
  };
}

export function toMessageDTO(m) {
  return {
    id: m.id,
    content: m.content,
    isRead: m.is_read,
    createdAt: m.created_at,
    senderId: m.sender_id,
    senderUsername: m.sender_username,
    senderVerified: m.sender_verified,
    voiceNoteUrl: m.voice_note_url || null,
    voiceDurationMs: m.voice_duration_ms || null,
    voiceWaveform: m.voice_waveform || null,
  };
}
