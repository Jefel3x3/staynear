import { Search, SlidersHorizontal, UsersRound } from 'lucide-react'
import { useState, type FormEvent } from 'react'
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

export function HeaderSearch({ className }: { className?: string }) {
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
      <Search className="pointer-events-none absolute top-1/2 left-3 size-4 -translate-y-1/2 text-muted" aria-hidden />
      <input
        type="search"
        value={value}
        onChange={(e) => setDraft({ source: currentQuery, value: e.target.value })}
        placeholder="City, barangay or school"
        aria-label="Search by city, barangay, school or landmark"
        className="h-10 w-full rounded-sm border border-line-strong bg-surface pr-3 pl-9 text-sm text-ink transition-[border-color,box-shadow] duration-150 placeholder:text-muted hover:border-muted/50 focus-visible:border-navy-700 focus-visible:ring-2 focus-visible:ring-navy-700/15 focus-visible:outline-none"
      />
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
        'inline-flex h-10 items-center gap-2 rounded-sm border border-line-strong bg-surface px-3.5 text-sm font-medium hover:bg-page',
        className,
      )}
    >
      <SlidersHorizontal className="size-4" aria-hidden />
      Filters
      <CountBubble count={count} className="bg-navy-800" />
    </button>
  )
}

/** The references' "Co-Location" toggle, mapped to StayNear's shared accommodation. */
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
        'inline-flex h-10 items-center gap-1.5 rounded-sm px-2.5 text-sm font-medium text-ink transition-colors duration-150 hover:bg-page',
        pressed && 'bg-lavender text-navy-800 hover:bg-lavender-strong',
        className,
      )}
    >
      <UsersRound className="size-4 text-muted" aria-hidden />
      Shared
    </button>
  )
}
