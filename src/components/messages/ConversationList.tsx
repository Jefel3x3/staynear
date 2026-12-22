import { ArrowLeft, MessageSquare, Search } from 'lucide-react'
import { useId, useState } from 'react'
import { Link } from 'react-router'
import { FilterPills } from '@/components/common/FilterPills'
import { Avatar, CountBubble, Skeleton } from '@/components/ui/misc'
import { WORKSPACE_HOME } from '@/config/navigation'
import { ROUTES } from '@/constants/routes'
import type { ConversationRow } from '@/features/messages/useConversations'
import { useSession } from '@/stores/session'
import { cn } from '@/utils/cn'
import { formatRelative } from '@/utils/format'

type Filter = 'all' | 'unread'

export function ConversationList({
  rows,
  loading,
  activeId,
  className,
}: {
  rows: ConversationRow[]
  loading: boolean
  activeId: string | null
  className?: string
}) {
  const id = useId()
  const workspace = useSession((s) => s.workspace)
  const [query, setQuery] = useState('')
  const [filter, setFilter] = useState<Filter>('all')
  const q = query.trim().toLowerCase()
  const unreadCount = rows.filter((r) => r.unread > 0).length
  const shown = rows.filter(
    (r) =>
      // A chat someone opened but never wrote in only shows to whoever has it open.
      (r.conversation.lastMessage !== null || r.conversation.id === activeId) &&
      (filter === 'all' || r.unread > 0) &&
      (!q || r.otherName.toLowerCase().includes(q) || (r.property?.name.toLowerCase().includes(q) ?? false)),
  )

  return (
    <div className={cn('flex min-h-0 flex-col', className)}>
      <div className="border-b border-line px-4 pt-3">
        <Link
          to={WORKSPACE_HOME[workspace]}
          className="-ml-1.5 mb-1.5 inline-flex h-10 items-center gap-1.5 rounded-full px-2 text-sm text-muted transition-colors hover:bg-page hover:text-ink focus-visible:outline-2 focus-visible:outline-charcoal-soft"
        >
          <ArrowLeft className="size-4" aria-hidden />
          Back to dashboard
        </Link>
        <h1 className="text-[1.75rem] leading-tight font-semibold tracking-[-0.02em]">Messages</h1>
        <label htmlFor={`${id}-search`} className="sr-only">
          Search conversations
        </label>
        <div className="relative mt-3">
          <Search className="pointer-events-none absolute top-1/2 left-3.5 size-4 -translate-y-1/2 text-muted" aria-hidden />
          <input
            id={`${id}-search`}
            type="search"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Search by name or place"
            className="h-11 w-full rounded-full border border-line-strong bg-surface pr-4 pl-10 text-[0.9375rem] placeholder:text-muted focus:border-charcoal focus:ring-3 focus:ring-charcoal/15 focus:outline-none"
          />
        </div>
        <div className="mt-3">
          <FilterPills
            label="Show conversations"
            value={filter}
            onChange={setFilter}
            options={[
              { value: 'all', label: 'All', count: rows.filter((r) => r.conversation.lastMessage !== null).length },
              { value: 'unread', label: 'Unread', count: unreadCount },
            ]}
          />
        </div>
      </div>

      <div className="min-h-0 flex-1 overflow-y-auto">
        {loading ? (
          <ul aria-busy="true" aria-label="Loading conversations">
            {[0, 1, 2, 3].map((n) => (
              <li key={n} className="flex gap-3 px-4 py-3.5">
                <Skeleton className="size-11 rounded-full" />
                <div className="flex-1 space-y-2 pt-1">
                  <Skeleton className="h-3.5 w-1/2" />
                  <Skeleton className="h-3 w-4/5" />
                </div>
              </li>
            ))}
          </ul>
        ) : shown.length === 0 ? (
          <div className="flex flex-col items-center px-6 py-14 text-center">
            <span className="mb-3 grid size-12 place-items-center rounded-full bg-stone text-charcoal">
              <MessageSquare className="size-5" aria-hidden />
            </span>
            <p className="font-medium">{q || filter === 'unread' ? 'No conversations match' : 'No messages yet'}</p>
            <p className="mt-1 max-w-64 text-sm text-muted">
              {q || filter === 'unread'
                ? 'Try another name, or show all conversations.'
                : 'Message an owner from any listing, or send an inquiry. Your chats appear here.'}
            </p>
            {!q && filter === 'all' && (
              <Link to={ROUTES.explore} className="mt-4 text-sm font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
                Find a place
              </Link>
            )}
          </div>
        ) : (
          <ul className="divide-y divide-line">
            {shown.map((row) => {
              const active = row.conversation.id === activeId
              const unread = row.unread > 0
              return (
                <li key={row.conversation.id}>
                  <Link
                    to={ROUTES.conversation(row.conversation.id)}
                    aria-current={active ? 'page' : undefined}
                    className={cn(
                      'flex gap-3 px-4 py-3.5 transition-colors hover:bg-page',
                      active && 'bg-stone/60 hover:bg-stone/60',
                    )}
                  >
                    <Avatar name={row.otherName} size={44} />
                    <span className="min-w-0 flex-1">
                      <span className="flex items-baseline justify-between gap-2">
                        <span className={cn('truncate text-sm', unread ? 'font-semibold' : 'font-medium')}>{row.otherName}</span>
                        {row.conversation.lastMessage && (
                          <span className={cn('shrink-0 text-xs', unread ? 'font-medium text-charcoal' : 'text-muted')}>
                            {formatRelative(row.conversation.lastMessageAt)}
                          </span>
                        )}
                      </span>
                      <span className="block truncate text-[0.8125rem] font-medium text-ink-soft">
                        <span className="capitalize">{row.otherRole}</span> · {row.property?.name ?? 'Listing'}
                      </span>
                      <span className="mt-0.5 flex items-center gap-2">
                        <span className={cn('min-w-0 flex-1 truncate text-[0.8125rem]', unread ? 'text-ink' : 'text-muted', row.conversation.lastMessage?.type === 'system' && 'italic')}>
                          {row.preview}
                        </span>
                        <span aria-hidden>
                          <CountBubble count={row.unread} />
                        </span>
                        {unread && <span className="sr-only">, {row.unread} unread</span>}
                      </span>
                    </span>
                  </Link>
                </li>
              )
            })}
          </ul>
        )}
      </div>
    </div>
  )
}
