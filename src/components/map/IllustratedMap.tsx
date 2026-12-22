/**
 * DEMO MAP — an illustrated stand-in for a real map provider.
 * Pins are placed at their real coordinates, but streets, parks and water are
 * generated decoration, not real geography. Replace with a provider in the backend phase.
 */
import { Expand, Minus, Plus } from 'lucide-react'
import { useEffect, useMemo, useRef, useState, type PointerEvent } from 'react'
import type { GeoPoint } from '@/types'
import { cn } from '@/utils/cn'
import { boundsOf } from '@/utils/geo'
import type { MapMarker, MapViewProps } from './types'

interface View {
  center: GeoPoint
  /** Visible width in degrees of longitude */
  spanLng: number
}

const MIN_SPAN = 0.004
const MAX_SPAN = 12
/** Pins closer than this many pixels merge into one bubble. */
const CLUSTER_PX = 44

const cosLat = (lat: number) => Math.cos((lat * Math.PI) / 180)

function fitView(points: GeoPoint[], width: number, height: number): View {
  const b = boundsOf(points, 0.18)
  if (!b) return { center: { lat: 12.3, lng: 122.6 }, spanLng: 9 } // the whole country
  const center = { lat: (b.north + b.south) / 2, lng: (b.east + b.west) / 2 }
  const aspect = height / width
  const spanFromLat = (b.north - b.south) / (aspect * cosLat(center.lat))
  return { center, spanLng: Math.min(MAX_SPAN, Math.max(MIN_SPAN * 2, b.east - b.west, spanFromLat)) }
}

/** Deterministic pseudo-random number for a grid cell, so streets don't move between renders. */
function hash(x: number, y: number, seed = 0): number {
  const s = Math.sin(x * 127.1 + y * 311.7 + seed * 74.7) * 43758.5453
  return s - Math.floor(s)
}

function useSize<T extends HTMLElement>() {
  const ref = useRef<T>(null)
  const [size, setSize] = useState({ width: 0, height: 0 })
  useEffect(() => {
    const el = ref.current
    if (!el) return
    const observer = new ResizeObserver(([entry]) => {
      if (entry) setSize({ width: entry.contentRect.width, height: entry.contentRect.height })
    })
    observer.observe(el)
    return () => observer.disconnect()
  }, [])
  return [ref, size] as const
}

