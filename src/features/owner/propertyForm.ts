import { z } from 'zod'
import { CITIES, COUNTRY } from '@/constants/locations'
import type { Amenity, Property, PropertyDraft, PropertyPhoto, Room } from '@/types'

const AMENITY_VALUES = [
  'wifi', 'aircon', 'electric-fan', 'parking', 'kitchen', 'laundry', 'cctv',
  'private-bathroom', 'shared-bathroom', 'furnished', 'water-supply',
] as const satisfies readonly Amenity[]

const amenity = z.enum(AMENITY_VALUES)
const peso = (what: string) => z.number({ error: `Enter the ${what} in pesos.` }).int('Use whole pesos.')

/* ---------- Rooms ---------- */

export const roomSchema = z
  .object({
    id: z.string(),
    name: z.string().trim().min(1, 'Name the room, e.g. “Room 2A”.').max(40, 'Keep it under 40 characters.'),
    type: z.enum(['private', 'shared', 'bedspace', 'studio', 'whole-unit']),
    price: peso('monthly price').min(500, 'At least ₱500.').max(500_000, 'That’s above what StayNear lists.'),
    capacity: z.number({ error: 'Enter how many people fit.' }).int().min(1, 'At least 1.').max(20, 'Up to 20.'),
    occupied: z.number({ error: 'Enter how many slots are taken.' }).int().min(0, 'Can’t be negative.'),
    status: z.enum(['available', 'reserved', 'full', 'unavailable']),
    amenities: z.array(amenity),
  })
  .refine((room) => room.occupied <= room.capacity, { path: ['occupied'], message: 'Can’t be more than the capacity.' })

export type RoomValues = z.infer<typeof roomSchema>

export function emptyRoom(): Room {
  return { id: '', name: '', type: 'private', price: 5000, capacity: 1, occupied: 0, status: 'available', amenities: [] }
}

/* ---------- Property ---------- */

const photoSchema = z.object({
  id: z.string(),
  url: z.string(),
  thumbUrl: z.string().nullable(),
  alt: z.string().trim().min(3, 'Describe the photo for people who can’t see it.').max(120, 'Keep it under 120 characters.'),
  isPrimary: z.boolean(),
  credit: z.any().nullable(),
})

export const propertyFormSchema = z
  .object({
    name: z.string().trim().min(3, 'Give the place a name of at least 3 characters.').max(80, 'Keep it under 80 characters.'),
    type: z.enum(['apartment', 'boarding-house', 'dormitory', 'room-for-rent', 'studio-unit', 'shared-accommodation']),
    category: z.enum(['general', 'students', 'professionals', 'families']),
    genderPolicy: z.enum(['mixed', 'female-only', 'male-only']),
    furnishing: z.enum(['furnished', 'semi-furnished', 'unfurnished']),
    floorAreaSqm: z.number().int().min(4, 'At least 4 m².').max(2000, 'That seems too large.').nullable(),
    description: z
      .string()
      .trim()
      .min(40, 'Write at least 40 characters: what’s nearby, what’s shared, who it suits.')
      .max(2000, 'Keep it under 2,000 characters.'),

    province: z.string().min(1, 'Choose the province.'),
    city: z.string().min(1, 'Choose the city or municipality.'),
    barangay: z.string().trim().min(2, 'Enter the barangay.').max(60),
    street: z.string().trim().min(3, 'Enter the street address.').max(120),
    landmark: z.string().trim().max(80, 'Keep it under 80 characters.'),
    lat: z.number().nullable(),
    lng: z.number().nullable(),

    rooms: z.array(roomSchema).min(1, 'Add at least one room or unit.'),

    monthlyRent: peso('monthly rent').min(500, 'At least ₱500.').max(500_000, 'That’s above what StayNear lists.'),
    securityDeposit: peso('deposit').min(0, 'Can’t be negative.'),
    advancePayment: peso('advance payment').min(0, 'Can’t be negative.'),
    minimumStayMonths: z.number({ error: 'Enter the minimum stay.' }).int().min(1, 'At least 1 month.').max(24, 'Up to 24 months.'),

    amenities: z.array(amenity),
    hasCurfew: z.boolean(),
    curfewTime: z.string(),
    visitors: z.enum(['allowed', 'daytime-only', 'not-allowed']),
    pets: z.enum(['allowed', 'case-by-case', 'not-allowed']),
    smoking: z.enum(['allowed', 'outside-only', 'not-allowed']),
    otherRules: z.string().max(1000, 'Keep it under 1,000 characters.'),

    photos: z.array(photoSchema).min(1, 'Add at least one photo. Listings with 3 or more get more inquiries.').max(12),
  })
  .superRefine((values, ctx) => {
    if (values.lat === null || values.lng === null) {
      ctx.addIssue({ code: 'custom', path: ['lat'], message: 'Pin the place on the map.' })
    }
    if (values.hasCurfew && !values.curfewTime) {
      ctx.addIssue({ code: 'custom', path: ['curfewTime'], message: 'Set the curfew time.' })
    }
  })

export type PropertyFormValues = z.infer<typeof propertyFormSchema>

/** A draft only needs a name; everything else can be finished later. */
export const draftSchema = z.object({
  name: z.string().trim().min(3, 'Give the place a name of at least 3 characters.'),
})

/* ---------- Sections ---------- */

