/**
 * DEMO MESSAGING — conversations live in memory for this tab only.
 * To show what real-time feels like, the other person sends a labelled auto-reply
 * a few seconds after you write. The backend phase replaces this with live listeners.
 */
import type { MessageService } from '@/services/contracts'
import type { Conversation, Message } from '@/types'
import { copy, db, DemoServiceError, emit, newId, notFound, now, on, simulate, topics } from './db'
import { notify, quote } from './notify'

const PAGE_SIZE = 20
const typing = new Map<string, string | null>()

function find(id: string): Conversation {
  return db.conversations.find((c) => c.id === id) ?? notFound('Conversation')
}

/** The backend enforces this from the session; the demo checks the id it is given. */
function asParticipant(id: string, userId: string): Conversation {
  const conversation = find(id)
  if (!conversation.participantIds.includes(userId)) throw new DemoServiceError('You aren’t part of this conversation.')
  return conversation
}

function listFor(userId: string): Conversation[] {
  return db.conversations
    .filter((c) => c.participantIds.includes(userId))
    .sort((a, b) => b.lastMessageAt.localeCompare(a.lastMessageAt))
}

function otherParticipant(conversation: Conversation, userId: string): string {
  return conversation.participantIds.find((id) => id !== userId) ?? userId
}

function broadcast(conversation: Conversation): void {
  emit(topics.messages(conversation.id))
  for (const id of conversation.participantIds) emit(topics.conversations(id))
}

/** One conversation per renter, owner and property: returns it, creating it if needed. */
export function findOrCreateConversation(propertyId: string, renterId: string, ownerId: string): Conversation {
  const existing = db.conversations.find(
    (c) => c.propertyId === propertyId && c.renterId === renterId && c.ownerId === ownerId,
  )
  if (existing) return existing
  const conversation: Conversation = {
    id: newId('c'),
    propertyId,
    renterId,
    ownerId,
    participantIds: [renterId, ownerId],
    inquiryId: db.inquiries.find((i) => i.propertyId === propertyId && i.renterId === renterId)?.id ?? null,
    lastMessage: null,
    lastMessageAt: now(),
    unreadCounts: { [renterId]: 0, [ownerId]: 0 },
    blockedBy: [],
  }
  db.conversations.unshift(conversation)
  broadcast(conversation)
  return conversation
}

export function append(conversation: Conversation, message: Message): void {
  db.messages.push(message)
  conversation.lastMessage = {
    senderId: message.senderId,
    type: message.type,
    text: message.text,
    createdAt: message.createdAt,
  }
  conversation.lastMessageAt = message.createdAt
  if (message.type !== 'system') {
    const recipient = otherParticipant(conversation, message.senderId)
    conversation.unreadCounts[recipient] = (conversation.unreadCounts[recipient] ?? 0) + 1
  }
  broadcast(conversation)
}

const DEMO_REPLIES = [
  'Thanks for your message! I will get back to you shortly.',
  'Noted, thank you. Let me check and reply later today.',
  'Got it! Feel free to send more questions anytime.',
]

function scheduleDemoReply(conversation: Conversation, senderId: string): void {
  const replierId = otherParticipant(conversation, senderId)
  if (conversation.blockedBy.length > 0) return
  setTimeout(() => {
    typing.set(conversation.id, replierId)
    emit(`typing:${conversation.id}`)
  }, 900)
  setTimeout(() => {
    typing.set(conversation.id, null)
    emit(`typing:${conversation.id}`)
    const text = DEMO_REPLIES[Math.floor(Math.random() * DEMO_REPLIES.length)] ?? DEMO_REPLIES[0]!
    append(conversation, {
      id: newId('m'),
      conversationId: conversation.id,
      senderId: replierId,
      type: 'text',
      text: `${text} (demo auto-reply)`,
      attachmentUrl: null,
      createdAt: now(),
      readAt: null,
    })
  }, 3200)
}

