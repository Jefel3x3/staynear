import { Building, Copy, Eye, ImageOff, MoreHorizontal, Pencil, Plus, Send, Trash2 } from 'lucide-react'
import { useState } from 'react'
import { Link, useNavigate, useSearchParams } from 'react-router'
import { toast } from 'sonner'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { FilterPills } from '@/components/common/FilterPills'
import { ListingStatusBadge, Meter, VerificationBadge } from '@/components/owner/OwnerBits'
import { LocationLine, Price } from '@/components/property/PropertyBits'
import { Button } from '@/components/ui/button'
import { DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuSeparator, DropdownMenuTrigger } from '@/components/ui/menu'
import { ROUTES } from '@/constants/routes'
import { propertyToValues, valuesToDraft } from '@/features/owner/propertyForm'
import { isReadyToSubmit, occupancyOf, OWNER_LISTING_FILTERS } from '@/features/owner/summary'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { ListingStatus, Property } from '@/types'
import { formatDate, pluralize } from '@/utils/format'
import { Img } from '@/components/ui/img'

const errorText = (error: unknown, fallback: string) => (error instanceof Error ? error.message : fallback)

function PropertyRow({ property, onDelete }: { property: Property; onDelete: (property: Property) => void }) {
  const navigate = useNavigate()
  const [busy, setBusy] = useState(false)
  const cover = property.photos[0]
  const { occupied, capacity, availableRooms } = occupancyOf(property)
  const canSubmit = property.status === 'draft' || property.status === 'rejected' || property.status === 'archived'

  async function duplicate() {
    setBusy(true)
    try {
      const copy = await services.properties.duplicate(property.id)
      invalidateData()
      toast.success('Copy saved as a draft', {
        description: 'Rooms are copied as empty. Check the details before you submit it.',
        action: { label: 'Edit copy', onClick: () => navigate(ROUTES.owner.editProperty(copy.id)) },
      })
    } catch (error) {
      toast.error(errorText(error, 'The listing wasn’t copied. Try again.'))
    } finally {
      setBusy(false)
    }
  }

  async function submit() {
    if (!isReadyToSubmit(property)) {
      toast.info('A few details are missing', { description: 'Finish every section, then submit it from the editor.' })
      navigate(ROUTES.owner.editProperty(property.id))
      return
    }
    setBusy(true)
    try {
      const saved = await services.properties.update(property.id, valuesToDraft(propertyToValues(property)), true)
      invalidateData()
      if (saved.status === 'active') toast.success(`${property.name} is live`, { description: 'Renters can find it in search now.' })
      else toast.success('Sent for review', { description: 'We’ll notify you when StayNear has checked it.' })
    } catch (error) {
      toast.error(errorText(error, 'The listing wasn’t submitted. Try again.'))
    } finally {
      setBusy(false)
    }
  }

  return (
    <li className="flex flex-col gap-4 rounded-md border border-line bg-surface p-3 sm:flex-row sm:items-center sm:p-4">
      <div className="flex min-w-0 flex-1 gap-4">
        {cover ? (
          <Img loading="lazy" decoding="async" src={cover.thumbUrl ?? cover.url} alt="" className="size-20 shrink-0 rounded-sm object-cover sm:size-24" />
        ) : (
          <span className="grid size-20 shrink-0 place-items-center rounded-sm bg-page text-muted sm:size-24">
            <ImageOff className="size-6" aria-hidden />
          </span>
        )}
        <div className="flex min-w-0 flex-1 flex-col gap-1">
          <div className="flex flex-wrap items-center gap-2">
            <ListingStatusBadge status={property.status} />
            {property.status === 'active' && property.verificationStatus !== 'unverified' && (
              <VerificationBadge status={property.verificationStatus} />
            )}
          </div>
          <h2 className="truncate font-semibold">
            <Link to={ROUTES.owner.editProperty(property.id)} className="hover:underline">
              {property.name}
            </Link>
          </h2>
          {property.location.city ? <LocationLine property={property} /> : <p className="text-[0.8125rem] text-muted">No address yet</p>}
          <p className="text-xs text-muted">
            Updated {formatDate(property.updatedAt)}
            {property.status === 'active' && ` · ${pluralize(property.viewCount, 'view')}`}
          </p>
        </div>
      </div>

      <div className="flex items-center gap-6 border-t border-line pt-3 sm:w-56 sm:shrink-0 sm:border-0 sm:pt-0">
        <div className="min-w-0 flex-1">
          <Price property={property} size="sm" />
          {capacity > 0 ? (
            <>
              <p className="mt-1 text-xs text-muted">
                {occupied}/{capacity} slots taken · {availableRooms} {pluralize(availableRooms, 'room')} open
              </p>
              <Meter value={occupied} max={capacity} label={`${property.name} occupancy`} className="mt-1.5" />
            </>
          ) : (
            <p className="mt-1 text-xs text-muted">No rooms yet</p>
          )}
        </div>
      </div>

      <div className="flex items-center gap-2 sm:shrink-0">
        <Button variant="outline" size="sm" asChild className="flex-1 sm:flex-none">
          <Link to={ROUTES.owner.editProperty(property.id)}>
            <Pencil aria-hidden />
            Edit
          </Link>
        </Button>
        <DropdownMenu>
          <DropdownMenuTrigger asChild>
            <Button variant="ghost" size="icon-sm" aria-label={`More actions for ${property.name}`} loading={busy}>
              <MoreHorizontal />
            </Button>
          </DropdownMenuTrigger>
          <DropdownMenuContent>
            <DropdownMenuItem onSelect={() => navigate(ROUTES.property(property.id))}>
              <Eye />
              {property.status === 'active' ? 'View listing' : 'Preview'}
            </DropdownMenuItem>
            {canSubmit && (
              <DropdownMenuItem onSelect={submit}>
                <Send />
                Submit for review
              </DropdownMenuItem>
            )}
            <DropdownMenuItem onSelect={duplicate}>
              <Copy />
              Duplicate
            </DropdownMenuItem>
            <DropdownMenuSeparator />
            <DropdownMenuItem destructive onSelect={() => onDelete(property)}>
              <Trash2 />
              Delete
            </DropdownMenuItem>
          </DropdownMenuContent>
        </DropdownMenu>
      </div>
    </li>
  )
}

