import { Star } from 'lucide-react'
import { useState } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { ReviewStatusBadge, Stars } from '@/components/admin/AdminBits'
import { FilterPills } from '@/components/common/FilterPills'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import type { Review, ReviewStatus } from '@/types'
import { formatRelative } from '@/utils/format'

type Filter = ReviewStatus | 'all'

async function loadReviews() {
  const reviews = await services.reviews.list()
  const [properties, names] = await Promise.all([
    services.properties.getMany([...new Set(reviews.map((r) => r.propertyId))]),
    services.users.getDisplayNames([...new Set(reviews.map((r) => r.authorId))]),
  ])
  return { reviews, properties: new Map(properties.map((p) => [p.id, p.name])), names }
}

export default function AdminReviewsPage() {
  const { state, reload } = useAsync(loadReviews, [])
  const [filter, setFilter] = useState<Filter>('flagged')
  const [busy, setBusy] = useState<string | null>(null)
  const data = state.data

  async function setStatus(review: Review, status: 'published' | 'hidden') {
    setBusy(review.id)
    try {
      await services.reviews.setStatus(review.id, status)
      invalidateData()
      toast.success(status === 'hidden' ? 'Review hidden' : 'Review published', {
        description: status === 'hidden' ? 'It no longer shows on the listing.' : 'It shows on the listing again.',
      })
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
    } finally {
      setBusy(null)
    }
  }

  const reviews = data?.reviews ?? []
  const count = (f: Filter) => (f === 'all' ? reviews.length : reviews.filter((r) => r.status === f).length)
  const shown = filter === 'all' ? reviews : reviews.filter((r) => r.status === filter)

  return (
    <>
      <PageHeader title="Reviews" description="Flagged reviews wait here before anyone sees them. Hide reviews that break the rules." />
      {state.status === 'error' && !data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !data ? (
        <LoadingState label="Loading reviews" />
      ) : (
        <>
          <FilterPills
            label="Filter reviews"
            value={filter}
            onChange={setFilter}
            options={(
              [
                ['flagged', 'Flagged'],
                ['published', 'Published'],
                ['hidden', 'Hidden'],
                ['all', 'All'],
              ] as const
            ).map(([value, label]) => ({ value, label, count: count(value) }))}
          />
          {shown.length === 0 ? (
            <EmptyState icon={Star} title={filter === 'flagged' ? 'No flagged reviews' : 'No reviews here'} description="Reviews renters write appear here." />
          ) : (
            <ul className="flex flex-col gap-3">
              {shown.map((review) => (
                <li key={review.id} className="rounded-md border border-line bg-surface p-4">
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <div className="min-w-0">
                      <Link to={ROUTES.property(review.propertyId)} className="font-medium hover:underline">
                        {data.properties.get(review.propertyId) ?? 'A deleted listing'}
                      </Link>
                      <p className="flex flex-wrap items-center gap-x-2 text-xs text-muted">
                        <Stars rating={review.rating} />
                        {data.names[review.authorId] ?? 'A renter'} · {formatRelative(review.createdAt)}
                      </p>
                    </div>
                    <ReviewStatusBadge status={review.status} />
                  </div>
                  <p className="mt-3 text-sm break-words">{review.text}</p>
                  <div className="mt-4 flex justify-end gap-2 border-t border-line pt-3">
                    {review.status !== 'hidden' && (
                      <Button variant="outline" size="sm" loading={busy === review.id} onClick={() => void setStatus(review, 'hidden')}>
                        Hide
                      </Button>
                    )}
                    {review.status !== 'published' && (
                      <Button size="sm" loading={busy === review.id} onClick={() => void setStatus(review, 'published')}>
                        Publish
                      </Button>
                    )}
                  </div>
                </li>
              ))}
            </ul>
          )}
        </>
      )}
    </>
  )
}
