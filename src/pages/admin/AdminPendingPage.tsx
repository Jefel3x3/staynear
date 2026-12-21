import { CircleAlert, CircleCheck, ClipboardCheck, Eye } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link } from 'react-router'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { VerificationBadge } from '@/components/owner/OwnerBits'
import { LocationLine, Price, PropertyMeta } from '@/components/property/PropertyBits'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { useListingActions } from '@/features/admin/useListingActions'
import { isReadyToSubmit } from '@/features/owner/summary'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import type { Property, User } from '@/types'
import { cn } from '@/utils/cn'
import { formatRelative, pluralize } from '@/utils/format'
import { Img } from '@/components/ui/img'

async function loadQueue() {
  const [properties, users] = await Promise.all([services.properties.listAll(), services.users.list()])
  return {
    // Oldest first: whoever waited longest is reviewed first.
    pending: properties.filter((p) => p.status === 'pending').sort((a, b) => a.updatedAt.localeCompare(b.updatedAt)),
    users: new Map(users.map((u) => [u.id, u])),
  }
}

function Check({ ok, children }: { ok: boolean; children: ReactNode }) {
  const Icon = ok ? CircleCheck : CircleAlert
  return (
    <li className={cn('flex items-center gap-1.5', ok ? 'text-ink-soft' : 'font-medium text-ink')}>
      <Icon className={cn('size-4 shrink-0', ok ? 'text-success' : 'text-ink')} aria-hidden />
      {children}
    </li>
  )
}

function QueueItem({ property, owner, actions }: { property: Property; owner: User | undefined; actions: ReturnType<typeof useListingActions> }) {
  const photos = property.photos.slice(0, 3)
  const complete = isReadyToSubmit(property)
  return (
    <li className="rounded-md border border-line bg-surface p-4 md:p-5">
      <div className="flex flex-col gap-4 md:flex-row">
        <div className="grid shrink-0 grid-cols-3 gap-1.5 md:w-64">
          {photos.map((photo, i) => (
            <Img loading="lazy" decoding="async" key={photo.id} src={photo.thumbUrl ?? photo.url} alt={photo.alt} className={cn('aspect-square w-full rounded-xs object-cover', i === 0 && 'col-span-3 aspect-[3/2]')} />
          ))}
        </div>
        <div className="min-w-0 flex-1">
          <PropertyMeta property={property} />
          <h2 className="mt-1 text-lg font-semibold">{property.name}</h2>
          <LocationLine property={property} className="mt-0.5" />
          <div className="mt-1 flex flex-wrap items-center gap-x-3 gap-y-1">
            <Price property={property} size="sm" />
            <span className="text-xs text-muted">Submitted {formatRelative(property.updatedAt)}</span>
          </div>
          <p className="mt-2 flex flex-wrap items-center gap-2 text-sm">
            Owner: <span className="font-medium">{owner?.fullName ?? 'Unknown'}</span>
            {owner && <VerificationBadge status={owner.ownerVerificationStatus} />}
          </p>
          <p className="mt-2 line-clamp-3 text-sm text-ink-soft">{property.description}</p>
          <ul className="mt-3 grid gap-1 text-sm sm:grid-cols-2" aria-label="Checks">
            <Check ok={complete}>{complete ? 'Every section is filled in' : 'Some sections are incomplete'}</Check>
            <Check ok={property.photos.length >= 3}>{pluralize(property.photos.length, 'photo')}</Check>
            <Check ok={property.rooms.length > 0}>{pluralize(property.rooms.length, 'room')} listed</Check>
            <Check ok={owner?.ownerVerificationStatus === 'verified'}>
              {owner?.ownerVerificationStatus === 'verified' ? 'Owner is verified' : 'Owner isn’t verified yet'}
            </Check>
          </ul>
        </div>
      </div>
      <div className="mt-4 flex flex-wrap items-center gap-2 border-t border-line pt-4">
        <Button variant="ghost" size="sm" asChild>
          <Link to={ROUTES.property(property.id)}>
            <Eye aria-hidden />
            Preview listing
          </Link>
        </Button>
        <div className="ml-auto flex gap-2">
          <Button variant="outline" size="sm" onClick={() => actions.reject(property)}>
            Send back
          </Button>
          <Button size="sm" onClick={() => void actions.approve(property)} loading={actions.approving === property.id}>
            Approve
          </Button>
        </div>
      </div>
    </li>
  )
}

export default function AdminPendingPage() {
  const { state, reload } = useAsync(loadQueue, [])
  const actions = useListingActions()
  const data = state.data

  return (
    <>
      <PageHeader title="Pending listings" description="New and edited listings waiting for a check. Oldest first." />
      {state.status === 'error' && !data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !data ? (
        <LoadingState label="Loading the review queue" />
      ) : data.pending.length === 0 ? (
        <EmptyState icon={ClipboardCheck} title="Queue is clear" description="Listings that owners submit appear here." />
      ) : (
        <ul className="flex flex-col gap-4">
          {data.pending.map((property) => (
            <QueueItem key={property.id} property={property} owner={data.users.get(property.ownerId)} actions={actions} />
          ))}
        </ul>
      )}
      {actions.dialogs}
    </>
  )
}
