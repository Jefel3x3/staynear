import {
  AirVent,
  Bath,
  BedSingle,
  Building,
  Car,
  Cctv,
  CookingPot,
  DoorOpen,
  Droplets,
  Fan,
  House,
  School,
  ShowerHead,
  Sofa,
  Users,
  WashingMachine,
  Wifi,
  type LucideIcon,
} from 'lucide-react'
import type { Amenity, PropertyType } from '@/types'

export const AMENITY_ICONS: Record<Amenity, LucideIcon> = {
  wifi: Wifi,
  aircon: AirVent,
  'electric-fan': Fan,
  parking: Car,
  kitchen: CookingPot,
  laundry: WashingMachine,
  cctv: Cctv,
  'private-bathroom': Bath,
  'shared-bathroom': ShowerHead,
  furnished: Sofa,
  'water-supply': Droplets,
}

export const PROPERTY_TYPE_ICONS: Record<PropertyType, LucideIcon> = {
  apartment: Building,
  'boarding-house': House,
  dormitory: School,
  'room-for-rent': DoorOpen,
  'studio-unit': BedSingle,
  'shared-accommodation': Users,
}
