/**
 * Live counters shown in the navigation: unread notifications and unread messages.
 * Both follow the service subscriptions, so they update the moment something arrives.
 */
import { create } from 'zustand'
import { services, type Unsubscribe } from '@/services'
import type { AppNotification, Conversation } from '@/types'

interface LiveState {
  notifications: AppNotification[]
  conversations: Conversation[]
  /** True once the connected user's first notifications and conversations have arrived. */
  loaded: boolean
  /** Starts (or stops, with null) listening for the given user. */
  connect: (userId: string | null) => Promise<void>
}

let unsubscribers: Unsubscribe[] = []
let connectedUserId: string | null = null

export const useLive = create<LiveState>((set) => ({
  notifications: [],
  conversations: [],
  loaded: false,

  async connect(userId) {
    if (userId === connectedUserId) return
    for (const unsubscribe of unsubscribers) unsubscribe()
    unsubscribers = []
    connectedUserId = userId
    set({ notifications: [], conversations: [], loaded: false })
    if (!userId) return

    unsubscribers = [
      services.notifications.subscribe(userId, (notifications) => set({ notifications })),
      services.messages.subscribeConversations(userId, (conversations) => set({ conversations, loaded: true })),
    ]
    try {
      const [notifications, conversations] = await Promise.all([
        services.notifications.list(userId),
        services.messages.listConversations(userId),
      ])
      if (connectedUserId === userId) set({ notifications, conversations, loaded: true })
    } catch {
      // Counters are non-essential; pages show their own errors.
      if (connectedUserId === userId) set({ loaded: true })
    }
  },
}))

export const useUnreadNotificationCount = (): number =>
  useLive((s) => s.notifications.reduce((count, n) => count + (n.read ? 0 : 1), 0))

export function useUnreadMessageCount(userId: string | null): number {
  return useLive((s) =>
    userId ? s.conversations.reduce((count, c) => count + (c.unreadCounts[userId] ?? 0), 0) : 0,
  )
}
