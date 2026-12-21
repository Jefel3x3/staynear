import { ROUTES } from '@/constants/routes'
import { WORKSPACE_HOME } from '@/config/navigation'
import { defaultWorkspace } from '@/stores/session'
import type { User } from '@/types'

/** Only same-site paths are allowed after sign-in, so a link can't send people elsewhere. */
export function safeNext(next: string | null): string | null {
  if (!next || !next.startsWith('/') || next.startsWith('//') || next.startsWith('/\\')) return null
  if (next.startsWith(ROUTES.login) || next.startsWith(ROUTES.register)) return null
  return next
}

export function homeFor(user: User | null): string {
  return WORKSPACE_HOME[defaultWorkspace(user)]
}

export function withNext(path: string, next: string | null): string {
  return next ? `${path}?next=${encodeURIComponent(next)}` : path
}
