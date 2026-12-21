import { BedDouble, Building, Inbox, Users } from 'lucide-react'
import { RankedBars, type RankedBarDatum } from '@/components/charts/RankedBars'
import { ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { Meter, StatTile } from '@/components/owner/OwnerBits'
import { PROPERTY_TYPES } from '@/constants/property'
import { occupancyOf } from '@/features/owner/summary'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import type { InquiryStatus, Property } from '@/types'
import { formatPeso, pluralize } from '@/utils/format'

async function loadAnalytics() {
  const [properties, users, inquiries] = await Promise.all([services.properties.listAll(), services.users.list(), services.inquiries.listAll()])
  return { properties, users, inquiries }
}

function median(values: number[]): number {
  const sorted = [...values].sort((a, b) => a - b)
  const mid = Math.floor(sorted.length / 2)
  return sorted.length % 2 ? sorted[mid]! : (sorted[mid - 1]! + sorted[mid]!) / 2
}

function countBy<T>(items: readonly T[], key: (item: T) => string): Map<string, T[]> {
  const groups = new Map<string, T[]>()
  for (const item of items) groups.set(key(item), [...(groups.get(key(item)) ?? []), item])
  return groups
}

const OUTCOME_LABELS: Record<InquiryStatus, string> = {
  pending: 'Waiting',
  accepted: 'Accepted',
  declined: 'Declined',
  withdrawn: 'Withdrawn',
}

export default function AdminAnalyticsPage() {
  const { state, reload } = useAsync(loadAnalytics, [])

  if (state.status === 'error' && !state.data) return <ErrorState error={state.error} onRetry={reload} />
  if (!state.data) return <LoadingState label="Loading analytics" />

  const { properties, users, inquiries } = state.data
  const live = properties.filter((p) => p.status === 'active')
  const submitted = properties.filter((p) => p.status !== 'draft')
  const occupancy = occupancyOf(live)
  const owners = users.filter((u) => u.ownerEnabled).length
  const accepted = inquiries.filter((i) => i.status === 'accepted').length

  const byCity: RankedBarDatum[] = [...countBy(live, (p) => p.location.city)].map(([city, list]) => ({ label: city, value: list.length }))

  const rentByType: RankedBarDatum[] = [...countBy(live, (p) => p.type)].map(([type, list]: [string, Property[]]) => ({
    label: PROPERTY_TYPES.find((t) => t.value === type)?.plural ?? type,
    value: median(list.map((p) => p.terms.monthlyRent)),
    detail: `Median of ${pluralize(list.length, 'listing')}`,
  }))

  const outcomes: RankedBarDatum[] = (Object.keys(OUTCOME_LABELS) as InquiryStatus[]).map((status) => ({
    label: OUTCOME_LABELS[status],
    value: inquiries.filter((i) => i.status === status).length,
  }))

  return (
    <>
      <PageHeader title="Analytics" description="All-time figures from the demo data in this tab. They reset when you reload the page." />

      <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
        <StatTile icon={Building} label="Live listings" value={live.length} note={`${submitted.length} submitted in total`} />
        <StatTile
          icon={BedDouble}
          label="Live slots taken"
          value={occupancy.capacity ? `${occupancy.occupied}/${occupancy.capacity}` : '—'}
          note={occupancy.capacity ? <Meter value={occupancy.occupied} max={occupancy.capacity} label="Slots taken in live listings" className="mt-1" /> : 'No rooms listed yet'}
        />
        <StatTile icon={Inbox} label="Inquiries sent" value={inquiries.length} note={`${accepted} accepted`} />
        <StatTile icon={Users} label="Accounts" value={users.length} note={`${pluralize(owners, 'owner')} among them`} />
      </div>

      <div className="mt-6 grid grid-cols-1 gap-4 xl:grid-cols-2">
        <RankedBars title="Live listings by city" data={byCity} valueLabel="Live listings" showShare emptyText="No live listings yet." />
        <RankedBars
          title="Median rent by property type"
          description="Monthly rent on live listings, as shown in search."
          data={rentByType}
          valueLabel="Median rent"
          format={formatPeso}
          emptyText="No live listings yet."
        />
        <RankedBars
          title="What happened to inquiries"
          description="Every inquiry renters have sent, by where it stands now."
          data={outcomes}
          valueLabel="Inquiries"
          showShare
          emptyText="No inquiries yet."
          className="xl:col-span-2"
        />
      </div>
    </>
  )
}
