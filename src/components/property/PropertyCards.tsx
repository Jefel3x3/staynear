import type { ReactNode } from 'react'
import { BadgeCheck, Building2, Heart, Maximize2, MapPin, Send, Sofa } from 'lucide-react'
import { Link, useNavigate, useViewTransitionState } from 'react-router'
import { SwipeActions } from '@/components/common/SwipeActions'
import { ArrowButton, Button } from '@/components/ui/button'
import { Skeleton } from '@/components/ui/misc'
import { ROUTES } from '@/constants/routes'
import { useFavoriteToggle } from '@/features/favorites/useFavoriteToggle'
import { FURNISHING, labelOf } from '@/constants/property'
import { hasPriceRange, openRooms, primaryPhoto, propertyTypeLabel, shortAddress, startingPrice } from '@/features/properties/selectors'
import type { Property } from '@/types'
import { cn } from '@/utils/cn'
import { formatPeso, pluralize } from '@/utils/format'
import { FavoriteButton } from './FavoriteButton'
import { PhotoCarousel } from './PhotoCarousel'
import { AmenitySummary, LocationLine, Price, PropertyMeta, VerifiedPhotoBadge } from './PropertyBits'
import { Img } from '@/components/ui/img'

/**
 * Cards use a "stretched link": the title link covers the card, while the
 * favorite and carousel buttons sit above it. This keeps buttons out of links.
 */
const stretched = 'after:absolute after:inset-0 after:z-0 after:content-[""] focus-visible:outline-none focus-visible:after:outline-2 focus-visible:after:outline-offset-2 focus-visible:after:outline-charcoal'

function isVerified(property: Property) {
  return property.verificationStatus === 'verified'
}


/* ---------- Photo card (the redesign's main card, phone and desktop) ---------- */

/** "3 rooms open" with a green dot, or "Full right now". Sits on the photo. */
export function AvailabilityPill({ property, className }: { property: Property; className?: string }) {
  const open = openRooms(property).length
  return (
    <span className={cn('frost-blur inline-flex h-8 items-center gap-1.5 rounded-full px-3 text-xs font-semibold text-ink', className)}>
      <span aria-hidden className={cn('size-2 rounded-full', open > 0 ? 'bg-available' : 'bg-muted')} />
      {open > 0 ? `${pluralize(open, 'room')} open` : 'Full right now'}
    </span>
  )
}

function PhotoCardFacts({ property }: { property: Property }) {
  const facts = [
    { icon: Building2, label: propertyTypeLabel(property) },
    property.floorAreaSqm ? { icon: Maximize2, label: `${property.floorAreaSqm} m²` } : null,
    { icon: Sofa, label: labelOf(FURNISHING, property.furnishing) },
  ].filter((fact) => fact !== null)
  return (
    <ul className="flex flex-wrap gap-x-3.5 gap-y-1 text-[0.8125rem] text-white/90">
      {facts.map(({ icon: Icon, label }) => (
        <li key={label} className="inline-flex items-center gap-1.5">
          <Icon className="size-3.5" strokeWidth={1.75} aria-hidden />
          {label}
        </li>
      ))}
    </ul>
  )
}

/**
 * The large photo card: the photo carries the place, the facts sit on a shade at its foot,
 * and a charcoal pill sends an inquiry. `carousel` lets desktop cards flip through photos;
 * phone cards keep one photo because a sideways swipe there means inquire or save.
 */
