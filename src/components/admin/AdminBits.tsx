import { Ban, CircleCheck, CircleSlash, Clock, EyeOff, Flag, Star } from 'lucide-react'
import type { ReactNode } from 'react'
import { Badge, type BadgeTone } from '@/components/ui/misc'
import type { AccountStatus, ReportStatus, ReviewStatus } from '@/types'
import { cn } from '@/utils/cn'

const REPORT: Record<ReportStatus, { label: string; tone: BadgeTone; icon: typeof Clock }> = {
  open: { label: 'Open', tone: 'warning', icon: Clock },
  resolved: { label: 'Resolved', tone: 'success', icon: CircleCheck },
  dismissed: { label: 'Dismissed', tone: 'neutral', icon: CircleSlash },
}

export function ReportStatusBadge({ status }: { status: ReportStatus }) {
  const { label, tone, icon: Icon } = REPORT[status]
  return (
    <Badge tone={tone}>
      <Icon aria-hidden />
      {label}
    </Badge>
  )
}

const REVIEW: Record<ReviewStatus, { label: string; tone: BadgeTone; icon: typeof Clock }> = {
  published: { label: 'Published', tone: 'success', icon: CircleCheck },
  flagged: { label: 'Flagged', tone: 'warning', icon: Flag },
  hidden: { label: 'Hidden', tone: 'neutral', icon: EyeOff },
}

export function ReviewStatusBadge({ status }: { status: ReviewStatus }) {
  const { label, tone, icon: Icon } = REVIEW[status]
  return (
    <Badge tone={tone}>
      <Icon aria-hidden />
      {label}
    </Badge>
  )
}

export function AccountStatusBadge({ status }: { status: AccountStatus }) {
  return status === 'active' ? (
    <Badge tone="success">
      <CircleCheck aria-hidden />
      Active
    </Badge>
  ) : (
    <Badge tone="danger">
      <Ban aria-hidden />
      Suspended
    </Badge>
  )
}

export function Stars({ rating, className }: { rating: number; className?: string }) {
  return (
    <span className={cn('inline-flex items-center gap-0.5', className)} role="img" aria-label={`${rating} out of 5 stars`}>
      {[1, 2, 3, 4, 5].map((n) => (
        <Star key={n} className={cn('size-3.5', n <= rating ? 'fill-coral-600 text-coral-600' : 'text-line-strong')} aria-hidden />
      ))}
    </span>
  )
}

/** A labelled row in a detail panel. */
export function DetailRow({ label, children }: { label: string; children: ReactNode }) {
  return (
    <div className="grid grid-cols-[8rem_minmax(0,1fr)] gap-3 py-2 text-sm">
      <dt className="text-muted">{label}</dt>
      <dd className="min-w-0 break-words">{children}</dd>
    </div>
  )
}
