/**
 * Route guards. These only decide what the interface shows. Real protection must be
 * enforced by the backend (security rules / API checks) — never by these components.
 */
import { Lock, ShieldOff } from 'lucide-react'
import { useEffect, type ReactNode } from 'react'
import { Link, Navigate, useLocation } from 'react-router'
import { EmptyState, LoadingState } from '@/components/common/states'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { availableWorkspaces, useSession } from '@/stores/session'
import type { WorkspaceRole } from '@/types'

export function RequireAuth({ children }: { children: ReactNode }) {
  const status = useSession((s) => s.status)
  const { pathname, search } = useLocation()
  if (status === 'loading') return <LoadingState label="Checking your account" className="flex-1" />
  if (status === 'guest') {
    return <Navigate to={`${ROUTES.login}?next=${encodeURIComponent(pathname + search)}`} replace />
  }
  return children
}

/** Requires a workspace and makes it the active one, so the menus match the page. */
export function RequireWorkspace({ workspace, children }: { workspace: WorkspaceRole; children: ReactNode }) {
  const user = useSession((s) => s.user)
  const active = useSession((s) => s.workspace)
  const setWorkspace = useSession((s) => s.setWorkspace)
  const allowed = availableWorkspaces(user).includes(workspace)

  useEffect(() => {
    if (allowed && active !== workspace) setWorkspace(workspace)
  }, [allowed, active, workspace, setWorkspace])

  if (allowed) return children

  if (workspace === 'owner') {
    return (
      <EmptyState
        icon={Lock}
        title="Owner tools aren’t turned on for this account"
        description="Listing a property adds owner tools to the same account you rent with."
        action={
          <>
            <Button asChild variant="primary">
              <Link to={`${ROUTES.account}#owner`}>Turn on owner tools</Link>
            </Button>
            <Button asChild variant="outline">
              <Link to={ROUTES.explore}>Back to places</Link>
            </Button>
          </>
        }
        className="flex-1"
      />
    )
  }
  return (
    <EmptyState
      icon={ShieldOff}
      title="You don’t have access to this page"
      description="This area is only for StayNear administrators."
      action={
        <Button asChild variant="outline">
          <Link to={ROUTES.home}>Go to the home page</Link>
        </Button>
      }
      className="flex-1"
    />
  )
}
