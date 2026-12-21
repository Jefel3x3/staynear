import type { FavoriteService, RecentlyViewedService } from '@/services/contracts'
import { db, simulate } from './db'

const RECENT_LIMIT = 12

export const mockFavoriteService: FavoriteService = {
  async getFavoriteIds(userId) {
    await simulate(80, 200)
    return [...(db.favorites[userId] ?? [])]
  },

  async add(userId, propertyId) {
    await simulate(120, 260)
    const list = db.favorites[userId] ?? []
    db.favorites[userId] = [propertyId, ...list.filter((id) => id !== propertyId)]
  },

  async remove(userId, propertyId) {
    await simulate(120, 260)
    db.favorites[userId] = (db.favorites[userId] ?? []).filter((id) => id !== propertyId)
  },
}

export const mockRecentlyViewedService: RecentlyViewedService = {
  async list(userId) {
    await simulate(80, 200)
    return [...(db.recentlyViewed[userId] ?? [])]
  },

  async record(userId, propertyId) {
    // Fire-and-forget in the UI, so keep it quick.
    await simulate(20, 60)
    const list = db.recentlyViewed[userId] ?? []
    db.recentlyViewed[userId] = [propertyId, ...list.filter((id) => id !== propertyId)].slice(0, RECENT_LIMIT)
  },

  async remove(userId, propertyId) {
    await simulate(80, 200)
    db.recentlyViewed[userId] = (db.recentlyViewed[userId] ?? []).filter((id) => id !== propertyId)
  },

  async clear(userId) {
    await simulate(120, 260)
    db.recentlyViewed[userId] = []
  },
}
