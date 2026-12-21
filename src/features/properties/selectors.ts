import { AMENITIES, labelOf, PROPERTY_TYPES } from '@/constants/property'
import type { Amenity, Property, PropertyPhoto, Room } from '@/types'

export function isRoomOpen(room: Room): boolean {
  return room.status === 'available' && room.occupied < room.capacity
}

export function openRooms(property: Property): Room[] {
  return property.rooms.filter(isRoomOpen)
}

/** Free beds or units across every open room. */
export function openSlots(property: Property): number {
  return openRooms(property).reduce((sum, room) => sum + (room.capacity - room.occupied), 0)
}

/** The lowest monthly price a renter can actually get right now. */
export function startingPrice(property: Property): number {
  const prices = openRooms(property).map((room) => room.price)
  if (prices.length === 0) prices.push(...property.rooms.map((room) => room.price))
  return prices.length > 0 ? Math.min(...prices) : property.terms.monthlyRent
}

/** True when rooms have different prices, so the UI should say "from". */
export function hasPriceRange(property: Property): boolean {
  return new Set(property.rooms.map((room) => room.price)).size > 1
}

export function primaryPhoto(property: Property): PropertyPhoto | null {
  return property.photos.find((p) => p.isPrimary) ?? property.photos[0] ?? null
}

export function propertyTypeLabel(property: Property): string {
  return labelOf(PROPERTY_TYPES, property.type)
}

/** Property-wide amenities plus those only some rooms have, without duplicates. */
export function allAmenities(property: Property): Amenity[] {
  const set = new Set<Amenity>(property.amenities)
  for (const room of property.rooms) for (const amenity of room.amenities) set.add(amenity)
  return AMENITIES.map((a) => a.value).filter((value) => set.has(value))
}

export function shortAddress(property: Property): string {
  const { barangay, city } = property.location
  return [barangay, city].filter(Boolean).join(', ')
}

export function fullAddress(property: Property): string {
  const { street, barangay, city, province } = property.location
  return [street, barangay, city, province].filter(Boolean).join(', ')
}

export function occupancy(property: Property): { occupied: number; capacity: number } {
  return property.rooms.reduce(
    (acc, room) => ({ occupied: acc.occupied + room.occupied, capacity: acc.capacity + room.capacity }),
    { occupied: 0, capacity: 0 },
  )
}
