import { Building, Eye, Flag, Search } from 'lucide-react'
import { useState } from 'react'
import { Link, useSearchParams } from 'react-router'
import { FilterPills } from '@/components/common/FilterPills'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { ListingStatusBadge, VerificationBadge } from '@/components/owner/OwnerBits'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { ROUTES } from '@/constants/routes'
import { useListingActions } from '@/features/admin/useListingActions'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import type { ListingStatus, Property } from '@/types'
import { formatPeso, formatRelative, pluralize } from '@/utils/format'
import { Img } from '@/components/ui/img'

/** Drafts are private to their owners, so the admin list starts at "submitted". */
type Visible = Exclude<ListingStatus, 'draft'>
const FILTERS: readonly { value: Visible | 'all'; label: string }[] = [
  { value: 'all', label: 'All' },
  { value: 'pending', label: 'In review' },
  { value: 'active', label: 'Live' },
  { value: 'rejected', label: 'Sent back' },
  { value: 'archived', label: 'Taken down' },
]

async function loadProperties() {
  const [properties, users, reports] = await Promise.all([services.properties.listAll(), services.users.list(), services.reports.list()])
  const openReports = new Map<string, number>()
  for (const r of reports) {
    if (r.targetType === 'property' && r.status === 'open') openReports.set(r.targetId, (openReports.get(r.targetId) ?? 0) + 1)
  }
  return {
    properties: properties.filter((p) => p.status !== 'draft').sort((a, b) => b.updatedAt.localeCompare(a.updatedAt)),
    owners: new Map(users.map((u) => [u.id, u])),
    openReports,
  }
}

function Row({
  property,
  ownerName,
  ownerSuspended,
  reports,
  actions,
}: {
  property: Property
  ownerName: string
  ownerSuspended: boolean
  reports: number
  actions: ReturnType<typeof useListingActions>
}) {
  const cover = property.photos[0]
  return (
    <li className="flex flex-col gap-3 rounded-md border border-line bg-surface p-3 sm:flex-row sm:items-center sm:p-4">
      <div className="flex min-w-0 flex-1 gap-3">
        {cover ? (
          <Img loading="lazy" decoding="async" src={cover.thumbUrl ?? cover.url} alt="" className="size-16 shrink-0 rounded-xs object-cover sm:size-20" />
        ) : (
          <span className="grid size-16 shrink-0 place-items-center rounded-xs bg-page text-muted sm:size-20">
            <Building className="size-5" aria-hidden />
          </span>
        )}
        <div className="min-w-0">
          <div className="flex flex-wrap items-center gap-1.5">
            <ListingStatusBadge status={property.status} />
            {property.verificationStatus === 'verified' && <VerificationBadge status="verified" />}
            {reports > 0 && (
              <span className="inline-flex items-center gap-1 text-xs font-medium text-danger">
                <Flag className="size-3.5" aria-hidden />
                {pluralize(reports, 'open report')}
              </span>
            )}
          </div>
          <p className="mt-1 truncate font-medium">{property.name}</p>
          <p className="truncate text-xs text-muted">
            {property.location.city} · {formatPeso(property.terms.monthlyRent)}/mo · {ownerName}
            {ownerSuspended && ' (suspended)'}
          </p>
          <p className="text-xs text-muted">Updated {formatRelative(property.updatedAt)}</p>
          {property.status === 'rejected' && property.rejectionReason && (
            <p className="mt-1 text-xs text-ink-soft">Note to owner: {property.rejectionReason}</p>
          )}
        </div>
      </div>
      <div className="flex flex-wrap gap-2 sm:shrink-0 sm:justify-end">
        <Button variant="ghost" size="sm" asChild>
          <Link to={ROUTES.property(property.id)}>
            <Eye aria-hidden />
            {property.status === 'active' ? 'View' : 'Preview'}
          </Link>
        </Button>
        {property.status === 'pending' && (
          <>
            <Button variant="outline" size="sm" onClick={() => actions.reject(property)}>
              Send back
            </Button>
            <Button size="sm" onClick={() => void actions.approve(property)} loading={actions.approving === property.id}>
              Approve
            </Button>
          </>
        )}
        {property.status === 'active' && (
          <Button variant="outline" size="sm" onClick={() => actions.takeDown(property)}>
            Take down
          </Button>
        )}
        {property.status === 'archived' && (
          <Button variant="outline" size="sm" onClick={() => actions.restore(property)}>
            Put back live
          </Button>
        )}
      </div>
    </li>
  )
}

export default function AdminPropertiesPage() {
  const { state, reload } = useAsync(loadProperties, [])
  const actions = useListingActions()
  const [params, setParams] = useSearchParams()
  const [query, setQuery] = useState('')
  const filter = FILTERS.find((f) => f.value === params.get('status'))?.value ?? 'all'

  const data = state.data
  const needle = query.trim().toLowerCase()
  const searched =
    data?.properties.filter(
      (p) => !needle || `${p.name} ${p.location.city} ${p.location.barangay} ${data.owners.get(p.ownerId)?.fullName ?? ''}`.toLowerCase().includes(needle),
    ) ?? []
  const shown = filter === 'all' ? searched : searched.filter((p) => p.status === filter)

  return (
    <>
      <PageHeader title="Properties" description="Every submitted listing. Owners’ drafts stay private to them." />
      {state.status === 'error' && !data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !data ? (
        <LoadingState label="Loading listings" />
      ) : (
        <>
          <div className="relative mb-4 max-w-sm">
            <Search className="pointer-events-none absolute top-1/2 left-3 size-4 -translate-y-1/2 text-muted" aria-hidden />
            <Input
              type="search"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Search by name, place or owner"
              aria-label="Search listings"
              className="pl-9"
            />
          </div>
          <FilterPills
            label="Filter by status"
            value={filter}
            onChange={(value) => setParams(value === 'all' ? {} : { status: value }, { replace: true })}
            options={FILTERS.map((f) => ({ ...f, count: f.value === 'all' ? searched.length : searched.filter((p) => p.status === f.value).length }))}
          />
          {shown.length ? (
            <ul className="flex flex-col gap-3">
              {shown.map((property) => {
                const owner = data.owners.get(property.ownerId)
                return (
                  <Row
                    key={property.id}
                    property={property}
                    ownerName={owner?.fullName ?? 'Unknown owner'}
                    ownerSuspended={owner?.accountStatus === 'suspended'}
                    reports={data.openReports.get(property.id) ?? 0}
                    actions={actions}
                  />
                )
              })}
            </ul>
          ) : (
            <EmptyState icon={Building} title="No listings match" description="Try another search or status." />
          )}
        </>
      )}
      {actions.dialogs}
    </>
  )
}