export function PropertyPhotoCard({
  property,
  eager,
  carousel = false,
  footer,
  className,
}: {
  property: Property
  eager?: boolean
  carousel?: boolean
  footer?: ReactNode
  className?: string
}) {
  const photo = primaryPhoto(property)
  const to = ROUTES.property(property.id)
  // Only the card being opened carries the shared name, so its photo grows into the listing's.
  const opening = useViewTransitionState(to)
  const photoStyle = opening ? { viewTransitionName: 'listing-photo' } : undefined
  const overlays = (
    <>
      <div className="absolute top-3 left-3 z-10 flex flex-wrap items-center gap-1.5">
        <AvailabilityPill property={property} />
        {isVerified(property) && (
          <span className="frost-blur inline-flex h-8 items-center gap-1 rounded-full px-2.5 text-xs font-semibold text-ink" title="StayNear checked the documents for this listing">
            <BadgeCheck className="size-3.5" aria-hidden />
            Verified
          </span>
        )}
      </div>
      <div className="absolute top-3 right-3 z-10">
        <FavoriteButton propertyId={property.id} propertyName={property.name} />
      </div>
      <div aria-hidden className="photo-scrim pointer-events-none absolute inset-x-0 bottom-0 h-[72%]" />
    </>
  )

  return (
    <article className={cn('group relative isolate overflow-hidden rounded-2xl bg-fog-deep shadow-card', className)}>
      {carousel ? (
        <div style={photoStyle}>
          <PhotoCarousel photos={property.photos} name={property.name} className="aspect-[4/5]" eager={eager}>
            {overlays}
          </PhotoCarousel>
        </div>
      ) : (
        <div className="relative aspect-[4/5]" style={photoStyle}>
          {photo && (
            <Img
              src={photo.thumbUrl ?? photo.url}
              srcSet={photo.thumbUrl ? `${photo.thumbUrl} 640w, ${photo.url} 1280w` : undefined}
              sizes="(min-width: 768px) 33vw, 100vw"
              alt={photo.alt}
              loading={eager ? 'eager' : 'lazy'}
              decoding="async"
              className="size-full object-cover transition-transform duration-500 ease-smooth group-hover:scale-[1.02]"
            />
          )}
          {overlays}
        </div>
      )}

      {/* The whole card opens the listing; the title link above is the one keyboard users reach. */}
      <Link to={to} viewTransition tabIndex={-1} aria-hidden className="absolute inset-0 z-[5]" />
      <div className="pointer-events-none absolute inset-x-0 bottom-0 z-10 flex flex-col gap-3 p-4 pt-0 text-white">
        <div className="flex flex-col gap-1">
          <p className="flex min-w-0 items-center gap-1 text-[0.8125rem] text-white/85">
            <MapPin className="size-3.5 shrink-0" aria-hidden />
            <span className="truncate">{shortAddress(property)}</span>
          </p>
          <h3 className="line-clamp-2 text-[1.625rem] leading-[1.1] font-semibold tracking-[-0.01em] text-balance">
            <Link
              to={to}
              viewTransition
              className="pointer-events-auto rounded-xs focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white"
            >
              {property.name}
            </Link>
          </h3>
          <p className="mt-0.5 whitespace-nowrap">
            {hasPriceRange(property) && <span className="mr-1 text-sm text-white/85">from</span>}
            <span className="text-xl font-semibold tabular-nums">{formatPeso(startingPrice(property))}</span>
            <span className="ml-1 text-sm text-white/85">/month</span>
          </p>
          <PhotoCardFacts property={property} />
        </div>
        <ArrowButton to={`${ROUTES.property(property.id)}?inquire=1`} className="pointer-events-auto w-full">
          Send inquiry
        </ArrowButton>
      </div>
      {footer && <div className="relative z-10 flex bg-white/80 px-2 py-1">{footer}</div>}
    </article>
  )
}

/** Phone results: the photo card with swipe right to inquire and left to save. */
export function SwipePhotoCard({ property, eager }: { property: Property; eager?: boolean }) {
  const navigate = useNavigate()
  const { saved, onToggle } = useFavoriteToggle(property.id)
  return (
    <SwipeActions
      className="rounded-2xl"
      contentClassName="rounded-2xl"
      start={{
        label: 'Inquire',
        icon: <Send className="size-5" aria-hidden />,
        onAction: () => navigate(`${ROUTES.property(property.id)}?inquire=1`),
        className: 'bg-charcoal text-white',
      }}
      end={{
        label: saved ? 'Saved' : 'Save',
        icon: <Heart className={cn('size-5', saved && 'fill-current')} aria-hidden />,
        onAction: () => void onToggle(),
        className: 'bg-fog-deep text-ink',
      }}
    >
      <PropertyPhotoCard property={property} eager={eager} />
    </SwipeActions>
  )
}

/* ---------- Desktop grid card (references: "Rental Spaces" grid) ---------- */

