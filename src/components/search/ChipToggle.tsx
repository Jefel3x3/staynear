import type { ComponentProps, ReactNode } from 'react'
import { cn } from '@/utils/cn'

/** Toggle chip for filter choices. Pressed chips are charcoal, like the type chips. */
export function ChipToggle({
  pressed,
  children,
  icon,
  className,
  ...props
}: Omit<ComponentProps<'button'>, 'children'> & { pressed: boolean; children: ReactNode; icon?: ReactNode }) {
  return (
    <button
      type="button"
      aria-pressed={pressed}
      className={cn(
        'inline-flex h-10 items-center gap-1.5 rounded-full border px-4 text-sm whitespace-nowrap transition-colors [&_svg]:size-4',
        pressed
          ? 'border-charcoal bg-charcoal text-white'
          : 'border-line-strong bg-surface text-ink hover:border-charcoal-soft/40 hover:bg-page',
        className,
      )}
      {...props}
    >
      {icon}
      {children}
    </button>
  )
}
