import { ChevronLeft, ChevronRight, Expand, X } from 'lucide-react'
import { Dialog as DialogPrimitive } from 'radix-ui'
import { useRef, useState, type KeyboardEvent, type RefObject } from 'react'
import type { PropertyPhoto } from '@/types'
import { cn } from '@/utils/cn'
import { PhotoCarousel } from './PhotoCarousel'
import { Img } from '@/components/ui/img'

function PhotoCredit({ photo, className }: { photo: PropertyPhoto | undefined; className?: string }) {
  if (!photo?.credit) return null
  const { author, license, licenseUrl, source } = photo.credit
  return (
    <p className={cn('text-[0.6875rem]', className)}>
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

/** Details-page gallery: large carousel, thumbnail strip and a zoom view. */
export function PropertyGallery({ photos, name, className }: { photos: PropertyPhoto[]; name: string; className?: string }) {
  const [index, setIndex] = useState(0)
  const [zoomed, setZoomed] = useState(false)
  const zoomButtonRef = useRef<HTMLButtonElement>(null)

  return (
    <div className={className}>
      <PhotoCarousel
        photos={photos}
        name={name}
        quality="full"
        arrows="always"
        index={index}
        onIndexChange={setIndex}
        onPhotoClick={(i) => {
          setIndex(i)
          setZoomed(true)
        }}
        eager
        className="aspect-[3/2] md:rounded-sm"
      >
        {photos.length > 0 && (
          <button
            type="button"
            ref={zoomButtonRef}
            onClick={() => setZoomed(true)}
            aria-haspopup="dialog"
            className="absolute right-2.5 bottom-2.5 z-10 inline-flex h-8 items-center gap-1.5 rounded-xs bg-white/95 px-2.5 text-xs font-medium text-ink shadow-card hover:bg-white"
          >
            <Expand className="size-3.5" aria-hidden />
            {photos.length} photos
          </button>
        )}
      </PhotoCarousel>
      {photos.length > 1 && (
        <ul className="scrollbar-none mt-2 hidden gap-2 overflow-x-auto md:flex" aria-label="Choose a photo">
          {photos.map((photo, i) => (
            <li key={photo.id} className="shrink-0">
              <button
                type="button"
                onClick={() => setIndex(i)}
                aria-label={`Photo ${i + 1}: ${photo.alt}`}
                aria-current={i === index}
                className={cn(
                  'block h-16 w-24 overflow-hidden rounded-xs border-2 transition-opacity',
                  i === index ? 'border-navy-800' : 'border-transparent opacity-70 hover:opacity-100',
                )}
              >
                <Img src={photo.thumbUrl ?? photo.url} alt="" loading="lazy" className="size-full object-cover" />
              </button>
            </li>
          ))}
        </ul>
      )}
      <PhotoCredit photo={photos[index]} className="mt-1.5 px-4 text-muted md:px-0" />
      <Lightbox photos={photos} name={name} index={index} onIndexChange={setIndex} open={zoomed} onOpenChange={setZoomed} returnFocusRef={zoomButtonRef} />
    </div>
  )
}
