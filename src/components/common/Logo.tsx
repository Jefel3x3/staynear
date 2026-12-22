import { Link } from 'react-router'
import { ROUTES } from '@/constants/routes'
import { cn } from '@/utils/cn'

export function LogoMark({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 32 32" className={cn('size-7', className)} aria-hidden>
      <path
        fill="currentColor"
        d="M16 1.5c-6.4 0-11.5 5-11.5 11.3 0 7.9 9.6 16.4 10.4 17.1.6.5 1.5.5 2.2 0 .8-.7 10.4-9.2 10.4-17.1C27.5 6.5 22.4 1.5 16 1.5Z"
      />
      <path fill="#fff" d="M16 7.2 9.6 12.6v6.6c0 .6.4 1 1 1h3.4v-4.4h4v4.4h3.4c.6 0 1-.4 1-1v-6.6L16 7.2Z" />
      <circle cx="23.5" cy="8.5" r="2.6" fill="var(--color-available)" />
    </svg>
  )
}

/** Pin mark + "StayNear" wordmark. `markOnly` matches the compact desktop header in the references. */
export function Logo({ markOnly = false, className, size = 'md' }: { markOnly?: boolean; className?: string; size?: 'md' | 'lg' }) {
  return (
    <Link
      to={ROUTES.home}
      className={cn('inline-flex items-center gap-1.5 rounded-xs text-charcoal', className)}
      aria-label="StayNear home"
    >
      <LogoMark className={size === 'lg' ? 'size-10' : 'size-7'} />
      {!markOnly && (
        <span className={cn('font-semibold tracking-tight', size === 'lg' ? 'text-3xl' : 'text-lg')}>StayNear</span>
      )}
    </Link>
  )
}
