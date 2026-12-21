import { create } from 'zustand'

/**
 * A counter that mutations bump so every loaded list refreshes.
 * Simple stand-in for query-cache invalidation while the app runs on demo data.
 */
export const useDataVersion = create<{ version: number; bump: () => void }>((set) => ({
  version: 0,
  bump: () => set((s) => ({ version: s.version + 1 })),
}))

export const invalidateData = (): void => useDataVersion.getState().bump()
