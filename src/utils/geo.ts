import type { GeoPoint } from '@/types'

const EARTH_RADIUS_KM = 6371

const toRadians = (degrees: number) => (degrees * Math.PI) / 180

/** Straight-line distance between two points (haversine formula). */
export function distanceKm(a: GeoPoint, b: GeoPoint): number {
  const dLat = toRadians(b.lat - a.lat)
  const dLng = toRadians(b.lng - a.lng)
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRadians(a.lat)) * Math.cos(toRadians(b.lat)) * Math.sin(dLng / 2) ** 2
  return 2 * EARTH_RADIUS_KM * Math.asin(Math.sqrt(h))
}

export interface Bounds {
  north: number
  south: number
  east: number
  west: number
}

/** Smallest box containing every point, padded so pins don't touch the edge. */
export function boundsOf(points: GeoPoint[], paddingRatio = 0.15): Bounds | null {
  if (points.length === 0) return null
  let north = -90
  let south = 90
  let east = -180
  let west = 180
  for (const { lat, lng } of points) {
    north = Math.max(north, lat)
    south = Math.min(south, lat)
    east = Math.max(east, lng)
    west = Math.min(west, lng)
  }
  // Give single points or tight clusters a sensible minimum span (~1.5 km).
  const minSpan = 0.014
  const latSpan = Math.max(north - south, minSpan)
  const lngSpan = Math.max(east - west, minSpan)
  const midLat = (north + south) / 2
  const midLng = (east + west) / 2
  return {
    north: midLat + (latSpan / 2) * (1 + paddingRatio * 2),
    south: midLat - (latSpan / 2) * (1 + paddingRatio * 2),
    east: midLng + (lngSpan / 2) * (1 + paddingRatio * 2),
    west: midLng - (lngSpan / 2) * (1 + paddingRatio * 2),
  }
}
