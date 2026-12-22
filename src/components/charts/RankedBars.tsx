import { useId, useState } from 'react'
import { cn } from '@/utils/cn'

export interface RankedBarDatum {
  label: string
  value: number
  /** Extra context for the tooltip and table, e.g. "from 4 listings" */
  detail?: string
}

interface RankedBarsProps {
  title: string
  description?: string
  data: readonly RankedBarDatum[]
  /** Formats a value for the figure, tooltip and table. */
  format?: (value: number) => string
  /** Header for the value column in the table view. */
  valueLabel: string
  /** Show each value's share of the total in the tooltip (for counts, not for medians). */
  showShare?: boolean
  emptyText?: string
  className?: string
}

/**
 * Ranked horizontal bars, one hue, largest first. Each row carries its name and figure,
 * so the tooltip only adds context. A table view holds the same numbers.
 */
export function RankedBars({ title, description, data, format = String, valueLabel, showShare = false, emptyText = 'No data yet.', className }: RankedBarsProps) {
  const [asTable, setAsTable] = useState(false)
  const id = useId()
  const rows = [...data].sort((a, b) => b.value - a.value || a.label.localeCompare(b.label))
  const max = Math.max(0, ...rows.map((r) => r.value))
  const total = rows.reduce((sum, r) => sum + r.value, 0)

  function tooltip(row: RankedBarDatum) {
    const parts = [`${row.label}: ${format(row.value)}`]
    if (showShare && total > 0) parts.push(`${Math.round((row.value / total) * 100)}% of the total`)
    if (row.detail) parts.push(row.detail)
    return parts
  }

  return (
    <section aria-labelledby={`${id}-title`} className={cn('frost rounded-[24px] p-4 md:p-5', className)}>
      <div className="mb-4 flex items-start justify-between gap-3">
        <div className="min-w-0">
          <h2 id={`${id}-title`} className="font-semibold">
            {title}
          </h2>
          {description && <p className="mt-0.5 text-sm text-muted">{description}</p>}
        </div>
        {rows.length > 0 && (
          <button
            type="button"
            onClick={() => setAsTable((v) => !v)}
            aria-pressed={asTable}
            className="shrink-0 rounded-xs text-sm font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink"
          >
            {asTable ? 'Show chart' : 'Show table'}
          </button>
        )}
      </div>

      {rows.length === 0 ? (
        <p className="text-sm text-muted">{emptyText}</p>
      ) : asTable ? (
        <table className="w-full text-sm">
          <thead>
            <tr className="border-b border-line text-left text-muted">
              <th scope="col" className="py-2 font-medium">
                Name
              </th>
              <th scope="col" className="py-2 text-right font-medium">
                {valueLabel}
              </th>
              {showShare && (
                <th scope="col" className="py-2 text-right font-medium">
                  Share
                </th>
              )}
            </tr>
          </thead>
          <tbody>
            {rows.map((row) => (
              <tr key={row.label} className="border-b border-line last:border-0">
                <th scope="row" className="py-2 text-left font-normal">
                  {row.label}
                  {row.detail && <span className="block text-xs text-muted">{row.detail}</span>}
                </th>
                <td className="py-2 text-right tabular-nums">{format(row.value)}</td>
                {showShare && <td className="py-2 text-right text-muted tabular-nums">{total ? Math.round((row.value / total) * 100) : 0}%</td>}
              </tr>
            ))}
          </tbody>
        </table>
      ) : (
        <ul className="flex flex-col gap-2.5">
          {rows.map((row) => {
            const width = max > 0 ? Math.max((row.value / max) * 100, row.value > 0 ? 1.5 : 0) : 0
            return (
              <li key={row.label} className="grid grid-cols-[minmax(5.5rem,9rem)_minmax(0,1fr)_auto] items-center gap-3 text-sm">
                <span className="truncate text-ink-soft" title={row.label}>
                  {row.label}
                </span>
                <span className="relative h-4">
                  {/* The bar is the hover and focus target; the tooltip repeats and extends the row. */}
                  <span
                    tabIndex={0}
                    aria-label={tooltip(row).join(', ')}
                    className="group absolute inset-y-0 left-0 block rounded-r-[4px] bg-charcoal-soft outline-offset-2 hover:bg-charcoal focus-visible:bg-charcoal"
                    style={{ width: `${width}%`, minWidth: row.value > 0 ? 4 : 0 }}
                  >
                    <span
                      role="tooltip"
                      className={cn(
                        'pointer-events-none absolute bottom-full z-10 mb-1.5 hidden rounded-xs bg-ink px-2 py-1 text-xs whitespace-nowrap text-white shadow-raised group-hover:block group-focus-visible:block',
                        // Keep the tooltip inside the card: long bars open leftward from their end.
                        width > 50 ? 'right-0' : 'left-0',
                      )}
                    >
                      {tooltip(row).map((part, i) => (
                        <span key={i} className={cn('block', i > 0 && 'text-white/80')}>
                          {part}
                        </span>
                      ))}
                    </span>
                  </span>
                </span>
                <span className="text-right font-medium text-ink">{format(row.value)}</span>
              </li>
            )
          })}
        </ul>
      )}
    </section>
  )
}
