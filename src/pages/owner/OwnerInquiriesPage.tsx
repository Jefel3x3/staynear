import { BadgeCheck, Briefcase, CalendarDays, Inbox, MessageCircle, Phone, UserRound, UsersRound, Wallet } from 'lucide-react'
import { useState, type ReactNode } from 'react'
import { Link, useSearchParams } from 'react-router'
import { toast } from 'sonner'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { FilterPills } from '@/components/common/FilterPills'
import { InquiryStatusBadge } from '@/components/owner/OwnerBits'
import { Button } from '@/components/ui/button'
import { Avatar } from '@/components/ui/misc'
import { OCCUPATIONS } from '@/constants/people'
import { labelOf } from '@/constants/property'
import { ROUTES } from '@/constants/routes'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Inquiry, Property, RenterCard } from '@/types'
import { formatDate, formatPeso, formatRelative, pluralize } from '@/utils/format'

type Tab = 'pending' | 'accepted' | 'closed' | 'all'
const TABS: readonly { value: Tab; label: string }[] = [
  { value: 'pending', label: 'Waiting for you' },
  { value: 'accepted', label: 'Accepted' },
  { value: 'closed', label: 'Closed' },
  { value: 'all', label: 'All' },
]
const inTab = (inquiry: Inquiry, tab: Tab) =>
  tab === 'all' ||
  (tab === 'closed' ? inquiry.status === 'declined' || inquiry.status === 'withdrawn' : inquiry.status === tab)

interface Data {
  inquiries: Inquiry[]
  properties: Record<string, Property>
  renters: Record<string, RenterCard>
}

async function loadInquiries(ownerId: string): Promise<Data> {
  const [inquiries, owned] = await Promise.all([services.inquiries.listForOwner(ownerId), services.properties.listByOwner(ownerId)])
  const renterIds = [...new Set(inquiries.map((i) => i.renterId))]
  const cards = await Promise.all(renterIds.map((id) => services.users.getRenterCard(id, ownerId)))
  return {
    inquiries,
    properties: Object.fromEntries(owned.map((p) => [p.id, p])),
    renters: Object.fromEntries(cards.filter((c): c is RenterCard => c !== null).map((c) => [c.id, c])),
  }
}

function Fact({ icon: Icon, children }: { icon: typeof Wallet; children: ReactNode }) {
  return (
    <li className="flex items-center gap-1.5">
      <Icon className="size-3.5 shrink-0 text-muted" aria-hidden />
      {children}
    </li>
  )
}

type Decision = { inquiry: Inquiry; status: 'accepted' | 'declined'; renterName: string }

function InquiryCard({
  inquiry,
  property,
  renter,
  onDecide,
}: {
  inquiry: Inquiry
  property: Property | undefined
  renter: RenterCard | undefined
  onDecide: (decision: Decision) => void
}) {
  const name = renter?.fullName ?? 'A renter'
  const firstName = name.split(' ')[0] ?? name
  const profile = renter?.profile ?? null
  const room = property?.rooms.find((r) => r.id === inquiry.roomId)

  return (
    <li className="frost rounded-[24px] p-4 md:p-5">
      <div className="flex flex-wrap items-start gap-x-4 gap-y-3">
        <Avatar name={name} src={renter?.avatarUrl} size={44} />
        <div className="min-w-0 flex-1 basis-56">
          <div className="flex flex-wrap items-center gap-x-2 gap-y-1">
            <h2 className="font-semibold">{name}</h2>
            {profile?.certified && (
              <span className="inline-flex items-center gap-1 text-xs font-medium text-charcoal">
                <BadgeCheck className="size-3.5" aria-hidden />
                ID checked
              </span>
            )}
            <InquiryStatusBadge status={inquiry.status} />
          </div>
          <p className="mt-0.5 text-sm text-muted">
            {property ? (
              <Link to={ROUTES.property(property.id)} className="text-ink hover:underline">
                {property.name}
              </Link>
            ) : (
              'A deleted listing'
            )}
            {room && ` · ${room.name}`} · <time dateTime={inquiry.createdAt}>{formatRelative(inquiry.createdAt)}</time>
          </p>
        </div>
      </div>

      <blockquote className="mt-3 rounded-sm bg-page px-3.5 py-2.5 text-sm whitespace-pre-line text-ink-soft">{inquiry.message}</blockquote>

      <ul className="mt-3 flex flex-wrap gap-x-5 gap-y-1.5 text-sm" aria-label={`About ${firstName}`}>
        <Fact icon={CalendarDays}>Moves in {inquiry.moveInDate ? formatDate(inquiry.moveInDate) : 'flexible'}</Fact>
        <Fact icon={UsersRound}>{pluralize(inquiry.occupants, 'person', 'people')}</Fact>
        {profile && (
          <>
            <Fact icon={Wallet}>Budget {formatPeso(profile.budgetMonthly)}/mo</Fact>
            <Fact icon={Briefcase}>
              {labelOf(OCCUPATIONS, profile.occupation)}
              {profile.schoolOrWorkplace && `, ${profile.schoolOrWorkplace}`}
            </Fact>
          </>
        )}
        {inquiry.status === 'accepted' && renter?.phoneNumber && (
          <Fact icon={Phone}>
            <a href={`tel:${renter.phoneNumber.replace(/\s/g, '')}`} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
              {renter.phoneNumber}
            </a>
          </Fact>
        )}
      </ul>
      {!profile && <p className="mt-2 text-xs text-muted">{firstName} hasn’t filled in a renter profile yet.</p>}

      <div className="mt-4 flex flex-wrap items-center gap-2 border-t border-line pt-4">
        {inquiry.status === 'pending' && (
          <>
            <Button size="sm" onClick={() => onDecide({ inquiry, status: 'accepted', renterName: firstName })}>
              Accept
            </Button>
            <Button size="sm" variant="outline" onClick={() => onDecide({ inquiry, status: 'declined', renterName: firstName })}>
              Decline
            </Button>
          </>
        )}
        {inquiry.conversationId && (
          <Button size="sm" variant="ghost" asChild>
            <Link to={ROUTES.conversation(inquiry.conversationId)}>
              <MessageCircle aria-hidden />
              Open chat
            </Link>
          </Button>
        )}
        <Button size="sm" variant="ghost" asChild>
          <Link to={ROUTES.renterProfile(inquiry.renterId)}>
            <UserRound aria-hidden />
            View profile
          </Link>
        </Button>
      </div>
    </li>
  )
}