export default function OwnerPropertiesPage() {
  const userId = useSession((s) => s.user!.id)
  const [params, setParams] = useSearchParams()
  const filter = (OWNER_LISTING_FILTERS.find((f) => f.value === params.get('status'))?.value ?? 'all') as ListingStatus | 'all'
  const { state, reload } = useAsync(() => services.properties.listByOwner(userId), [userId])
  const [deleting, setDeleting] = useState<Property | null>(null)

  const properties = state.data ?? []
  const count = (value: ListingStatus | 'all') =>
    value === 'all' ? properties.length : properties.filter((p) => p.status === value).length
  const shown = filter === 'all' ? properties : properties.filter((p) => p.status === filter)

  async function confirmDelete() {
    if (!deleting) return
    try {
      await services.properties.delete(deleting.id)
      invalidateData()
      toast.success(`${deleting.name} was deleted`)
    } catch (error) {
      toast.error(errorText(error, 'The listing wasn’t deleted. Try again.'))
      throw error
    }
  }

  return (
    <>
      <PageHeader
        title="My properties"
        description="Drafts stay private. Listings go live after StayNear reviews them."
        actions={
          <Button asChild>
            <Link to={ROUTES.owner.newProperty}>
              <Plus aria-hidden />
              Add a property
            </Link>
          </Button>
        }
      />

      {state.status === 'error' && !state.data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !state.data ? (
        <LoadingState label="Loading your properties" />
      ) : properties.length === 0 ? (
        <EmptyState
          icon={Building}
          title="No properties yet"
          description="Add your first place. You can save it as a draft and finish it later."
          action={
            <Button asChild>
              <Link to={ROUTES.owner.newProperty}>Add a property</Link>
            </Button>
          }
        />
      ) : (
        <>
          <FilterPills
            label="Filter by status"
            value={filter}
            onChange={(value) => setParams(value === 'all' ? {} : { status: value }, { replace: true })}
            options={OWNER_LISTING_FILTERS.map((option) => ({ ...option, count: count(option.value), hideWhenEmpty: option.value !== 'all' }))}
          />
          {shown.length ? (
            <ul className="flex flex-col gap-3">
              {shown.map((property) => (
                <PropertyRow key={property.id} property={property} onDelete={setDeleting} />
              ))}
            </ul>
          ) : (
            <EmptyState
              icon={Building}
              title="Nothing here"
              description="No listings have this status right now."
              action={
                <Button variant="outline" onClick={() => setParams({}, { replace: true })}>
                  Show all
                </Button>
              }
            />
          )}
        </>
      )}

      <ConfirmDialog
        open={deleting !== null}
        onOpenChange={(open) => !open && setDeleting(null)}
        title={`Delete ${deleting?.name ?? 'this listing'}?`}
        description="It disappears from search and from renters’ saved places. Past conversations stay in Messages. This can’t be undone."
        confirmLabel="Delete listing"
        destructive
        onConfirm={confirmDelete}
      />
    </>
  )
}
