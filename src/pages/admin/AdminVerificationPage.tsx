import { Eye, FileText, ShieldCheck } from 'lucide-react'
import { useState } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { ReasonDialog } from '@/components/admin/ReasonDialog'
import { FilterPills } from '@/components/common/FilterPills'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { VerificationBadge } from '@/components/owner/OwnerBits'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import type { VerificationKind, VerificationRequest } from '@/types'
import { formatDate, formatRelative } from '@/utils/format'

type Filter = 'waiting' | 'reviewed' | 'all'

const COPY: Record<VerificationKind, { title: string; description: string; empty: string }> = {
  owner: {
    title: 'Owner verification',
    description: 'Check that each owner is who they say they are and may rent out the place.',
    empty: 'Owners who send their documents appear here.',
  },
  property: {
    title: 'Property verification',
    description: 'Check the permits owners send for a listing. Verified listings show a badge.',
    empty: 'Listings sent for a check appear here.',
  },
}

const DECLINE_NOTES = {
  owner: ['The ID is blurred or cut off.', 'The name on the ID doesn’t match the account.', 'The proof of ownership is missing a page.'],
  property: ['The permit has expired.', 'The address on the permit doesn’t match the listing.', 'We couldn’t read the document.'],
} as const

async function loadRequests(kind: VerificationKind) {
  const requests = await services.verification.list(kind)
  const [names, properties] = await Promise.all([
    services.users.getMany([...new Set(requests.flatMap((r) => [r.submittedBy, r.subjectId]))]),
    kind === 'property' ? services.properties.getMany(requests.map((r) => r.subjectId)) : Promise.resolve([]),
  ])
  return {
    requests,
    people: new Map(names.map((u) => [u.id, u.fullName])),
    properties: new Map(properties.map((p) => [p.id, p.name])),
  }
}

export default function AdminVerificationPage({ kind }: { kind: VerificationKind }) {
  const { state, reload } = useAsync(() => loadRequests(kind), [kind])
  const [filter, setFilter] = useState<Filter>('waiting')
  const [approving, setApproving] = useState<string | null>(null)
  const [declining, setDeclining] = useState<VerificationRequest | null>(null)
  const copy = COPY[kind]
  const data = state.data

  function subjectName(request: VerificationRequest) {
    if (!data) return ''
    return kind === 'owner' ? (data.people.get(request.subjectId) ?? 'Unknown owner') : (data.properties.get(request.subjectId) ?? 'A deleted listing')
  }

  async function approve(request: VerificationRequest) {
    setApproving(request.id)
    try {
      await services.verification.review(request.id, 'verified', null)
      invalidateData()
      toast.success(`${subjectName(request)} is verified`, { description: 'The owner has been notified.' })
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
    } finally {
      setApproving(null)
    }
  }

  async function decline(note: string) {
    const request = declining!
    await services.verification.review(request.id, 'rejected', note)
    invalidateData()
    setDeclining(null)
    toast.success('Verification declined', { description: 'The owner sees your note and can send new documents.' })
  }

  const requests = data?.requests ?? []
  const count = (f: Filter) => (f === 'all' ? requests.length : requests.filter((r) => (f === 'waiting') === (r.status === 'pending')).length)
  const shown = requests
    .filter((r) => filter === 'all' || (filter === 'waiting') === (r.status === 'pending'))
    // Waiting requests: oldest first. Reviewed: newest first.
    .sort((a, b) => (a.status === 'pending' && b.status === 'pending' ? a.submittedAt.localeCompare(b.submittedAt) : 0))

  return (
    <>
      <PageHeader title={copy.title} description={copy.description} />
      {state.status === 'error' && !data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !data ? (
        <LoadingState label="Loading requests" />
      ) : (
        <>
          <FilterPills
            label="Filter requests"
            value={filter}
            onChange={setFilter}
            options={[
              { value: 'waiting', label: 'Waiting', count: count('waiting') },
              { value: 'reviewed', label: 'Reviewed', count: count('reviewed') },
              { value: 'all', label: 'All', count: count('all') },
            ]}
          />
          {shown.length === 0 ? (
            <EmptyState icon={ShieldCheck} title={filter === 'waiting' ? 'Nothing waiting' : 'No requests here'} description={copy.empty} />
          ) : (
            <ul className="flex flex-col gap-3">
              {shown.map((request) => (
                <li key={request.id} className="rounded-md border border-line bg-surface p-4">
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <div className="min-w-0">
                      <p className="font-medium">{subjectName(request)}</p>
                      <p className="text-xs text-muted">
                        {kind === 'property' && `From ${data.people.get(request.submittedBy) ?? 'the owner'} · `}
                        Sent {formatRelative(request.submittedAt)}
                        {request.reviewedAt && ` · Reviewed ${formatDate(request.reviewedAt)}`}
                      </p>
                    </div>
                    <VerificationBadge status={request.status} />
                  </div>
                  <ul className="mt-3 grid gap-2 sm:grid-cols-2" aria-label="Documents">
                    {request.documents.map((doc) => (
                      <li key={doc.label + doc.fileName} className="flex items-start gap-2 rounded-sm bg-page px-3 py-2 text-sm">
                        <FileText className="mt-0.5 size-4 shrink-0 text-muted" aria-hidden />
                        <span className="min-w-0">
                          <span className="block font-medium">{doc.label}</span>
                          <span className="block text-xs break-all text-muted">{doc.fileName}</span>
                        </span>
                      </li>
                    ))}
                  </ul>
                  {request.note && <p className="mt-3 text-sm text-ink-soft">Note: {request.note}</p>}
                  <div className="mt-4 flex flex-wrap items-center gap-2 border-t border-line pt-3">
                    {kind === 'property' && (
                      <Button variant="ghost" size="sm" asChild>
                        <Link to={ROUTES.property(request.subjectId)}>
                          <Eye aria-hidden />
                          See listing
                        </Link>
                      </Button>
                    )}
                    <p className="text-xs text-muted">Files aren’t stored in this demo, only their names.</p>
                    {request.status === 'pending' && (
                      <div className="ml-auto flex gap-2">
                        <Button variant="outline" size="sm" onClick={() => setDeclining(request)}>
                          Decline
                        </Button>
                        <Button size="sm" loading={approving === request.id} onClick={() => void approve(request)}>
                          Verify
                        </Button>
                      </div>
                    )}
                  </div>
                </li>
              ))}
            </ul>
          )}
        </>
      )}
      <ReasonDialog
        open={declining !== null}
        onOpenChange={(open) => !open && setDeclining(null)}
        title={`Decline ${declining ? subjectName(declining) : 'this request'}?`}
        description="The owner sees your note and can send new documents."
        label="What should the owner fix?"
        confirmLabel="Decline"
        suggestions={DECLINE_NOTES[kind]}
        onConfirm={decline}
      />
    </>
  )
}
