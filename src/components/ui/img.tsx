import type { ComponentProps, SyntheticEvent } from 'react'

const markLoaded = (event: SyntheticEvent<HTMLImageElement>) => {
  event.currentTarget.dataset.loaded = ''
}

/** An <img> that fades in once it has loaded. Broken images still show their alt text. */
export function Img({ onLoad, onError, ...props }: ComponentProps<'img'>) {
  return (
    <img
      // A cached image can finish before React attaches onLoad, so check on mount too.
      ref={(el) => {
        if (el?.complete) el.dataset.loaded = ''
      }}
      data-fade=""
      onLoad={(event) => {
        markLoaded(event)
        onLoad?.(event)
      }}
      onError={(event) => {
        markLoaded(event)
        onError?.(event)
      }}
      {...props}
    />
  )
}