/** `footer` holds extra actions under the card, above its stretched link. */
export function PropertyGridCard({ property, eager, footer }: { property: Property; eager?: boolean; footer?: ReactNode }) {
  return (
    <article className="group relative flex flex-col overflow-hidden rounded-sm border border-line bg-surface shadow-card transition-[box-shadow,translate] duration-300 ease-smooth hover:-translate-y-0.5 hover:shadow-raised">
      <PhotoCarousel photos={property.photos} name={property.name} className="aspect-[3/2]" eager={eager}>
        <div className="absolute top-2.5 right-2.5 z-10">
          <FavoriteButton propertyId={property.id} propertyName={property.name} variant="star" />
        </div>
        {isVerified(property) && <VerifiedPhotoBadge className="absolute top-2.5 left-2.5 z-10" />}
      </PhotoCarousel>
      <div className="flex flex-1 flex-col px-3.5 pt-3 pb-3">
        <PropertyMeta property={property} />
        <h3 className="mt-1 line-clamp-2 text-[1.0625rem] leading-snug font-medium text-ink">
          <Link to={ROUTES.property(property.id)} className={stretched}>
            {property.name}
          </Link>
        </h3>
        <LocationLine property={property} className="mt-1" />
        <AmenitySummary property={property} className="mt-0.5 mb-3" />
        <div className="mt-auto flex items-end justify-between gap-2 border-t border-line pt-2.5">
          <Price property={property} />
          <span className="text-xs font-medium text-coral-700 group-hover:underline">View details</span>
        </div>
      </div>
      {footer && <div className="relative z-10 flex border-t border-line px-2 py-1">{footer}</div>}
    </article>
  )
}

/* ---------- Desktop list row next to the map (references: map-open view) ---------- */

export function PropertyRowCard({
  property,
  active,
  onHover,
}: {
  property: Property
  active?: boolean
  onHover?: (id: string | null) => void
}) {
  return (
    <article
      onMouseEnter={() => onHover?.(property.id)}
      onMouseLeave={() => onHover?.(null)}
      className={cn(
        'group relative grid grid-cols-[minmax(0,44%)_1fr] overflow-hidden rounded-sm border border-line bg-surface shadow-card transition-[box-shadow,translate] duration-300 ease-smooth hover:-translate-y-0.5 hover:shadow-raised',
        active && 'ring-2 ring-navy-700/50',
      )}
    >
      <PhotoCarousel photos={property.photos} name={property.name} arrows="always" className="min-h-44">
        {isVerified(property) && <VerifiedPhotoBadge className="absolute top-2.5 left-2.5 z-10" />}
      </PhotoCarousel>
      <div className="flex min-w-0 flex-col">
        <div className="relative px-4 pt-3.5 pb-3">
          <FavoriteButton
            propertyId={property.id}
            propertyName={property.name}
            variant="star"
            className="absolute top-3 right-3 z-10"
          />
          <PropertyMeta property={property} className="pr-8" />
          <h3 className="mt-1 line-clamp-2 pr-6 text-[1.0625rem] leading-snug font-medium">
            <Link to={ROUTES.property(property.id)} className={stretched}>
              {property.name}
            </Link>
          </h3>
          <LocationLine property={property} className="mt-1" />
          <p className="mt-2 text-[0.6875rem] text-muted">Features</p>
          <AmenitySummary property={property} max={4} className="text-ink-soft" />
        </div>
        <div className="mt-auto flex items-center justify-between gap-2 border-t border-line px-4 py-2.5">
          <Price property={property} />
          <Button asChild variant="soft" size="sm" className="relative z-10">
            <Link to={ROUTES.property(property.id)} tabIndex={-1} aria-hidden>
              View details
            </Link>
          </Button>
        </div>
      </div>
    </article>
  )
}

/* ---------- Phone list row with swipe actions (references: list view) ---------- */

function ListRowBody({ property }: { property: Property }) {
  const photo = primaryPhoto(property)
  return (
    <div className="relative flex gap-3.5 py-1.5 pr-3">
      <div className="relative h-[92px] w-[118px] shrink-0 overflow-hidden bg-page">
        {photo && (
          <Img src={photo.thumbUrl ?? photo.url} alt={photo.alt} loading="lazy" decoding="async" className="size-full object-cover" />
        )}
      </div>
      <div className="min-w-0 flex-1 py-1">
        <PropertyMeta property={property} />
        <h3 className="mt-1 truncate text-base leading-snug font-medium">
          <Link to={ROUTES.property(property.id)} className={stretched}>
            {property.name}
          </Link>
        </h3>
        <LocationLine property={property} className="mt-0.5" />
        <Price property={property} size="sm" tone="navy" className="mt-1.5" />
      </div>
    </div>
  )
}

