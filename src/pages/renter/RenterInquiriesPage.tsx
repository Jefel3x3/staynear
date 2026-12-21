import { CalendarDays, ImageOff, MessageCircle, Search, Send, UsersRound } from 'lucide-react'
import { useState } from 'react'
import { Link, useSearchParams } from 'react-router'
import { toast } from 'sonner'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { FilterPills } from '@/components/common/FilterPills'
import { InquiryStatusBadge } from '@/components/owner/OwnerBits'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { primaryPhoto } from '@/features/properties/selectors'
import { similarPlacesHref } from '@/features/renter/links'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Inquiry, Property, PublicOwner } from '@/types'
import { formatDate, formatRelative, pluralize } from '@/utils/format'
import { Img } from '@/components/ui/img'

type Tab = 'open' | 'closed' | 'all'
const TABS: readonly { value: Tab; label: string }[] = [
  { value: 'open', label: 'Open' },
  { value: 'closed', label: 'Closed' },
  { value: 'all', label: 'All' },
]
const isOpen = (i: Inquiry) => i.status === 'pending' || i.status === 'accepted'
const inTab = (i: Inquiry, tab: Tab) => tab === 'all' || (tab === 'open' ? isOpen(i) : !isOpen(i))

async function loadRenterInquiries(renterId: string) {
  const inquiries = await services.inquiries.listForRenter(renterId)
  const [properties, owners] = await Promise.all([
    services.properties.getMany([...new Set(inquiries.map((i) => i.propertyId))]),
    Promise.all([...new Set(inquiries.map((i) => i.ownerId))].map((id) => services.users.getPublicOwner(id))),
  ])
  return {
    inquiries,
    properties: Object.fromEntries(properties.map((p) => [p.id, p])) as Record<string, Property>,
    owners: Object.fromEntries(owners.filter((o): o is PublicOwner => o !== null).map((o) => [o.id, o])) as Record<string, PublicOwner>,
  }
}

/** What happens next, in the renter's words. */
function nextStep(inquiry: Inquiry, ownerFirstName: string): string {
  switch (inquiry.status) {
    case 'pending':
      return `Waiting for ${ownerFirstName} to reply. Owners usually answer within a day.`
    case 'accepted':
      return `${ownerFirstName} accepted. Message them to arrange a visit before you pay anything.`
    case 'declined':
      return `${ownerFirstName} declined this time. Similar places nearby may still have rooms.`
    case 'withdrawn':
      return 'You withdrew this inquiry.'
  }
}

function InquiryRow({
  inquiry,
  property,
  owner,
  onWithdraw,
}: {
  inquiry: Inquiry
  property: Property | undefined
  owner: PublicOwner | undefined
  onWithdraw: (inquiry: Inquiry, name: string) => void
}) {
  const ownerFirstName = owner?.fullName.split(' ')[0] ?? 'The owner'
  const photo = property ? primaryPhoto(property) : null
  const room = property?.rooms.find((r) => r.id === inquiry.roomId)
  const name = property?.name ?? 'A listing that was removed'

  return (
    <li className="rounded-md border border-line bg-surface p-4 md:p-5">
      <div className="flex gap-4">
        {photo ? (
          <Img loading="lazy" decoding="async" src={photo.thumbUrl ?? photo.url} alt="" className="size-20 shrink-0 rounded-sm object-cover" />
        ) : (
          <span className="grid size-20 shrink-0 place-items-center rounded-sm bg-page text-muted">
            <ImageOff className="size-6" aria-hidden />
          </span>
        )}
        <div className="min-w-0 flex-1">
          <InquiryStatusBadge status={inquiry.status} perspective="renter" />
          <h2 className="mt-1 font-semibold">
            {property ? (
              <Link to={ROUTES.property(property.id)} className="hover:underline">
                {name}
              </Link>
            ) : (
              name
            )}
          </h2>
          <p className="text-sm text-muted">
            {[room?.name, owner && `Owner: ${owner.fullName}`].filter(Boolean).join(' · ')}
            {(room || owner) && ' · '}
            Sent <time dateTime={inquiry.createdAt}>{formatRelative(inquiry.createdAt)}</time>
          </p>
        </div>
      </div>

      <ul className="mt-3 flex flex-wrap gap-x-5 gap-y-1 text-sm text-ink-soft">
        <li className="flex items-center gap-1.5">
          <CalendarDays className="size-3.5 text-muted" aria-hidden />
          Move-in {inquiry.moveInDate ? formatDate(inquiry.moveInDate) : 'flexible'}
        </li>
        <li className="flex items-center gap-1.5">
          <UsersRound className="size-3.5 text-muted" aria-hidden />
          {pluralize(inquiry.occupants, 'person', 'people')}
        </li>
      </ul>

      <p className="mt-3 rounded-sm bg-lavender px-3.5 py-2.5 text-sm text-navy-900">{nextStep(inquiry, ownerFirstName)}</p>

      <div className="mt-4 flex flex-wrap items-center gap-2">
        {inquiry.conversationId && (
          <Button size="sm" variant={inquiry.status === 'accepted' ? 'primary' : 'outline'} asChild>
            <Link to={ROUTES.conversation(inquiry.conversationId)}>
              <MessageCircle aria-hidden />
              {inquiry.status === 'accepted' ? `Message ${ownerFirstName}` : 'Open chat'}
            </Link>
          </Button>
        )}
        {!isOpen(inquiry) && (
          <Button size="sm" variant="outline" asChild>
            <Link to={similarPlacesHref(property ?? null)}>
              <Search aria-hidden />
              Find similar places
            </Link>
          </Button>
        )}
        {isOpen(inquiry) && (
          <Button size="sm" variant="ghost" className="sm:ml-auto" onClick={() => onWithdraw(inquiry, name)}>
            Withdraw
          </Button>
        )}
      </div>
    </li>
  )
}

