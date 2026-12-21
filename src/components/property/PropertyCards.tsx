import type { ReactNode } from 'react'
import { Heart, Send } from 'lucide-react'
import { Link, useNavigate } from 'react-router'
import { SwipeActions } from '@/components/common/SwipeActions'
import { Button } from '@/components/ui/button'
import { Skeleton } from '@/components/ui/misc'
import { ROUTES } from '@/constants/routes'
import { useFavoriteToggle } from '@/features/favorites/useFavoriteToggle'
import { primaryPhoto } from '@/features/properties/selectors'
import type { Property } from '@/types'
import { cn } from '@/utils/cn'
import { FavoriteButton } from './FavoriteButton'
import { PhotoCarousel } from './PhotoCarousel'
import { AmenitySummary, LocationLine, Price, PropertyMeta, VerifiedPhotoBadge } from './PropertyBits'
import { Img } from '@/components/ui/img'

/**
 * Cards use a "stretched link": the title link covers the card, while the
 * favorite and carousel buttons sit above it. This keeps buttons out of links.
 */
const stretched = 'after:absolute after:inset-0 after:z-0 after:content-[""] focus-visible:outline-none focus-visible:after:outline-2 focus-visible:after:outline-offset-2 focus-visible:after:outline-navy-700'

function isVerified(property: Property) {
  return property.verificationStatus === 'verified'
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

export function PropertyCardSkeleton({ variant }: { variant: 'grid' | 'row' | 'list' | 'feature' }) {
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
