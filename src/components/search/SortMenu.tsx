import { ArrowUpDown, ChevronDown, ListFilter } from 'lucide-react'
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuLabel,
  DropdownMenuRadioGroup,
  DropdownMenuRadioItem,
  DropdownMenuTrigger,
} from '@/components/ui/menu'
import { SORT_LABELS } from '@/constants/search'
import type { SortOption } from '@/types'
import { cn } from '@/utils/cn'

interface SortMenuProps {
  value: SortOption
  onChange: (value: SortOption) => void
  /** "Nearest" only makes sense when searching near a place */
  canSortByDistance: boolean
  /** button — the phone "Order by" button; compact — the small desktop dropdown */
  variant?: 'button' | 'compact'
  className?: string
}

export function SortMenu({ value, onChange, canSortByDistance, variant = 'compact', className }: SortMenuProps) {
  const options = (Object.keys(SORT_LABELS) as SortOption[]).filter((o) => o !== 'distance' || canSortByDistance)
  return (
    <DropdownMenu>
      <DropdownMenuTrigger asChild>
        {variant === 'button' ? (
          <button
            type="button"
            className={cn(
              'inline-flex h-10 items-center justify-center gap-2 rounded-sm border border-line-strong bg-surface px-3 text-[0.8125rem] font-medium hover:bg-page',
              className,
            )}
          >
            <ListFilter className="size-4" aria-hidden />
            Order by
          </button>
        ) : (
          <button
            type="button"
            className={cn(
              'inline-flex h-8 items-center gap-2 rounded-xs border border-line-strong bg-surface px-2.5 text-xs font-medium hover:bg-page',
              className,
            )}
            aria-label={`Order by: ${SORT_LABELS[value]}`}
          >
            <ArrowUpDown className="size-3.5 text-muted" aria-hidden />
            {SORT_LABELS[value]}
            <ChevronDown className="size-3.5 text-muted" aria-hidden />
          </button>
        )}
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end">
        <DropdownMenuLabel>Order by</DropdownMenuLabel>
        <DropdownMenuRadioGroup value={value} onValueChange={(v) => onChange(v as SortOption)}>
          {options.map((option) => (
            <DropdownMenuRadioItem key={option} value={option}>
              {SORT_LABELS[option]}
            </DropdownMenuRadioItem>
          ))}
        </DropdownMenuRadioGroup>
      </DropdownMenuContent>
    </DropdownMenu>
  )
}