export default function RenterInquiriesPage() {
  const userId = useSession((s) => s.user!.id)
  const [params, setParams] = useSearchParams()
  const tab = TABS.find((t) => t.value === params.get('tab'))?.value ?? 'open'
  const { state, reload } = useAsync(() => loadRenterInquiries(userId), [userId])
  const [withdrawing, setWithdrawing] = useState<{ inquiry: Inquiry; name: string } | null>(null)
  const data = state.data
  const shown = data?.inquiries.filter((i) => inTab(i, tab)) ?? []

  async function confirmWithdraw() {
    if (!withdrawing) return
    try {
      await services.inquiries.withdraw(withdrawing.inquiry.id, userId)
      invalidateData()
      toast.success('Inquiry withdrawn', { description: 'The owner is told in the chat.' })
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'The inquiry wasn’t withdrawn. Try again.')
      throw error
    }
  }

  return (
    <>
      <PageHeader
        title="My inquiries"
        description="Places you’ve asked about, and where each one stands."
        actions={
          <Button variant="outline" asChild>
            <Link to={ROUTES.explore}>
              <Search aria-hidden />
              Find a place
            </Link>
          </Button>
        }
      />
      {state.status === 'error' && !data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !data ? (
        <LoadingState label="Loading your inquiries" />
      ) : data.inquiries.length === 0 ? (
        <EmptyState
          icon={Send}
          title="No inquiries yet"
          description="When a place looks right, send the owner an inquiry from its page. You’ll see their answer here."
          action={
            <Button asChild>
              <Link to={ROUTES.explore}>Find a place</Link>
            </Button>
          }
        />
      ) : (
        <>
          <FilterPills
            label="Filter inquiries"
            value={tab}
            onChange={(value) => setParams(value === 'open' ? {} : { tab: value }, { replace: true })}
            options={TABS.map((t) => ({ ...t, count: data.inquiries.filter((i) => inTab(i, t.value)).length }))}
          />
          {shown.length ? (
            <ul className="flex flex-col gap-3">
              {shown.map((inquiry) => (
                <InquiryRow
                  key={inquiry.id}
                  inquiry={inquiry}
                  property={data.properties[inquiry.propertyId]}
                  owner={data.owners[inquiry.ownerId]}
                  onWithdraw={(i, name) => setWithdrawing({ inquiry: i, name })}
                />
              ))}
            </ul>
          ) : (
            <EmptyState
              icon={Send}
              title={tab === 'open' ? 'No open inquiries' : 'Nothing here'}
              description={tab === 'open' ? 'Inquiries waiting for an answer, or accepted, show here.' : 'Declined and withdrawn inquiries show here.'}
            />
          )}
        </>
      )}

      <ConfirmDialog
        open={withdrawing !== null}
        onOpenChange={(open) => !open && setWithdrawing(null)}
        title="Withdraw this inquiry?"
        description={
          withdrawing?.inquiry.status === 'accepted'
            ? `The owner of ${withdrawing.name} already accepted. They’ll be told in the chat that you’re no longer interested.`
            : `The owner of ${withdrawing?.name ?? 'the place'} is told in the chat. You can send a new inquiry later.`
        }
        confirmLabel="Withdraw"
        destructive
        onConfirm={confirmWithdraw}
      />
    </>
  )
}
