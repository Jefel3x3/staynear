import { useCallback, useState } from 'react'
import type { GeoPoint } from '@/types'

export type GeolocationStatus = 'idle' | 'locating' | 'found' | 'denied' | 'unavailable' | 'timeout' | 'unsupported'

export const GEOLOCATION_MESSAGES: Record<Exclude<GeolocationStatus, 'idle' | 'locating' | 'found'>, string> = {
  denied: 'Location is blocked for this site. Allow it in your browser settings, or pick a place from the list.',
  unavailable: 'Your device couldn’t find your location. Try again outdoors, or pick a place from the list.',
  timeout: 'Finding your location took too long. Try again, or pick a place from the list.',
  unsupported: 'This browser can’t share your location. Pick a place from the list instead.',
}

/** Asks the browser for the person's location, with clear states for every outcome. */
export function useGeolocation() {
  const [status, setStatus] = useState<GeolocationStatus>('idle')
  const [position, setPosition] = useState<GeoPoint | null>(null)

  const locate = useCallback((): Promise<GeoPoint | null> => {
    if (!('geolocation' in navigator)) {
      setStatus('unsupported')
      return Promise.resolve(null)
    }
    setStatus('locating')
    return new Promise((resolve) => {
      navigator.geolocation.getCurrentPosition(
        (result) => {
          const point = { lat: result.coords.latitude, lng: result.coords.longitude }
          setPosition(point)
          setStatus('found')
          resolve(point)
        },
        (error) => {
          setStatus(
            error.code === error.PERMISSION_DENIED ? 'denied' : error.code === error.TIMEOUT ? 'timeout' : 'unavailable',
          )
          resolve(null)
        },
        { enableHighAccuracy: false, timeout: 12_000, maximumAge: 300_000 },
      )
    })
  }, [])

  return { status, position, locate }
}
