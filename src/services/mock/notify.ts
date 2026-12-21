import type { NotificationType, Property, User } from '@/types'
import { db, emit, newId, now, topics } from './db'

/** What a notification is about: who did it, and which place. Both optional. */
export interface NotificationAbout {
  actor?: Pick<User, 'id' | 'fullName' | 'avatarUrl'> | null
  property?: Pick<Property, 'id' | 'name' | 'photos'> | null
}

export function notificationActor(user: NotificationAbout['actor']) {
  return user ? { id: user.id, name: user.fullName, avatarUrl: user.avatarUrl } : null
}

export function notificationPlace(property: NotificationAbout['property']) {
  if (!property) return null
  const photo = property.photos[0]
  return { id: property.id, name: property.name, photoUrl: photo ? (photo.thumbUrl ?? photo.url) : null }
}

/** Shortens a message for a notification preview and wraps it in quotes. */
export function quote(text: string, max = 110): string {
  const clean = text.replace(/\s+/g, ' ').trim()
  return `“${clean.length > max ? `${clean.slice(0, max - 1).trimEnd()}…` : clean}”`
}

/** Demo stand-in for notifications a backend would create. */
export function notify(
  userId: string,
  type: NotificationType,
  title: string,
  body: string,
  link: string | null,
  about: NotificationAbout = {},
): void {
  db.notifications.unshift({
    id: newId('n'),
    userId,
    type,
    actor: notificationActor(about.actor),
    place: notificationPlace(about.property),
    title,
    body,
    link,
    read: false,
    createdAt: now(),
  })
  emit(topics.notifications(userId))
}
