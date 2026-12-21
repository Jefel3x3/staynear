import type { ReactNode } from 'react'
import type { GeoPoint } from '@/types'

/**
 * Provider-neutral map contract. The demo uses an illustrated map; a real provider
 * (Google Maps, Mapbox, Leaflet) can implement the same props later without
 * changing the search pages.
 */
export interface MapMarker {
  id: string
  position: GeoPoint
  /** Short text on the pin, e.g. "₱3.5k" */
  label: string
  /** Full description for screen readers */
  ariaLabel: string
}

export interface MapViewProps {
  markers: MapMarker[]
  selectedId?: string | null
  /** Marker under the pointer in a linked list, highlighted without selecting */
  highlightedId?: string | null
  onSelect?: (id: string | null) => void
  /** Search centre ("near me", a school…) with an optional radius ring */
  focus?: { position: GeoPoint; label: string; radiusKm?: number } | null
  /** Clicking the map picks a point (used by the owner's location picker) */
  onPick?: (point: GeoPoint) => void
  /** Points the view fits when it first opens; defaults to the markers and focus. */
  fitTo?: GeoPoint[]
  className?: string
  /** Overlays such as the "Close map" or "Filters" buttons */
  children?: ReactNode
}
