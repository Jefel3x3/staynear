/**
 * DEMO DATA STORE — in-memory only.
 *
 * Holds a copy of the fixtures for this browser tab. Every change is lost on reload.
 * This exists so the frontend can be demonstrated before the backend is built;
 * it is not a database and must never ship as one.
 */
import {
  conversationFixtures,
  favoriteFixtures,
  inquiryFixtures,
  messageFixtures,
  notificationFixtures,
  recentlyViewedFixtures,
  reportFixtures,
  reviewFixtures,
  verificationFixtures,
} from './fixtures/activity'
import { propertyFixtures } from './fixtures/properties'
import { userFixtures } from './fixtures/users'
import type { PlatformSettings, Property } from '@/types'

export const db = {
  users: structuredClone(userFixtures),
  properties: structuredClone(propertyFixtures),
  conversations: structuredClone(conversationFixtures),
  messages: structuredClone(messageFixtures),
  inquiries: structuredClone(inquiryFixtures),
  notifications: structuredClone(notificationFixtures),
  reports: structuredClone(reportFixtures),
  reviews: structuredClone(reviewFixtures),
  verifications: structuredClone(verificationFixtures),
  favorites: structuredClone(favoriteFixtures),
  recentlyViewed: structuredClone(recentlyViewedFixtures),
  session: { userId: null as string | null },
  settings: {
    announcement: '',
    requireListingReview: true,
    autoHideReportThreshold: 3,
  } as PlatformSettings,
}

/** Open reports against a listing. */
export function openReportCount(propertyId: string): number {
  return db.reports.filter((r) => r.targetType === 'property' && r.targetId === propertyId && r.status === 'open').length
}

/**
 * Whether a live listing appears in search: its owner isn't suspended and it hasn't
 * reached the platform's open-report limit.
 */
export function isListed(property: Property): boolean {
  if (property.status !== 'active') return false
  const owner = db.users.find((u) => u.id === property.ownerId)
  if (owner?.accountStatus === 'suspended') return false
  const limit = db.settings.autoHideReportThreshold
  return limit === null || openReportCount(property.id) < limit
}

/* ---------- Simulated network ---------- */

const errorMode = typeof window !== 'undefined' && new URLSearchParams(window.location.search).has('demo-error')

export class DemoServiceError extends Error {
  constructor(message: string) {
    super(message)
    this.name = 'DemoServiceError'
  }
}

/**
 * Waits like a network call would. Add `?demo-error` to the URL to make every call
 * fail, which is how the error states can be reviewed.
 */
export async function simulate(minMs = 180, maxMs = 480): Promise<void> {
  await new Promise((resolve) => setTimeout(resolve, minMs + Math.random() * (maxMs - minMs)))
  if (errorMode) throw new DemoServiceError('The demo is set to fail requests (?demo-error is in the address).')
}

/** Returns a copy so screens can't change the store by accident. */
export const copy = <T>(value: T): T => structuredClone(value)

export const newId = (prefix: string): string => `${prefix}-${crypto.randomUUID().slice(0, 8)}`

export const now = (): string => new Date().toISOString()

export function notFound(what: string): never {
  throw new DemoServiceError(`${what} was not found.`)
}

/* ---------- Simple event bus for "real-time" subscriptions ---------- */

type Listener = () => void
const listeners = new Map<string, Set<Listener>>()

export function on(topic: string, listener: Listener): () => void {
  const set = listeners.get(topic) ?? new Set<Listener>()
  set.add(listener)
  listeners.set(topic, set)
  return () => {
    set.delete(listener)
  }
}

export function emit(topic: string): void {
  for (const listener of listeners.get(topic) ?? []) listener()
}

export const topics = {
  conversations: (userId: string) => `conversations:${userId}`,
  messages: (conversationId: string) => `messages:${conversationId}`,
  notifications: (userId: string) => `notifications:${userId}`,
}
