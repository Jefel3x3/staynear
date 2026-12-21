import { LayoutGrid, List, Map as MapIcon, SearchX, SlidersHorizontal, X } from 'lucide-react'
import { useEffect, useMemo, useRef, useState } from 'react'
import { createPortal } from 'react-dom'
import { EmptyState, ErrorState } from '@/components/common/states'
import { MapView } from '@/components/map/MapView'
import type { MapMarker } from '@/components/map/types'
import {
  PropertyCardSkeleton,
  PropertyFeatureCard,
  PropertyGridCard,
  PropertyListRow,
  PropertyMiniCard,
  PropertyRowCard,
} from '@/components/property/PropertyCards'
import { ActiveFilterChips } from '@/components/search/ActiveFilterChips'
import { FilterPanel } from '@/components/search/FilterPanel'
import { HeaderSearch } from '@/components/search/HeaderSearch'
import { QuickFilters } from '@/components/search/QuickFilters'
import { SortMenu } from '@/components/search/SortMenu'
import { Button } from '@/components/ui/button'
import { CountBubble } from '@/components/ui/misc'
import { startingPrice } from '@/features/properties/selectors'
import { countActiveFilters, EMPTY_FILTERS } from '@/features/search/filterProperties'
import { PAGE_SIZE, usePropertySearch } from '@/features/search/usePropertySearch'
import { useSearchState } from '@/features/search/useSearchState'
import { useMediaQuery } from '@/hooks/useMediaQuery'
import { usePortalSlot } from '@/hooks/usePortalSlot'
import { useUi } from '@/stores/ui'
import type { Property } from '@/types'
import { cn } from '@/utils/cn'
import { formatPeso, formatPesoCompact, pluralize } from '@/utils/format'

/** Every result fits on the map at once; the list pages in twelves. */
const MAP_PAGE_SIZE = 200

function toMarkers(properties: Property[]): MapMarker[] {
  return properties.map((p) => ({
    id: p.id,
    position: { lat: p.location.lat, lng: p.location.lng },
    label: formatPesoCompact(startingPrice(p)),
    ariaLabel: `${p.name}, from ${formatPeso(startingPrice(p))} a month`,
  }))
}

function resultsLabel(total: number | undefined): string {
  return total === undefined ? 'Searching…' : total === 0 ? 'No places found' : `${pluralize(total, 'place')} found`
}

export default function ExplorePage() {
  const search = useSearchState()
  const { filters, sort, view, setFilters } = search
  const isDesktop = useMediaQuery('(min-width: 768px)')
  const showMap = view === 'map'
  const results = usePropertySearch(filters, sort, showMap ? MAP_PAGE_SIZE : PAGE_SIZE)
  const filtersOpen = useUi((s) => s.filtersOpen)
  const setFiltersOpen = useUi((s) => s.setFiltersOpen)
  const filterCount = countActiveFilters(filters)

  // The header's Filters button opens this panel; don't leave it open for the next visit.
  useEffect(() => () => setFiltersOpen(false), [setFiltersOpen])

  const props: ResultsProps = {
    search,
    results,
    filterCount,
    onOpenFilters: () => setFiltersOpen(true),
  }

  return (
    <>
      <h1 className="sr-only">Places to rent</h1>
      <p className="sr-only" role="status" aria-live="polite">
        {results.state.status === 'success' ? resultsLabel(results.state.data.total) : ''}
      </p>
      {isDesktop ? (
        showMap ? (
          <DesktopMapView {...props} />
        ) : (
          <DesktopResults {...props} />
        )
      ) : (
        <PhoneResults {...props} />
      )}
      <FilterPanel open={filtersOpen} onOpenChange={setFiltersOpen} filters={filters} onApply={setFilters} />
    </>
  )
}

interface ResultsProps {
  search: ReturnType<typeof useSearchState>
  results: ReturnType<typeof usePropertySearch>
  filterCount: number
  onOpenFilters: () => void
}

/* ---------- Shared result states ---------- */

function NoResults({ search, filterCount }: Pick<ResultsProps, 'search' | 'filterCount'>) {
  const hasQuery = search.filters.query.trim() !== ''
  return (
    <EmptyState
      icon={SearchX}
      title="No places match this search"
      description="Try a wider budget, a bigger radius or fewer filters."
      action={
        <>
          {filterCount > 0 && <Button onClick={search.clearFilters}>Clear filters</Button>}
          {(hasQuery || filterCount > 0) && (
            <Button variant="outline" onClick={() => search.setFilters(EMPTY_FILTERS)}>
              Show all places
            </Button>
          )}
        </>
      }
    />
  )
}

