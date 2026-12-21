import { Building, Flag, MessageSquare, User as UserIcon } from 'lucide-react'
import { useState } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { ReportStatusBadge } from '@/components/admin/AdminBits'
import { ReasonDialog } from '@/components/admin/ReasonDialog'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { FilterPills } from '@/components/common/FilterPills'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { REPORT_REASON_LABELS } from '@/constants/moderation'
import { ROUTES } from '@/constants/routes'
import { useListingActions } from '@/features/admin/useListingActions'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import type { Property, Report, ReportStatus, User } from '@/types'
import { cn } from '@/utils/cn'
import { formatDay, formatRelative, formatTime } from '@/utils/format'

type Filter = ReportStatus | 'all'

async function loadReports() {
  const [reports, users, properties] = await Promise.all([services.reports.list(), services.users.list(), services.properties.listAll()])
  return { reports, users: new Map(users.map((u) => [u.id, u])), properties: new Map(properties.map((p) => [p.id, p])) }
}

const TARGET_ICON = { property: Building, user: UserIcon, conversation: MessageSquare } as const

function Transcript({ report, people, onClose }: { report: Report | null; people: Map<string, User>; onClose: () => void }) {
  const { state, reload } = useAsync(
    () => (report ? services.reports.getReportedConversation(report.id) : Promise.resolve(null)),
    [report?.id],
  )
  const data = state.data
  const names = (id: string) => people.get(id)?.fullName ?? 'Someone'
  return (
    <Dialog open={report !== null} onOpenChange={(open) => !open && onClose()}>
      {report && (
        <DialogContent
          title="Reported chat"
          description="You can read this chat only because it was reported. It’s read-only."
          className="sm:max-w-xl"
        >
          {state.status === 'error' && !data ? (
            <ErrorState error={state.error} onRetry={reload} />
          ) : !data ? (
            <LoadingState label="Loading the chat" />
          ) : (
            <>
              <p className="mb-3 text-sm">
                Between <strong>{names(data.conversation.renterId)}</strong> (renter) and <strong>{names(data.conversation.ownerId)}</strong> (owner)
              </p>
              <ol className="flex flex-col gap-2">
                {data.messages.map((m) =>
                  m.type === 'system' ? (
                    <li key={m.id} className="text-center text-xs text-muted">
                      {m.text}
                    </li>
                  ) : (
                    <li key={m.id} className={cn('rounded-sm px-3 py-2 text-sm', m.senderId === report.reporterId ? 'bg-lavender' : 'bg-page')}>
                      <p className="mb-0.5 text-xs text-muted">
                        <span className="font-medium text-ink">{names(m.senderId)}</span>
                        {m.senderId === report.reporterId && ' · reported this chat'} · {formatDay(m.createdAt)} {formatTime(m.createdAt)}
                      </p>
                      {m.type === 'image' ? <span className="text-muted italic">Sent a photo</span> : <p className="break-words whitespace-pre-wrap">{m.text}</p>}
                    </li>
                  ),
                )}
                {data.messages.length === 0 && <li className="text-sm text-muted">No messages in this chat.</li>}
              </ol>
            </>
          )}
        </DialogContent>
      )}
    </Dialog>
  )
}

