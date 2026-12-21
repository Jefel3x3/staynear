const pesoFormatter = new Intl.NumberFormat('en-PH', {
  style: 'currency',
  currency: 'PHP',
  maximumFractionDigits: 0,
})

/** ₱8,500 */
export function formatPeso(amount: number): string {
  return pesoFormatter.format(amount)
}

/** ₱8.5k — for compact map pins */
export function formatPesoCompact(amount: number): string {
  if (amount < 1000) return `₱${amount}`
  const thousands = amount / 1000
  return `₱${Number.isInteger(thousands) ? thousands : thousands.toFixed(1)}k`
}

export function formatDistance(km: number): string {
  return km < 1 ? `${Math.round(km * 1000)} m` : `${km.toFixed(1)} km`
}

const dateFormatter = new Intl.DateTimeFormat('en-PH', { month: 'short', day: 'numeric', year: 'numeric' })
const shortDateFormatter = new Intl.DateTimeFormat('en-PH', { month: 'short', day: 'numeric' })
const timeFormatter = new Intl.DateTimeFormat('en-PH', { hour: 'numeric', minute: '2-digit' })

/** Jun 4, 2026 */
export function formatDate(iso: string): string {
  return dateFormatter.format(new Date(iso))
}

/** 3:42 PM */
export function formatTime(iso: string): string {
  return timeFormatter.format(new Date(iso))
}

/** "Just now", "5 min ago", "3 h ago", "Yesterday", "Jun 4" */
export function formatRelative(iso: string, now: Date = new Date()): string {
  const date = new Date(iso)
  const seconds = Math.round((now.getTime() - date.getTime()) / 1000)
  if (seconds < 60) return 'Just now'
  const minutes = Math.round(seconds / 60)
  if (minutes < 60) return `${minutes} min ago`
  const hours = Math.round(minutes / 60)
  if (hours < 24) return `${hours} h ago`
  const days = Math.round(hours / 24)
  if (days === 1) return 'Yesterday'
  if (days < 7) return `${days} days ago`
  return date.getFullYear() === now.getFullYear()
    ? shortDateFormatter.format(date)
    : dateFormatter.format(date)
}

/** "Today", "Yesterday", or a date — used for chat day separators */
export function formatDay(iso: string, now: Date = new Date()): string {
  const date = new Date(iso)
  const startOf = (d: Date) => new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime()
  const diffDays = Math.round((startOf(now) - startOf(date)) / 86_400_000)
  if (diffDays === 0) return 'Today'
  if (diffDays === 1) return 'Yesterday'
  return dateFormatter.format(date)
}

export function pluralize(count: number, singular: string, plural = `${singular}s`): string {
  return `${count} ${count === 1 ? singular : plural}`
}

export function initials(fullName: string): string {
  return fullName
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((part) => part[0]?.toUpperCase() ?? '')
    .join('')
}
