import { create } from 'zustand'
import { services } from '@/services'

interface FavoritesState {
  userId: string | null
  ids: string[]
  /** True once the signed-in user's saved ids have arrived. */
  loaded: boolean
  /** Property ids with a save/unsave request in flight. */
  pending: string[]
  load: (userId: string | null) => Promise<void>
  /** Optimistic toggle; rolls back and rethrows if the request fails. */
  toggle: (propertyId: string) => Promise<boolean>
}

export const useFavorites = create<FavoritesState>((set, get) => ({
  userId: null,
  ids: [],
  loaded: false,
  pending: [],

  async load(userId) {
    set({ userId, ids: [], loaded: false })
    if (!userId) return
    try {
      const ids = await services.favorites.getFavoriteIds(userId)
      // Ignore a late response for a user who already signed out.
      if (get().userId === userId) set({ ids, loaded: true })
    } catch {
      // Saved places are a convenience; show an empty list rather than block the app.
      if (get().userId === userId) set({ loaded: true })
    }
  },

  async toggle(propertyId) {
    const { userId, ids, pending } = get()
    if (!userId) throw new Error('Sign in to save places.')
    if (pending.includes(propertyId)) return ids.includes(propertyId)

    const wasSaved = ids.includes(propertyId)
    set({
      ids: wasSaved ? ids.filter((id) => id !== propertyId) : [propertyId, ...ids],
      pending: [...pending, propertyId],
    })
    try {
      if (wasSaved) await services.favorites.remove(userId, propertyId)
      else await services.favorites.add(userId, propertyId)
      return !wasSaved
    } catch (error) {
      set((s) => ({ ids: wasSaved ? [propertyId, ...s.ids] : s.ids.filter((id) => id !== propertyId) }))
      throw error
    } finally {
      set((s) => ({ pending: s.pending.filter((id) => id !== propertyId) }))
    }
  },
}))
