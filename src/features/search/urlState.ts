/**
 * Search state lives in the URL so results can be shared, bookmarked and restored
 * with the browser's back button.
 */
import { AMENITIES, FURNISHING, GENDER_POLICIES, PROPERTY_TYPES, ROOM_TYPES } from '@/constants/property'
import { RADIUS_OPTIONS } from '@/constants/locations'
import type { PropertyFilters, RadiusKm, SortOption } from '@/types'
import { EMPTY_FILTERS } from './filterProperties'

/** cards: large photo cards (the default); compact: short rows, phone only; map: the map. */
export type ResultsView = 'cards' | 'compact' | 'map'

const SORTS: SortOption[] = ['recommended', 'price-asc', 'price-desc', 'newest', 'distance']

function listParam<T extends string>(params: URLSearchParams, key: string, allowed: readonly { value: T }[]): T[] {
  const values = params.get(key)?.split(',') ?? []
  return allowed.map((option) => option.value).filter((value) => values.includes(value))
}

function numberParam(params: URLSearchParams, key: string): number | null {
  const raw = params.get(key)
  if (raw === null || raw.trim() === '') return null
  const value = Number(raw)
  return Number.isFinite(value) && value >= 0 ? value : null
}

export function filtersFromParams(params: URLSearchParams): PropertyFilters {
  const gender = params.get('gender')
  const near = params.get('near')?.split(',').map(Number)
  const radius = Number(params.get('r'))
  const [lat, lng] = near ?? []
  return {
    ...EMPTY_FILTERS,
    query: params.get('q') ?? '',
    province: params.get('province'),
    city: params.get('city'),
    types: listParam(params, 'type', PROPERTY_TYPES),
    minPrice: numberParam(params, 'min'),
    maxPrice: numberParam(params, 'max'),
    roomTypes: listParam(params, 'room', ROOM_TYPES),
    amenities: listParam(params, 'amen', AMENITIES),
    availableOnly: params.get('avail') === '1',
    furnishing: listParam(params, 'furn', FURNISHING),
    gender: GENDER_POLICIES.find((g) => g.value === gender)?.value ?? null,
    near:
      lat !== undefined && lng !== undefined && Number.isFinite(lat) && Number.isFinite(lng)
        ? {
            center: { lat, lng },
            label: params.get('nl') ?? 'Selected location',
            radiusKm: (RADIUS_OPTIONS as readonly number[]).includes(radius) ? (radius as RadiusKm) : 3,
          }
        : null,
  }
}

/** Writes filters into the params, keeping unrelated keys (view, sort). */
export function writeFilters(params: URLSearchParams, filters: PropertyFilters): URLSearchParams {
  const next = new URLSearchParams(params)
  const set = (key: string, value: string | null) => (value ? next.set(key, value) : next.delete(key))
  set('q', filters.query.trim() || null)
  set('province', filters.province)
  set('city', filters.city)
  set('type', filters.types.join(',') || null)
  set('min', filters.minPrice !== null ? String(filters.minPrice) : null)
  set('max', filters.maxPrice !== null ? String(filters.maxPrice) : null)
  set('room', filters.roomTypes.join(',') || null)
  set('amen', filters.amenities.join(',') || null)
  set('avail', filters.availableOnly ? '1' : null)
  set('furn', filters.furnishing.join(',') || null)
  set('gender', filters.gender)
  if (filters.near) {
    next.set('near', `${filters.near.center.lat.toFixed(5)},${filters.near.center.lng.toFixed(5)}`)
    next.set('r', String(filters.near.radiusKm))
    next.set('nl', filters.near.label)
  } else {
    for (const key of ['near', 'r', 'nl']) next.delete(key)
  }
  next.delete('page')
  return next
}

export function sortFromParams(params: URLSearchParams, hasNear: boolean): SortOption {
  const sort = params.get('sort') as SortOption | null
  if (sort && SORTS.includes(sort) && (sort !== 'distance' || hasNear)) return sort
  return hasNear ? 'distance' : 'recommended'
}

export function viewFromParams(params: URLSearchParams): ResultsView {
  const view = params.get('view')
  return view === 'compact' || view === 'map' ? view : 'cards'
}
