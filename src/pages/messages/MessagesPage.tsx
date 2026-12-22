import { MessageSquare, MessageSquareOff } from 'lucide-react'
import { useState } from 'react'
import { Link, useParams } from 'react-router'
import { toast } from 'sonner'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { ErrorState } from '@/components/common/states'
import { ReportDialog } from '@/components/inquiries/ReportDialog'
import { ConversationList } from '@/components/messages/ConversationList'
import { ConversationSide } from '@/components/messages/ConversationSide'
import { MessageThread } from '@/components/messages/MessageThread'
import { Button } from '@/components/ui/button'
import { Skeleton } from '@/components/ui/misc'
import { ROUTES } from '@/constants/routes'
import { useConversations, type ConversationRow } from '@/features/messages/useConversations'
import { useThread } from '@/features/messages/useThread'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Inquiry } from '@/types'
import { cn } from '@/utils/cn'

const errorText = (error: unknown, fallback: string) => (error instanceof Error ? error.message : fallback)

function InquiryBar({ inquiry, renterName, roomName, onDecided }: { inquiry: Inquiry; renterName: string; roomName: string | null; onDecided: () => void }) {
  const [deciding, setDeciding] = useState<'accepted' | 'declined' | null>(null)
  const first = renterName.split(' ')[0] ?? renterName

  async function decide() {
    if (!deciding) return
    try {
      await services.inquiries.setStatus(inquiry.id, deciding)
      invalidateData()
      onDecided()
      toast.success(deciding === 'accepted' ? `You accepted ${first}’s inquiry` : 'Inquiry declined')
    } catch (error) {
      toast.error(errorText(error, 'That didn’t go through. Try again.'))
      throw error
    }
  }

  return (
    <div className="flex flex-wrap items-center gap-x-4 gap-y-2 border-t border-fog-deep bg-stone px-4 py-2.5">
      <p className="min-w-0 flex-1 basis-56 text-sm text-charcoal-strong">
        <span className="font-semibold">{first}</span> sent an inquiry{roomName ? ` for ${roomName}` : ''}. Accept it to see their phone number and arrange a visit.
      </p>
      <div className="flex gap-2">
        <Button size="sm" variant="outline" onClick={() => setDeciding('declined')}>
          Decline
        </Button>
        <Button size="sm" onClick={() => setDeciding('accepted')}>
          Accept inquiry
        </Button>
      </div>
      <ConfirmDialog
        open={deciding !== null}
        onOpenChange={(open) => !open && setDeciding(null)}
        title={deciding === 'declined' ? `Decline ${first}’s inquiry?` : `Accept ${first}’s inquiry?`}
        description={
          deciding === 'declined'
            ? `${first} is told in this chat. You can keep messaging each other.`
            : `${first} is told in this chat, and you’ll see their phone number. Accepting doesn’t reserve a room.`
        }
        confirmLabel={deciding === 'declined' ? 'Decline' : 'Accept'}
        destructive={deciding === 'declined'}
        onConfirm={decide}
      />
    </div>
  )
}

