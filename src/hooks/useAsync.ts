import { useCallback, useEffect, useLayoutEffect, useRef, useState, type DependencyList } from 'react'
import { useDataVersion } from '@/stores/dataVersion'

export type AsyncState<T> =
  | { status: 'loading'; data: T | undefined; error: null }
  | { status: 'success'; data: T; error: null }
  | { status: 'error'; data: T | undefined; error: Error }

export interface AsyncResult<T> {
  state: AsyncState<T>
  /** Fetch again, keeping the current data on screen meanwhile. */
  reload: () => void
  /** Update the cached data locally after a mutation. */
  setData: (updater: (current: T) => T) => void
}

/**
 * Loads data from a service call and tracks loading, success and error.
 * Re-runs when `deps` change or when any mutation bumps the shared data version,
 * and ignores responses that arrive after a newer request started.
 */
export function useAsync<T>(load: () => Promise<T>, deps: DependencyList): AsyncResult<T> {
  const [state, setState] = useState<AsyncState<T>>({ status: 'loading', data: undefined, error: null })
  const [nonce, setNonce] = useState(0)
  const version = useDataVersion((s) => s.version)
  // Keep the latest loader without re-running the effect on every render.
  const loadRef = useRef(load)
  useLayoutEffect(() => {
    loadRef.current = load
  })

  useEffect(() => {
    let cancelled = false
    // Marking the request as loading is the point of this effect: it syncs with the service.
    // oxlint-disable-next-line react/set-state-in-effect
    setState((previous) => ({ status: 'loading', data: previous.data, error: null }))
    loadRef.current().then(
      (data) => {
        if (!cancelled) setState({ status: 'success', data, error: null })
      },
      (error: unknown) => {
        if (!cancelled) {
          setState((previous) => ({
            status: 'error',
            data: previous.data,
            error: error instanceof Error ? error : new Error(String(error)),
          }))
        }
      },
    )
    return () => {
      cancelled = true
    }
    // `deps` is the caller's dependency list, spread on purpose.
    // oxlint-disable-next-line react-hooks/exhaustive-deps
  }, [...deps, nonce, version])

  const reload = useCallback(() => setNonce((n) => n + 1), [])
  const setData = useCallback((updater: (current: T) => T) => {
    setState((previous) =>
      previous.data === undefined ? previous : { status: 'success', data: updater(previous.data), error: null },
    )
  }, [])

  return { state, reload, setData }
}
