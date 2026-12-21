import useEmblaCarousel from 'embla-carousel-react'
import { ChevronLeft, ChevronRight, ImageOff } from 'lucide-react'
import { useCallback, useEffect, useState, type MouseEvent, type ReactNode } from 'react'
import type { PropertyPhoto } from '@/types'
import { cn } from '@/utils/cn'
import { Img } from '@/components/ui/img'

interface PhotoCarouselProps {
  photos: PropertyPhoto[]
  /** Used for alt text when there are no photos */
  name: string
  /** thumb — the small copies, for cards; full — for the details page */
  quality?: 'thumb' | 'full'
  arrows?: 'hover' | 'always' | 'none'
  dots?: boolean
  className?: string
  imageClassName?: string
  eager?: boolean
  /** Controlled index, e.g. to sync with a thumbnail strip */
  index?: number
  onIndexChange?: (index: number) => void
  onPhotoClick?: (index: number) => void
  children?: ReactNode
}

function stop(event: MouseEvent) {
  // Carousels sit inside card links; arrows must not open the listing.
  event.preventDefault()
  event.stopPropagation()
}

export function PhotoCarousel({
  photos,
  name,
  quality = 'thumb',
  arrows = 'hover',
  dots = false,
  className,
  imageClassName,
  eager = false,
  index,
  onIndexChange,
  onPhotoClick,
  children,
}: PhotoCarouselProps) {
  const [viewportRef, embla] = useEmblaCarousel({ loop: photos.length > 1, duration: 22 })
  const [selected, setSelected] = useState(0)
  // Only the current photo and its neighbours download; the rest load as the person swipes.
  const [seen, setSeen] = useState<ReadonlySet<number>>(() => new Set([0]))
  const shouldLoad = (i: number) => {
    const n = photos.length
    const distance = Math.min(Math.abs(i - selected), n - Math.abs(i - selected))
    return distance <= 1 || seen.has(i)
  }

  useEffect(() => {
    if (!embla) return
    const onSelect = () => {
      const current = embla.selectedScrollSnap()
      setSelected(current)
      setSeen((previous) => (previous.has(current) ? previous : new Set(previous).add(current)))
      onIndexChange?.(current)
    }
    embla.on('select', onSelect)
    return () => {
      embla.off('select', onSelect)
    }
  }, [embla, onIndexChange])

  useEffect(() => {
    if (embla && index !== undefined && index !== embla.selectedScrollSnap()) embla.scrollTo(index)
  }, [embla, index])

  const prev = useCallback((e: MouseEvent) => (stop(e), embla?.scrollPrev()), [embla])
  const next = useCallback((e: MouseEvent) => (stop(e), embla?.scrollNext()), [embla])

  if (photos.length === 0) {
    return (
      <div className={cn('relative grid place-items-center bg-page text-muted', className)}>
        <ImageOff className="size-8" aria-label={`No photos of ${name} yet`} />
        {children}
      </div>
    )
  }

  const arrowClass =
    'absolute top-1/2 z-10 grid size-7 -translate-y-1/2 place-items-center rounded-full bg-white text-ink shadow-card transition-opacity hover:bg-white focus-visible:opacity-100'
  const arrowVisibility = arrows === 'hover' ? 'opacity-0 group-hover/carousel:opacity-100' : ''

  return (
    <div
      className={cn('group/carousel relative overflow-hidden bg-page', className)}
      role="region"
      aria-roledescription="carousel"
      aria-label={`Photos of ${name}`}
    >
      <div ref={viewportRef} className="size-full overflow-hidden">
        <div className="flex size-full touch-pan-y">
          {photos.map((photo, i) => (
            <div
              key={photo.id}
              className="relative size-full min-w-0 shrink-0 grow-0 basis-full"
              role="group"
              aria-roledescription="slide"
              aria-label={`${i + 1} of ${photos.length}`}
            >
              {shouldLoad(i) && (
              <Img
                src={quality === 'thumb' ? (photo.thumbUrl ?? photo.url) : photo.url}
                srcSet={photo.thumbUrl ? `${photo.thumbUrl} 640w, ${photo.url} 1280w` : undefined}
                sizes={
                  quality === 'thumb'
                    ? '(min-width: 1280px) 300px, (min-width: 1024px) 33vw, (min-width: 640px) 50vw, 100vw'
                    : '(min-width: 1024px) 880px, 100vw'
                }
                alt={photo.alt}
                loading={eager && i === 0 ? 'eager' : 'lazy'}
                decoding="async"
                draggable={false}
                onClick={onPhotoClick ? (e) => (stop(e), onPhotoClick(i)) : undefined}
                className={cn('size-full object-cover select-none', onPhotoClick && 'cursor-zoom-in', imageClassName)}
              />
              )}
            </div>
          ))}
        </div>
      </div>

      {arrows !== 'none' && photos.length > 1 && (
        <>
          <button type="button" onClick={prev} className={cn(arrowClass, arrowVisibility, 'left-2.5')} aria-label="Previous photo">
            <ChevronLeft className="size-4" />
          </button>
          <button type="button" onClick={next} className={cn(arrowClass, arrowVisibility, 'right-2.5')} aria-label="Next photo">
            <ChevronRight className="size-4" />
          </button>
        </>
      )}

      {dots && photos.length > 1 && (
        <div className="pointer-events-none absolute bottom-2.5 left-3 z-10 flex gap-1.5" aria-hidden>
          {photos.slice(0, 6).map((photo, i) => (
            <span
              key={photo.id}
              className={cn('size-1.5 rounded-full bg-white/60 transition-colors', i === selected % 6 && 'bg-coral-500')}
            />
          ))}
        </div>
      )}
      {children}
    </div>
  )
}
