import { cn } from '@/utils/cn'

interface FilterPillsProps<T extends string> {
  label: string
  options: readonly { value: T; label: string; count: number; hideWhenEmpty?: boolean }[]
  value: T
  onChange: (value: T) => void
}

/** A row of toggle pills with counts, scrolling sideways on phones. */
export function FilterPills<T extends string>({ label, options, value, onChange }: FilterPillsProps<T>) {
  return (
    <div role="group" aria-label={label} className="scrollbar-none -mx-4 mb-4 flex gap-2 overflow-x-auto px-4 md:mx-0 md:px-0">
      {options.map((option) => {
        const active = value === option.value
        if (option.hideWhenEmpty && option.count === 0 && !active) return null
        return (
          <button
            key={option.value}
            type="button"
            aria-pressed={active}
            onClick={() => onChange(option.value)}
            className={cn(
              'inline-flex h-10 shrink-0 items-center gap-1.5 rounded-full border px-4 text-sm font-medium whitespace-nowrap transition-colors duration-150',
              active ? 'border-charcoal bg-charcoal text-white' : 'border-white/85 bg-white/80 text-ink hover:bg-white',
            )}
          >
            {option.label}
            <span className={cn('text-[0.8125rem] tabular-nums', active ? 'text-white/80' : 'text-muted')}>{option.count}</span>
          </button>
        )
      })}
    </div>
  )
}