function ShowMore({ results }: Pick<ResultsProps, 'results'>) {
  const data = results.state.data
  if (!data?.hasMore) return null
  return (
    <div className="flex flex-col items-center gap-2 py-8">
      <p className="text-xs text-muted">
        Showing {data.items.length} of {data.total}
      </p>
      <Button variant="outline" onClick={results.showMore} loading={results.loadingMore} className="min-w-40">
        Show more
      </Button>
    </div>
  )
}

/* ---------- Desktop: grid ---------- */

function DesktopResults({ search, results, filterCount }: ResultsProps) {
  const { state, reload } = results
  const items = state.data?.items
  return (
    <div className="mx-auto w-full max-w-[1280px] px-6 pt-8 pb-12">
      <div className="flex flex-wrap items-end gap-x-6 gap-y-3">
        <div>
          <h2 className="text-2xl font-semibold tracking-tight text-ink">Rental spaces</h2>
          <p className="mt-1 text-sm text-muted">
            {resultsLabel(state.data?.total)}
            {search.filters.near && ` within ${search.filters.near.radiusKm} km of ${search.filters.near.label}`}
          </p>
        </div>
        <div className="ml-auto flex items-center gap-3">
          {filterCount > 0 && (
            <Button variant="link" size="sm" onClick={search.clearFilters}>
              Clear all filters
            </Button>
          )}
          <SortMenu value={search.sort} onChange={search.setSort} canSortByDistance={search.filters.near !== null} />
          <Button variant="outline" size="sm" onClick={() => search.setView('map')}>
            <MapIcon aria-hidden />
            Open map
          </Button>
        </div>
      </div>
      <ActiveFilterChips filters={search.filters} onChange={search.setFilters} className="mt-4" />

      <div className="mt-6">
        {state.status === 'error' && !items ? (
          <ErrorState error={state.error} onRetry={reload} title="We couldn’t load places" />
        ) : items && items.length === 0 ? (
          <NoResults search={search} filterCount={filterCount} />
        ) : (
          <div className="grid gap-5 md:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
            {items
              ? items.map((property, i) => <PropertyGridCard key={property.id} property={property} eager={i < 4} />)
              : Array.from({ length: 8 }, (_, i) => <PropertyCardSkeleton key={i} variant="grid" />)}
          </div>
        )}
        <ShowMore results={results} />
      </div>
    </div>
  )
}

/* ---------- Desktop: list beside a sticky map ---------- */

function useMapSelection() {
  const [selectedId, setSelectedId] = useState<string | null>(null)
  const [hoveredId, setHoveredId] = useState<string | null>(null)
  return { selectedId, setSelectedId, hoveredId, setHoveredId }
}

