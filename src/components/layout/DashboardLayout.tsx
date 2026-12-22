import { Suspense, type ReactNode } from 'react'
import { NavLink, Outlet } from 'react-router'
import { LoadingState } from '@/components/common/states'
import { CountBubble } from '@/components/ui/misc'
import { DASHBOARD_NAV, WORKSPACE_LABELS } from '@/config/navigation'
import { useUnreadMessageCount, useUnreadNotificationCount } from '@/stores/live'
import { useSession } from '@/stores/session'
import type { WorkspaceRole } from '@/types'
import { cn } from '@/utils/cn'

function useBadgeCounts() {
  const userId = useSession((s) => s.user?.id ?? null)
  return { messages: useUnreadMessageCount(userId), notifications: useUnreadNotificationCount() }
}

/**
 * Dashboard shell. Desktop: a left section menu. Tablet and phone: the same sections
 * as a scrolling row of tabs, so nothing is hidden behind the menu button.
 */
export function DashboardLayout({ workspace }: { workspace: WorkspaceRole }) {
  const items = DASHBOARD_NAV[workspace]
  const counts = useBadgeCounts()

  return (
    <div className="mx-auto w-full max-w-[1280px] flex-1 lg:grid lg:grid-cols-[232px_minmax(0,1fr)] lg:gap-10 lg:px-6 lg:py-8">
      <aside className="hidden lg:block">
        <nav aria-label={`${WORKSPACE_LABELS[workspace]} sections`} className="sticky top-24 flex flex-col gap-0.5">
          <p className="px-4 pb-2 text-sm font-semibold text-muted">{WORKSPACE_LABELS[workspace]}</p>
          {items.map((item) => {
            const Icon = item.icon
            const count = item.badge ? counts[item.badge] : 0
            return (
              <NavLink
                key={item.to}
                to={item.to}
                end={item.end}
                className={({ isActive }) =>
                  cn(
                    'group flex min-h-11 items-center gap-3 rounded-full px-4 text-sm font-medium text-ink transition-colors duration-150 hover:bg-white/60',
                    isActive && 'bg-charcoal text-white hover:bg-charcoal [&_svg]:text-white/80',
                  )
                }
              >
                <Icon className="size-[18px] text-muted" aria-hidden />
                <span className="flex-1">{item.label}</span>
                <CountBubble count={count} className="group-aria-[current=page]:bg-white group-aria-[current=page]:text-charcoal" />
              </NavLink>
            )
          })}
        </nav>
      </aside>

      <div className="min-w-0">
        <nav
          aria-label={`${WORKSPACE_LABELS[workspace]} sections`}
          className="scrollbar-none sticky top-14 z-30 flex gap-2 overflow-x-auto bg-fog/90 px-4 py-2.5 backdrop-blur-md md:top-16 md:px-6 lg:hidden"
        >
          {items.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.end}
              className={({ isActive }) =>
                cn(
                  'group flex h-10 shrink-0 items-center gap-1.5 rounded-full bg-white px-4 text-sm font-semibold whitespace-nowrap text-ink transition-colors duration-150',
                  isActive && 'bg-charcoal text-white',
                )
              }
            >
              {item.label}
              <CountBubble count={item.badge ? counts[item.badge] : 0} className="group-aria-[current=page]:bg-white group-aria-[current=page]:text-charcoal" />
            </NavLink>
          ))}
        </nav>
        <div data-reveal className="px-4 py-6 md:px-6 lg:p-0">
          {/* Its own fallback keeps the sidebar on screen while a page's code downloads. */}
          <Suspense fallback={<LoadingState />}>
            <Outlet />
          </Suspense>
        </div>
      </div>
    </div>
  )
}

/** Shared pages (notifications, account) shown inside whichever dashboard is active. */
export function ActiveWorkspaceLayout() {
  const workspace = useSession((s) => s.workspace)
  return <DashboardLayout workspace={workspace} />
}

/** Title row used at the top of every dashboard page. */
export function PageHeader({
  title,
  description,
  actions,
  className,
}: {
  title: ReactNode
  description?: ReactNode
  actions?: ReactNode
  className?: string
}) {
  return (
    <div className={cn('mb-6 flex flex-wrap items-end justify-between gap-x-6 gap-y-3', className)}>
      <div className="min-w-0">
        <h1 className="text-[1.75rem] leading-tight font-semibold tracking-[-0.02em] text-balance text-ink md:text-[2rem]">{title}</h1>
        {description && <p className="mt-1 text-sm text-muted">{description}</p>}
      </div>
      {actions && <div className="flex flex-wrap items-center gap-x-5 gap-y-2">{actions}</div>}
    </div>
  )
}