export const mockMessageService: MessageService = {
  async listConversations(userId) {
    await simulate()
    return copy(listFor(userId))
  },

  async getConversation(id) {
    await simulate()
    const conversation = db.conversations.find((c) => c.id === id)
    return conversation ? copy(conversation) : null
  },

  async startConversation({ propertyId, renterId, ownerId }) {
    await simulate()
    if (renterId === ownerId) throw new DemoServiceError('You can’t message yourself about your own listing.')
    return copy(findOrCreateConversation(propertyId, renterId, ownerId))
  },

  async getMessages(conversationId, cursor, limit = PAGE_SIZE) {
    await simulate(150, 350)
    const all = db.messages
      .filter((m) => m.conversationId === conversationId)
      .sort((a, b) => a.createdAt.localeCompare(b.createdAt))
    // Cursor = id of the oldest message already loaded; return the page before it.
    const end = cursor ? all.findIndex((m) => m.id === cursor) : all.length
    const start = Math.max(0, end - limit)
    return { messages: copy(all.slice(start, end)), nextCursor: start > 0 ? (all[start]?.id ?? null) : null }
  },

  async sendMessage(conversationId, senderId, { text, attachmentUrl }) {
    await simulate(150, 300)
    const conversation = asParticipant(conversationId, senderId)
    if (conversation.blockedBy.length > 0) {
      throw new DemoServiceError('Messages can’t be sent in a blocked conversation.')
    }
    const trimmed = text?.trim() || null
    if (!trimmed && !attachmentUrl) throw new DemoServiceError('Write a message or add a photo first.')
    const message: Message = {
      id: newId('m'),
      conversationId,
      senderId,
      type: attachmentUrl ? 'image' : 'text',
      text: trimmed,
      attachmentUrl: attachmentUrl ?? null,
      createdAt: now(),
      readAt: null,
    }
    append(conversation, message)
    const sender = db.users.find((u) => u.id === senderId)
    notify(
      otherParticipant(conversation, senderId),
      'message',
      trimmed ? 'sent you a message' : 'sent you a photo',
      trimmed ? quote(trimmed) : '',
      `/messages/${conversationId}`,
      { actor: sender, property: db.properties.find((p) => p.id === conversation.propertyId) },
    )
    scheduleDemoReply(conversation, senderId)
    return copy(message)
  },

  async markRead(conversationId, userId) {
    await simulate(40, 100)
    const conversation = asParticipant(conversationId, userId)
    const readAt = now()
    let changed = (conversation.unreadCounts[userId] ?? 0) > 0
    for (const message of db.messages) {
      if (message.conversationId === conversationId && message.senderId !== userId && !message.readAt) {
        message.readAt = readAt
        changed = true
      }
    }
    conversation.unreadCounts[userId] = 0
    if (changed) broadcast(conversation)
    // Reading the chat also clears its "new message" notifications.
    let cleared = false
    for (const n of db.notifications) {
      if (n.userId === userId && n.type === 'message' && !n.read && n.link === `/messages/${conversationId}`) {
        n.read = true
        cleared = true
      }
    }
    if (cleared) emit(topics.notifications(userId))
  },

  async block(conversationId, userId) {
    await simulate()
    const conversation = asParticipant(conversationId, userId)
    if (!conversation.blockedBy.includes(userId)) conversation.blockedBy.push(userId)
    broadcast(conversation)
    return copy(conversation)
  },

  async unblock(conversationId, userId) {
    await simulate()
    const conversation = asParticipant(conversationId, userId)
    conversation.blockedBy = conversation.blockedBy.filter((id) => id !== userId)
    broadcast(conversation)
    return copy(conversation)
  },

  subscribeMessages(conversationId, onMessage) {
    // Delivers new messages and changed ones (read receipts); callers upsert by id.
    const since = now()
    return on(topics.messages(conversationId), () => {
      for (const message of db.messages) {
        if (message.conversationId !== conversationId) continue
        if (message.createdAt >= since || message.readAt) onMessage(copy(message))
      }
    })
  },

  subscribeConversations(userId, onChange) {
    return on(topics.conversations(userId), () => onChange(copy(listFor(userId))))
  },

  subscribeTyping(conversationId, onChange) {
    return on(`typing:${conversationId}`, () => onChange(typing.get(conversationId) ?? null))
  },
}
