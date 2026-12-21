import { BadgeCheck, MapPin } from 'lucide-react'
import { Badge } from '@/components/ui/misc'
import { AMENITIES, labelOf } from '@/constants/property'
import {
  allAmenities,
  hasPriceRange,
  openRooms,
  propertyTypeLabel,
  shortAddress,
  startingPrice,
} from '@/features/properties/selectors'
import type { Property } from '@/types'
import { cn } from '@/utils/cn'
import { formatPeso, pluralize } from '@/utils/format'

/** "BOARDING HOUSE • 2 ROOMS OPEN • 24 m²" — the uppercase navy line from the references. */
export function PropertyMeta({ property, className }: { property: Property; className?: string }) {
  const open = openRooms(property).length
  const parts = [
    propertyTypeLabel(property),
    open > 0 ? `${pluralize(open, 'room')} open` : 'Full',
    property.floorAreaSqm ? `${property.floorAreaSqm} m²` : null,
  ].filter(Boolean)
  return (
    <p className={cn('meta-label flex flex-wrap items-center gap-x-1.5', className)}>
      {parts.map((part, index) => (
        <span key={part} className="inline-flex items-center gap-1.5">
          {index > 0 && <span aria-hidden className="size-[3px] rounded-full bg-navy-800/40" />}
          <span className={cn(part === 'Full' && 'text-coral-700')}>{part}</span>
        </span>
      ))}
    </p>
  )
}

/** "₱3,500 /mo", with "from" when rooms are priced differently. */
export function Price({
  property,
  className,
  size = 'md',
  tone = 'ink',
}: {
  property: Property
  className?: string
  size?: 'sm' | 'md' | 'lg'
  /** navy matches the blue prices in the phone list view */
  tone?: 'ink' | 'navy'
}) {
  return (
    <p className={cn('whitespace-nowrap text-ink', className)}>
      {hasPriceRange(property) && <span className="mr-1 text-xs text-muted">from</span>}
      <span
        className={cn(
          'font-semibold tabular-nums',
          tone === 'navy' && 'text-navy-800',
          size === 'sm' && 'text-sm',
          size === 'md' && 'text-[0.9375rem]',
          size === 'lg' && 'text-2xl tracking-tight md:text-[1.75rem]',
        )}
      >
        {formatPeso(startingPrice(property))}
      </span>
      <span className={cn('text-muted', size === 'lg' ? 'ml-1 text-base' : 'ml-0.5 text-xs')}>/mo</span>
    </p>
  )
}

export function LocationLine({ property, className }: { property: Property; className?: string }) {
  return (
    <p className={cn('flex min-w-0 items-center gap-1 text-[0.8125rem] text-muted', className)}>
      <MapPin className="size-3.5 shrink-0" aria-hidden />
      <span className="truncate">{shortAddress(property)}</span>
    </p>
  )
}

/** "Wi-Fi · Aircon · Laundry" — the references' "Features" line. */
export function AmenitySummary({ property, max = 3, className }: { property: Property; max?: number; className?: string }) {
  const amenities = allAmenities(property)
  if (amenities.length === 0) return null
  const shown = amenities.slice(0, max).map((a) => labelOf(AMENITIES, a))
  const more = amenities.length - shown.length
  return (
    <p className={cn('truncate text-xs text-muted', className)}>
      {shown.join(' · ')}
      {more > 0 && ` · +${more}`}
    </p>
  )
}

export function VerifiedBadge({ className, label = 'Verified' }: { className?: string; label?: string }) {
  return (
    <Badge tone="navy" className={className} title="StayNear checked the documents for this listing">
      <BadgeCheck aria-hidden />
      {label}
    </Badge>
  )
}

/** Small overlay badge for photos. */
export function VerifiedPhotoBadge({ className }: { className?: string }) {
  return (
    <span
      className={cn(
        'inline-flex items-center gap-1 rounded-xs bg-white/95 px-1.5 py-0.5 text-[0.6875rem] font-semibold text-navy-800 shadow-card',
        className,
      )}
    >
      <BadgeCheck className="size-3.5" aria-hidden />
      Verified
    </span>
  )
}
