import { BadgeCheck, Clock, Dog, MapPin, Star, UsersRound, Wind } from 'lucide-react'
import type { ReactNode } from 'react'
import { MapView } from '@/components/map/MapView'
import { Button } from '@/components/ui/button'
import { Avatar, Badge, Skeleton } from '@/components/ui/misc'
import {
  AMENITIES,
  FURNISHING,
  GENDER_POLICIES,
  labelOf,
  PETS_POLICIES,
  PROPERTY_CATEGORIES,
  ROOM_STATUSES,
  ROOM_TYPES,
  SMOKING_POLICIES,
  VISITORS_POLICIES,
} from '@/constants/property'
import { allAmenities, fullAddress, isRoomOpen, openSlots, propertyTypeLabel, startingPrice } from '@/features/properties/selectors'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import type { Property, PublicOwner, Room, RoomStatus } from '@/types'
import { cn } from '@/utils/cn'
import { formatDate, formatPeso, formatPesoCompact, pluralize } from '@/utils/format'
import { AMENITY_ICONS } from './icons'

export function Section({ title, children, className, id }: { title: string; children: ReactNode; className?: string; id?: string }) {
  return (
    <section id={id} className={cn('border-t border-line py-6 first:border-t-0 first:pt-0', className)} aria-labelledby={id ? `${id}-title` : undefined}>
      <h2 id={id ? `${id}-title` : undefined} className="mb-4 text-lg font-semibold tracking-tight text-ink">
        {title}
      </h2>
      {children}
    </section>
  )
}

/* ---------- Key facts ---------- */

export function DetailsTable({ property }: { property: Property }) {
  const { terms } = property
  const rows: [string, ReactNode][] = [
    ['Type', propertyTypeLabel(property)],
    ['Best for', labelOf(PROPERTY_CATEGORIES, property.category)],
    ['Who can stay', labelOf(GENDER_POLICIES, property.genderPolicy)],
    ['Furnishing', labelOf(FURNISHING, property.furnishing)],
    ['Floor area', property.floorAreaSqm ? `${property.floorAreaSqm} m²` : 'Not given'],
    ['Rent', `${formatPeso(startingPrice(property))} /mo${property.rooms.length > 1 ? ' and up' : ''}`],
    ['Security deposit', terms.securityDeposit > 0 ? formatPeso(terms.securityDeposit) : 'None'],
    ['Advance payment', terms.advancePayment > 0 ? formatPeso(terms.advancePayment) : 'None'],
    ['Minimum stay', pluralize(terms.minimumStayMonths, 'month')],
    ['Open now', openSlots(property) > 0 ? pluralize(openSlots(property), 'slot') : 'Full'],
  ]
  return (
    <dl className="grid overflow-hidden rounded-sm border border-line sm:grid-cols-2">
      {rows.map(([label, value]) => (
        <div key={label} className="flex justify-between gap-4 border-b border-line px-4 py-2.5 text-sm last:border-b-0 sm:[&:nth-last-child(2)]:border-b-0 sm:odd:border-r">
          <dt className="text-muted">{label}</dt>
          <dd className="text-right font-medium text-ink">{value}</dd>
        </div>
      ))}
    </dl>
  )
}

/* ---------- Rooms ---------- */

const ROOM_STATUS_TONE: Record<RoomStatus, 'success' | 'warning' | 'neutral' | 'danger'> = {
  available: 'success',
  reserved: 'warning',
  full: 'neutral',
  unavailable: 'neutral',
}

