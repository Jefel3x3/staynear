import { Archive, BadgeCheck, Ban, CircleCheck, CircleX, Clock, FilePen, Users } from 'lucide-react'
import type { ReactNode } from 'react'
import { Badge, type BadgeTone } from '@/components/ui/misc'
import type { InquiryStatus, ListingStatus, RoomStatus, VerificationStatus } from '@/types'
import { cn } from '@/utils/cn'

const LISTING: Record<ListingStatus, { label: string; tone: BadgeTone; icon: typeof Clock }> = {
  draft: { label: 'Draft', tone: 'neutral', icon: FilePen },
  pending: { label: 'In review', tone: 'warning', icon: Clock },
  active: { label: 'Live', tone: 'success', icon: CircleCheck },
  rejected: { label: 'Needs changes', tone: 'danger', icon: CircleX },
  archived: { label: 'Taken down', tone: 'neutral', icon: Archive },
}

/** Status always pairs color with an icon and a word. */
export function ListingStatusBadge({ status, className }: { status: ListingStatus; className?: string }) {
  const { label, tone, icon: Icon } = LISTING[status]
  return (
    <Badge tone={tone} className={className}>
      <Icon aria-hidden />
      {label}
    </Badge>
  )
}

const ROOM: Record<RoomStatus, { label: string; tone: BadgeTone; icon: typeof Clock }> = {
  available: { label: 'Available', tone: 'success', icon: CircleCheck },
  reserved: { label: 'Reserved', tone: 'warning', icon: Clock },
  full: { label: 'Full', tone: 'neutral', icon: Users },
  unavailable: { label: 'Not available', tone: 'neutral', icon: Ban },
}

export function RoomStatusBadge({ status, className }: { status: RoomStatus; className?: string }) {
  const { label, tone, icon: Icon } = ROOM[status]
  return (
    <Badge tone={tone} className={className}>
      <Icon aria-hidden />
      {label}
    </Badge>
  )
}

const VERIFICATION: Record<VerificationStatus, { label: string; tone: BadgeTone }> = {
  unverified: { label: 'Not verified', tone: 'neutral' },
  pending: { label: 'Verification in review', tone: 'warning' },
  verified: { label: 'Verified', tone: 'navy' },
  rejected: { label: 'Verification declined', tone: 'danger' },
}

export function VerificationBadge({ status, className }: { status: VerificationStatus; className?: string }) {
  const { label, tone } = VERIFICATION[status]
  return (
    <Badge tone={tone} className={className}>
      {status === 'verified' && <BadgeCheck aria-hidden />}
      {label}
    </Badge>
  )
}

const INQUIRY: Record<InquiryStatus, { label: string; tone: BadgeTone }> = {
  pending: { label: 'Waiting for you', tone: 'warning' },
  accepted: { label: 'Accepted', tone: 'success' },
  declined: { label: 'Declined', tone: 'neutral' },
  withdrawn: { label: 'Withdrawn', tone: 'neutral' },
}

export function InquiryStatusBadge({ status, perspective = 'owner' }: { status: InquiryStatus; perspective?: 'owner' | 'renter' }) {
  const { label, tone } = INQUIRY[status]
  return <Badge tone={tone}>{status === 'pending' && perspective === 'renter' ? 'Waiting for the owner' : label}</Badge>
}

/** Stat tile: a sentence-case label over one figure, with an optional line of context. */
export function StatTile({
  label,
  value,
  note,
  icon: Icon,
  className,
}: {
  label: string
  value: ReactNode
  note?: ReactNode
  icon?: typeof Clock
  className?: string
}) {
  return (
    <div className={cn('rounded-sm border border-line bg-surface p-4', className)}>
      <p className="flex items-center gap-1.5 text-sm text-muted">
        {Icon && <Icon className="size-4" aria-hidden />}
        {label}
      </p>
      <p className="mt-1.5 text-[1.75rem] leading-none font-semibold tracking-tight text-ink">{value}</p>
      {note && <div className="mt-1.5 text-xs text-muted">{note}</div>}
    </div>
  )
}

/** Share of a whole on a same-hue track (navy on lavender). */
export function Meter({ value, max, label, className }: { value: number; max: number; label: string; className?: string }) {
  const percent = max > 0 ? Math.round((value / max) * 100) : 0
  return (
    <div className={className}>
      <div
        role="meter"
        aria-label={label}
        aria-valuemin={0}
        aria-valuemax={max}
        aria-valuenow={value}
        aria-valuetext={`${value} of ${max} (${percent}%)`}
        className="h-2 overflow-hidden rounded-full bg-lavender-strong"
      >
        <div className="h-full rounded-full bg-navy-700" style={{ width: `${percent}%` }} />
      </div>
    </div>
  )
}
