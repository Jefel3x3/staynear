/**
 * DEMO FIXTURES — temporary development data, not real people or listings.
 * Timestamps are relative to page load so the demo always looks current.
 */
const loadedAt = Date.now()

export const minutesAgo = (minutes: number): string => new Date(loadedAt - minutes * 60_000).toISOString()
export const hoursAgo = (hours: number): string => minutesAgo(hours * 60)
export const daysAgo = (days: number): string => minutesAgo(days * 1440)
export const daysFromNow = (days: number): string => minutesAgo(-days * 1440)
