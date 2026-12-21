import { matchesFilters, sortProperties } from '@/features/search/filterProperties'
import type { PropertyService, RoomService } from '@/services/contracts'
import type { Property, PropertyDraft, Room } from '@/types'
import { copy, db, isListed, newId, notFound, now, simulate } from './db'
import { notify } from './notify'

function find(id: string): Property {
  return db.properties.find((p) => p.id === id) ?? notFound('Listing')
}

/** A submitted listing waits for review unless the platform setting lets it go straight live. */
function submittedStatus(): Property['status'] {
  return db.settings.requireListingReview ? 'pending' : 'active'
}

function withRoomIds(rooms: Room[]): Room[] {
  return rooms.map((room) => ({ ...room, id: room.id || newId('r') }))
}

export const mockPropertyService: PropertyService = {
  async search({ filters, sort, page, pageSize }) {
    await simulate(250, 550)
    const matches = db.properties.filter((p) => isListed(p) && matchesFilters(p, filters))
    const sorted = sortProperties(matches, sort, filters)
    const start = (page - 1) * pageSize
    return {
      items: copy(sorted.slice(start, start + pageSize)),
      total: sorted.length,
      page,
      pageSize,
      hasMore: start + pageSize < sorted.length,
    }
  },

  async getById(id) {
    await simulate()
    const property = db.properties.find((p) => p.id === id)
    return property ? copy(property) : null
  },

  async getListing(id, viewerId) {
    await simulate()
    const property = db.properties.find((p) => p.id === id)
    if (!property) return null
    const viewer = viewerId ? db.users.find((u) => u.id === viewerId) : undefined
    if (property.ownerId === viewerId || viewer?.isAdmin) return copy(property)
    return isListed(property) ? copy(property) : null
  },

  async recordView(id, viewerId) {
    await simulate(50, 120)
    const property = db.properties.find((p) => p.id === id)
    const viewer = viewerId ? db.users.find((u) => u.id === viewerId) : undefined
    if (!property || property.status !== 'active' || property.ownerId === viewerId || viewer?.isAdmin) return
    property.viewCount += 1
  },

  async getMany(ids) {
    await simulate()
    // Keep the caller's order (e.g. most recently saved first).
    return copy(ids.map((id) => db.properties.find((p) => p.id === id)).filter((p): p is Property => !!p))
  },

  async listByOwner(ownerId) {
    await simulate()
    return copy(
      db.properties.filter((p) => p.ownerId === ownerId).sort((a, b) => b.updatedAt.localeCompare(a.updatedAt)),
    )
  },

  async create(ownerId, draft: PropertyDraft, submit) {
    await simulate(500, 900)
    const property: Property = {
      ...copy(draft),
      rooms: withRoomIds(draft.rooms),
      id: newId('sn'),
      ownerId,
      status: submit ? submittedStatus() : 'draft',
      verificationStatus: 'unverified',
      rejectionReason: null,
      reportCount: 0,
      viewCount: 0,
      createdAt: now(),
      updatedAt: now(),
    }
    db.properties.unshift(property)
    return copy(property)
  },

  async update(id, draft, submit) {
    await simulate(500, 900)
    const property = find(id)
    Object.assign(property, copy(draft), {
      rooms: withRoomIds(draft.rooms),
      status: submit ? submittedStatus() : property.status,
      rejectionReason: submit ? null : property.rejectionReason,
      updatedAt: now(),
    })
    return copy(property)
  },

  async duplicate(id) {
    await simulate()
    const source = find(id)
    const duplicate: Property = {
      ...copy(source),
      id: newId('sn'),
      name: `${source.name} (copy)`,
      rooms: source.rooms.map((room) => ({ ...room, id: newId('r'), occupied: 0, status: 'available' })),
      status: 'draft',
      verificationStatus: 'unverified',
      rejectionReason: null,
      reportCount: 0,
      viewCount: 0,
      createdAt: now(),
      updatedAt: now(),
    }
    db.properties.unshift(duplicate)
    return copy(duplicate)
  },

  async delete(id) {
    await simulate()
    find(id)
    db.properties = db.properties.filter((p) => p.id !== id)
    for (const userId of Object.keys(db.favorites)) {
      db.favorites[userId] = (db.favorites[userId] ?? []).filter((pid) => pid !== id)
    }
  },

  async listAll() {
    await simulate()
    return copy([...db.properties].sort((a, b) => b.updatedAt.localeCompare(a.updatedAt)))
  },

  async setStatus(id, status, reason) {
    await simulate()
    const property = find(id)
    property.status = status
    property.rejectionReason = status === 'rejected' ? (reason ?? null) : null
    property.updatedAt = now()
    if (status === 'active') {
      notify(property.ownerId, 'listing-approved', `${property.name} is live`, 'Renters can find it in search now.', `/properties/${id}`, { property })
    } else if (status === 'rejected') {
      notify(property.ownerId, 'listing-rejected', `${property.name} needs a few changes`, reason ?? 'Open the listing to see what to fix.', '/owner/properties', { property })
    } else if (status === 'archived') {
      notify(property.ownerId, 'listing-rejected', `${property.name} was taken down`, reason ?? 'Contact StayNear support if you think this is a mistake.', '/owner/properties', { property })
    }
    return copy(property)
  },

  async setVerification(id, status) {
    await simulate()
    const property = find(id)
    property.verificationStatus = status
    property.updatedAt = now()
    return copy(property)
  },
}

export const mockRoomService: RoomService = {
  async save(propertyId, room) {
    await simulate()
    const property = find(propertyId)
    const saved: Room = {
      ...room,
      id: room.id || newId('r'),
      // Keep status honest: a room can't be "available" when every slot is taken.
      status: room.status === 'available' && room.occupied >= room.capacity ? 'full' : room.status,
    }
    const index = property.rooms.findIndex((r) => r.id === saved.id)
    const wasOpen = index >= 0 && property.rooms[index]?.status === 'available'
    if (index >= 0) property.rooms[index] = saved
    else property.rooms.push(saved)
    property.updatedAt = now()

    if (!wasOpen && saved.status === 'available') {
      for (const [userId, ids] of Object.entries(db.favorites)) {
        if (ids.includes(propertyId)) {
          notify(userId, 'availability', `${saved.name} at ${property.name} is free again`, 'You saved this place.', `/properties/${propertyId}`, { property })
        }
      }
    }
    return copy(property)
  },

  async remove(propertyId, roomId) {
    await simulate()
    const property = find(propertyId)
    property.rooms = property.rooms.filter((r) => r.id !== roomId)
    property.updatedAt = now()
    return copy(property)
  },
}
