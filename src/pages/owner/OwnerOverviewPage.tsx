import { BedDouble, Building, ChevronRight, CircleCheck, Eye, FilePen, Inbox, Plus, ShieldQuestion, TriangleAlert, UserCheck } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link } from 'react-router'
import { ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { InquiryStatusBadge, Meter, StatTile } from '@/components/owner/OwnerBits'
import { Button } from '@/components/ui/button'
import { Avatar } from '@/components/ui/misc'
import { ROUTES } from '@/constants/routes'
import { occupancyOf } from '@/features/owner/summary'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { useSession } from '@/stores/session'
import { formatRelative, pluralize } from '@/utils/format'

interface Task {
  key: string
  icon: typeof Inbox
  tone: 'warning' | 'danger' | 'neutral'
  text: ReactNode
  to: string
  action: string
}

const TONE = {
  // One quiet style for every task: the sentence says how urgent it is.
  warning: 'border border-line bg-page text-ink-soft',
  danger: 'border border-line bg-page text-ink-soft',
  neutral: 'border border-line bg-page text-ink-soft',
} as const

async function loadOverview(ownerId: string) {
  const [properties, inquiries] = await Promise.all([services.properties.listByOwner(ownerId), services.inquiries.listForOwner(ownerId)])
  const names = await services.users.getDisplayNames([...new Set(inquiries.slice(0, 4).map((i) => i.renterId))])
  return { properties, inquiries, names }
}

export default function OwnerOverviewPage() {
  const user = useSession((s) => s.user!)
  const { state, reload } = useAsync(() => loadOverview(user.id), [user.id])
  const firstName = user.fullName.split(' ')[0]

  if (state.status === 'error' && !state.data) return <ErrorState error={state.error} onRetry={reload} />
  if (!state.data) return <LoadingState label="Loading your overview" />

  const { properties, inquiries, names } = state.data
  const live = properties.filter((p) => p.status === 'active')
  const occupancy = occupancyOf(live)
  const waiting = inquiries.filter((i) => i.status === 'pending')
  const views = live.reduce((sum, p) => sum + p.viewCount, 0)
  const byId = Object.fromEntries(properties.map((p) => [p.id, p]))

  const tasks: Task[] = []
  if (waiting.length) {
    tasks.push({
      key: 'inquiries',
      icon: Inbox,
      tone: 'warning',
      text: `${pluralize(waiting.length, 'inquiry', 'inquiries')} waiting for your answer`,
      to: ROUTES.owner.inquiries,
      action: 'Review',
    })
  }
  for (const p of properties.filter((p) => p.status === 'rejected')) {
    tasks.push({ key: `rej-${p.id}`, icon: TriangleAlert, tone: 'danger', text: `${p.name} needs changes before it can go live`, to: ROUTES.owner.editProperty(p.id), action: 'Fix' })
  }
  for (const p of properties.filter((p) => p.status === 'draft')) {
    tasks.push({ key: `draft-${p.id}`, icon: FilePen, tone: 'neutral', text: `${p.name} is still a draft`, to: ROUTES.owner.editProperty(p.id), action: 'Finish' })
  }
  if (user.ownerVerificationStatus === 'unverified' || user.ownerVerificationStatus === 'rejected') {
    tasks.push({
      key: 'verify',
      icon: ShieldQuestion,
      tone: 'neutral',
      text: user.ownerVerificationStatus === 'rejected' ? 'Your owner verification wasn’t approved' : 'Get verified to show a badge on your listings',
      to: ROUTES.owner.verification,
      action: 'Verify',
    })
  }
  for (const p of live.filter((p) => p.rooms.length > 0 && p.rooms.every((r) => r.status !== 'available'))) {
    tasks.push({ key: `full-${p.id}`, icon: BedDouble, tone: 'neutral', text: `No open rooms at ${p.name}. Free one up when someone moves out.`, to: ROUTES.owner.rooms, action: 'Rooms' })
  }

  return (
    <>
      <PageHeader
        title={`Hi, ${firstName}`}
        description="Here’s how your places are doing."
        actions={
          <Button asChild>
            <Link to={ROUTES.owner.newProperty}>
              <Plus aria-hidden />
              Add a property
            </Link>
          </Button>
        }
      />

      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <StatTile icon={Building} label="Live listings" value={live.length} note={`${properties.length} in total`} />
        <StatTile
          icon={BedDouble}
          label="Live slots taken"
          value={occupancy.capacity ? `${occupancy.occupied}/${occupancy.capacity}` : '—'}
          note={occupancy.capacity ? <Meter value={occupancy.occupied} max={occupancy.capacity} label="Slots taken in live listings" className="mt-1" /> : 'No rooms listed yet'}
        />
        <StatTile icon={UserCheck} label="Inquiries waiting" value={waiting.length} note={`${inquiries.length} received in total`} />
        <StatTile icon={Eye} label="Listing views" value={views.toLocaleString('en-PH')} note="On live listings, all time" />
      </div>

      <div className="mt-8 grid grid-cols-1 gap-8 lg:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)]">
        <section aria-labelledby="attention">
          <h2 id="attention" className="mb-3 text-lg font-semibold">
            Needs your attention
          </h2>
          {tasks.length ? (
            <ul className="divide-y divide-line rounded-md border border-line bg-surface">
              {tasks.map((task) => {
                const Icon = task.icon
                return (
                  <li key={task.key}>
                    <Link to={task.to} className="flex items-center gap-3 px-4 py-3 hover:bg-page">
                      <span className={`grid size-9 shrink-0 place-items-center rounded-full ${TONE[task.tone]}`}>
                        <Icon className="size-4" aria-hidden />
                      </span>
                      <span className="min-w-0 flex-1 text-sm">{task.text}</span>
                      <span className="flex shrink-0 items-center text-sm font-medium text-coral-700">
                        {task.action}
                        <ChevronRight className="size-4" aria-hidden />
                      </span>
                    </Link>
                  </li>
                )
              })}
            </ul>
          ) : (
            <div className="flex items-center gap-3 rounded-md border border-line bg-surface px-4 py-5 text-sm">
              <CircleCheck className="size-5 text-success" aria-hidden />
              Nothing needs you right now.
            </div>
          )}
        </section>

        <section aria-labelledby="recent-inquiries">
          <div className="mb-3 flex items-baseline justify-between gap-4">
            <h2 id="recent-inquiries" className="text-lg font-semibold">
              Latest inquiries
            </h2>
            {inquiries.length > 0 && (
              <Link to={`${ROUTES.owner.inquiries}?tab=all`} className="text-sm font-medium text-coral-700 hover:underline">
                See all
              </Link>
            )}
          </div>
          {inquiries.length ? (
            <ul className="divide-y divide-line rounded-md border border-line bg-surface">
              {inquiries.slice(0, 4).map((inquiry) => {
                const name = names[inquiry.renterId] ?? 'A renter'
                return (
                  <li key={inquiry.id} className="flex items-center gap-3 px-4 py-3">
                    <Avatar name={name} size={36} />
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-sm font-medium">{name}</p>
                      <p className="truncate text-xs text-muted">
                        {byId[inquiry.propertyId]?.name ?? 'A deleted listing'} · {formatRelative(inquiry.createdAt)}
                      </p>
                    </div>
                    <InquiryStatusBadge status={inquiry.status} />
                  </li>
                )
              })}
            </ul>
          ) : (
            <div className="rounded-md border border-dashed border-line bg-page px-4 py-6 text-center text-sm text-muted">
              Inquiries from renters appear here.
            </div>
          )}
        </section>
      </div>
    </>
  )
}
