import { Building, ChevronRight, CircleCheck, ClipboardCheck, Flag, ShieldCheck, Star, UserCheck, Users } from 'lucide-react'
import { Link } from 'react-router'
import { ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { StatTile } from '@/components/owner/OwnerBits'
import { ROUTES } from '@/constants/routes'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { useSession } from '@/stores/session'
import { pluralize } from '@/utils/format'

async function loadOverview() {
  const [properties, users, verifications, reports, reviews] = await Promise.all([
    services.properties.listAll(),
    services.users.list(),
    services.verification.list(),
    services.reports.list(),
    services.reviews.list(),
  ])
  return { properties, users, verifications, reports, reviews }
}

interface QueueRow {
  key: string
  icon: typeof Flag
  label: string
  count: number
  to: string
}

export default function AdminOverviewPage() {
  const user = useSession((s) => s.user!)
  const { state, reload } = useAsync(loadOverview, [])

  if (state.status === 'error' && !state.data) return <ErrorState error={state.error} onRetry={reload} />
  if (!state.data) return <LoadingState label="Loading the admin overview" />

  const { properties, users, verifications, reports, reviews } = state.data
  const pending = properties.filter((p) => p.status === 'pending').length
  const ownerChecks = verifications.filter((v) => v.kind === 'owner' && v.status === 'pending').length
  const propertyChecks = verifications.filter((v) => v.kind === 'property' && v.status === 'pending').length
  const openReports = reports.filter((r) => r.status === 'open').length
  const flagged = reviews.filter((r) => r.status === 'flagged').length
  const live = properties.filter((p) => p.status === 'active').length
  const owners = users.filter((u) => u.ownerEnabled).length
  const suspended = users.filter((u) => u.accountStatus === 'suspended').length

  const queues: QueueRow[] = [
    { key: 'pending', icon: ClipboardCheck, label: `${pluralize(pending, 'listing')} waiting for review`, count: pending, to: ROUTES.admin.pending },
    { key: 'owners', icon: UserCheck, label: pluralize(ownerChecks, 'owner verification request'), count: ownerChecks, to: ROUTES.admin.ownerVerification },
    { key: 'properties', icon: ShieldCheck, label: pluralize(propertyChecks, 'property verification request'), count: propertyChecks, to: ROUTES.admin.propertyVerification },
    { key: 'reports', icon: Flag, label: pluralize(openReports, 'open report'), count: openReports, to: ROUTES.admin.reports },
    { key: 'reviews', icon: Star, label: pluralize(flagged, 'flagged review'), count: flagged, to: ROUTES.admin.reviews },
  ]
  const waiting = queues.filter((q) => q.count > 0)

  return (
    <>
      <PageHeader title={`Hi, ${user.fullName.split(' ')[0]}`} description="What needs a decision on StayNear today." />

      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <StatTile icon={ClipboardCheck} label="Listings to review" value={pending} />
        <StatTile icon={UserCheck} label="Verifications waiting" value={ownerChecks + propertyChecks} note={`${ownerChecks} owner · ${propertyChecks} property`} />
        <StatTile icon={Flag} label="Open reports" value={openReports} note={`${reports.length} received in total`} />
        <StatTile icon={Star} label="Flagged reviews" value={flagged} note={`${reviews.length} reviews in total`} />
      </div>

      <div className="mt-8 grid grid-cols-1 gap-8 lg:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)]">
        <section aria-labelledby="queues">
          <h2 id="queues" className="mb-3 text-lg font-semibold">
            Waiting for you
          </h2>
          {waiting.length ? (
            <ul className="divide-y divide-line rounded-md border border-line bg-surface">
              {waiting.map((q) => {
                const Icon = q.icon
                return (
                  <li key={q.key}>
                    <Link to={q.to} className="flex items-center gap-3 px-4 py-3 hover:bg-page">
                      <span className="grid size-9 shrink-0 place-items-center rounded-full border border-line bg-page text-ink-soft">
                        <Icon className="size-4" aria-hidden />
                      </span>
                      <span className="min-w-0 flex-1 text-sm">{q.label}</span>
                      <span className="flex shrink-0 items-center text-sm font-medium text-coral-700">
                        Open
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
              Every queue is clear.
            </div>
          )}
        </section>

        <section aria-labelledby="platform">
          <div className="mb-3 flex items-baseline justify-between gap-4">
            <h2 id="platform" className="text-lg font-semibold">
              On the platform
            </h2>
            <Link to={ROUTES.admin.analytics} className="text-sm font-medium text-coral-700 hover:underline">
              See analytics
            </Link>
          </div>
          <ul className="divide-y divide-line rounded-md border border-line bg-surface text-sm">
            {[
              { icon: Building, label: 'Live listings', value: `${live} of ${properties.filter((p) => p.status !== 'draft').length}`, to: ROUTES.admin.properties },
              { icon: Users, label: 'People with an account', value: users.length, to: ROUTES.admin.users },
              { icon: UserCheck, label: 'Owners', value: owners, to: `${ROUTES.admin.users}?role=owner` },
              { icon: Flag, label: 'Suspended accounts', value: suspended, to: `${ROUTES.admin.users}?status=suspended` },
            ].map((row) => (
              <li key={row.label}><Link to={row.to} className="flex items-center gap-3 px-4 py-3 hover:bg-page">
                <row.icon className="size-4 text-muted" aria-hidden />
                <span className="flex-1">{row.label}</span>
                <span className="font-semibold">{row.value}</span>
                <ChevronRight className="size-4 text-muted" aria-hidden />
              </Link></li>
            ))}
          </ul>
        </section>
      </div>
    </>
  )
}
