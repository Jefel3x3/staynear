import { useCallback, useMemo } from 'react'
import { useSearchParams } from 'react-router'
import type { PropertyFilters, SortOption } from '@/types'
import { EMPTY_FILTERS } from './filterProperties'
import { filtersFromParams, sortFromParams, viewFromParams, writeFilters, type ResultsView } from './urlState'

/** Reads and writes the search (filters, sort, view) in the address bar. */
export function useSearchState() {
  const [params, setParams] = useSearchParams()
  const filters = useMemo(() => filtersFromParams(params), [params])
  const sort = sortFromParams(params, filters.near !== null)
  const view = viewFromParams(params)

  const setFilters = useCallback(
    (next: PropertyFilters) => setParams((current) => writeFilters(current, next)),
    [setParams],
  )

  const patchFilters = useCallback(
    (patch: Partial<PropertyFilters>) => setParams((current) => writeFilters(current, { ...filtersFromParams(current), ...patch })),
    [setParams],
  )

  /** Clears every filter but keeps what was typed in the search box. */
  const clearFilters = useCallback(
    () => setParams((current) => writeFilters(current, { ...EMPTY_FILTERS, query: filtersFromParams(current).query })),
    [setParams],
  )

  const setSort = useCallback(
    (next: SortOption) =>
      setParams((current) => {
        const updated = new URLSearchParams(current)
        if (next === 'recommended') updated.delete('sort')
        else updated.set('sort', next)
        return updated
      }),
    [setParams],
  )

  const setView = useCallback(
    (next: ResultsView) =>
      setParams(
        (current) => {
          const updated = new URLSearchParams(current)
          if (next === 'cards') updated.delete('view')
          else updated.set('view', next)
          return updated
        },
        { replace: true },
      ),
    [setParams],
  )

  return { params, filters, sort, view, setFilters, patchFilters, clearFilters, setSort, setView }
}
