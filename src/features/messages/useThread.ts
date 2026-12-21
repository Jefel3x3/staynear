import { useCallback, useEffect, useState } from 'react'
import { services, type SendMessageInput } from '@/services'
import type { Message } from '@/types'

/** Inserts or replaces by id, keeping the thread in time order. */
function upsert(list: Message[], incoming: Message[]): Message[] {
  const byId = new Map(list.map((m) => [m.id, m]))
  for (const m of incoming) byId.set(m.id, m)
  return [...byId.values()].sort((a, b) => a.createdAt.localeCompare(b.createdAt))
}

type ThreadStatus = 'loading' | 'ready' | 'error'

/**
 * One conversation's messages: the latest page, older pages on request, live
 * updates and the typing indicator. Mount it keyed by conversation id.
 */
export function useThread(conversationId: string, userId: string) {
  const [messages, setMessages] = useState<Message[]>([])
  const [status, setStatus] = useState<ThreadStatus>('loading')
  const [error, setError] = useState<Error | null>(null)
  const [olderCursor, setOlderCursor] = useState<string | null>(null)
  const [loadingOlder, setLoadingOlder] = useState(false)
  const [typingUserId, setTypingUserId] = useState<string | null>(null)
  const [attempt, setAttempt] = useState(0)

  useEffect(() => {
    let cancelled = false
    services.messages.getMessages(conversationId).then(
      (page) => {
        if (cancelled) return
        setMessages((current) => upsert(current, page.messages))
        setOlderCursor(page.nextCursor)
        setStatus('ready')
      },
      (e: unknown) => {
        if (cancelled) return
        setError(e instanceof Error ? e : new Error('The conversation didn’t load.'))
        setStatus('error')
      },
    )
    const stopMessages = services.messages.subscribeMessages(conversationId, (message) => {
      setMessages((current) => upsert(current, [message]))
    })
    const stopTyping = services.messages.subscribeTyping(conversationId, (id) => setTypingUserId(id === userId ? null : id))
    return () => {
      cancelled = true
      stopMessages()
      stopTyping()
    }
  }, [conversationId, userId, attempt])

  // Mark the thread read while it is on screen and something new arrived from the other side.
  const hasUnread = messages.some((m) => m.senderId !== userId && m.type !== 'system' && !m.readAt)
  useEffect(() => {
    if (!hasUnread) return
    const mark = () => {
      if (document.visibilityState === 'visible') void services.messages.markRead(conversationId, userId).catch(() => {})
    }
    mark()
    document.addEventListener('visibilitychange', mark)
    return () => document.removeEventListener('visibilitychange', mark)
  }, [hasUnread, conversationId, userId])

  const loadOlder = useCallback(async () => {
    if (!olderCursor || loadingOlder) return
    setLoadingOlder(true)
    try {
      const page = await services.messages.getMessages(conversationId, olderCursor)
      setMessages((current) => upsert(current, page.messages))
      setOlderCursor(page.nextCursor)
    } finally {
      setLoadingOlder(false)
    }
  }, [conversationId, olderCursor, loadingOlder])

  const send = useCallback(
    async (input: SendMessageInput) => {
      const message = await services.messages.sendMessage(conversationId, userId, input)
      setMessages((current) => upsert(current, [message]))
      return message
    },
    [conversationId, userId],
  )

  const retry = useCallback(() => {
    setStatus('loading')
    setError(null)
    setAttempt((n) => n + 1)
  }, [])

  return { messages, status, error, hasOlder: olderCursor !== null, loadingOlder, loadOlder, typingUserId, send, retry }
}
