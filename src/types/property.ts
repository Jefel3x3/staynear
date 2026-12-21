import type { ISODateString, VerificationStatus } from './user'

export type PropertyType =
  | 'apartment'
  | 'boarding-house'
  | 'dormitory'
  | 'room-for-rent'
  | 'studio-unit'
  | 'shared-accommodation'

/** Who the place is mainly for. */
export type PropertyCategory = 'general' | 'students' | 'professionals' | 'families'

export type GenderPolicy = 'mixed' | 'female-only' | 'male-only'

export type Furnishing = 'furnished' | 'semi-furnished' | 'unfurnished'

export type ListingStatus = 'draft' | 'pending' | 'active' | 'rejected' | 'archived'

export type Amenity =
  | 'wifi'
  | 'aircon'
  | 'electric-fan'
  | 'parking'
  | 'kitchen'
  | 'laundry'
  | 'cctv'
  | 'private-bathroom'
  | 'shared-bathroom'
  | 'furnished'
  | 'water-supply'

export type RoomType = 'private' | 'shared' | 'bedspace' | 'studio' | 'whole-unit'

export type RoomStatus = 'available' | 'reserved' | 'full' | 'unavailable'

export interface GeoPoint {
  lat: number
  lng: number
}

export interface PropertyLocation extends GeoPoint {
  country: string
  region: string
  province: string
  city: string
  barangay: string
  street: string
  /** Optional nearby landmark shown to renters: "5 min walk to USC Talamban" */
  landmark: string | null
}

export interface RentalTerms {
  monthlyRent: number
  /** Amount in PHP */
  securityDeposit: number
  /** Amount in PHP */
  advancePayment: number
  minimumStayMonths: number
}

export type VisitorsPolicy = 'allowed' | 'daytime-only' | 'not-allowed'
export type PetsPolicy = 'allowed' | 'case-by-case' | 'not-allowed'
export type SmokingPolicy = 'allowed' | 'outside-only' | 'not-allowed'

export interface HouseRules {
  /** "10:00 PM", or null when there is no curfew */
  curfew: string | null
  visitors: VisitorsPolicy
  pets: PetsPolicy
  smoking: SmokingPolicy
  other: string[]
}

export interface PhotoCreditInfo {
  author: string
  license: string
  licenseUrl: string
  source: string
}

export interface PropertyPhoto {
  id: string
  /** Full-size image (about 1280px wide) */
  url: string
  /** Smaller copy for cards and thumbnails; falls back to `url` */
  thumbUrl: string | null
  alt: string
  isPrimary: boolean
  /** Required for licensed stock photos; null for photos owners upload themselves */
  credit: PhotoCreditInfo | null
}

export interface Room {
  id: string
  name: string
  type: RoomType
  /** Monthly price in PHP, per person for bedspace and shared rooms */
  price: number
  capacity: number
  occupied: number
  status: RoomStatus
  amenities: Amenity[]
}

export interface Property {
  id: string
  ownerId: string
  name: string
  type: PropertyType
  category: PropertyCategory
  description: string
  location: PropertyLocation
  terms: RentalTerms
  rooms: Room[]
  amenities: Amenity[]
  rules: HouseRules
  photos: PropertyPhoto[]
  floorAreaSqm: number | null
  genderPolicy: GenderPolicy
  furnishing: Furnishing
  status: ListingStatus
  verificationStatus: VerificationStatus
  rejectionReason: string | null
  reportCount: number
  viewCount: number
  createdAt: ISODateString
  updatedAt: ISODateString
}

/** What an owner submits when creating or editing a listing. */
export type PropertyDraft = Omit<
  Property,
  | 'id'
  | 'ownerId'
  | 'status'
  | 'verificationStatus'
  | 'rejectionReason'
  | 'reportCount'
  | 'viewCount'
  | 'createdAt'
  | 'updatedAt'
>
