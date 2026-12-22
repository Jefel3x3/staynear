import { X } from 'lucide-react'
import { AMENITIES, FURNISHING, GENDER_POLICIES, labelOf, PROPERTY_TYPES, ROOM_TYPES } from '@/constants/property'
import type { PropertyFilters } from '@/types'
import { cn } from '@/utils/cn'
import { formatPeso } from '@/utils/format'

interface Chip {
  key: string
  label: string
  remove: (f: PropertyFilters) => PropertyFilters
}

function chipsFor(filters: PropertyFilters): Chip[] {
  const chips: Chip[] = []
  if (filters.query.trim()) chips.push({ key: 'q', label: `“${filters.query.trim()}”`, remove: (f) => ({ ...f, query: '' }) })
  if (filters.near) {
    chips.push({ key: 'near', label: `Within ${filters.near.radiusKm} km of ${filters.near.label}`, remove: (f) => ({ ...f, near: null }) })
  }
  if (filters.city) chips.push({ key: 'city', label: filters.city, remove: (f) => ({ ...f, city: null }) })
  else if (filters.province) chips.push({ key: 'province', label: filters.province, remove: (f) => ({ ...f, province: null }) })
  for (const type of filters.types) {
    chips.push({ key: `t-${type}`, label: labelOf(PROPERTY_TYPES, type), remove: (f) => ({ ...f, types: f.types.filter((t) => t !== type) }) })
  }
  if (filters.minPrice !== null || filters.maxPrice !== null) {
    const label =
      filters.minPrice !== null && filters.maxPrice !== null
        ? `${formatPeso(filters.minPrice)}–${formatPeso(filters.maxPrice)}`
        : filters.minPrice !== null
          ? `From ${formatPeso(filters.minPrice)}`
          : `Up to ${formatPeso(filters.maxPrice ?? 0)}`
    chips.push({ key: 'price', label, remove: (f) => ({ ...f, minPrice: null, maxPrice: null }) })
  }
  if (filters.availableOnly) chips.push({ key: 'avail', label: 'Free rooms only', remove: (f) => ({ ...f, availableOnly: false }) })
  for (const room of filters.roomTypes) {
    chips.push({ key: `r-${room}`, label: labelOf(ROOM_TYPES, room), remove: (f) => ({ ...f, roomTypes: f.roomTypes.filter((r) => r !== room) }) })
  }
  for (const amenity of filters.amenities) {
    chips.push({ key: `a-${amenity}`, label: labelOf(AMENITIES, amenity), remove: (f) => ({ ...f, amenities: f.amenities.filter((a) => a !== amenity) }) })
  }
  for (const furnishing of filters.furnishing) {
    chips.push({ key: `f-${furnishing}`, label: labelOf(FURNISHING, furnishing), remove: (f) => ({ ...f, furnishing: f.furnishing.filter((x) => x !== furnishing) }) })
  }
  if (filters.gender) chips.push({ key: 'gender', label: labelOf(GENDER_POLICIES, filters.gender), remove: (f) => ({ ...f, gender: null }) })
  return chips
}

/** The filters in effect, each removable on its own. */
export function ActiveFilterChips({
  filters,
  onChange,
  className,
}: {
  filters: PropertyFilters
  onChange: (f: PropertyFilters) => void
  className?: string
}) {
  const chips = chipsFor(filters)
  if (chips.length === 0) return null
  return (
    <ul className={cn('flex flex-wrap gap-2', className)} aria-label="Active filters">
      {chips.map((chip) => (
        <li key={chip.key}>
          <button
            type="button"
            onClick={() => onChange(chip.remove(filters))}
            className="inline-flex h-9 items-center gap-1.5 rounded-full border border-line-strong bg-white/60 pr-2.5 pl-3.5 text-[0.8125rem] font-semibold text-ink hover:bg-white"
            aria-label={`Remove filter: ${chip.label}`}
          >
            {chip.label}
            <X className="size-3.5" aria-hidden />
          </button>
        </li>
      ))}
    </ul>
  )
}
