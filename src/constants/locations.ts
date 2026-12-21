import type { GeoPoint } from '@/types'

/**
 * Cities StayNear launches in. Nothing in the search logic depends on this list:
 * it only feeds suggestions and the location pickers, so new cities can be added freely.
 */
export interface CityOption extends GeoPoint {
  city: string
  province: string
  region: string
  barangays: string[]
}

export const COUNTRY = 'Philippines'

export const CITIES: readonly CityOption[] = [
  {
    city: 'Quezon City',
    province: 'Metro Manila',
    region: 'NCR',
    lat: 14.6537,
    lng: 121.0687,
    barangays: ['UP Campus', 'Teachers Village East', 'Krus na Ligas', 'Loyola Heights', 'Cubao'],
  },
  {
    city: 'Manila',
    province: 'Metro Manila',
    region: 'NCR',
    lat: 14.6091,
    lng: 120.9893,
    barangays: ['Sampaloc', 'Malate', 'Ermita', 'Intramuros'],
  },
  {
    city: 'Makati',
    province: 'Metro Manila',
    region: 'NCR',
    lat: 14.5547,
    lng: 121.0244,
    barangays: ['Poblacion', 'Bel-Air', 'San Antonio', 'Legaspi Village'],
  },
  {
    city: 'Cebu City',
    province: 'Cebu',
    region: 'Central Visayas',
    lat: 10.3157,
    lng: 123.8854,
    barangays: ['Talamban', 'Lahug', 'Apas', 'Kamputhaw', 'Capitol Site'],
  },
  {
    city: 'Tagbilaran City',
    province: 'Bohol',
    region: 'Central Visayas',
    lat: 9.6496,
    lng: 123.8547,
    barangays: ['Cogon', 'Dampas', 'Poblacion II', 'Taloto', 'Bool'],
  },
  {
    city: 'Davao City',
    province: 'Davao del Sur',
    region: 'Davao Region',
    lat: 7.0731,
    lng: 125.6128,
    barangays: ['Matina', 'Bajada', 'Obrero', 'Buhangin'],
  },
  {
    city: 'Iloilo City',
    province: 'Iloilo',
    region: 'Western Visayas',
    lat: 10.7202,
    lng: 122.5621,
    barangays: ['Jaro', 'La Paz', 'Mandurriao', 'Molo'],
  },
  {
    city: 'Baguio',
    province: 'Benguet',
    region: 'CAR',
    lat: 16.4023,
    lng: 120.596,
    barangays: ['Session Road Area', 'Legarda-Burnham-Kisad', 'Aurora Hill', 'Camp 7'],
  },
]

export interface Landmark extends GeoPoint {
  name: string
  kind: 'school' | 'workplace' | 'landmark'
  city: string
}

/** Places renters often search near. Used for suggestions only. */
export const LANDMARKS: readonly Landmark[] = [
  { name: 'University of the Philippines Diliman', kind: 'school', city: 'Quezon City', lat: 14.6538, lng: 121.0685 },
  { name: 'Ateneo de Manila University', kind: 'school', city: 'Quezon City', lat: 14.6394, lng: 121.0781 },
  { name: 'University of Santo Tomas', kind: 'school', city: 'Manila', lat: 14.6096, lng: 120.9897 },
  { name: 'Ayala Triangle, Makati CBD', kind: 'workplace', city: 'Makati', lat: 14.5571, lng: 121.0237 },
  { name: 'University of San Carlos Talamban', kind: 'school', city: 'Cebu City', lat: 10.3527, lng: 123.9128 },
  { name: 'Cebu IT Park', kind: 'workplace', city: 'Cebu City', lat: 10.3302, lng: 123.9055 },
  { name: 'Bohol Island State University', kind: 'school', city: 'Tagbilaran City', lat: 9.6513, lng: 123.8681 },
  { name: 'Island City Mall', kind: 'landmark', city: 'Tagbilaran City', lat: 9.6438, lng: 123.8657 },
  { name: 'Ateneo de Davao University', kind: 'school', city: 'Davao City', lat: 7.0718, lng: 125.6131 },
  { name: 'University of the Philippines Visayas', kind: 'school', city: 'Iloilo City', lat: 10.7036, lng: 122.5669 },
  { name: 'Session Road', kind: 'landmark', city: 'Baguio', lat: 16.4119, lng: 120.5986 },
]

export const RADIUS_OPTIONS = [1, 3, 5, 10] as const
