import type { ComponentProps, ReactNode } from 'react'
import { cn } from '@/utils/cn'

/** Toggle chip for filter choices. Pressed chips use the navy fill of the reference tabs. */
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
        'inline-flex h-9 items-center gap-1.5 rounded-sm border px-3 text-sm whitespace-nowrap transition-colors [&_svg]:size-4',
        pressed
          ? 'border-navy-800 bg-navy-800 text-white'
          : 'border-line-strong bg-surface text-ink hover:border-navy-700/40 hover:bg-page',
        className,
      )}
      {...props}
    >
      {icon}
      {children}
    </button>
  )
}