export const FORM_SECTIONS = [
  { id: 'basics', title: 'Basics', fields: ['name', 'type', 'category', 'genderPolicy', 'furnishing', 'floorAreaSqm', 'description'] },
  { id: 'location', title: 'Location', fields: ['province', 'city', 'barangay', 'street', 'landmark', 'lat', 'lng'] },
  { id: 'rooms', title: 'Rooms', fields: ['rooms'] },
  { id: 'terms', title: 'Rent and terms', fields: ['monthlyRent', 'securityDeposit', 'advancePayment', 'minimumStayMonths'] },
  { id: 'rules', title: 'Amenities and rules', fields: ['amenities', 'hasCurfew', 'curfewTime', 'visitors', 'pets', 'smoking', 'otherRules'] },
  { id: 'photos', title: 'Photos', fields: ['photos'] },
] as const satisfies readonly { id: string; title: string; fields: readonly (keyof PropertyFormValues)[] }[]

export type FormSectionId = (typeof FORM_SECTIONS)[number]['id']

/** A section is complete when its fields pass the full schema. */
export function completeSections(values: PropertyFormValues): Set<FormSectionId> {
  const result = propertyFormSchema.safeParse(values)
  const failing = new Set(result.success ? [] : result.error.issues.map((issue) => String(issue.path[0])))
  return new Set(
    FORM_SECTIONS.filter((section) => !section.fields.some((field) => failing.has(field))).map((section) => section.id),
  )
}

/* ---------- Curfew time: "22:00" <-> "10:00 PM" ---------- */

export function toDisplayTime(time: string): string {
  const [h = 0, m = 0] = time.split(':').map(Number)
  const suffix = h >= 12 ? 'PM' : 'AM'
  return `${((h + 11) % 12) + 1}:${String(m).padStart(2, '0')} ${suffix}`
}

export function fromDisplayTime(display: string | null): string {
  const match = display?.match(/^(\d{1,2}):(\d{2})\s*(AM|PM)$/i)
  if (!match) return '22:00'
  let hours = Number(match[1]) % 12
  if (match[3]?.toUpperCase() === 'PM') hours += 12
  return `${String(hours).padStart(2, '0')}:${match[2]}`
}

/* ---------- Conversions ---------- */

let tempCounter = 0
/** A local id for rooms and photos added before the listing is saved. */
export function tempId(prefix: string): string {
  tempCounter += 1
  return `tmp-${prefix}-${Date.now().toString(36)}-${tempCounter}`
}
const isTempId = (id: string) => id.startsWith('tmp-')

export function emptyPropertyValues(): PropertyFormValues {
  return {
    name: '',
    type: 'boarding-house',
    category: 'general',
    genderPolicy: 'mixed',
    furnishing: 'semi-furnished',
    floorAreaSqm: null,
    description: '',
    province: '',
    city: '',
    barangay: '',
    street: '',
    landmark: '',
    lat: null,
    lng: null,
    rooms: [],
    monthlyRent: 5000,
    securityDeposit: 5000,
    advancePayment: 5000,
    minimumStayMonths: 6,
    amenities: [],
    hasCurfew: false,
    curfewTime: '22:00',
    visitors: 'daytime-only',
    pets: 'not-allowed',
    smoking: 'not-allowed',
    otherRules: '',
    photos: [],
  }
}

export function propertyToValues(property: Property): PropertyFormValues {
  const { location, terms, rules } = property
  return {
    name: property.name,
    type: property.type,
    category: property.category,
    genderPolicy: property.genderPolicy,
    furnishing: property.furnishing,
    floorAreaSqm: property.floorAreaSqm,
    description: property.description,
    province: location.province,
    city: location.city,
    barangay: location.barangay,
    street: location.street,
    landmark: location.landmark ?? '',
    lat: location.lat,
    lng: location.lng,
    rooms: property.rooms,
    monthlyRent: terms.monthlyRent,
    securityDeposit: terms.securityDeposit,
    advancePayment: terms.advancePayment,
    minimumStayMonths: terms.minimumStayMonths,
    amenities: property.amenities,
    hasCurfew: rules.curfew !== null,
    curfewTime: fromDisplayTime(rules.curfew),
    visitors: rules.visitors,
    pets: rules.pets,
    smoking: rules.smoking,
    otherRules: rules.other.join('\n'),
    photos: property.photos,
  }
}

/** Builds what the service stores. Missing map pins fall back to the city centre for drafts. */
export function valuesToDraft(values: PropertyFormValues): PropertyDraft {
  const city = CITIES.find((c) => c.city === values.city)
  const photos: PropertyPhoto[] = values.photos.map((photo, index) => ({
    ...photo,
    alt: photo.alt.trim() || `Photo ${index + 1} of ${values.name}`,
    isPrimary: index === 0,
  }))
  return {
    name: values.name.trim(),
    type: values.type,
    category: values.category,
    description: values.description.trim(),
    location: {
      country: COUNTRY,
      region: city?.region ?? '',
      province: values.province,
      city: values.city,
      barangay: values.barangay.trim(),
      street: values.street.trim(),
      landmark: values.landmark.trim() || null,
      lat: values.lat ?? city?.lat ?? 0,
      lng: values.lng ?? city?.lng ?? 0,
    },
    terms: {
      monthlyRent: values.monthlyRent,
      securityDeposit: values.securityDeposit,
      advancePayment: values.advancePayment,
      minimumStayMonths: values.minimumStayMonths,
    },
    // Rooms added in the editor carry a temporary id until the service assigns one.
    rooms: values.rooms.map((room) => (isTempId(room.id) ? { ...room, id: '' } : room)),
    amenities: values.amenities,
    rules: {
      curfew: values.hasCurfew ? toDisplayTime(values.curfewTime) : null,
      visitors: values.visitors,
      pets: values.pets,
      smoking: values.smoking,
      other: values.otherRules
        .split('\n')
        .map((line) => line.trim())
        .filter(Boolean),
    },
    photos,
    floorAreaSqm: values.floorAreaSqm,
    genderPolicy: values.genderPolicy,
    furnishing: values.furnishing,
  }
}
