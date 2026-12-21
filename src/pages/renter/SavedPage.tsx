import { Heart, ImageOff, Search } from 'lucide-react'
import { useId, useState } from 'react'
import { Link } from 'react-router'
import { EmptyState, ErrorState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { PropertyCardSkeleton, PropertyGridCard } from '@/components/property/PropertyCards'
import { Button } from '@/components/ui/button'
import { NativeSelect } from '@/components/ui/input'
import { Switch } from '@/components/ui/misc'
import { ROUTES } from '@/constants/routes'
import { useFavoriteToggle } from '@/features/favorites/useFavoriteToggle'
import { primaryPhoto, startingPrice } from '@/features/properties/selectors'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { useFavorites } from '@/stores/favorites'
import type { Property } from '@/types'
import { pluralize } from '@/utils/format'
import { Img } from '@/components/ui/img'

type SavedSort = 'saved' | 'price' | 'open'
const SORTS: readonly { value: SavedSort; label: string }[] = [
  { value: 'saved', label: 'Recently saved' },
  { value: 'price', label: 'Lowest price' },
  { value: 'open', label: 'Most rooms open' },
]

const openRooms = (p: Property) => p.rooms.filter((r) => r.status === 'available').length

/** A saved place the owner took off StayNear, or that is back in review. */
function UnavailableRow({ property }: { property: Property }) {
  const { pending, onToggle } = useFavoriteToggle(property.id)
  const photo = primaryPhoto(property)
  return (
    <li className="flex items-center gap-3 rounded-md border border-line bg-surface p-3">
      {photo ? (
        <Img loading="lazy" decoding="async" src={photo.thumbUrl ?? photo.url} alt="" className="size-14 shrink-0 rounded-sm object-cover opacity-60 grayscale" />
      ) : (
        <span className="grid size-14 shrink-0 place-items-center rounded-sm bg-page text-muted">
          <ImageOff className="size-5" aria-hidden />
        </span>
      )}
      <div className="min-w-0 flex-1">
        <p className="truncate font-medium">{property.name}</p>
        <p className="text-sm text-muted">Not listed right now. It may come back once the owner updates it.</p>
      </div>
      <Button variant="ghost" size="sm" onClick={() => void onToggle()} disabled={pending}>
        Remove
      </Button>
    </li>
  )
}

export default function SavedPage() {
  const id = useId()
  const ids = useFavorites((s) => s.ids)
  const loaded = useFavorites((s) => s.loaded)
  const [sort, setSort] = useState<SavedSort>('saved')
  const [openOnly, setOpenOnly] = useState(false)
  const idsKey = [...ids].sort().join(',')
  const { state, reload } = useAsync(() => (ids.length ? services.properties.getMany(ids) : Promise.resolve([])), [idsKey])

  // Keep the list in step with the hearts right away, before the refetch lands.
  const byId = new Map((state.data ?? []).map((p) => [p.id, p]))
  const saved = ids.map((pid) => byId.get(pid)).filter((p): p is Property => p !== undefined)
  const listed = saved.filter((p) => p.status === 'active')
  const unavailable = saved.filter((p) => p.status !== 'active')
  const shown = listed.filter((p) => !openOnly || openRooms(p) > 0)
  if (sort === 'price') shown.sort((a, b) => startingPrice(a) - startingPrice(b))
  if (sort === 'open') shown.sort((a, b) => openRooms(b) - openRooms(a))

  // Still loading while a saved id hasn't arrived yet (a removed listing never will, so only while fetching).
  const loading = !loaded || (state.status === 'loading' && ids.some((pid) => !byId.has(pid)))

  return (
    <>
      <PageHeader
        title="Saved places"
        description={loaded && ids.length ? `${pluralize(ids.length, 'place')} you’ve saved. Owners can’t see your list.` : 'Places you’ve saved to compare later.'}
      />

      {state.status === 'error' && !state.data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : loading ? (
        <ul className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3" aria-busy="true" aria-label="Loading saved places">
          {[0, 1, 2].map((n) => (
            <li key={n}>
              <PropertyCardSkeleton variant="grid" />
            </li>
          ))}
        </ul>
      ) : ids.length === 0 ? (
        <EmptyState
          icon={Heart}
          title="Nothing saved yet"
          description="Save any listing to keep it here. You’ll get a notification when a saved place has a room free."
          action={
            <Button asChild>
              <Link to={ROUTES.explore}>Find a place</Link>
            </Button>
          }
        />
      ) : (
        <>
          {listed.length > 0 && (
            <div className="mb-4 flex flex-wrap items-center gap-x-6 gap-y-3">
              <label className="flex items-center gap-2 text-sm">
                <span className="text-muted">Sort</span>
                <NativeSelect id={`${id}-sort`} value={sort} onChange={(e) => setSort(e.target.value as SavedSort)} className="h-9 w-auto">
                  {SORTS.map((s) => (
                    <option key={s.value} value={s.value}>
                      {s.label}
                    </option>
                  ))}
                </NativeSelect>
              </label>
              <label htmlFor={`${id}-open`} className="flex cursor-pointer items-center gap-2.5 text-sm">
                <Switch id={`${id}-open`} checked={openOnly} onCheckedChange={setOpenOnly} />
                Only places with a room open
              </label>
            </div>
          )}

          {shown.length > 0 ? (
            <ul className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3">
              {shown.map((property, index) => (
                <li key={property.id}>
                  <PropertyGridCard property={property} eager={index < 3} />
                </li>
              ))}
            </ul>
          ) : (
            listed.length > 0 && (
              <EmptyState
                icon={Search}
                title="No saved place has a room open"
                description="We’ll notify you when one does."
                action={
                  <Button variant="outline" onClick={() => setOpenOnly(false)}>
                    Show all saved places
                  </Button>
                }
              />
            )
          )}

          {unavailable.length > 0 && (
            <section aria-labelledby={`${id}-unavailable`} className="mt-8">
              <h2 id={`${id}-unavailable`} className="mb-3 text-base font-semibold">
                No longer listed
              </h2>
              <ul className="flex flex-col gap-2">
                {unavailable.map((property) => (
                  <UnavailableRow key={property.id} property={property} />
                ))}
              </ul>
            </section>
          )}
        </>
      )}
    </>
  )
}
