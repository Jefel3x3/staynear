import type {
  Amenity,
  Furnishing,
  GenderPolicy,
  GeoPoint,
  PropertyType,
  RoomType,
} from './property'

export type SortOption = 'recommended' | 'price-asc' | 'price-desc' | 'newest' | 'distance'

export type RadiusKm = 1 | 3 | 5 | 10

export interface NearbyQuery {
  center: GeoPoint
  /** Shown in the UI: "Near University of San Carlos" */
  label: string
  radiusKm: RadiusKm
}

export interface PropertyFilters {
  /** Free text: city, municipality, province, barangay or landmark */
  query: string
  province: string | null
  city: string | null
  types: PropertyType[]
  minPrice: number | null
  maxPrice: number | null
  roomTypes: RoomType[]
  amenities: Amenity[]
  availableOnly: boolean
  furnishing: Furnishing[]
  gender: GenderPolicy | null
  near: NearbyQuery | null
}

export interface PropertySearchParams {
  filters: PropertyFilters
  sort: SortOption
  page: number
  pageSize: number
}

export interface Paginated<T> {
  items: T[]
  total: number
  page: number
  pageSize: number
  hasMore: boolean
}
