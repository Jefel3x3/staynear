import { Check } from 'lucide-react'
import { Checkbox as CheckboxPrimitive, Switch as SwitchPrimitive } from 'radix-ui'
import type { ComponentProps, ReactNode } from 'react'
import { cn } from '@/utils/cn'
import { initials } from '@/utils/format'

/* ---------- Checkbox ---------- */

export function Checkbox({ className, ...props }: ComponentProps<typeof CheckboxPrimitive.Root>) {
  return (
    <CheckboxPrimitive.Root
      className={cn(
        'peer grid size-[18px] shrink-0 place-items-center rounded-xs border border-line-strong bg-surface transition-colors data-[state=checked]:border-charcoal data-[state=checked]:bg-charcoal data-[state=checked]:text-white',
        className,
      )}
      {...props}
    >
      <CheckboxPrimitive.Indicator>
        <Check className="size-3.5" strokeWidth={3} />
      </CheckboxPrimitive.Indicator>
    </CheckboxPrimitive.Root>
  )
}

/* ---------- Switch ---------- */

export function Switch({ className, ...props }: ComponentProps<typeof SwitchPrimitive.Root>) {
  return (
    <SwitchPrimitive.Root
      className={cn(
        'inline-flex h-6 w-10 shrink-0 items-center rounded-full bg-line-strong p-0.5 transition-colors data-[state=checked]:bg-charcoal',
        className,
      )}
      {...props}
    >
      <SwitchPrimitive.Thumb className="block size-5 rounded-full bg-white shadow-card transition-transform data-[state=checked]:translate-x-4" />
    </SwitchPrimitive.Root>
  )
}

/* ---------- Badge ---------- */

/** Each tone colours only the small dot, or the icon when the badge has one. */
const badgeTones = {
  neutral: 'before:bg-muted/60',
  ink: 'before:bg-charcoal-soft [&_svg]:text-charcoal-soft',
  alert: 'before:bg-alert [&_svg]:text-alert',
  success: 'before:bg-success [&_svg]:text-success',
  warning: 'before:bg-warning [&_svg]:text-warning',
  danger: 'before:bg-danger [&_svg]:text-danger',
} as const

export type BadgeTone = keyof typeof badgeTones

/** A neutral pill. Status colour stays on a 6px dot or the icon, so lists don't turn into a rainbow. */
export function Badge({ tone = 'neutral', className, ...props }: ComponentProps<'span'> & { tone?: BadgeTone }) {
  return (
    <span
      className={cn(
        'inline-flex items-center gap-1.5 rounded-full border border-line bg-surface px-2 py-0.5 text-xs leading-4 font-medium whitespace-nowrap text-ink-soft [&_svg]:size-3.5',
        "before:size-1.5 before:shrink-0 before:rounded-full before:content-[''] has-[svg]:before:hidden",
        badgeTones[tone],
        className,
      )}
      {...props}
    />
  )
}

/* ---------- Avatar ---------- */

export function Avatar({
  name,
  src,
  size = 40,
  className,
  badge,
}: {
  name: string
  src?: string | null
  size?: number
  className?: string
  /** Small marker on the edge, like the certified ribbon in the references */
  badge?: ReactNode
}) {
  return (
    <span className={cn('relative inline-flex shrink-0', className)} style={{ width: size, height: size }}>
      {src ? (
        <img loading="lazy" decoding="async" src={src} alt="" className="size-full rounded-full object-cover ring-2 ring-white" />
      ) : (
        <span
          aria-hidden
          className="grid size-full place-items-center rounded-full bg-stone font-semibold text-charcoal ring-2 ring-white"
          style={{ fontSize: Math.max(11, size * 0.36) }}
        >
          {initials(name)}
        </span>
      )}
      {badge && <span className="absolute -top-0.5 -right-0.5">{badge}</span>}
    </span>
  )
}

/* ---------- Skeleton ---------- */

export function Skeleton({ className, ...props }: ComponentProps<'div'>) {
  return <div aria-hidden className={cn('shimmer rounded-xs', className)} {...props} />
}

/* ---------- Count bubble (unread) ---------- */

export function CountBubble({ count, className }: { count: number; className?: string }) {
  if (count <= 0) return null
  return (
    <span
      className={cn(
        'inline-grid h-5 min-w-5 place-items-center rounded-full bg-charcoal px-1.5 text-xs leading-none font-semibold text-white tabular-nums',
        className,
      )}
    >
      {count > 99 ? '99+' : count}
    </span>
  )
}
