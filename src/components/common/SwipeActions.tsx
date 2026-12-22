import { useRef, useState, type PointerEvent, type ReactNode } from 'react'
import { cn } from '@/utils/cn'

const ACTION_WIDTH = 96
const OPEN_THRESHOLD = 56

interface SwipeAction {
  label: string
  icon: ReactNode
  onAction: () => void
  className: string
}

interface SwipeActionsProps {
  /** Revealed by swiping right (sits on the left), e.g. "Inquire" */
  start?: SwipeAction
  /** Revealed by swiping left (sits on the right), e.g. "Favorites" */
  end?: SwipeAction
  children: ReactNode
  className?: string
  /** Classes for the sliding layer, e.g. its background and corners. Defaults to white. */
  contentClassName?: string
}

/**
 * Phone list row with actions under it, as in the references: swipe left for
 * Favorites, swipe right for the main action. The actions are real buttons, so
 * keyboard and screen-reader users reach them by Tab; focusing one slides it into view.
 */
export function SwipeActions({ start, end, children, className, contentClassName = 'bg-surface' }: SwipeActionsProps) {
  const [offset, setOffset] = useState(0)
  const [dragging, setDragging] = useState(false)
  const drag = useRef<{ x: number; y: number; base: number; locked: 'x' | 'y' | null } | null>(null)
  const suppressClick = useRef(false)

  const min = end ? -ACTION_WIDTH : 0
  const max = start ? ACTION_WIDTH : 0

  function onPointerDown(e: PointerEvent) {
    if (e.pointerType === 'mouse') return
    drag.current = { x: e.clientX, y: e.clientY, base: offset, locked: null }
  }

  function onPointerMove(e: PointerEvent) {
    const d = drag.current
    if (!d) return
    const dx = e.clientX - d.x
    const dy = e.clientY - d.y
    if (!d.locked) {
      if (Math.abs(dx) < 6 && Math.abs(dy) < 6) return
      d.locked = Math.abs(dx) > Math.abs(dy) ? 'x' : 'y'
      if (d.locked === 'x') {
        setDragging(true)
        ;(e.currentTarget as HTMLElement).setPointerCapture(e.pointerId)
      }
    }
    if (d.locked !== 'x') return
    setOffset(Math.max(min, Math.min(max, d.base + dx)))
  }

  function onPointerUp() {
    const d = drag.current
    drag.current = null
    if (!d || d.locked !== 'x') return
    setDragging(false)
    suppressClick.current = true
    setOffset((current) => (current <= -OPEN_THRESHOLD ? min : current >= OPEN_THRESHOLD ? max : 0))
  }

  function run(action: SwipeAction) {
    setOffset(0)
    action.onAction()
  }

  return (
    <div className={cn('relative overflow-hidden', className)}>
      {start && (
        <button
          type="button"
          onClick={() => run(start)}
          onFocus={() => setOffset(max)}
          onBlur={() => setOffset(0)}
          className={cn('absolute inset-y-0 left-0 flex w-24 flex-col items-center justify-center gap-1.5 text-sm', start.className)}
        >
          {start.icon}
          {start.label}
        </button>
      )}
      {end && (
        <button
          type="button"
          onClick={() => run(end)}
          onFocus={() => setOffset(min)}
          onBlur={() => setOffset(0)}
          className={cn('absolute inset-y-0 right-0 flex w-24 flex-col items-center justify-center gap-1.5 text-sm', end.className)}
        >
          {end.icon}
          {end.label}
        </button>
      )}
      <div
        className={cn('relative touch-pan-y', contentClassName, !dragging && 'transition-transform duration-200 ease-out')}
        style={{ transform: `translateX(${offset}px)` }}
        onPointerDown={onPointerDown}
        onPointerMove={onPointerMove}
        onPointerUp={onPointerUp}
        onPointerCancel={onPointerUp}
        onClickCapture={(e) => {
          // A swipe shouldn't also open the listing; a tap on an open row closes it.
          if (suppressClick.current || offset !== 0) {
            e.preventDefault()
            e.stopPropagation()
            suppressClick.current = false
            if (offset !== 0 && !dragging) setOffset(0)
          }
        }}
      >
        {children}
      </div>
    </div>
  )
}
