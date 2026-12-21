import { ROUTES } from '@/constants/routes'
import { EMPTY_FILTERS } from '@/features/search/filterProperties'
import { writeFilters } from '@/features/search/urlState'
import type { Property } from '@/types'

/** Explore, narrowed to open places in the same city and (if known) within budget. */
export function similarPlacesHref(property: Pick<Property, 'location' | 'type'> | null, budget?: number | null): string {
  const params = writeFilters(new URLSearchParams(), {
    ...EMPTY_FILTERS,
    city: property?.location.city || null,
    province: property?.location.province || null,
    availableOnly: true,
    maxPrice: budget ?? null,
  })
  const search = params.toString()
  return search ? `${ROUTES.explore}?${search}` : ROUTES.explore
}
