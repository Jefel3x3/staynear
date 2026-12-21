import type { SortOption } from '@/types'

export const SORT_LABELS: Record<SortOption, string> = {
  recommended: 'Recommended',
  'price-asc': 'Lowest price',
  'price-desc': 'Highest price',
  newest: 'Newest',
  distance: 'Nearest',
}

export const BUDGET_PRESETS: readonly { label: string; min: number | null; max: number | null }[] = [
  { label: 'Under ₱3,000', min: null, max: 3000 },
  { label: '₱3,000–6,000', min: 3000, max: 6000 },
  { label: '₱6,000–10,000', min: 6000, max: 10000 },
  { label: '₱10,000–15,000', min: 10000, max: 15000 },
  { label: '₱15,000+', min: 15000, max: null },
]