function DesktopMapView({ search, results, filterCount, onOpenFilters }: ResultsProps) {
  const { state, reload } = results
  const items = state.data?.items
  const markers = useMemo(() => toMarkers(items ?? []), [items])
  const { selectedId, setSelectedId, hoveredId, setHoveredId } = useMapSelection()
  const near = search.filters.near

  function selectFromMap(id: string | null) {
    setSelectedId(id)
    if (id) document.getElementById(`result-${id}`)?.scrollIntoView({ behavior: 'smooth', block: 'nearest' })
  }

  return (
    <div className="grid flex-1 grid-cols-[minmax(0,1fr)_minmax(0,0.85fr)] lg:grid-cols-[minmax(0,1.1fr)_minmax(0,1fr)]">
      <div className="min-w-0 px-6 pt-6 pb-12">
        <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
          <h2 className="text-xl font-semibold tracking-tight">Rental spaces</h2>
          <p className="text-sm text-muted">{resultsLabel(state.data?.total)}</p>
          <div className="ml-auto flex items-center gap-2">
            {filterCount > 0 && (
              <Button variant="link" size="sm" onClick={search.clearFilters}>
                Clear all
              </Button>
            )}
            <SortMenu value={search.sort} onChange={search.setSort} canSortByDistance={near !== null} />
          </div>
        </div>
        <div className="mt-4">
          <QuickFilters filters={search.filters} onChange={search.setFilters} onOpenAll={onOpenFilters} />
        </div>
        <ActiveFilterChips filters={search.filters} onChange={search.setFilters} className="mt-3" />
        <div className="mt-5 flex flex-col gap-4">
          {state.status === 'error' && !items ? (
            <ErrorState error={state.error} onRetry={reload} title="We couldn’t load places" />
          ) : items && items.length === 0 ? (
            <NoResults search={search} filterCount={filterCount} />
          ) : items ? (
            items.map((property) => (
              <div key={property.id} id={`result-${property.id}`} className="scroll-mt-24">
                <PropertyRowCard property={property} active={property.id === selectedId} onHover={setHoveredId} />
              </div>
            ))
          ) : (
            Array.from({ length: 4 }, (_, i) => <PropertyCardSkeleton key={i} variant="row" />)
          )}
        </div>
      </div>
      <div className="sticky top-16 h-[calc(100dvh-4rem)] border-l border-line">
        <MapView
          markers={markers}
          selectedId={selectedId}
          highlightedId={hoveredId}
          onSelect={selectFromMap}
          focus={near ? { position: near.center, label: near.label, radiusKm: near.radiusKm } : null}
          className="size-full"
        >
          <Button variant="navy" size="sm" className="absolute top-3 right-3 z-30 shadow-raised" onClick={() => search.setView('list')}>
            <X aria-hidden />
            Close map
          </Button>
        </MapView>
      </div>
    </div>
  )
}

/* ---------- Phone ---------- */

function ViewSwitch({ view, onChange }: { view: 'list' | 'grid'; onChange: (view: 'list' | 'grid') => void }) {
  const next = view === 'list' ? 'grid' : 'list'
  const Icon = view === 'list' ? LayoutGrid : List
  return (
    <button
      type="button"
      onClick={() => onChange(next)}
      className="grid size-10 place-items-center rounded-sm text-ink hover:bg-page"
      aria-label={view === 'list' ? 'Show large cards' : 'Show compact list'}
    >
      <Icon className="size-5" strokeWidth={1.6} aria-hidden />
    </button>
  )
}

function PhoneResults({ search, results, filterCount, onOpenFilters }: ResultsProps) {
  const slot = usePortalSlot('mobile-header-actions')
  const { state, reload } = results
  const items = state.data?.items
  const listView = search.view === 'grid' ? 'grid' : 'list'

  if (search.view === 'map') return <PhoneMap search={search} results={results} filterCount={filterCount} onOpenFilters={onOpenFilters} />

  return (
    <div className="flex flex-col">
      {slot && createPortal(<ViewSwitch view={listView} onChange={search.setView} />, slot)}
      <div className="border-b border-line bg-surface px-4 pt-3 pb-3">
        <HeaderSearch />
        <div className="mt-3 grid grid-cols-3 gap-2">
          <button
            type="button"
            onClick={onOpenFilters}
            className="inline-flex h-10 items-center justify-center gap-1.5 rounded-sm border border-line-strong bg-surface px-1.5 text-[0.8125rem] font-medium hover:bg-page whitespace-nowrap max-[359px]:[&>svg]:hidden"
          >
            <SlidersHorizontal className="size-4" aria-hidden />
            Filters
            <CountBubble count={filterCount} className="bg-navy-800" />
          </button>
          <SortMenu variant="button" className="gap-1.5 px-1.5 whitespace-nowrap max-[359px]:[&>svg]:hidden" value={search.sort} onChange={search.setSort} canSortByDistance={search.filters.near !== null} />
          <button
            type="button"
            onClick={() => search.setView('map')}
            className="inline-flex h-10 items-center justify-center gap-1.5 rounded-sm bg-navy-800 px-1.5 text-[0.8125rem] font-medium text-white hover:bg-navy-900 whitespace-nowrap max-[359px]:[&>svg]:hidden"
          >
            <MapIcon className="size-4" aria-hidden />
            Map view
          </button>
        </div>
        <ActiveFilterChips filters={search.filters} onChange={search.setFilters} className="mt-3" />
      </div>

      <p className="px-4 pt-4 pb-2 text-xs font-medium text-muted">{resultsLabel(state.data?.total)}</p>

      {state.status === 'error' && !items ? (
        <ErrorState error={state.error} onRetry={reload} title="We couldn’t load places" />
      ) : items && items.length === 0 ? (
        <NoResults search={search} filterCount={filterCount} />
      ) : listView === 'list' ? (
        <>
          {items && items.length > 0 && (
            <p className="px-4 pb-2 text-[0.6875rem] text-muted">Swipe a place right to inquire, left to save.</p>
          )}
          <div className="border-t border-line bg-surface">
            {items
              ? items.map((property) => <PropertyListRow key={property.id} property={property} />)
              : Array.from({ length: 6 }, (_, i) => <PropertyCardSkeleton key={i} variant="list" />)}
          </div>
        </>
      ) : (
        <div className="flex flex-col gap-4 px-4">
          {items
            ? items.map((property, i) => <PropertyFeatureCard key={property.id} property={property} eager={i < 1} />)
            : Array.from({ length: 3 }, (_, i) => <PropertyCardSkeleton key={i} variant="feature" />)}
        </div>
      )}
      <ShowMore results={results} />
    </div>
  )
}

