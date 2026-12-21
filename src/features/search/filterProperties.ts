import { allAmenities, isRoomOpen, startingPrice } from '@/features/properties/selectors'
import type { Property, PropertyFilters, SortOption } from '@/types'
import { distanceKm } from '@/utils/geo'

export const EMPTY_FILTERS: PropertyFilters = {
  query: '',
  province: null,
  city: null,
  types: [],
  minPrice: null,
  maxPrice: null,
  roomTypes: [],
  amenities: [],
  availableOnly: false,
  furnishing: [],
  gender: null,
  near: null,
}

const normalize = (text: string) =>
  text
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')

function searchableText(property: Property): string {
  const { name, location } = property
  return normalize(
    [name, location.street, location.barangay, location.city, location.province, location.region, location.landmark ?? '']
      .join(' '),
  )
}

export function matchesFilters(property: Property, filters: PropertyFilters): boolean {
  const query = normalize(filters.query.trim())
  if (query) {
    const haystack = searchableText(property)
    if (!query.split(/\s+/).every((token) => haystack.includes(token))) return false
  }
  if (filters.province && property.location.province !== filters.province) return false
  if (filters.city && property.location.city !== filters.city) return false
  if (filters.types.length > 0 && !filters.types.includes(property.type)) return false

  const price = startingPrice(property)
  if (filters.minPrice !== null && price < filters.minPrice) return false
  if (filters.maxPrice !== null && price > filters.maxPrice) return false

  if (filters.roomTypes.length > 0 && !property.rooms.some((room) => filters.roomTypes.includes(room.type))) {
    return false
  }
  if (filters.amenities.length > 0) {
    const available = new Set(allAmenities(property))
    if (!filters.amenities.every((amenity) => available.has(amenity))) return false
  }
  if (filters.availableOnly && !property.rooms.some(isRoomOpen)) return false
  if (filters.furnishing.length > 0 && !filters.furnishing.includes(property.furnishing)) return false
  if (filters.gender && property.genderPolicy !== filters.gender) return false
  if (filters.near && distanceKm(filters.near.center, property.location) > filters.near.radiusKm) return false
  return true
}

export function sortProperties(properties: Property[], sort: SortOption, filters: PropertyFilters): Property[] {
  const sorted = [...properties]
  const center = filters.near?.center
  switch (sort) {
    case 'price-asc':
      return sorted.sort((a, b) => startingPrice(a) - startingPrice(b))
    case 'price-desc':
      return sorted.sort((a, b) => startingPrice(b) - startingPrice(a))
    case 'newest':
      return sorted.sort((a, b) => b.createdAt.localeCompare(a.createdAt))
    case 'distance':
      if (center) return sorted.sort((a, b) => distanceKm(center, a.location) - distanceKm(center, b.location))
      return sorted
    case 'recommended':
      // Verified first, then places with open rooms, then the most viewed.
      return sorted.sort(
        (a, b) =>
          Number(b.verificationStatus === 'verified') - Number(a.verificationStatus === 'verified') ||
          Number(b.rooms.some(isRoomOpen)) - Number(a.rooms.some(isRoomOpen)) ||
          b.viewCount - a.viewCount,
      )
  }
}

/** Number of filters the person has set, for the "Filters (3)" badge. Ignores the text query. */
export function countActiveFilters(filters: PropertyFilters): number {
  return (
    (filters.province ? 1 : 0) +
    (filters.city ? 1 : 0) +
    filters.types.length +
    (filters.minPrice !== null ? 1 : 0) +
    (filters.maxPrice !== null ? 1 : 0) +
    filters.roomTypes.length +
    filters.amenities.length +
    (filters.availableOnly ? 1 : 0) +
    filters.furnishing.length +
    (filters.gender ? 1 : 0) +
    (filters.near ? 1 : 0)
  )
}
