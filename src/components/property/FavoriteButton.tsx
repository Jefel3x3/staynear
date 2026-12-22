import { Heart, Star } from 'lucide-react'
import { useState, type MouseEvent } from 'react'
import { useFavoriteToggle } from '@/features/favorites/useFavoriteToggle'
import { cn } from '@/utils/cn'

interface FavoriteButtonProps {
  propertyId: string
  propertyName: string
  /**
   * heart — over photos (a heart in a frosted circle; charcoal once saved)
   * star  — small bordered square on desktop cards, as in the references
   * text  — "Add to favorites" link on the details page
   */
  variant?: 'heart' | 'star' | 'text'
  className?: string
}

export function FavoriteButton({ propertyId, propertyName, variant = 'heart', className }: FavoriteButtonProps) {
  const { saved, pending, onToggle } = useFavoriteToggle(propertyId)
  // Only a tap animates the icon, not every saved card that appears on screen.
  const [tapped, setTapped] = useState(false)
  const pop = tapped && saved && 'animate-pop'

  function handleClick(event: MouseEvent) {
    // Cards are links; keep the click from opening the listing.
    event.preventDefault()
    event.stopPropagation()
    setTapped(true)
    void onToggle()
  }

  const label = saved ? `Remove ${propertyName} from saved` : `Save ${propertyName}`

  if (variant === 'text') {
    return (
      <button
        type="button"
        onClick={handleClick}
        aria-pressed={saved}
        disabled={pending}
        className={cn('inline-flex items-center gap-1.5 text-sm text-ink hover:text-coral-700', className)}
      >
        <Star key={String(saved)} className={cn('size-4', saved && 'fill-current', pop)} aria-hidden />
        {saved ? 'Saved' : 'Add to favorites'}
      </button>
    )
  }

  if (variant === 'star') {
    return (
      <button
        type="button"
        onClick={handleClick}
        aria-pressed={saved}
        aria-label={label}
        disabled={pending}
        className={cn(
          'grid size-8 place-items-center rounded-full border border-line bg-white/95 text-muted shadow-card transition-colors hover:text-ink',
          saved && 'text-ink',
          className,
        )}
      >
        <Star key={String(saved)} className={cn('size-3.5', saved && 'fill-current', pop)} aria-hidden />
      </button>
    )
  }

  return (
    <button
      type="button"
      onClick={handleClick}
      aria-pressed={saved}
      aria-label={label}
      disabled={pending}
      className={cn(
        'frost-blur grid size-11 place-items-center rounded-full text-ink transition-colors duration-150 hover:bg-white/85',
        saved && 'border-charcoal bg-charcoal text-white hover:bg-charcoal-strong',
        className,
      )}
    >
      <Heart key={String(saved)} className={cn('size-5', saved && 'fill-current', pop)} strokeWidth={1.75} aria-hidden />
    </button>
  )
}