function RoomRow({ room, onInquire }: { room: Room; onInquire?: (roomId: string) => void }) {
  const open = isRoomOpen(room)
  const status = open ? 'available' : room.status === 'available' ? 'full' : room.status
  return (
    <li className="flex flex-col gap-3 rounded-sm border border-line p-4 sm:flex-row sm:items-center">
      <div className="min-w-0 flex-1">
        <div className="flex flex-wrap items-center gap-2">
          <h3 className="font-medium text-ink">{room.name}</h3>
          <Badge tone={ROOM_STATUS_TONE[status]}>{labelOf(ROOM_STATUSES, status)}</Badge>
        </div>
        <p className="mt-0.5 text-sm text-muted">
          {labelOf(ROOM_TYPES, room.type)} · {room.occupied} of {pluralize(room.capacity, room.type === 'bedspace' || room.type === 'shared' ? 'bed' : 'person', room.type === 'bedspace' || room.type === 'shared' ? 'beds' : 'people')} taken
        </p>
        {room.amenities.length > 0 && (
          <p className="mt-1 text-xs text-muted">{room.amenities.map((a) => labelOf(AMENITIES, a)).join(' · ')}</p>
        )}
      </div>
      <div className="flex flex-wrap items-center justify-between gap-x-4 gap-y-2 sm:flex-col sm:items-end sm:gap-1.5">
        <p className="whitespace-nowrap">
          <span className="font-semibold tabular-nums">{formatPeso(room.price)}</span>
          <span className="ml-0.5 text-xs text-muted">/mo{room.type === 'bedspace' || room.type === 'shared' ? ' per person' : ''}</span>
        </p>
        {onInquire && open && (
          <Button size="sm" variant="soft" onClick={() => onInquire(room.id)}>
            Inquire about this room
          </Button>
        )}
      </div>
    </li>
  )
}

export function RoomsSection({ property, onInquire }: { property: Property; onInquire?: (roomId: string) => void }) {
  if (property.rooms.length === 0) return <p className="text-sm text-muted">The owner hasn’t added rooms yet.</p>
  return (
    <ul className="flex flex-col gap-3">
      {property.rooms.map((room) => (
        <RoomRow key={room.id} room={room} onInquire={onInquire} />
      ))}
    </ul>
  )
}

/* ---------- Amenities & rules ---------- */

export function AmenitiesGrid({ property }: { property: Property }) {
  const amenities = allAmenities(property)
  if (amenities.length === 0) return <p className="text-sm text-muted">No amenities listed.</p>
  const partial = new Set(amenities.filter((a) => !property.amenities.includes(a)))
  return (
    <ul className="grid grid-cols-2 gap-x-6 gap-y-3 sm:grid-cols-3">
      {amenities.map((amenity) => {
        const Icon = AMENITY_ICONS[amenity]
        return (
          <li key={amenity} className="flex items-center gap-2.5 text-sm text-ink">
            <Icon className="size-5 shrink-0 text-navy-700" strokeWidth={1.6} aria-hidden />
            <span>
              {labelOf(AMENITIES, amenity)}
              {partial.has(amenity) && <span className="block text-xs text-muted">Some rooms</span>}
            </span>
          </li>
        )
      })}
    </ul>
  )
}

export function HouseRules({ property }: { property: Property }) {
  const { rules } = property
  const items = [
    { icon: Clock, label: rules.curfew ? `Curfew at ${rules.curfew}` : 'No curfew' },
    { icon: UsersRound, label: labelOf(VISITORS_POLICIES, rules.visitors) },
    { icon: Dog, label: labelOf(PETS_POLICIES, rules.pets) },
    { icon: Wind, label: labelOf(SMOKING_POLICIES, rules.smoking) },
  ]
  return (
    <>
      <ul className="grid gap-3 sm:grid-cols-2">
        {items.map((item) => (
          <li key={item.label} className="flex items-center gap-2.5 text-sm">
            <item.icon className="size-5 shrink-0 text-navy-700" strokeWidth={1.6} aria-hidden />
            {item.label}
          </li>
        ))}
      </ul>
      {rules.other.length > 0 && (
        <ul className="mt-4 list-disc space-y-1 pl-5 text-sm text-ink-soft">
          {rules.other.map((rule) => (
            <li key={rule}>{rule}</li>
          ))}
        </ul>
      )}
    </>
  )
}

export function Description({ property }: { property: Property }) {
  return (
    <div className="space-y-3 text-[0.9375rem] leading-relaxed text-ink-soft">
      {property.description.split(/\n{2,}/).map((paragraph) => (
        <p key={paragraph.slice(0, 40)}>{paragraph}</p>
      ))}
    </div>
  )
}

/* ---------- Location ---------- */

