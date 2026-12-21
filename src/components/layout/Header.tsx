import { LogIn, Menu } from 'lucide-react'
import { Link } from 'react-router'
import { Logo } from '@/components/common/Logo'
import { NotificationBell } from '@/components/navigation/NotificationBell'
import { FiltersButton, HeaderSearch, SharedToggle } from '@/components/search/HeaderSearch'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { useSession } from '@/stores/session'
import { useUi } from '@/stores/ui'
import { useLoginHref } from '@/hooks/useLoginHref'


function MenuButton() {
  const setMenuOpen = useUi((s) => s.setMenuOpen)
  return (
    <button
      type="button"
      onClick={() => setMenuOpen(true)}
      className="grid size-10 place-items-center rounded-sm text-ink transition-colors duration-150 hover:bg-page"
      aria-label="Open menu"
    >
      <Menu className="size-6" strokeWidth={1.5} />
    </button>
  )
}

/** Desktop and tablet header: mark, search, Filters, Shared, bell and menu — as in the references. */
export function Header() {
  const status = useSession((s) => s.status)
  const loginHref = useLoginHref()

  return (
    <header className="sticky top-0 z-40 hidden border-b border-line bg-surface/95 backdrop-blur md:block">
      <div className="mx-auto flex h-16 max-w-[1280px] items-center gap-3 px-6">
        <Logo markOnly className="mr-2" />
        <HeaderSearch className="w-full max-w-72" />
        <FiltersButton />
        <SharedToggle />
        <div className="ml-auto flex items-center gap-1">
          {status === 'guest' && (
            <>
              <Button variant="ghost" asChild>
                <Link to={loginHref}>Sign in</Link>
              </Button>
              <Button variant="soft" asChild className="mr-1">
                <Link to={ROUTES.register}>Sign up</Link>
              </Button>
            </>
          )}
          {status === 'authenticated' && <NotificationBell />}
          <MenuButton />
        </div>
      </div>
    </header>
  )
}

/** Phone header: logo with wordmark, then Sign up or the bell, plus a slot for page actions. */
export function MobileHeader() {
  const status = useSession((s) => s.status)
  return (
    <header className="sticky top-0 z-40 border-b border-line bg-surface/95 backdrop-blur md:hidden">
      <div className="flex h-14 items-center gap-1 px-4">
        <Logo />
        <div className="ml-auto flex items-center gap-1">
          {status === 'guest' && (
            <Link to={ROUTES.register} className="inline-flex h-10 items-center gap-1.5 px-2 text-sm font-medium">
              Sign up
              <LogIn className="size-4.5" aria-hidden />
            </Link>
          )}
          {status === 'authenticated' && <NotificationBell />}
          {/* Pages can portal extra actions here, e.g. the list/grid switch on Explore. */}
          <div id="mobile-header-actions" className="flex items-center" />
        </div>
      </div>
    </header>
  )
}
