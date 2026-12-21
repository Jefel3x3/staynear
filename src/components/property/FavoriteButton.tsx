import { Heart, Star } from 'lucide-react'
import { useState, type MouseEvent } from 'react'
import { useFavoriteToggle } from '@/features/favorites/useFavoriteToggle'
import { cn } from '@/utils/cn'

interface FavoriteButtonProps {
  propertyId: string
  propertyName: string
  /**
   * heart — over photos on phones (white heart in a frosted square)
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
        <Star key={String(saved)} className={cn('size-4', saved && 'fill-coral-500 text-coral-500', pop)} aria-hidden />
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
          'grid size-7 place-items-center rounded-xs border border-line bg-white/95 text-muted shadow-card transition-colors hover:text-coral-600',
          saved && 'text-coral-500',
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
        'grid size-9 place-items-center rounded-sm border border-white/70 bg-white/25 text-white backdrop-blur-sm transition-colors hover:bg-white/40',
        saved && 'border-white bg-white text-coral-500 hover:bg-white',
        className,
      )}
    >
      <Heart key={String(saved)} className={cn('size-[18px]', saved && 'fill-current', pop)} aria-hidden />
    </button>
  )
}
