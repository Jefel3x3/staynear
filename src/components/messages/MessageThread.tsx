import { ArrowDown, ArrowLeft, Ban, Eye, Flag, Info, MoreVertical, ShieldAlert, UserRound } from 'lucide-react'
import { Fragment, useLayoutEffect, useRef, useState, type ReactNode } from 'react'
import { useNavigate } from 'react-router'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuSeparator, DropdownMenuTrigger } from '@/components/ui/menu'
import { Avatar, Skeleton } from '@/components/ui/misc'
import { ErrorState } from '@/components/common/states'
import { ROUTES } from '@/constants/routes'
import type { SendMessageInput } from '@/services'
import type { Conversation, Message } from '@/types'
import { cn } from '@/utils/cn'
import { formatDay, formatTime } from '@/utils/format'
import { Composer } from './Composer'
import { Img } from '@/components/ui/img'

export interface ThreadActions {
  onBlockToggle: () => void
  onReport: () => void
}

interface MessageThreadProps {
  conversation: Conversation
  userId: string
  otherName: string
  otherRole: 'Owner' | 'Renter'
  propertyName: string
  messages: Message[]
  status: 'loading' | 'ready' | 'error'
  error: Error | null
  onRetry: () => void
  hasOlder: boolean
  loadingOlder: boolean
  onLoadOlder: () => Promise<void>
  typing: boolean
  onSend: (input: SendMessageInput) => Promise<unknown>
  actions: ThreadActions
  /** The owner's "Accept inquiry" bar, shown above the composer */
  inquiryBar?: ReactNode
}

function Bubble({ message, mine, onOpenPhoto }: { message: Message; mine: boolean; onOpenPhoto: (url: string) => void }) {
  if (message.type === 'system') {
    return (
      <p className="mx-auto my-2 flex max-w-sm items-center justify-center gap-1.5 rounded-full bg-page px-3 py-1 text-center text-xs text-muted">
        <Info className="size-3.5 shrink-0" aria-hidden />
        {message.text}
      </p>
    )
  }
  return (
    <div className={cn('flex', mine ? 'justify-end' : 'justify-start')}>
      <div
        className={cn(
          'max-w-[82%] rounded-md px-3.5 py-2 text-[0.9375rem] leading-snug md:max-w-[70%]',
          mine ? 'rounded-br-xs bg-navy-800 text-white' : 'rounded-bl-xs bg-[#ececf0] text-ink',
        )}
      >
        <span className="sr-only">{mine ? 'You' : 'They'} said: </span>
        {message.attachmentUrl && (
          <button type="button" onClick={() => onOpenPhoto(message.attachmentUrl!)} className="mb-1 block overflow-hidden rounded-sm">
            <Img loading="lazy" decoding="async" src={message.attachmentUrl} alt={mine ? 'Photo you sent' : 'Photo they sent'} className="max-h-56 w-full object-cover" />
          </button>
        )}
        {message.text && <p className="break-words whitespace-pre-line">{message.text}</p>}
        <p className={cn('mt-0.5 text-right text-[0.6875rem]', mine ? 'text-white/70' : 'text-muted')}>
          <time dateTime={message.createdAt}>{formatTime(message.createdAt)}</time>
        </p>
      </div>
    </div>
  )
}

function TypingDots({ name }: { name: string }) {
  return (
    <div className="flex items-center gap-2 py-1 text-xs text-muted" role="status">
      <span className="flex gap-1 rounded-md rounded-bl-xs bg-[#ececf0] px-3 py-2.5" aria-hidden>
        {[0, 1, 2].map((i) => (
          <span key={i} className="size-1.5 animate-bounce rounded-full bg-navy-700/60 motion-reduce:animate-none" style={{ animationDelay: `${i * 150}ms` }} />
        ))}
      </span>
      {name} is typing…
    </div>
  )
}

