import { ChevronDown, SlidersHorizontal } from 'lucide-react'
import type { ReactNode } from 'react'
import { Checkbox } from '@/components/ui/misc'
import { Popover, PopoverContent, PopoverTrigger } from '@/components/ui/menu'
import { FURNISHING, labelOf, PROPERTY_TYPES, ROOM_TYPES } from '@/constants/property'
import { BUDGET_PRESETS } from '@/constants/search'
import { countActiveFilters } from '@/features/search/filterProperties'
import type { PropertyFilters } from '@/types'
import { cn } from '@/utils/cn'
import { formatPeso } from '@/utils/format'
import { toggleIn } from '@/utils/list'

function Trigger({ label, active }: { label: string; active: boolean }) {
  return (
    <PopoverTrigger asChild>
      <button
        type="button"
        className={cn(
          'inline-flex h-10 max-w-48 items-center gap-1.5 rounded-full border px-4 text-sm font-medium transition-colors duration-150',
          active ? 'border-charcoal bg-charcoal text-white [&_svg]:text-white/80' : 'border-white/85 bg-white/80 text-ink hover:bg-white',
        )}
      >
        <span className="truncate">{label}</span>
        <ChevronDown className="size-3.5 shrink-0 text-muted" aria-hidden />
      </button>
    </PopoverTrigger>
  )
}

function CheckList<T extends string>({
  options,
  selected,
  onToggle,
}: {
  options: readonly { value: T; label: string }[]
  selected: T[]
  onToggle: (value: T) => void
}) {
  return (
    <div className="flex flex-col p-1.5">
      {options.map((option) => (
        <label key={option.value} className="flex cursor-pointer items-center gap-2.5 rounded-xs px-2 py-1.5 text-sm hover:bg-page">
          <Checkbox checked={selected.includes(option.value)} onCheckedChange={() => onToggle(option.value)} />
          {option.label}
        </label>
      ))}
    </div>
  )
}

function summary<T extends string>(selected: T[], options: readonly { value: T; label: string }[], empty: string) {
  if (selected.length === 0) return empty
  return selected.map((value) => labelOf(options, value)).join(', ')
}

function QuickFilter({ label, active, children }: { label: string; active: boolean; children: ReactNode }) {
  return (
    <Popover>
      <Trigger label={label} active={active} />
      <PopoverContent className="min-w-52">{children}</PopoverContent>
    </Popover>
  )
}

interface QuickFiltersProps {
  filters: PropertyFilters
  onChange: (filters: PropertyFilters) => void
  onOpenAll: () => void
}

/** The dropdown row from the references' map view. Changes apply right away. */
export function QuickFilters({ filters, onChange, onOpenAll }: QuickFiltersProps) {
  const set = (patch: Partial<PropertyFilters>) => onChange({ ...filters, ...patch })
  const budgetLabel =
    filters.minPrice === null && filters.maxPrice === null
      ? 'Any budget'
      : filters.maxPrice === null
        ? `From ${formatPeso(filters.minPrice ?? 0)}`
        : `Max ${formatPeso(filters.maxPrice)}`
  const others = countActiveFilters(filters) - filters.types.length - filters.roomTypes.length - filters.furnishing.length -
    (filters.minPrice !== null ? 1 : 0) - (filters.maxPrice !== null ? 1 : 0)

  return (
    <div className="flex flex-wrap items-center gap-2">
      <QuickFilter label={summary(filters.types, PROPERTY_TYPES, 'Any type')} active={filters.types.length > 0}>
        <CheckList options={PROPERTY_TYPES} selected={filters.types} onToggle={(v) => set({ types: toggleIn(filters.types, v) })} />
      </QuickFilter>
      <QuickFilter label={budgetLabel} active={filters.minPrice !== null || filters.maxPrice !== null}>
        <div className="flex flex-col p-1.5" role="radiogroup" aria-label="Monthly budget">
          {[{ label: 'Any budget', min: null, max: null }, ...BUDGET_PRESETS].map((preset) => {
            const checked = filters.minPrice === preset.min && filters.maxPrice === preset.max
            return (
              <button
                key={preset.label}
                type="button"
                role="radio"
                aria-checked={checked}
                onClick={() => set({ minPrice: preset.min, maxPrice: preset.max })}
                className={cn('rounded-xs px-2 py-1.5 text-left text-sm hover:bg-page', checked && 'font-medium text-charcoal')}
              >
                {preset.label}
              </button>
            )
          })}
        </div>
      </QuickFilter>
      <QuickFilter label={summary(filters.roomTypes, ROOM_TYPES, 'Any room')} active={filters.roomTypes.length > 0}>
        <CheckList options={ROOM_TYPES} selected={filters.roomTypes} onToggle={(v) => set({ roomTypes: toggleIn(filters.roomTypes, v) })} />
      </QuickFilter>
      <QuickFilter label={summary(filters.furnishing, FURNISHING, 'Furnishing')} active={filters.furnishing.length > 0}>
        <CheckList options={FURNISHING} selected={filters.furnishing} onToggle={(v) => set({ furnishing: toggleIn(filters.furnishing, v) })} />
      </QuickFilter>
      <button
        type="button"
        onClick={onOpenAll}
        className="inline-flex h-10 items-center gap-1.5 rounded-full px-3 text-sm font-semibold text-ink underline decoration-transparent underline-offset-4 hover:decoration-ink/40"
      >
        <SlidersHorizontal className="size-3.5" aria-hidden />
        More filters{others > 0 ? ` (${others})` : ''}
      </button>
    </div>
  )
}
