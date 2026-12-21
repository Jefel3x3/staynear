import { useState } from 'react'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import type { PropertyFilters, SortOption } from '@/types'

export const PAGE_SIZE = 12

/**
 * Loads search results with "Show more" paging. The page count resets whenever
 * the filters or sort change.
 */
export function usePropertySearch(filters: PropertyFilters, sort: SortOption, pageSize = PAGE_SIZE) {
  const key = JSON.stringify([filters, sort])
  const [paging, setPaging] = useState({ key, pages: 1 })
  const pages = paging.key === key ? paging.pages : 1

  const { state, reload } = useAsync(
    () => services.properties.search({ filters, sort, page: 1, pageSize: pageSize * pages }),
    [key, pages, pageSize],
  )

  return {
    state,
    reload,
    /** True while more results are being fetched, with earlier ones still shown */
    loadingMore: state.status === 'loading' && pages > 1,
    showMore: () => setPaging({ key, pages: pages + 1 }),
  }
}
