import { useState } from 'react'
import { Button } from '@/components/ui/button'
import { Dialog, SheetContent } from '@/components/ui/dialog'
import { EMPTY_FILTERS } from '@/features/search/filterProperties'
import { useAsync } from '@/hooks/useAsync'
import { useDebouncedValue } from '@/hooks/useDebouncedValue'
import { useMediaQuery } from '@/hooks/useMediaQuery'
import { services } from '@/services'
import type { PropertyFilters } from '@/types'
import { FilterFields } from './FilterFields'

interface FilterPanelProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  filters: PropertyFilters
  onApply: (filters: PropertyFilters) => void
}

/** Live count for the "Show N places" button while the person adjusts filters. */
function useResultCount(filters: PropertyFilters, enabled: boolean) {
  const debounced = useDebouncedValue(filters, 350)
  const { state } = useAsync(
    () =>
      enabled
        ? services.properties.search({ filters: debounced, sort: 'recommended', page: 1, pageSize: 1 }).then((r) => r.total)
        : Promise.resolve(null),
    [JSON.stringify(debounced), enabled],
  )
  return state.status === 'success' ? state.data : null
}

export function FilterPanel({ open, onOpenChange, filters, onApply }: FilterPanelProps) {
  const isDesktop = useMediaQuery('(min-width: 768px)')
  // The draft restarts from the applied filters each time the panel opens.
  const [draft, setDraft] = useState<{ source: PropertyFilters; value: PropertyFilters } | null>(null)
  const value = open && draft?.source === filters ? draft.value : filters
  const setValue = (next: PropertyFilters) => setDraft({ source: filters, value: next })
  const count = useResultCount(value, open)
  const invalidBudget = value.minPrice !== null && value.maxPrice !== null && value.maxPrice < value.minPrice

  return (
    <Dialog
      open={open}
      onOpenChange={(next) => {
        if (!next) setDraft(null)
        onOpenChange(next)
      }}
    >
      <SheetContent
        title="Filters"
        side={isDesktop ? 'right' : 'bottom'}
        className={isDesktop ? 'w-[min(28rem,92vw)]' : 'h-[88dvh]'}
        footer={
          <div className="flex items-center gap-3">
            <Button variant="link" onClick={() => setValue({ ...EMPTY_FILTERS, query: value.query })}>
              Clear all
            </Button>
            <Button
              className="ml-auto min-w-40"
              disabled={invalidBudget}
              onClick={() => {
                onApply(value)
                setDraft(null)
                onOpenChange(false)
              }}
            >
              {count === null ? 'Show places' : count === 0 ? 'No matches yet' : `Show ${count} ${count === 1 ? 'place' : 'places'}`}
            </Button>
          </div>
        }
      >
        <FilterFields value={value} onChange={setValue} />
      </SheetContent>
    </Dialog>
  )
}