export function PropertyListRow({ property }: { property: Property }) {
  const navigate = useNavigate()
  const { saved, onToggle } = useFavoriteToggle(property.id)
  return (
    <SwipeActions
      className="border-b border-line"
      start={{
        label: 'Inquire',
        icon: <Send className="size-5" aria-hidden />,
        onAction: () => navigate(`${ROUTES.property(property.id)}?inquire=1`),
        className: 'bg-coral-600 text-white',
      }}
      end={{
        label: saved ? 'Saved' : 'Favorites',
        icon: <Heart className={cn('size-5', saved && 'fill-current')} aria-hidden />,
        onAction: () => void onToggle(),
        className: 'bg-navy-800 text-white',
      }}
    >
      <ListRowBody property={property} />
    </SwipeActions>
  )
}

/** Same row without swipe, for the map's bottom carousel. */
export function PropertyMiniCard({ property, className }: { property: Property; className?: string }) {
  return (
    <article className={cn('relative overflow-hidden rounded-sm bg-surface pl-1.5 shadow-raised', className)}>
      <ListRowBody property={property} />
    </article>
  )
}

/* ---------- Phone large card (references: card view) ---------- */

export function PropertyFeatureCard({ property, eager }: { property: Property; eager?: boolean }) {
  return (
    <article className="relative overflow-hidden rounded-sm bg-surface shadow-card">
      <PhotoCarousel photos={property.photos} name={property.name} arrows="none" dots className="aspect-[16/11]" eager={eager}>
        <div className="absolute top-2.5 right-2.5 z-10">
          <FavoriteButton propertyId={property.id} propertyName={property.name} />
        </div>
        {isVerified(property) && <VerifiedPhotoBadge className="absolute top-2.5 left-2.5 z-10" />}
      </PhotoCarousel>
      <div className="px-3.5 pt-3 pb-3.5">
        <div className="flex items-start justify-between gap-3">
          <PropertyMeta property={property} />
          <Price property={property} size="sm" />
        </div>
        <h3 className="mt-1 line-clamp-2 text-[1.0625rem] leading-snug font-medium">
          <Link to={ROUTES.property(property.id)} className={stretched}>
            {property.name}
          </Link>
        </h3>
        <LocationLine property={property} className="mt-1" />
        <AmenitySummary property={property} max={4} className="mt-0.5" />
      </div>
    </article>
  )
}

/* ---------- Loading placeholders ---------- */

export function PropertyCardSkeleton({ variant }: { variant: 'grid' | 'row' | 'list' | 'feature' | 'photo' }) {
  if (variant === 'photo') {
    return (
      <div className="relative overflow-hidden rounded-2xl">
        <Skeleton className="aspect-[4/5] rounded-none" />
        <div className="absolute inset-x-4 bottom-4 space-y-2.5">
          <Skeleton className="h-3 w-1/3 bg-white/60" />
          <Skeleton className="h-6 w-3/4 bg-white/60" />
          <Skeleton className="h-13 w-full rounded-full bg-white/60" />
        </div>
      </div>
    )
  }
  if (variant === 'list') {
    return (
      <div className="flex gap-3.5 border-b border-line py-1.5 pr-3">
        <Skeleton className="h-[92px] w-[118px] rounded-none" />
        <div className="flex-1 space-y-2 py-2">
          <Skeleton className="h-3 w-1/2" />
          <Skeleton className="h-4 w-4/5" />
          <Skeleton className="h-3 w-1/4" />
        </div>
      </div>
    )
  }
  if (variant === 'row') {
    return (
      <div className="grid grid-cols-[44%_1fr] overflow-hidden rounded-sm border border-line">
        <Skeleton className="min-h-44 rounded-none" />
        <div className="space-y-2.5 p-4">
          <Skeleton className="h-3 w-1/2" />
          <Skeleton className="h-4 w-4/5" />
          <Skeleton className="h-3 w-2/3" />
        </div>
      </div>
    )
  }
  return (
    <div className="overflow-hidden rounded-sm border border-line">
      <Skeleton className={cn('rounded-none', variant === 'feature' ? 'aspect-[16/11]' : 'aspect-[3/2]')} />
      <div className="space-y-2.5 p-3.5">
        <Skeleton className="h-3 w-1/2" />
        <Skeleton className="h-4 w-4/5" />
        <Skeleton className="h-3 w-1/3" />
      </div>
    </div>
  )
}
