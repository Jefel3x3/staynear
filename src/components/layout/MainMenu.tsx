import { CircleHelp, Info, LogOut, Mail, Map, Plus, Search } from 'lucide-react'
import { toast } from 'sonner'
import { NavLink, useNavigate } from 'react-router'
import { Dialog, SheetContent } from '@/components/ui/dialog'
import { Avatar, CountBubble } from '@/components/ui/misc'
import { Button } from '@/components/ui/button'
import { DASHBOARD_NAV, WORKSPACE_HOME, WORKSPACE_LABELS, type NavItem } from '@/config/navigation'
import { ROUTES } from '@/constants/routes'
import { useUnreadMessageCount, useUnreadNotificationCount } from '@/stores/live'
import { availableWorkspaces, useSession } from '@/stores/session'
import { useUi } from '@/stores/ui'
import type { WorkspaceRole } from '@/types'
import { cn } from '@/utils/cn'
import { useLoginHref } from '@/hooks/useLoginHref'

function MenuLink({ item, onNavigate, count = 0 }: { item: NavItem; onNavigate: () => void; count?: number }) {
  const Icon = item.icon
  return (
    <NavLink
      to={item.to}
      end={item.end}
      onClick={onNavigate}
      className={({ isActive }) =>
        cn(
          'flex min-h-11 items-center gap-3 rounded-full px-4 text-[0.9375rem] font-medium text-ink transition-colors duration-150 hover:bg-stone',
          isActive && 'bg-charcoal text-white hover:bg-charcoal [&_svg]:text-white/80',
        )
      }
    >
      <Icon className="size-[18px] text-muted" aria-hidden />
      <span className="flex-1">{item.label}</span>
      <CountBubble count={count} />
    </NavLink>
  )
}

function Section({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div className="px-3 py-3">
      <h3 className="field-label px-3 pb-1.5">{title}</h3>
      <nav className="flex flex-col gap-0.5" aria-label={title}>
        {children}
      </nav>
    </div>
  )
}

export function MainMenu() {
  const navigate = useNavigate()
  const open = useUi((s) => s.menuOpen)
  const setOpen = useUi((s) => s.setMenuOpen)
  const { status, user, workspace, setWorkspace, signOut } = useSession()
  const unreadMessages = useUnreadMessageCount(user?.id ?? null)
  const unreadNotifications = useUnreadNotificationCount()
  const loginHref = useLoginHref()
  const close = () => setOpen(false)
  const workspaces = availableWorkspaces(user)

  function switchWorkspace(next: WorkspaceRole) {
    setWorkspace(next)
    close()
    navigate(WORKSPACE_HOME[next])
  }

  async function handleSignOut() {
    close()
    await signOut()
    toast.success('You’re signed out.')
    navigate(ROUTES.home)
  }

  return (
    <Dialog open={open} onOpenChange={setOpen}>
      <SheetContent title="Menu" className="w-[min(22rem,90vw)]">
        {status === 'authenticated' && user ? (
          <div className="border-b border-line px-6 py-5">
            <div className="flex items-center gap-3">
              <Avatar name={user.fullName} src={user.avatarUrl} size={44} />
              <div className="min-w-0">
                <p className="truncate font-semibold">{user.fullName}</p>
                <p className="truncate text-sm text-muted">{user.email}</p>
              </div>
            </div>
            {workspaces.length > 1 && (
              <div className="mt-4 flex rounded-sm border border-line p-0.5" role="group" aria-label="Switch dashboard">
                {workspaces.map((w) => (
                  <button
                    key={w}
                    type="button"
                    aria-pressed={workspace === w}
                    onClick={() => switchWorkspace(w)}
                    className={cn(
                      'flex-1 rounded-xs px-2 py-1.5 text-sm font-medium transition-colors',
                      workspace === w ? 'bg-charcoal text-white' : 'text-ink hover:bg-page',
                    )}
                  >
                    {WORKSPACE_LABELS[w]}
                  </button>
                ))}
              </div>
            )}
          </div>
        ) : (
          <div className="border-b border-line px-6 py-5">
            <p className="font-semibold">Find a place. Feel at home.</p>
            <p className="mt-1 text-sm text-muted">Sign in to save places and message owners.</p>
            <div className="mt-4 grid grid-cols-2 gap-2">
              <Button variant="outline" asChild>
                <NavLink to={loginHref} onClick={close}>
                  Sign in
                </NavLink>
              </Button>
              <Button asChild>
                <NavLink to={ROUTES.register} onClick={close}>
                  Sign up
                </NavLink>
              </Button>
            </div>
          </div>
        )}

        {status === 'authenticated' && (
          <Section title={workspace === 'renter' ? 'My renting' : workspace === 'owner' ? 'My properties' : 'Administration'}>
            {DASHBOARD_NAV[workspace].map((item) => (
              <MenuLink
                key={item.to}
                item={item}
                onNavigate={close}
                count={item.badge === 'messages' ? unreadMessages : item.badge === 'notifications' ? unreadNotifications : 0}
              />
            ))}
          </Section>
        )}

        <Section title="Browse">
          <MenuLink item={{ label: 'Explore places', to: ROUTES.explore, icon: Search }} onNavigate={close} />
          <MenuLink item={{ label: 'Map view', to: ROUTES.map, icon: Map }} onNavigate={close} />
          {status === 'authenticated' && user && !user.ownerEnabled && (
            <MenuLink item={{ label: 'List your property', to: ROUTES.owner.overview, icon: Plus }} onNavigate={close} />
          )}
        </Section>

        <Section title="StayNear">
          <MenuLink item={{ label: 'About', to: ROUTES.about, icon: Info }} onNavigate={close} />
          <MenuLink item={{ label: 'Questions & answers', to: ROUTES.faq, icon: CircleHelp }} onNavigate={close} />
          <MenuLink item={{ label: 'Contact us', to: ROUTES.contact, icon: Mail }} onNavigate={close} />
        </Section>

        {status === 'authenticated' && (
          <div className="border-t border-line px-3 py-3">
            <button
              type="button"
              onClick={handleSignOut}
              className="flex min-h-11 w-full items-center gap-3 rounded-full px-4 text-[0.9375rem] font-medium text-ink transition-colors duration-150 hover:bg-stone"
            >
              <LogOut className="size-[18px] text-muted" aria-hidden />
              Sign out
            </button>
          </div>
        )}
      </SheetContent>
    </Dialog>
  )
}
