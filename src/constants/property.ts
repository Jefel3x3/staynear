import type {
  Amenity,
  Furnishing,
  GenderPolicy,
  ListingStatus,
  PetsPolicy,
  PropertyCategory,
  PropertyType,
  RoomStatus,
  RoomType,
  SmokingPolicy,
  VisitorsPolicy,
} from '@/types'

export const PROPERTY_TYPES: readonly { value: PropertyType; label: string; plural: string }[] = [
  { value: 'apartment', label: 'Apartment', plural: 'Apartments' },
  { value: 'boarding-house', label: 'Boarding House', plural: 'Boarding houses' },
  { value: 'dormitory', label: 'Dormitory', plural: 'Dormitories' },
  { value: 'room-for-rent', label: 'Room for Rent', plural: 'Rooms for rent' },
  { value: 'studio-unit', label: 'Studio Unit', plural: 'Studio units' },
  { value: 'shared-accommodation', label: 'Shared Accommodation', plural: 'Shared places' },
]

export const PROPERTY_CATEGORIES: readonly { value: PropertyCategory; label: string }[] = [
  { value: 'general', label: 'Anyone' },
  { value: 'students', label: 'Students' },
  { value: 'professionals', label: 'Working professionals' },
  { value: 'families', label: 'Families' },
]

export const AMENITIES: readonly { value: Amenity; label: string }[] = [
  { value: 'wifi', label: 'Wi-Fi' },
  { value: 'aircon', label: 'Air conditioning' },
  { value: 'electric-fan', label: 'Electric fan' },
  { value: 'parking', label: 'Parking' },
  { value: 'kitchen', label: 'Kitchen' },
  { value: 'laundry', label: 'Laundry' },
  { value: 'cctv', label: 'CCTV' },
  { value: 'private-bathroom', label: 'Private bathroom' },
  { value: 'shared-bathroom', label: 'Shared bathroom' },
  { value: 'furnished', label: 'Furnished' },
  { value: 'water-supply', label: '24/7 water' },
]

export const ROOM_TYPES: readonly { value: RoomType; label: string }[] = [
  { value: 'private', label: 'Private room' },
  { value: 'shared', label: 'Shared room' },
  { value: 'bedspace', label: 'Bedspace' },
  { value: 'studio', label: 'Studio' },
  { value: 'whole-unit', label: 'Whole unit' },
]

export const ROOM_STATUSES: readonly { value: RoomStatus; label: string }[] = [
  { value: 'available', label: 'Available' },
  { value: 'reserved', label: 'Reserved' },
  { value: 'full', label: 'Full' },
  { value: 'unavailable', label: 'Not available' },
]

export const FURNISHING: readonly { value: Furnishing; label: string }[] = [
  { value: 'furnished', label: 'Furnished' },
  { value: 'semi-furnished', label: 'Semi-furnished' },
  { value: 'unfurnished', label: 'Unfurnished' },
]

export const GENDER_POLICIES: readonly { value: GenderPolicy; label: string }[] = [
  { value: 'mixed', label: 'Mixed' },
  { value: 'female-only', label: 'Female only' },
  { value: 'male-only', label: 'Male only' },
]

export const VISITORS_POLICIES: readonly { value: VisitorsPolicy; label: string }[] = [
  { value: 'allowed', label: 'Visitors allowed' },
  { value: 'daytime-only', label: 'Daytime visits only' },
  { value: 'not-allowed', label: 'No visitors' },
]

export const PETS_POLICIES: readonly { value: PetsPolicy; label: string }[] = [
  { value: 'allowed', label: 'Pets allowed' },
  { value: 'case-by-case', label: 'Ask the owner' },
  { value: 'not-allowed', label: 'No pets' },
]

export const SMOKING_POLICIES: readonly { value: SmokingPolicy; label: string }[] = [
  { value: 'allowed', label: 'Smoking allowed' },
  { value: 'outside-only', label: 'Outside only' },
  { value: 'not-allowed', label: 'No smoking' },
]

export const LISTING_STATUSES: readonly { value: ListingStatus; label: string }[] = [
  { value: 'draft', label: 'Draft' },
  { value: 'pending', label: 'Pending review' },
  { value: 'active', label: 'Active' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'archived', label: 'Archived' },
]

/** Finds the label for a value in one of the option lists above. */
export function labelOf<T extends string>(
  options: readonly { value: T; label: string }[],
  value: T,
): string {
  return options.find((option) => option.value === value)?.label ?? value
}