export function IllustratedMap({ markers, selectedId, highlightedId, onSelect, focus, onPick, fitTo, className, children }: MapViewProps) {
  const [containerRef, { width, height }] = useSize<HTMLDivElement>()
  const fitPoints = useMemo(
    () => fitTo ?? [...markers.map((m) => m.position), ...(focus ? [focus.position] : [])],
    [fitTo, markers, focus],
  )
  const fitKey = `${fitPoints.map((p) => `${p.lat.toFixed(4)},${p.lng.toFixed(4)}`).join('|')}@${Math.round(width)}x${Math.round(height)}`

  // Re-fit when the results change; keep the person's pan/zoom otherwise.
  const [state, setState] = useState<{ key: string; view: View } | null>(null)
  let view = state?.view
  if (width > 0 && (!state || state.key !== fitKey)) {
    view = fitView(fitPoints, width, height)
    setState({ key: fitKey, view })
  }

  const drag = useRef<{ x: number; y: number; center: GeoPoint; moved: boolean } | null>(null)

  if (!view || width === 0) {
    return <div ref={containerRef} className={cn('relative bg-[#e6e3dc]', className)}>{children}</div>
  }

  const spanLat = view.spanLng * (height / width) * cosLat(view.center.lat)
  const west = view.center.lng - view.spanLng / 2
  const north = view.center.lat + spanLat / 2
  const toX = (lng: number) => ((lng - west) / view.spanLng) * width
  const toY = (lat: number) => ((north - lat) / spanLat) * height
  const pxPerDegLng = width / view.spanLng

  const setView = (next: View) =>
    setState({ key: fitKey, view: { ...next, spanLng: Math.min(MAX_SPAN, Math.max(MIN_SPAN, next.spanLng)) } })
  const zoom = (factor: number) => setView({ ...view, spanLng: view.spanLng * factor })

  function onPointerDown(e: PointerEvent<HTMLDivElement>) {
    if ((e.target as HTMLElement).closest('button')) return
    drag.current = { x: e.clientX, y: e.clientY, center: view!.center, moved: false }
    e.currentTarget.setPointerCapture(e.pointerId)
  }
  function onPointerMove(e: PointerEvent<HTMLDivElement>) {
    const d = drag.current
    if (!d) return
    const dx = e.clientX - d.x
    const dy = e.clientY - d.y
    if (Math.abs(dx) + Math.abs(dy) > 4) d.moved = true
    if (!d.moved) return
    setView({
      spanLng: view!.spanLng,
      center: { lng: d.center.lng - dx / pxPerDegLng, lat: d.center.lat + (dy / height) * spanLat },
    })
  }
  function onPointerUp(e: PointerEvent<HTMLDivElement>) {
    const d = drag.current
    drag.current = null
    if (d && !d.moved) {
      const rect = e.currentTarget.getBoundingClientRect()
      const point = { lng: west + ((e.clientX - rect.left) / width) * view!.spanLng, lat: north - ((e.clientY - rect.top) / height) * spanLat }
      if (onPick) onPick(point)
      else onSelect?.(null)
    }
  }

  // Street grid in geographic units so it pans and zooms with the pins.
  const minor = view.spanLng < 0.05 ? 0.0025 : view.spanLng < 0.3 ? 0.01 : view.spanLng < 2 ? 0.08 : 0.5
  const major = minor * 4
  const lines: { d: string; kind: 'minor' | 'major' }[] = []
  const startLng = Math.floor(west / minor) * minor
  const startLat = Math.floor((north - spanLat) / minor) * minor
  for (let lng = startLng; lng <= west + view.spanLng + minor; lng += minor) {
    const isMajor = Math.abs(lng / major - Math.round(lng / major)) < 1e-6
    if (!isMajor && hash(Math.round(lng / minor), 1) < 0.25) continue
    const wobble = (hash(Math.round(lng / minor), 2) - 0.5) * minor * 0.6
    lines.push({ d: `M${toX(lng)} 0 L${toX(lng + wobble)} ${height}`, kind: isMajor ? 'major' : 'minor' })
  }
  for (let lat = startLat; lat <= north + minor; lat += minor) {
    const isMajor = Math.abs(lat / major - Math.round(lat / major)) < 1e-6
    if (!isMajor && hash(3, Math.round(lat / minor)) < 0.25) continue
    const wobble = (hash(4, Math.round(lat / minor)) - 0.5) * minor * 0.6
    lines.push({ d: `M0 ${toY(lat)} L${width} ${toY(lat + wobble)}`, kind: isMajor ? 'major' : 'minor' })
  }
  const parks = Array.from({ length: 4 }, (_, i) => {
    const cx = Math.floor(west / major) + i
    const cy = Math.floor((north - spanLat) / major) + ((i * 3) % 4)
    if (hash(cx, cy, 9) < 0.45) return null
    const lng = cx * major + major * 0.2
    const lat = cy * major + major * 0.7
    return { x: toX(lng), y: toY(lat), w: (major * 0.45) * pxPerDegLng, h: (major * 0.35) / spanLat * height }
  }).filter((p): p is NonNullable<typeof p> => p !== null)
  const riverY = toY(view.center.lat - spanLat * 0.18 + (hash(Math.round(view.center.lng), 5) - 0.5) * spanLat * 0.2)

  // Pins closer than CLUSTER_PX on screen merge into one "N places" bubble, except the
  // selected or highlighted pin, which always stays visible. Fully zoomed in, nothing merges.
  const canCluster = view.spanLng > MIN_SPAN * 1.05
  const clusters: { x: number; y: number; members: MapMarker[] }[] = []
  const single: MapMarker[] = []
  for (const marker of [...markers].sort((a, b) => b.position.lat - a.position.lat)) {
    if (!canCluster || marker.id === selectedId || marker.id === highlightedId) {
      single.push(marker)
      continue
    }
    const x = toX(marker.position.lng)
    const y = toY(marker.position.lat)
    const near = clusters.find((c) => Math.hypot(c.x - x, c.y - y) < CLUSTER_PX)
    if (near) {
      near.members.push(marker)
      near.x += (x - near.x) / near.members.length
      near.y += (y - near.y) / near.members.length
    } else {
      clusters.push({ x, y, members: [marker] })
    }
  }
  for (const c of clusters) if (c.members.length === 1) single.push(c.members[0]!)
  const groups = clusters.filter((c) => c.members.length > 1)
  const ordered = single.sort((a, b) => Number(a.id === selectedId) - Number(b.id === selectedId) || b.position.lat - a.position.lat)

  return (
    <div
      ref={containerRef}
      className={cn('relative touch-none overflow-hidden bg-[#e6e3dc] select-none', onPick ? 'cursor-crosshair' : 'cursor-grab active:cursor-grabbing', className)}
      onPointerDown={onPointerDown}
      onPointerMove={onPointerMove}
      onPointerUp={onPointerUp}
      onDoubleClick={() => zoom(0.6)}
      role="application"
      aria-label="Map of results. Use the pins to open a place."
    >
      <svg width={width} height={height} className="absolute inset-0" aria-hidden>
        {parks.map((p, i) => (
          <rect key={i} x={p.x} y={p.y} width={p.w} height={p.h} rx={6} fill="#d3dccb" />
        ))}
        <path
          d={`M-20 ${riverY} C ${width * 0.3} ${riverY - 40}, ${width * 0.6} ${riverY + 50}, ${width + 20} ${riverY + 10}`}
          stroke="#c9d6de"
          strokeWidth={Math.max(10, Math.min(28, pxPerDegLng * 0.004))}
          fill="none"
        />
        {lines.map((line, i) => (
          <path
            key={i}
            d={line.d}
            stroke={line.kind === 'major' ? '#fbf8f2' : '#f4f1eb'}
            strokeWidth={line.kind === 'major' ? 5 : 2.5}
            fill="none"
          />
        ))}
        {focus?.radiusKm && (
          <circle
            cx={toX(focus.position.lng)}
            cy={toY(focus.position.lat)}
            r={(focus.radiusKm / (111.32 * cosLat(focus.position.lat))) * pxPerDegLng}
            fill="rgb(47 51 51 / 0.06)"
            stroke="rgb(47 51 51 / 0.45)"
            strokeDasharray="6 5"
            strokeWidth={1.5}
          />
        )}
      </svg>

      {focus && (
        <div
          className="pointer-events-none absolute z-10 -translate-x-1/2 -translate-y-1/2"
          style={{ left: toX(focus.position.lng), top: toY(focus.position.lat) }}
        >
          <span className="block size-4 rounded-full border-[3px] border-white bg-charcoal-soft shadow-raised" />
          <span className="absolute top-5 left-1/2 -translate-x-1/2 rounded-full bg-white/95 px-2 py-0.5 text-xs font-medium whitespace-nowrap text-charcoal shadow-card">
            {focus.label}
          </span>
        </div>
      )}

      {ordered.map((marker) => {
        const selected = marker.id === selectedId
        const highlighted = marker.id === highlightedId
        return (
          <button
            key={marker.id}
            type="button"
            onClick={() => onSelect?.(marker.id)}
            aria-label={marker.ariaLabel}
            aria-pressed={selected}
            className={cn(
              'absolute z-20 -translate-x-1/2 -translate-y-full rounded-full px-2.5 py-1 text-xs font-semibold whitespace-nowrap shadow-card transition-[scale,background-color] duration-150 ease-smooth',
              'after:absolute after:top-full after:left-1/2 after:-translate-x-1/2 after:border-x-[5px] after:border-t-[6px] after:border-x-transparent after:content-[""]',
              selected || highlighted
                ? 'z-30 scale-110 bg-charcoal text-white after:border-t-charcoal'
                : 'bg-white text-ink after:border-t-white hover:bg-stone hover:after:border-t-stone',
            )}
            style={{ left: toX(marker.position.lng), top: toY(marker.position.lat) - 6 }}
          >
            {marker.label}
          </button>
        )
      })}

      {groups.map((group) => (
        <button
          key={group.members.map((m) => m.id).join()}
          type="button"
          onClick={() => setView(fitView(group.members.map((m) => m.position), width, height))}
          aria-label={`${group.members.length} places here. Zoom in to see them.`}
          className="absolute z-20 grid size-10 -translate-x-1/2 -translate-y-1/2 place-items-center rounded-full border-[3px] border-white bg-charcoal text-sm font-semibold text-white shadow-card hover:bg-charcoal-soft"
          style={{ left: group.x, top: group.y }}
        >
          {group.members.length}
        </button>
      ))}

      <div className="frost-blur absolute right-3 bottom-3 z-30 flex flex-col overflow-hidden rounded-full shadow-card">
        <button type="button" onClick={() => zoom(0.6)} className="grid size-11 place-items-center hover:bg-white/70" aria-label="Zoom in">
          <Plus className="size-4" />
        </button>
        <button type="button" onClick={() => zoom(1 / 0.6)} className="grid size-11 place-items-center border-t border-white/70 hover:bg-white/70" aria-label="Zoom out">
          <Minus className="size-4" />
        </button>
        <button
          type="button"
          onClick={() => setView(fitView(fitPoints, width, height))}
          className="grid size-11 place-items-center border-t border-white/70 hover:bg-white/70"
          aria-label="Show all results"
        >
          <Expand className="size-4" />
        </button>
      </div>
      <p className="pointer-events-none absolute bottom-2 left-2 z-10 rounded-full bg-white/85 px-2 py-0.5 text-xs text-muted">
        Demo map · street layout is illustrative
      </p>
      {children}
    </div>
  )
}