/** Full-screen map with a swipeable strip of places, as in the phone references. */
function PhoneMap({ search, results, filterCount, onOpenFilters }: ResultsProps) {
  const { state, reload } = results
  const items = state.data?.items
  const markers = useMemo(() => toMarkers(items ?? []), [items])
  const [selectedId, setSelectedId] = useState<string | null>(null)
  const stripRef = useRef<HTMLUListElement>(null)
  const near = search.filters.near

  function selectFromMap(id: string | null) {
    setSelectedId(id)
    if (!id) return
    stripRef.current
      ?.querySelector(`[data-id="${id}"]`)
      ?.scrollIntoView({ behavior: 'smooth', inline: 'center', block: 'nearest' })
  }

  return (
    <div className="fixed inset-0 z-50 bg-[#eef0ea]" role="dialog" aria-modal="true" aria-label="Map of places">
      <MapView
        markers={markers}
        selectedId={selectedId}
        onSelect={selectFromMap}
        focus={near ? { position: near.center, label: near.label, radiusKm: near.radiusKm } : null}
        className="absolute inset-x-0 top-0 bottom-[8.75rem]"
      >
        <button
          type="button"
          onClick={() => search.setView('list')}
          className="absolute top-3 left-3 z-30 grid size-11 place-items-center rounded-sm bg-surface text-ink shadow-raised"
          aria-label="Close map"
        >
          <X className="size-5" aria-hidden />
        </button>
        <button
          type="button"
          onClick={onOpenFilters}
          className="absolute top-3 left-1/2 z-30 inline-flex h-11 -translate-x-1/2 items-center gap-2 rounded-full bg-navy-800 px-4 text-sm font-medium text-white shadow-raised"
        >
          <SlidersHorizontal className="size-4" aria-hidden />
          Filters
          <CountBubble count={filterCount} className="bg-coral-600" />
        </button>
      </MapView>

      <div className="absolute inset-x-0 bottom-0 h-[8.75rem] border-t border-line bg-page pb-safe">
        {state.status === 'error' && !items ? (
          <div className="flex h-full items-center justify-center gap-3 px-4 text-sm">
            <span className="text-muted">Couldn’t load places.</span>
            <Button size="sm" variant="outline" onClick={reload}>
              Try again
            </Button>
          </div>
        ) : items && items.length === 0 ? (
          <div className="flex h-full items-center justify-center gap-3 px-4 text-sm">
            <span className="text-muted">No places in this search.</span>
            {filterCount > 0 && (
              <Button size="sm" variant="outline" onClick={search.clearFilters}>
                Clear filters
              </Button>
            )}
          </div>
        ) : (
          <ul
            ref={stripRef}
            className="scrollbar-none flex h-full snap-x snap-mandatory gap-3 overflow-x-auto px-4 py-3"
            aria-label={resultsLabel(state.data?.total)}
          >
            {(items ?? []).map((property) => (
              <li key={property.id} data-id={property.id} className="w-[85%] max-w-sm shrink-0 snap-center">
                <PropertyMiniCard
                  property={property}
                  className={cn('h-full', property.id === selectedId && 'ring-2 ring-coral-500')}
                />
              </li>
            ))}
            {!items && <li className="w-[85%] shrink-0"><PropertyCardSkeleton variant="list" /></li>}
          </ul>
        )}
      </div>
    </div>
  )
}
