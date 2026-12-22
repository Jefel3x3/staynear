import { ChevronLeft, ChevronRight, Expand, X } from 'lucide-react'
import { Dialog as DialogPrimitive } from 'radix-ui'
import { useRef, useState, type KeyboardEvent, type ReactNode, type RefObject } from 'react'
import type { PropertyPhoto } from '@/types'
import { cn } from '@/utils/cn'
import { PhotoCarousel } from './PhotoCarousel'
import { Img } from '@/components/ui/img'

export function PhotoCredit({ photo, className }: { photo: PropertyPhoto | undefined; className?: string }) {
  if (!photo?.credit) return null
  const { author, license, licenseUrl, source } = photo.credit
  return (
    <p className={cn('text-xs', className)}>
      Photo:{' '}
      <a href={source} target="_blank" rel="noreferrer" className="underline">
        {author}
      </a>
      ,{' '}
      <a href={licenseUrl} target="_blank" rel="noreferrer" className="underline">
        {license}
      </a>
    </p>
  )
}

interface LightboxProps {
  photos: PropertyPhoto[]
  name: string
  index: number
  onIndexChange: (index: number) => void
  open: boolean
  onOpenChange: (open: boolean) => void
  /** Where focus goes when the viewer closes */
  returnFocusRef: RefObject<HTMLButtonElement | null>
}

/** Full-screen photo viewer with arrow-key navigation and the photo's credit. */
function Lightbox({ photos, name, index, onIndexChange, open, onOpenChange, returnFocusRef }: LightboxProps) {
  const photo = photos[index]
  const go = (step: number) => onIndexChange((index + step + photos.length) % photos.length)

  function onKeyDown(event: KeyboardEvent) {
    if (event.key === 'ArrowRight') go(1)
    if (event.key === 'ArrowLeft') go(-1)
  }

  const navButton = 'grid size-11 place-items-center rounded-full bg-white/10 text-white hover:bg-white/20'

  return (
    <DialogPrimitive.Root open={open} onOpenChange={onOpenChange}>
      <DialogPrimitive.Portal>
        <DialogPrimitive.Overlay className="fixed inset-0 z-50 bg-black/90 data-[state=open]:animate-in data-[state=open]:fade-in-0" />
        <DialogPrimitive.Content
          onKeyDown={onKeyDown}
          onCloseAutoFocus={(event) => {
            event.preventDefault()
            returnFocusRef.current?.focus()
          }}
          aria-describedby={undefined}
          className="fixed inset-0 z-50 flex flex-col text-white focus:outline-none"
        >
          <div className="flex items-center gap-3 px-4 py-3">
            <DialogPrimitive.Title className="min-w-0 flex-1 truncate text-sm font-medium">
              {name} <span className="ml-2 text-white/60 tabular-nums">{index + 1} / {photos.length}</span>
            </DialogPrimitive.Title>
            <DialogPrimitive.Close className={navButton} aria-label="Close photos">
              <X className="size-5" />
            </DialogPrimitive.Close>
          </div>
          <div className="relative flex min-h-0 flex-1 items-center justify-center px-2 md:px-16">
            {photo && <Img src={photo.url} alt={photo.alt} className="max-h-full max-w-full object-contain" />}
            {photos.length > 1 && (
              <>
                <button type="button" onClick={() => go(-1)} className={cn(navButton, 'absolute top-1/2 left-3 -translate-y-1/2')} aria-label="Previous photo">
                  <ChevronLeft className="size-5" />
                </button>
                <button type="button" onClick={() => go(1)} className={cn(navButton, 'absolute top-1/2 right-3 -translate-y-1/2')} aria-label="Next photo">
                  <ChevronRight className="size-5" />
                </button>
              </>
            )}
          </div>
          <div className="px-4 py-3 text-center text-sm text-white/80 pb-safe">
            <p>{photo?.alt}</p>
            <PhotoCredit photo={photo} className="mt-1 text-white/60" />
          </div>
        </DialogPrimitive.Content>
      </DialogPrimitive.Portal>
    </DialogPrimitive.Root>
  )
}

/**
 * Details-page gallery: a large swipeable photo, a thumbnail strip on wider screens and a zoom view.
 * `overlay` sits on top of the photo (the back, share and save buttons on phones).
 */
export function PropertyGallery({
  photos,
  name,
  className,
  overlay,
}: {
  photos: PropertyPhoto[]
  name: string
  className?: string
  overlay?: ReactNode
}) {
  const [index, setIndex] = useState(0)
  const [zoomed, setZoomed] = useState(false)
  const zoomButtonRef = useRef<HTMLButtonElement>(null)

  return (
    <div className={className}>
      {/* Shares its name with the card that was tapped, so that photo grows into this one. */}
      <div style={{ viewTransitionName: 'listing-photo' }}>
        <PhotoCarousel
          photos={photos}
          name={name}
          quality="full"
          arrows="hover"
          index={index}
          onIndexChange={setIndex}
          onPhotoClick={(i) => {
            setIndex(i)
            setZoomed(true)
          }}
          eager
          className="h-[min(58svh,34rem)] min-h-80 lg:h-auto lg:min-h-0 lg:aspect-[3/2] lg:rounded-2xl"
        >
          {overlay}
          <PhotoCredit
            photo={photos[index]}
            className="frost-blur absolute bottom-11.5 left-4 z-10 max-w-[calc(100%-9rem)] truncate rounded-full px-3 py-1 text-ink lg:hidden"
          />
          {photos.length > 0 && (
            <button
              type="button"
              ref={zoomButtonRef}
              onClick={() => setZoomed(true)}
              aria-haspopup="dialog"
              aria-label={`Photo ${index + 1} of ${photos.length}. Open all photos`}
              className="frost-blur absolute right-4 bottom-11 z-10 inline-flex h-9 items-center gap-1.5 rounded-full px-3.5 text-[0.8125rem] font-semibold text-ink tabular-nums hover:bg-white/85 lg:bottom-4"
            >
              <Expand className="size-3.5" aria-hidden />
              {index + 1} / {photos.length}
            </button>
          )}
        </PhotoCarousel>
      </div>
      {photos.length > 1 && (
        <ul className="scrollbar-none mt-3 hidden gap-2.5 overflow-x-auto lg:flex" aria-label="Choose a photo">
          {photos.map((photo, i) => (
            <li key={photo.id} className="shrink-0">
              <button
                type="button"
                onClick={() => setIndex(i)}
                aria-label={`Photo ${i + 1}: ${photo.alt}`}
                aria-current={i === index}
                className={cn(
                  'block h-16 w-24 overflow-hidden rounded-[14px] border-2 transition-opacity',
                  i === index ? 'border-charcoal' : 'border-transparent opacity-70 hover:opacity-100',
                )}
              >
                <Img src={photo.thumbUrl ?? photo.url} alt="" loading="lazy" className="size-full object-cover" />
              </button>
            </li>
          ))}
        </ul>
      )}
      <PhotoCredit photo={photos[index]} className="mt-1.5 hidden text-muted lg:block" />
      <Lightbox
        photos={photos}
        name={name}
        index={index}
        onIndexChange={setIndex}
        open={zoomed}
        onOpenChange={setZoomed}
        returnFocusRef={zoomButtonRef}
      />
    </div>
  )
}
