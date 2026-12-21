import { Menu } from 'lucide-react'
import { NavLink } from 'react-router'
import { MOBILE_TABS, type NavItem } from '@/config/navigation'
import { useUnreadMessageCount } from '@/stores/live'
import { useSession } from '@/stores/session'
import { useUi } from '@/stores/ui'
import { cn } from '@/utils/cn'

const tabClass = 'relative grid h-full flex-1 place-items-center text-ink transition-colors hover:text-navy-800'

/** The active tab gets the short navy line above its icon, as in the references. */
function ActiveLine({ active }: { active: boolean }) {
  return (
    <span
      aria-hidden
      className={cn('absolute top-0 h-[3px] w-10 rounded-b-full bg-navy-800 transition-opacity', active ? 'opacity-100' : 'opacity-0')}
    />
  )
}

function Tab({ item, unread }: { item: NavItem; unread: number }) {
  const Icon = item.icon
  const showDot = item.badge === 'messages' && unread > 0
  return (
    <NavLink
      to={item.to}
      end={item.end}
      aria-label={showDot ? `${item.label}, ${unread} unread` : item.label}
      className={({ isActive }) => cn(tabClass, isActive && 'text-navy-800')}
    >
      {({ isActive }) => (
        <>
          <ActiveLine active={isActive} />
          <span className="relative">
            <Icon className="size-6" strokeWidth={isActive ? 2 : 1.6} aria-hidden />
            {showDot && <span className="absolute -top-0.5 -right-1 size-2.5 rounded-full bg-coral-500 ring-2 ring-white" />}
          </span>
        </>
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
      className="fixed inset-x-0 bottom-0 z-40 border-t border-line bg-surface pb-safe shadow-bar md:hidden"
    >
      <div className={cn('flex items-stretch', TAB_BAR_HEIGHT)}>
        {tabs.map((item) => (
          <Tab key={item.to} item={item} unread={unread} />
        ))}
        <button type="button" className={tabClass} aria-label="Menu" aria-expanded={menuOpen} onClick={() => setMenuOpen(true)}>
          <ActiveLine active={menuOpen} />
          <Menu className="size-6" strokeWidth={1.6} aria-hidden />
        </button>
      </div>
    </nav>
  )
}