export default function AdminReportsPage() {
  const { state, reload } = useAsync(loadReports, [])
  const listing = useListingActions()
  const [filter, setFilter] = useState<Filter>('open')
  const [closing, setClosing] = useState<{ report: Report; status: 'resolved' | 'dismissed' } | null>(null)
  const [suspending, setSuspending] = useState<User | null>(null)
  const [reading, setReading] = useState<Report | null>(null)
  const data = state.data

  function targetName(report: Report) {
    if (!data) return ''
    if (report.targetType === 'property') return data.properties.get(report.targetId)?.name ?? 'A deleted listing'
    if (report.targetType === 'user') return data.users.get(report.targetId)?.fullName ?? 'A deleted account'
    return 'A chat'
  }

  async function close(note: string) {
    const { report, status } = closing!
    await services.reports.setStatus(report.id, status, note || null)
    invalidateData()
    setClosing(null)
    toast.success(status === 'resolved' ? 'Report resolved' : 'Report dismissed')
  }

  async function suspend() {
    const user = suspending!
    try {
      await services.users.setAccountStatus(user.id, 'suspended')
      invalidateData()
      toast.success(`${user.fullName} is suspended`, { description: 'Remember to resolve the report.' })
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
      throw error
    }
  }

  const reports = data?.reports ?? []
  const count = (f: Filter) => (f === 'all' ? reports.length : reports.filter((r) => r.status === f).length)
  const shown = filter === 'all' ? reports : reports.filter((r) => r.status === filter)

  return (
    <>
      <PageHeader title="Reports" description="What renters and owners flagged. Act on the listing or person, then close the report with a note." />
      {state.status === 'error' && !data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !data ? (
        <LoadingState label="Loading reports" />
      ) : (
        <>
          <FilterPills
            label="Filter reports"
            value={filter}
            onChange={setFilter}
            options={(['open', 'resolved', 'dismissed', 'all'] as const).map((value) => ({
              value,
              label: value === 'all' ? 'All' : value[0]!.toUpperCase() + value.slice(1),
              count: count(value),
            }))}
          />
          {shown.length === 0 ? (
            <EmptyState icon={Flag} title={filter === 'open' ? 'No open reports' : 'No reports here'} description="Reports people send appear here." />
          ) : (
            <ul className="flex flex-col gap-3">
              {shown.map((report) => {
                const Icon = TARGET_ICON[report.targetType]
                const property: Property | undefined = report.targetType === 'property' ? data.properties.get(report.targetId) : undefined
                const person: User | undefined = report.targetType === 'user' ? data.users.get(report.targetId) : undefined
                return (
                  <li key={report.id} className="rounded-md border border-line bg-surface p-4">
                    <div className="flex flex-wrap items-start gap-3">
                      <span className="grid size-9 shrink-0 place-items-center rounded-full bg-page text-ink-soft">
                        <Icon className="size-4" aria-hidden />
                      </span>
                      <div className="min-w-0 flex-1">
                        <p className="font-medium">
                          {REPORT_REASON_LABELS[report.reason]}
                          <span className="font-normal text-muted"> · {targetName(report)}</span>
                        </p>
                        <p className="text-xs text-muted">
                          From {data.users.get(report.reporterId)?.fullName ?? 'someone'} · {formatRelative(report.createdAt)}
                        </p>
                      </div>
                      <ReportStatusBadge status={report.status} />
                    </div>
                    <p className="mt-3 rounded-sm bg-page px-3 py-2 text-sm break-words">“{report.details}”</p>
                    {report.resolutionNote && <p className="mt-2 text-sm text-ink-soft">Your note: {report.resolutionNote}</p>}
                    <div className="mt-4 flex flex-wrap gap-2 border-t border-line pt-3">
                      {property && (
                        <Button variant="ghost" size="sm" asChild>
                          <Link to={ROUTES.property(property.id)}>See listing</Link>
                        </Button>
                      )}
                      {report.targetType === 'conversation' && (
                        <Button variant="ghost" size="sm" onClick={() => setReading(report)}>
                          Read the chat
                        </Button>
                      )}
                      {report.status === 'open' && property?.status === 'active' && (
                        <Button variant="outline" size="sm" onClick={() => listing.takeDown(property)}>
                          Take down listing
                        </Button>
                      )}
                      {report.status === 'open' && person && !person.isAdmin && person.accountStatus === 'active' && (
                        <Button variant="outline" size="sm" onClick={() => setSuspending(person)}>
                          Suspend {person.fullName.split(' ')[0]}
                        </Button>
                      )}
                      {report.status === 'open' && (
                        <div className="ml-auto flex gap-2">
                          <Button variant="outline" size="sm" onClick={() => setClosing({ report, status: 'dismissed' })}>
                            Dismiss
                          </Button>
                          <Button size="sm" onClick={() => setClosing({ report, status: 'resolved' })}>
                            Resolve
                          </Button>
                        </div>
                      )}
                    </div>
                  </li>
                )
              })}
            </ul>
          )}
          <Transcript report={reading} people={data.users} onClose={() => setReading(null)} />
        </>
      )}
      <ReasonDialog
        open={closing !== null}
        onOpenChange={(open) => !open && setClosing(null)}
        title={closing?.status === 'resolved' ? 'Resolve this report?' : 'Dismiss this report?'}
        description={
          closing?.status === 'resolved'
            ? 'Say what you did so other admins can follow it later.'
            : 'Dismiss it when nothing breaks StayNear’s rules. The note is for admins only.'
        }
        label="Note for admins"
        required={closing?.status === 'resolved'}
        confirmLabel={closing?.status === 'resolved' ? 'Resolve' : 'Dismiss'}
        suggestions={
          closing?.status === 'resolved'
            ? ['Took the listing down.', 'Asked the owner to fix the price.', 'Suspended the account.']
            : ['No issue found.', 'Duplicate of another report.']
        }
        onConfirm={close}
      />
      <ConfirmDialog
        open={suspending !== null}
        onOpenChange={(open) => !open && setSuspending(null)}
        title={`Suspend ${suspending?.fullName ?? 'this account'}?`}
        description="They can’t sign in, and their listings leave search until you reactivate them from Users."
        confirmLabel="Suspend"
        destructive
        onConfirm={suspend}
      />
      {listing.dialogs}
    </>
  )
}
