/**
 * Service registry — the single place that decides which implementation the app uses.
 *
 * This phase is frontend-only, so every service is the in-memory DEMO implementation.
 * The backend phase swaps `./mock/registry` for real implementations of the same
 * contracts in `./contracts.ts`. No screen imports from `./mock` directly.
 */
import type { Services } from './contracts'

/**
 * The implementation downloads on first use instead of with the first page, the way a
 * backend SDK would. Every async method waits for it; `subscribe*` methods return their
 * unsubscribe function right away and connect once it has loaded.
 */
let loading: Promise<Services> | null = null
const loadServices = () => (loading ??= import('./mock/registry').then((m) => m.mockServices))

type AnyMethod = (...args: unknown[]) => unknown

function deferred<K extends keyof Services>(key: K): Services[K] {
  return new Proxy({} as Services[K], {
    get(_target, method) {
      if (typeof method !== 'string' || method === 'then') return undefined
      const resolve = async () => {
        const impl = (await loadServices())[key] as unknown as Record<string, AnyMethod | undefined>
        const fn = impl[method]
        if (!fn) throw new Error(`services.${key}.${method} is not available`)
        return fn.bind(impl)
      }
      if (method.startsWith('subscribe')) {
        return (...args: unknown[]) => {
          let unsubscribe: (() => void) | undefined
          let cancelled = false
          void resolve().then((fn) => {
            if (!cancelled) unsubscribe = fn(...args) as () => void
          })
          return () => {
            cancelled = true
            unsubscribe?.()
          }
        }
      }
      return async (...args: unknown[]) => (await resolve())(...args)
    },
  })
}

/** Typed as a record so adding a service to the contract without listing it here fails to compile. */
const KEYS: Record<keyof Services, true> = {
  auth: true, users: true, properties: true, rooms: true, favorites: true, recentlyViewed: true, messages: true,
  inquiries: true, notifications: true, verification: true, reports: true, reviews: true, support: true, settings: true,
}

export const services = Object.fromEntries(
  (Object.keys(KEYS) as (keyof Services)[]).map((key) => [key, deferred(key)]),
) as unknown as Services

/** Starts the download early. The app entry calls this: the first screen needs the session. */
export function preloadServices(): void {
  void loadServices()
}

/** True while the app runs on demo data. Drives the "Demo mode" banner. */
export const IS_DEMO = true

export type * from './contracts'
