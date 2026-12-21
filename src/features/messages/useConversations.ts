import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { useLive } from '@/stores/live'
import type { Conversation, Property } from '@/types'

export interface ConversationRow {
  conversation: Conversation
  otherId: string
  /** First name and last initial, e.g. "Ramon C." */
  otherName: string
  /** "Owner" or "Renter", from the viewer's side */
  otherRole: 'Owner' | 'Renter'
  property: Property | null
  unread: number
  /** One line for the list, e.g. "You: See you Saturday" */
  preview: string
}

export function otherParticipantId(conversation: Conversation, userId: string): string {
  return conversation.participantIds.find((id) => id !== userId) ?? userId
}

function previewOf(conversation: Conversation, userId: string): string {
  const last = conversation.lastMessage
  if (!last) return 'No messages yet'
  const body = last.type === 'image' ? 'Sent a photo' : (last.text ?? '').replace(/\s+/g, ' ')
  if (last.type === 'system') return body
  return last.senderId === userId ? `You: ${body}` : body
}

/**
 * The signed-in user's conversations from the live store, with the names and
 * listings needed to show them. Updates the moment a message arrives.
 */
export function useConversations(userId: string) {
  const conversations = useLive((s) => s.conversations)
  const loaded = useLive((s) => s.loaded)
  const otherIds = [...new Set(conversations.map((c) => otherParticipantId(c, userId)))].sort()
  const propertyIds = [...new Set(conversations.map((c) => c.propertyId))].sort()

  const { state, reload } = useAsync(async () => {
    const [names, properties] = await Promise.all([
      services.users.getDisplayNames(otherIds),
      services.properties.getMany(propertyIds),
    ])
    return { names, properties: new Map(properties.map((p) => [p.id, p])) }
  }, [otherIds.join(','), propertyIds.join(',')])

  const details = state.data
  const rows: ConversationRow[] = conversations.map((conversation) => {
    const otherId = otherParticipantId(conversation, userId)
    return {
      conversation,
      otherId,
      otherName: details?.names[otherId] ?? 'StayNear member',
      otherRole: conversation.ownerId === userId ? 'Renter' : 'Owner',
      property: details?.properties.get(conversation.propertyId) ?? null,
      unread: conversation.unreadCounts[userId] ?? 0,
      preview: previewOf(conversation, userId),
    }
  })

  return {
    rows,
    loading: !loaded || (state.status === 'loading' && !details),
    error: state.status === 'error' && !details ? state.error : null,
    reload,
  }
}