export default function OwnerInquiriesPage() {
  const userId = useSession((s) => s.user!.id)
  const [params, setParams] = useSearchParams()
  const tab = (TABS.find((t) => t.value === params.get('tab'))?.value ?? 'pending') as Tab
  const { state, reload } = useAsync(() => loadInquiries(userId), [userId])
  const [decision, setDecision] = useState<Decision | null>(null)

  const data = state.data
  const shown = data?.inquiries.filter((i) => inTab(i, tab)) ?? []

  async function decide() {
    if (!decision) return
    try {
      await services.inquiries.setStatus(decision.inquiry.id, decision.status)
      invalidateData()
      toast.success(decision.status === 'accepted' ? `You accepted ${decision.renterName}’s inquiry` : 'Inquiry declined', {
        description: `${decision.renterName} gets a message in the chat.`,
      })
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
      throw error
    }
  }

  return (
    <>
      <PageHeader title="Inquiries" description="Renters asking about your places. Reply within a day to keep them interested." />

      {state.status === 'error' && !data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !data ? (
        <LoadingState label="Loading inquiries" />
      ) : (
        <>
          <FilterPills
            label="Filter inquiries"
            value={tab}
            onChange={(value) => setParams(value === 'pending' ? {} : { tab: value }, { replace: true })}
            options={TABS.map((t) => ({ ...t, count: data.inquiries.filter((i) => inTab(i, t.value)).length }))}
          />
          {shown.length ? (
            <ul className="flex flex-col gap-3">
              {shown.map((inquiry) => (
                <InquiryCard
                  key={inquiry.id}
                  inquiry={inquiry}
                  property={data.properties[inquiry.propertyId]}
                  renter={data.renters[inquiry.renterId]}
                  onDecide={setDecision}
                />
              ))}
            </ul>
          ) : (
            <EmptyState
              icon={Inbox}
              title={tab === 'pending' ? 'You’re all caught up' : 'No inquiries here'}
              description={
                tab === 'pending'
                  ? 'New inquiries appear here and in your notifications.'
                  : 'Inquiries move here as you accept or decline them.'
              }
            />
          )}
        </>
      )}

      <ConfirmDialog
        open={decision !== null}
        onOpenChange={(open) => !open && setDecision(null)}
        title={decision?.status === 'declined' ? `Decline ${decision.renterName}’s inquiry?` : `Accept ${decision?.renterName ?? 'this'}’s inquiry?`}
        description={
          decision?.status === 'declined'
            ? `${decision.renterName} is told in the chat that you declined. You can still message each other.`
            : `${decision?.renterName ?? 'The renter'} is told in the chat, and you’ll see their phone number so you can arrange a visit. Accepting doesn’t reserve a room.`
        }
        confirmLabel={decision?.status === 'declined' ? 'Decline' : 'Accept'}
        destructive={decision?.status === 'declined'}
        onConfirm={decide}
      />
    </>
  )
}