function ConversationPane({ row, userId }: { row: ConversationRow; userId: string }) {
  const { conversation } = row
  const isOwner = conversation.ownerId === userId
  const thread = useThread(conversation.id, userId)
  const [confirmBlock, setConfirmBlock] = useState(false)
  const [reportOpen, setReportOpen] = useState(false)
  const inquiryResult = useAsync(async () => {
    if (!conversation.inquiryId) return null
    const list = isOwner ? await services.inquiries.listForOwner(userId) : await services.inquiries.listForRenter(userId)
    return list.find((i) => i.id === conversation.inquiryId) ?? null
  }, [conversation.inquiryId, isOwner, userId])
  const inquiry = inquiryResult.state.data ?? null
  const blockedByMe = conversation.blockedBy.includes(userId)

  async function setBlocked(block: boolean) {
    try {
      if (block) await services.messages.block(conversation.id, userId)
      else await services.messages.unblock(conversation.id, userId)
      toast.success(block ? `${row.otherName} is blocked` : `${row.otherName} is unblocked`)
    } catch (error) {
      toast.error(errorText(error, 'That didn’t go through. Try again.'))
      throw error
    }
  }

  const roomName = row.property?.rooms.find((r) => r.id === inquiry?.roomId)?.name ?? null

  return (
    <>
      <MessageThread
        conversation={conversation}
        userId={userId}
        otherName={row.otherName}
        otherRole={row.otherRole}
        propertyName={row.property?.name ?? 'Listing'}
        messages={thread.messages}
        status={thread.status}
        error={thread.error}
        onRetry={thread.retry}
        hasOlder={thread.hasOlder}
        loadingOlder={thread.loadingOlder}
        onLoadOlder={thread.loadOlder}
        typing={thread.typingUserId !== null}
        onSend={thread.send}
        actions={{
          onBlockToggle: () => (blockedByMe ? void setBlocked(false).catch(() => {}) : setConfirmBlock(true)),
          onReport: () => setReportOpen(true),
        }}
        inquiryBar={
          isOwner && inquiry?.status === 'pending' && !blockedByMe ? (
            <InquiryBar inquiry={inquiry} renterName={row.otherName} roomName={roomName} onDecided={inquiryResult.reload} />
          ) : null
        }
      />
      <div className="hidden w-72 shrink-0 border-l border-line bg-fog/60 xl:flex">
        <ConversationSide conversation={conversation} property={row.property} inquiry={inquiry} userId={userId} />
      </div>

      <ConfirmDialog
        open={confirmBlock}
        onOpenChange={setConfirmBlock}
        title={`Block ${row.otherName}?`}
        description="They won’t be able to message you in this conversation. They aren’t told. You can unblock them any time."
        confirmLabel="Block"
        destructive
        onConfirm={() => setBlocked(true)}
      />
      <ReportDialog
        open={reportOpen}
        onOpenChange={setReportOpen}
        targetType="conversation"
        targetId={conversation.id}
        targetName={`your conversation with ${row.otherName}`}
        reporterId={userId}
      />
    </>
  )
}

function PaneSkeleton() {
  return (
    <div className="flex flex-1 flex-col gap-3 p-4" aria-busy="true" aria-label="Loading conversation">
      <div className="flex items-center gap-3 border-b border-line pb-3">
        <Skeleton className="size-10 rounded-full" />
        <Skeleton className="h-4 w-40" />
      </div>
      <Skeleton className="h-12 w-2/3 rounded-md" />
      <Skeleton className="ml-auto h-10 w-1/2 rounded-md" />
    </div>
  )
}

export default function MessagesPage() {
  const { conversationId = null } = useParams()
  const userId = useSession((s) => s.user!.id)
  const { rows, loading, error, reload } = useConversations(userId)
  const row = conversationId ? rows.find((r) => r.conversation.id === conversationId) : undefined

  return (
    <div className="mx-auto flex min-h-0 w-full max-w-[1280px] flex-1 md:gap-4 md:px-6 md:pt-2 md:pb-6">
      <ConversationList
        rows={rows}
        loading={loading}
        activeId={conversationId}
        className={cn('w-full md:w-80 md:shrink-0 md:overflow-hidden md:rounded-[24px] md:border md:border-white/85 md:bg-panel-solid md:shadow-card lg:w-[340px]', conversationId && 'max-md:hidden')}
      />
      <section aria-label="Conversation" className={cn('min-w-0 flex-1 md:flex md:overflow-hidden md:rounded-[24px] md:border md:border-white/85 md:bg-panel-solid md:shadow-card', conversationId ? 'flex' : 'hidden')}>
        {error ? (
          <ErrorState error={error} onRetry={reload} className="flex-1" />
        ) : !conversationId ? (
          <div className="flex flex-1 flex-col items-center justify-center px-6 text-center">
            <span className="mb-3 grid size-14 place-items-center rounded-full bg-stone text-charcoal">
              <MessageSquare className="size-6" aria-hidden />
            </span>
            <p className="font-medium">Choose a conversation</p>
            <p className="mt-1 max-w-xs text-sm text-muted">Your chats with owners and renters appear on the left.</p>
          </div>
        ) : loading ? (
          <PaneSkeleton />
        ) : !row ? (
          <div className="flex flex-1 flex-col items-center justify-center px-6 text-center">
            <span className="mb-3 grid size-14 place-items-center rounded-full bg-page text-muted">
              <MessageSquareOff className="size-6" aria-hidden />
            </span>
            <p className="font-medium">This conversation isn’t available</p>
            <p className="mt-1 max-w-xs text-sm text-muted">It may have been removed, or it belongs to another account.</p>
            <Button variant="outline" className="mt-4" asChild>
              <Link to={ROUTES.messages}>All conversations</Link>
            </Button>
          </div>
        ) : (
          <ConversationPane key={row.conversation.id} row={row} userId={userId} />
        )}
      </section>
    </div>
  )
}
