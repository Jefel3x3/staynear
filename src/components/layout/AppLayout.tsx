import { Suspense, useEffect } from 'react'
import { Outlet, ScrollRestoration, useLocation, useMatches } from 'react-router'
import { Toaster } from 'sonner'
import { LoadingState } from '@/components/common/states'
import { useFavorites } from '@/stores/favorites'
import { useLive } from '@/stores/live'
import { useSession } from '@/stores/session'
import { cn } from '@/utils/cn'
import { AnnouncementBar } from './AnnouncementBar'
import { DemoBanner } from './DemoBanner'
import { Footer } from './Footer'
import { Header, MobileHeader } from './Header'
import { MainMenu } from './MainMenu'
import { MobileTabBar } from './MobileTabBar'
import { RouteTitle } from './RouteTitle'

/** Per-route layout options, set with `handle` in the route table. */
export interface RouteHandle {
  /** Phone only: hide the bottom tab bar (pages with their own sticky action bar). */
  hideTabBar?: boolean
  hideFooter?: boolean
  /** The page fills the space under the header exactly and scrolls inside itself (messaging). */
  fullHeight?: boolean
}

function useRouteHandle(): RouteHandle {
  const matches = useMatches()
  return matches.reduce<RouteHandle>((acc, match) => ({ ...acc, ...(match.handle as RouteHandle | undefined) }), {})
}

/** Starts the session once, then keeps favorites and live counters in step with the signed-in user. */
function SessionSync() {
  const init = useSession((s) => s.init)
  const userId = useSession((s) => s.user?.id ?? null)
  const loadFavorites = useFavorites((s) => s.load)
  const connect = useLive((s) => s.connect)

  useEffect(() => {
    void init()
  }, [init])

  useEffect(() => {
    void loadFavorites(userId)
    void connect(userId)
  }, [userId, loadFavorites, connect])

  return null
}

/** Scrolls to #section links once the (possibly lazy) page has rendered it. */
function HashScroll() {
  const { hash, key } = useLocation()
  useEffect(() => {
    if (!hash) return
    const id = decodeURIComponent(hash.slice(1))
    let tries = 0
    let frame = 0
    const attempt = () => {
      const target = document.getElementById(id)
      if (target) target.scrollIntoView({ block: 'start' })
      else if (tries++ < 60) frame = requestAnimationFrame(attempt)
    }
    frame = requestAnimationFrame(attempt)
    return () => cancelAnimationFrame(frame)
  }, [hash, key])
  return null
}

export function AppLayout() {
  const handle = useRouteHandle()

  return (
    <div className={cn('flex flex-col', handle.fullHeight ? 'h-dvh overflow-hidden' : 'min-h-dvh')}>
      <SessionSync />
      <a
        href="#main"
        className="fixed top-2 left-2 z-50 -translate-y-24 rounded-full bg-charcoal px-4 py-2 text-white transition-transform duration-150 focus:translate-y-0"
      >
        Skip to content
      </a>
      <DemoBanner />
      <Header />
      <MobileHeader />
      <AnnouncementBar />
      <main id="main" className={cn('flex flex-1 flex-col', handle.fullHeight && 'min-h-0', !handle.hideTabBar && 'pb-24 md:pb-0')}>
        <Suspense fallback={<LoadingState className="flex-1" />}>
          <Outlet />
        </Suspense>
      </main>
      {!handle.hideFooter && (
        <div className={cn(handle.hideTabBar ? 'hidden md:block' : 'mb-24 md:mb-0')}>
          <Footer />
        </div>
      )}
      {!handle.hideTabBar ? <MobileTabBar /> : null}
      <MainMenu />
      <Toaster position="top-center" richColors closeButton toastOptions={{ className: 'font-sans' }} />
      <ScrollRestoration />
      <HashScroll />
      <RouteTitle />
    </div>
  )
}
