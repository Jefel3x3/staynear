import type { PropertyFilters, PropertyType } from '@/types'
import { cn } from '@/utils/cn'
import { toggleIn } from '@/utils/list'

/** Ordered by what renters ask for most; labels are the plural category names. */
const CHIPS: readonly { value: PropertyType; label: string }[] = [
  { value: 'boarding-house', label: 'Boarding houses' },
  { value: 'dormitory', label: 'Dormitories' },
  { value: 'room-for-rent', label: 'Rooms for rent' },
  { value: 'shared-accommodation', label: 'Shared places' },
  { value: 'studio-unit', label: 'Studio units' },
  { value: 'apartment', label: 'Apartments' },
]

const chipClass =
  'inline-flex h-10 shrink-0 items-center rounded-full px-4 text-sm font-semibold whitespace-nowrap transition-[background-color,color] duration-200 ease-smooth'

/** "All" plus one chip per place type. Several types can be on at once, as in the filter panel. */
export function TypeChips({
  filters,
  onChange,
  className,
}: {
  filters: PropertyFilters
  onChange: (filters: PropertyFilters) => void
  className?: string
}) {
  const none = filters.types.length === 0
  return (
    <div className={cn('scrollbar-none flex gap-2 overflow-x-auto', className)} role="group" aria-label="Type of place">
      <button
        type="button"
        aria-pressed={none}
        onClick={() => onChange({ ...filters, types: [] })}
        className={cn(chipClass, none ? 'bg-charcoal text-white' : 'frost text-ink hover:bg-white')}
      >
        All
      </button>
      {CHIPS.map((chip) => {
        const on = filters.types.includes(chip.value)
        return (
          <button
            key={chip.value}
            type="button"
            aria-pressed={on}
            onClick={() => onChange({ ...filters, types: toggleIn(filters.types, chip.value) })}
            className={cn(chipClass, on ? 'bg-charcoal text-white' : 'frost text-ink hover:bg-white')}
          >
            {chip.label}
          </button>
        )
      })}
    </div>
  )
}
