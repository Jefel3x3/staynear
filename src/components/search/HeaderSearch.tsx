import { Search, SlidersHorizontal, UsersRound } from 'lucide-react'
import { useState, type FormEvent, type ReactNode } from 'react'
import { useLocation, useNavigate, useSearchParams } from 'react-router'
import { CountBubble } from '@/components/ui/misc'
import { ROUTES } from '@/constants/routes'
import { countActiveFilters } from '@/features/search/filterProperties'
import { filtersFromParams, writeFilters } from '@/features/search/urlState'
import { useUi } from '@/stores/ui'
import { cn } from '@/utils/cn'

const SEARCH_PATHS: string[] = [ROUTES.explore, ROUTES.map]

/** Keeps the search state when already searching, otherwise starts a fresh one on Explore. */
function useSearchTarget() {
  const { pathname } = useLocation()
  const [params] = useSearchParams()
  const onSearchPage = SEARCH_PATHS.includes(pathname)
  return {
    onSearchPage,
    pathname: onSearchPage ? pathname : ROUTES.explore,
    params: onSearchPage ? params : new URLSearchParams(),
  }
}

/** `trailing` sits inside the field on the right, such as the phone's filter button. */
export function HeaderSearch({ className, trailing }: { className?: string; trailing?: ReactNode }) {
  const navigate = useNavigate()
  const target = useSearchTarget()
  const currentQuery = target.onSearchPage ? (target.params.get('q') ?? '') : ''
  // Re-seed the field whenever the URL's query changes (back button, cleared filters).
  const [draft, setDraft] = useState({ source: currentQuery, value: currentQuery })
  const value = draft.source === currentQuery ? draft.value : currentQuery

  function submit(event: FormEvent) {
    event.preventDefault()
    const filters = { ...filtersFromParams(target.params), query: value }
    navigate({ pathname: target.pathname, search: writeFilters(target.params, filters).toString() })
  }

  return (
    <form role="search" onSubmit={submit} className={cn('relative', className)}>
      <Search className="pointer-events-none absolute top-1/2 left-4 size-[18px] -translate-y-1/2 text-ink" strokeWidth={1.75} aria-hidden />
      <input
        type="search"
        value={value}
        onChange={(e) => setDraft({ source: currentQuery, value: e.target.value })}
        placeholder="City, barangay or school"
        aria-label="Search by city, barangay, school or landmark"
        className={cn(
          'frost h-12 w-full rounded-full pl-11 text-[0.9375rem] text-ink shadow-card transition-[background-color,box-shadow] duration-150 placeholder:text-muted hover:bg-white/85 focus-visible:bg-white focus-visible:ring-2 focus-visible:ring-charcoal/20 focus-visible:outline-none',
          trailing ? 'pr-14' : 'pr-4',
        )}
      />
      {trailing && <div className="absolute top-1/2 right-1.5 -translate-y-1/2">{trailing}</div>}
    </form>
  )
}

export function FiltersButton({ className }: { className?: string }) {
  const navigate = useNavigate()
  const target = useSearchTarget()
  const setFiltersOpen = useUi((s) => s.setFiltersOpen)
  const count = target.onSearchPage ? countActiveFilters(filtersFromParams(target.params)) : 0

  return (
    <button
      type="button"
      onClick={() => {
        if (!target.onSearchPage) navigate(ROUTES.explore)
        setFiltersOpen(true)
      }}
      className={cn(
        'frost inline-flex h-12 items-center gap-2 rounded-full px-4 text-sm font-semibold shadow-card hover:bg-white',
        className,
      )}
    >
      <SlidersHorizontal className="size-4" aria-hidden />
      Filters
      <CountBubble count={count} className="bg-charcoal" />
    </button>
  )
}

/** Shows only shared accommodation (the earlier references' "Co-Location" toggle). */
export function SharedToggle({ className }: { className?: string }) {
  const navigate = useNavigate()
  const target = useSearchTarget()
  const filters = filtersFromParams(target.params)
  const pressed = target.onSearchPage && filters.types.includes('shared-accommodation')

  function toggle() {
    const types = pressed
      ? filters.types.filter((t) => t !== 'shared-accommodation')
      : [...filters.types, 'shared-accommodation' as const]
    navigate({ pathname: target.pathname, search: writeFilters(target.params, { ...filters, types }).toString() })
  }

  return (
    <button
      type="button"
      aria-pressed={pressed}
      onClick={toggle}
      title="Show only shared places"
      className={cn(
        'inline-flex h-12 items-center gap-1.5 rounded-full px-4 text-sm font-semibold text-ink transition-colors duration-150 hover:bg-white/60',
        pressed && 'bg-charcoal text-white hover:bg-charcoal-strong',
        className,
      )}
    >
      <UsersRound className={cn('size-4', !pressed && 'text-muted')} aria-hidden />
      Shared
    </button>
  )
}
