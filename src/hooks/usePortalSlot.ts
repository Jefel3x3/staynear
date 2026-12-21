import { useSyncExternalStore } from 'react'

const noopSubscribe = () => () => {}

/**
 * Finds a layout element that pages can portal into (e.g. `#mobile-header-actions`).
 * React re-checks the snapshot after mounting, so this also works when the slot and
 * the page mount in the same render.
 */
export function usePortalSlot(id: string): HTMLElement | null {
  return useSyncExternalStore(
    noopSubscribe,
    () => document.getElementById(id),
    () => null,
  )
}