export function LocationSection({ property }: { property: Property }) {
  const { location } = property
  return (
    <>
      <p className="flex items-start gap-2 text-sm text-ink">
        <MapPin className="mt-0.5 size-4 shrink-0 text-navy-700" aria-hidden />
        {fullAddress(property)}
      </p>
      {location.landmark && <p className="mt-1 pl-6 text-sm text-muted">{location.landmark}</p>}
      <MapView
        markers={[
          {
            id: property.id,
            position: { lat: location.lat, lng: location.lng },
            label: formatPesoCompact(startingPrice(property)),
            ariaLabel: property.name,
          },
        ]}
        selectedId={property.id}
        className="mt-4 h-64 rounded-sm border border-line md:h-80"
      />
    </>
  )
}

/* ---------- Owner ---------- */

export function OwnerSummary({ owner }: { owner: PublicOwner | null | undefined }) {
  if (owner === undefined) {
    return (
      <div className="flex items-center gap-3">
        <Skeleton className="size-12 rounded-full" />
        <div className="flex-1 space-y-2">
          <Skeleton className="h-4 w-1/2" />
          <Skeleton className="h-3 w-2/3" />
        </div>
      </div>
    )
  }
  if (owner === null) return <p className="text-sm text-muted">Owner details aren’t available.</p>
  return (
    <div className="flex items-center gap-3">
      <Avatar name={owner.fullName} src={owner.avatarUrl} size={48} />
      <div className="min-w-0">
        <p className="flex items-center gap-1.5 font-medium text-ink">
          <span className="truncate">{owner.fullName}</span>
          {owner.verified && <BadgeCheck className="size-4 shrink-0 text-navy-700" aria-label="Verified owner" />}
        </p>
        <p className="text-xs text-muted">
          {owner.verified ? 'Verified owner' : 'Owner'} · On StayNear since {formatDate(owner.memberSince)}
        </p>
        {owner.responseTime && <p className="text-xs text-muted">{owner.responseTime}</p>}
      </div>
    </div>
  )
}

/* ---------- Reviews ---------- */

function Stars({ rating }: { rating: number }) {
  return (
    <span className="inline-flex" aria-label={`${rating} out of 5`}>
      {Array.from({ length: 5 }, (_, i) => (
        <Star key={i} className={cn('size-3.5', i < rating ? 'fill-coral-500 text-coral-500' : 'text-line-strong')} aria-hidden />
      ))}
    </span>
  )
}

export function ReviewsSection({ propertyId }: { propertyId: string }) {
  const { state, reload } = useAsync(async () => {
    const reviews = await services.reviews.listForProperty(propertyId)
    const names = await services.users.getDisplayNames([...new Set(reviews.map((r) => r.authorId))])
    return { reviews, names }
  }, [propertyId])

  if (state.status === 'error' && !state.data) {
    return (
      <p className="text-sm text-muted">
        Reviews didn’t load.{' '}
        <button type="button" onClick={reload} className="font-medium text-coral-700 hover:underline">
          Try again
        </button>
      </p>
    )
  }
  if (!state.data) return <Skeleton className="h-20 w-full" />

  const { reviews, names } = state.data
  if (reviews.length === 0) return <p className="text-sm text-muted">No reviews yet.</p>
  const average = reviews.reduce((sum, r) => sum + r.rating, 0) / reviews.length

  return (
    <>
      <p className="mb-4 flex items-center gap-2 text-sm">
        <span className="text-2xl font-semibold tabular-nums">{average.toFixed(1)}</span>
        <Stars rating={Math.round(average)} />
        <span className="text-muted">from {pluralize(reviews.length, 'review')}</span>
      </p>
      <ul className="flex flex-col gap-4">
        {reviews.map((review) => (
          <li key={review.id} className="rounded-sm border border-line p-4">
            <div className="flex items-center gap-2.5">
              <Avatar name={names[review.authorId] ?? 'Renter'} size={32} />
              <div>
                <p className="text-sm font-medium">{names[review.authorId] ?? 'StayNear renter'}</p>
                <p className="text-xs text-muted">{formatDate(review.createdAt)}</p>
              </div>
              <span className="ml-auto">
                <Stars rating={review.rating} />
              </span>
            </div>
            <p className="mt-2.5 text-sm text-ink-soft">{review.text}</p>
          </li>
        ))}
      </ul>
    </>
  )
}
