import { create } from 'zustand'
import { services, type RegisterInput } from '@/services'
import type { User, WorkspaceRole } from '@/types'

type SessionStatus = 'loading' | 'guest' | 'authenticated'

interface SessionState {
  status: SessionStatus
  user: User | null
  /** Which dashboard is active. UI only — the backend decides what a user may do. */
  workspace: WorkspaceRole
  init: () => Promise<void>
  signIn: (email: string, password: string) => Promise<User>
  signInAsDemo: (userId: string) => Promise<User>
  register: (input: RegisterInput) => Promise<User>
  signOut: () => Promise<void>
  /** Replace the cached user after a profile change. */
  setUser: (user: User) => void
  setWorkspace: (workspace: WorkspaceRole) => void
}

export function defaultWorkspace(user: User | null): WorkspaceRole {
  if (user?.isAdmin) return 'admin'
  if (user?.ownerEnabled) return 'owner'
  return 'renter'
}

export function availableWorkspaces(user: User | null): WorkspaceRole[] {
  if (!user) return []
  const list: WorkspaceRole[] = ['renter']
  if (user.ownerEnabled) list.push('owner')
  if (user.isAdmin) list.push('admin')
  return list
}

export const useSession = create<SessionState>((set, get) => {
  const startSession = (user: User): User => {
    set({ status: 'authenticated', user, workspace: defaultWorkspace(user) })
    return user
  }

  return {
    status: 'loading',
    user: null,
    workspace: 'renter',

    async init() {
      try {
        const user = await services.auth.getCurrentUser()
        if (user) startSession(user)
        else set({ status: 'guest', user: null, workspace: 'renter' })
      } catch {
        set({ status: 'guest', user: null, workspace: 'renter' })
      }
    },

    signIn: async (email, password) => startSession(await services.auth.signIn(email, password)),

    async signInAsDemo(userId) {
      if (!services.auth.signInAsDemo) throw new Error('Demo accounts are not available.')
      return startSession(await services.auth.signInAsDemo(userId))
    },

    register: async (input) => startSession(await services.auth.register(input)),

    async signOut() {
      await services.auth.signOut()
      set({ status: 'guest', user: null, workspace: 'renter' })
    },

    setUser(user) {
      const { workspace } = get()
      const allowed = availableWorkspaces(user)
      set({ user, workspace: allowed.includes(workspace) ? workspace : defaultWorkspace(user) })
    },

    setWorkspace(workspace) {
      if (availableWorkspaces(get().user).includes(workspace)) set({ workspace })
    },
  }
})

/** Convenience selector for the signed-in user's id. */
export const useUserId = (): string | null => useSession((s) => s.user?.id ?? null)