export function MessageThread(props: MessageThreadProps) {
  const { conversation, userId, otherName, otherRole, propertyName, messages, status, actions } = props
  const navigate = useNavigate()
  const scrollRef = useRef<HTMLDivElement>(null)
  const anchor = useRef<{ first: string | null; last: string | null; height: number; top: number }>({ first: null, last: null, height: 0, top: 0 })
  const [showJump, setShowJump] = useState(false)
  const [photo, setPhoto] = useState<string | null>(null)

  const blockedByMe = conversation.blockedBy.includes(userId)
  const blockedByThem = conversation.blockedBy.some((id) => id !== userId)
  const isOwner = conversation.ownerId === userId
  const lastMineSeen = [...messages].reverse().find((m) => m.senderId === userId && m.type !== 'system')

  // Keep the reader's place: start at the bottom, follow new messages only when already near it,
  // and hold position when older messages load above.
  useLayoutEffect(() => {
    const el = scrollRef.current
    if (!el || messages.length === 0) return
    const first = messages[0]!.id
    const last = messages.at(-1)!
    const before = anchor.current
    if (before.last === null) {
      el.scrollTop = el.scrollHeight
    } else if (first !== before.first && last.id === before.last) {
      el.scrollTop = el.scrollHeight - before.height + before.top
    } else if (last.id !== before.last) {
      const nearBottom = before.height - before.top - el.clientHeight < 160
      if (nearBottom || last.senderId === userId) el.scrollTo({ top: el.scrollHeight, behavior: 'smooth' })
      else setShowJump(true)
    }
    anchor.current = { first, last: last.id, height: el.scrollHeight, top: el.scrollTop }
  }, [messages, userId])

  useLayoutEffect(() => {
    const el = scrollRef.current
    if (el && props.typing && el.scrollHeight - el.scrollTop - el.clientHeight < 160) el.scrollTop = el.scrollHeight
  }, [props.typing])

  function onScroll() {
    const el = scrollRef.current
    if (!el) return
    anchor.current = { ...anchor.current, height: el.scrollHeight, top: el.scrollTop }
    if (el.scrollHeight - el.scrollTop - el.clientHeight < 40) setShowJump(false)
  }

  return (
    <div className="flex min-h-0 min-w-0 flex-1 flex-col">
      <header className="flex items-center gap-3 border-b border-line bg-surface px-3 py-2.5 md:px-4">
        <Button variant="ghost" size="icon" className="md:hidden" aria-label="All conversations" onClick={() => navigate(ROUTES.messages)}>
          <ArrowLeft />
        </Button>
        <Avatar name={otherName} size={40} />
        <div className="min-w-0 flex-1">
          <h2 className="truncate font-semibold">{otherName}</h2>
          <p className="truncate text-[0.6875rem] font-medium tracking-wide text-navy-800 uppercase">
            {otherRole} · {propertyName}
          </p>
        </div>
        <DropdownMenu>
          <DropdownMenuTrigger asChild>
            <Button variant="ghost" size="icon" aria-label="Conversation options">
              <MoreVertical />
            </Button>
          </DropdownMenuTrigger>
          <DropdownMenuContent>
            <DropdownMenuItem onSelect={() => navigate(ROUTES.property(conversation.propertyId))}>
              <Eye />
              View listing
            </DropdownMenuItem>
            {isOwner && (
              <DropdownMenuItem onSelect={() => navigate(ROUTES.renterProfile(conversation.renterId))}>
                <UserRound />
                View renter profile
              </DropdownMenuItem>
            )}
            <DropdownMenuSeparator />
            <DropdownMenuItem onSelect={actions.onBlockToggle}>
              <Ban />
              {blockedByMe ? `Unblock ${otherName}` : `Block ${otherName}`}
            </DropdownMenuItem>
            <DropdownMenuItem destructive onSelect={actions.onReport}>
              <Flag />
              Report conversation
            </DropdownMenuItem>
          </DropdownMenuContent>
        </DropdownMenu>
      </header>

      <div className="relative min-h-0 flex-1">
        <div ref={scrollRef} onScroll={onScroll} className="absolute inset-0 overflow-y-auto px-3 py-4 md:px-6">
          {!isOwner && (
            <p className="mx-auto mb-4 flex max-w-md items-start gap-2 rounded-sm bg-lavender px-3 py-2 text-xs text-navy-900">
              <ShieldAlert className="mt-px size-4 shrink-0" aria-hidden />
              Don’t send a deposit or any payment before you’ve visited the place and met the owner.
            </p>
          )}
          {status === 'error' && props.error ? (
            <ErrorState error={props.error} onRetry={props.onRetry} title="This conversation didn’t load" />
          ) : status === 'loading' ? (
            <div className="flex flex-col gap-3" aria-busy="true" aria-label="Loading messages">
              <Skeleton className="h-12 w-2/3 rounded-md" />
              <Skeleton className="ml-auto h-10 w-1/2 rounded-md" />
              <Skeleton className="h-16 w-3/5 rounded-md" />
            </div>
          ) : (
            <>
              {props.hasOlder && (
                <div className="mb-3 text-center">
                  <Button variant="outline" size="sm" loading={props.loadingOlder} onClick={() => void props.onLoadOlder()}>
                    Load earlier messages
                  </Button>
                </div>
              )}
              {messages.length === 0 && (
                <p className="py-10 text-center text-sm text-muted">
                  Say hello. Ask about the room, the house rules, or when you can visit.
                </p>
              )}
              <div role="log" aria-label={`Messages with ${otherName}`} className="flex flex-col gap-1.5">
                {messages.map((message, index) => {
                  const day = formatDay(message.createdAt)
                  const newDay = index === 0 || formatDay(messages[index - 1]!.createdAt) !== day
                  return (
                    <Fragment key={message.id}>
                      {newDay && (
                        <p className="my-3 text-center text-[0.6875rem] font-medium tracking-wide text-muted uppercase">{day}</p>
                      )}
                      <Bubble message={message} mine={message.senderId === userId} onOpenPhoto={setPhoto} />
                      {message.id === lastMineSeen?.id && message.readAt && <p className="text-right text-[0.6875rem] text-muted">Seen</p>}
                    </Fragment>
                  )
                })}
              </div>
              {props.typing && <TypingDots name={otherName.split(' ')[0] ?? otherName} />}
            </>
          )}
        </div>
        {showJump && (
          <Button
            variant="navy"
            size="sm"
            className="absolute bottom-3 left-1/2 -translate-x-1/2 shadow-raised"
            onClick={() => {
              scrollRef.current?.scrollTo({ top: scrollRef.current.scrollHeight, behavior: 'smooth' })
              setShowJump(false)
            }}
          >
            <ArrowDown aria-hidden />
            New messages
          </Button>
        )}
      </div>

      {props.inquiryBar}

      {blockedByMe ? (
        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-line bg-page px-4 py-3 text-sm">
          <span className="text-ink-soft">You blocked {otherName}. They can’t message you here.</span>
          <Button variant="outline" size="sm" onClick={actions.onBlockToggle}>
            Unblock
          </Button>
        </div>
      ) : blockedByThem ? (
        <p className="border-t border-line bg-page px-4 py-3 text-sm text-ink-soft">This conversation is closed. You can’t send messages here.</p>
      ) : (
        <Composer onSend={props.onSend} otherName={otherName.split(' ')[0] ?? otherName} />
      )}

      <Dialog open={photo !== null} onOpenChange={(open) => !open && setPhoto(null)}>
        {photo && (
          <DialogContent title="Photo" hideTitle className="sm:max-w-3xl">
            <Img src={photo} alt="Photo from the conversation, full size" className="max-h-[75dvh] w-full rounded-sm object-contain" />
          </DialogContent>
        )}
      </Dialog>
    </div>
  )
}
