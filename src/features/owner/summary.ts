import { propertyFormSchema, propertyToValues } from '@/features/owner/propertyForm'
import type { ListingStatus, Property } from '@/types'

/** Every section passes the full schema, so the listing can go to review as is. */
export function isReadyToSubmit(property: Property): boolean {
  return propertyFormSchema.safeParse(propertyToValues(property)).success
}

export interface Occupancy {
  occupied: number
  capacity: number
  availableRooms: number
}

export function occupancyOf(properties: Property | Property[]): Occupancy {
  const rooms = (Array.isArray(properties) ? properties : [properties]).flatMap((p) => p.rooms)
  return {
    occupied: rooms.reduce((sum, r) => sum + r.occupied, 0),
    capacity: rooms.reduce((sum, r) => sum + r.capacity, 0),
    availableRooms: rooms.filter((r) => r.status === 'available').length,
  }
}

/** Filter tabs on "My properties", in the order owners act on them. */
export const OWNER_LISTING_FILTERS: readonly { value: ListingStatus | 'all'; label: string }[] = [
  { value: 'all', label: 'All' },
  { value: 'active', label: 'Live' },
  { value: 'pending', label: 'In review' },
  { value: 'draft', label: 'Drafts' },
  { value: 'rejected', label: 'Needs changes' },
  { value: 'archived', label: 'Taken down' },
]
