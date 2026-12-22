import { Menu } from 'lucide-react'
import type { ReactNode } from 'react'
import { NavLink } from 'react-router'
import { MOBILE_TABS, type NavItem } from '@/config/navigation'
import { useUnreadMessageCount } from '@/stores/live'
import { useSession } from '@/stores/session'
import { useUi } from '@/stores/ui'
import { cn } from '@/utils/cn'

const tabClass =
  'relative grid h-full flex-1 place-items-center text-white/75 transition-colors duration-200 ease-smooth hover:text-white focus-visible:outline-white'

/** The active tab sits in a white circle, as in the reference's floating bar. */
function TabIcon({ active, children }: { active: boolean; children: ReactNode }) {
  return (
    <span
      className={cn(
        'relative grid size-12 place-items-center rounded-full transition-[background-color,color] duration-200 ease-smooth',
        active && 'bg-white text-charcoal',
      )}
    >
      {children}
    </span>
  )
}

function Tab({ item, unread }: { item: NavItem; unread: number }) {
  const Icon = item.icon
  const showDot = item.badge === 'messages' && unread > 0
  return (
    <NavLink to={item.to} end={item.end} aria-label={showDot ? `${item.label}, ${unread} unread` : item.label} className={tabClass}>
      {({ isActive }) => (
        <TabIcon active={isActive}>
          <Icon className="size-[22px]" strokeWidth={isActive ? 2 : 1.75} aria-hidden />
          {showDot && <span className="absolute top-2.5 right-2.5 size-2.5 rounded-full bg-alert ring-2 ring-charcoal" />}
        </TabIcon>
      )}
    </NavLink>
  )
}

export const TAB_BAR_HEIGHT = 'h-16'

export function MobileTabBar() {
  const status = useSession((s) => s.status)
  const workspace = useSession((s) => s.workspace)
  const userId = useSession((s) => s.user?.id ?? null)
  const unread = useUnreadMessageCount(userId)
  const menuOpen = useUi((s) => s.menuOpen)
  const setMenuOpen = useUi((s) => s.setMenuOpen)
  const tabs = MOBILE_TABS[status === 'authenticated' ? workspace : 'guest']

  return (
    <nav
      aria-label="Main"
      className="fixed inset-x-4 bottom-[max(env(safe-area-inset-bottom),0.75rem)] z-40 mx-auto max-w-md rounded-full glass-dark px-2 shadow-raised md:hidden"
    >
      <div className={cn('flex items-stretch', TAB_BAR_HEIGHT)}>
        {tabs.map((item) => (
          <Tab key={item.to} item={item} unread={unread} />
        ))}
        <button type="button" className={tabClass} aria-label="Menu" aria-expanded={menuOpen} onClick={() => setMenuOpen(true)}>
          <TabIcon active={menuOpen}>
            <Menu className="size-[22px]" strokeWidth={menuOpen ? 2 : 1.75} aria-hidden />
          </TabIcon>
        </button>
      </div>
    </nav>
  )
}
