import type { UserService } from '@/services/contracts'
import type { User } from '@/types'
import { copy, db, DemoServiceError, notFound, now, simulate } from './db'

const RESPONSE_TIMES: Record<string, string> = {
  'u-ramon': 'Usually replies within an hour',
  'u-teresita': 'Usually replies within a day',
  'u-jun': 'Usually replies within a few hours',
}

function find(id: string): User {
  return db.users.find((u) => u.id === id) ?? notFound('User')
}

function touch(user: User): User {
  user.updatedAt = now()
  return copy(user)
}

export const mockUserService: UserService = {
  async getById(id) {
    await simulate()
    const user = db.users.find((u) => u.id === id)
    return user ? copy(user) : null
  },

  async getMany(ids) {
    await simulate()
    return copy(db.users.filter((u) => ids.includes(u.id)))
  },

  async getPublicOwner(ownerId) {
    await simulate()
    const user = db.users.find((u) => u.id === ownerId)
    if (!user) return null
    return {
      id: user.id,
      fullName: user.fullName,
      avatarUrl: user.avatarUrl,
      verified: user.ownerVerificationStatus === 'verified',
      memberSince: user.createdAt,
      responseTime: RESPONSE_TIMES[user.id] ?? null,
    }
  },

  async getDisplayNames(ids) {
    await simulate(80, 200)
    const names: Record<string, string> = {}
    for (const user of db.users) {
      if (!ids.includes(user.id)) continue
      const [first = user.fullName, ...rest] = user.fullName.split(' ')
      const last = rest.at(-1)
      names[user.id] = last ? `${first} ${last[0]}.` : first
    }
    return names
  },

  async getRenterCard(renterId, viewerId) {
    await simulate()
    const renter = db.users.find((u) => u.id === renterId)
    const viewer = db.users.find((u) => u.id === viewerId)
    if (!renter || !viewer) return null
    // Mirrors the rule the backend must enforce: only the renter, admins, and owners
    // who received an inquiry from this renter may see the profile.
    const allowed =
      renterId === viewerId || viewer.isAdmin || db.inquiries.some((i) => i.renterId === renterId && i.ownerId === viewerId)
    if (!allowed) return null
    const showPhone =
      renterId === viewerId ||
      db.inquiries.some((i) => i.renterId === renterId && i.ownerId === viewerId && i.status === 'accepted')
    return copy({
      id: renter.id,
      fullName: renter.fullName,
      avatarUrl: renter.avatarUrl,
      city: renter.city,
      memberSince: renter.createdAt,
      emailVerified: renter.emailVerified,
      profile: renter.renterProfile,
      phoneNumber: showPhone ? renter.phoneNumber : null,
    })
  },

  async update(id, update) {
    await simulate()
    return touch(Object.assign(find(id), update))
  },

  async updateRenterProfile(id, profile) {
    await simulate()
    const user = find(id)
    // Certification is decided by StayNear, never by the person editing their profile.
    user.renterProfile = { ...profile, certified: user.renterProfile?.certified ?? false }
    return touch(user)
  },

  async enableOwner(id) {
    await simulate()
    const user = find(id)
    user.ownerEnabled = true
    return touch(user)
  },

  async list() {
    await simulate()
    return copy(db.users)
  },

  async setAccountStatus(id, status) {
    await simulate()
    const user = find(id)
    if (user.isAdmin && status === 'suspended') throw new DemoServiceError('Administrator accounts can’t be suspended here.')
    user.accountStatus = status
    return touch(user)
  },
}
