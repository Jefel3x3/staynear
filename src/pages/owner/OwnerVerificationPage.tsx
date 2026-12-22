import { Building, Clock, FileText, ShieldCheck, ShieldQuestion, ShieldX } from 'lucide-react'
import { useState } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { VerificationBadge } from '@/components/owner/OwnerBits'
import { VerificationDialog } from '@/components/owner/VerificationDialog'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Property, VerificationDocument, VerificationKind, VerificationRequest, VerificationStatus } from '@/types'
import { formatDate } from '@/utils/format'

const OWNER_COPY: Record<VerificationStatus, { icon: typeof ShieldCheck; title: string; body: string }> = {
  unverified: {
    icon: ShieldQuestion,
    title: 'You aren’t verified yet',
    body: 'Verified owners get a badge on every listing, and renters reply to them more often.',
  },
  pending: { icon: Clock, title: 'Your documents are in review', body: 'StayNear usually checks them within two working days.' },
  verified: { icon: ShieldCheck, title: 'You’re a verified owner', body: 'Your listings show the verified badge.' },
  rejected: { icon: ShieldX, title: 'Your verification wasn’t approved', body: 'Read the note below, then send new documents.' },
}

function Documents({ request }: { request: VerificationRequest }) {
  return (
    <div className="mt-3 rounded-sm bg-page px-3.5 py-3 text-sm">
      <p className="text-xs text-muted">
        Sent {formatDate(request.submittedAt)}
        {request.reviewedAt && ` · reviewed ${formatDate(request.reviewedAt)}`}
      </p>
      <ul className="mt-1.5 flex flex-col gap-1">
        {request.documents.map((d) => (
          <li key={d.label} className="flex items-start gap-1.5">
            <FileText className="mt-0.5 size-3.5 shrink-0 text-muted" aria-hidden />
            <span className="min-w-0 break-words">
              <span className="text-muted">{d.label}:</span> {d.fileName}
            </span>
          </li>
        ))}
      </ul>
      {request.note && (
        <p className="mt-2 border-t border-line pt-2">
          <span className="font-medium">Note from StayNear:</span> {request.note}
        </p>
      )}
    </div>
  )
}

const canSend = (status: VerificationStatus) => status === 'unverified' || status === 'rejected'

export default function OwnerVerificationPage() {
  const user = useSession((s) => s.user!)
  const setUser = useSession((s) => s.setUser)
  const { state, reload } = useAsync(
    () => Promise.all([services.verification.listForSubmitter(user.id), services.properties.listByOwner(user.id)]),
    [user.id],
  )
  const [dialog, setDialog] = useState<{ kind: VerificationKind; property: Property | null } | null>(null)

  async function submit(documents: VerificationDocument[]) {
    if (!dialog) return
    await services.verification.submit({
      kind: dialog.kind,
      subjectId: dialog.property?.id ?? user.id,
      submittedBy: user.id,
      documents,
    })
    if (dialog.kind === 'owner') {
      const fresh = await services.users.getById(user.id)
      if (fresh) setUser(fresh)
    }
    invalidateData()
    setDialog(null)
    toast.success('Documents sent', { description: 'We’ll notify you when StayNear has checked them.' })
  }

  const ownerStatus = user.ownerVerificationStatus
  const copy = OWNER_COPY[ownerStatus]
  const Icon = copy.icon

  return (
    <>
      <PageHeader title="Verification" description="Checks that build renters’ trust. Admins review every submission." />

      {state.status === 'error' && !state.data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !state.data ? (
        <LoadingState label="Loading verification" />
      ) : (
        (() => {
          const [requests, properties] = state.data
          const latestFor = (subjectId: string) => requests.find((r) => r.subjectId === subjectId) ?? null
          const ownerRequest = latestFor(user.id)
          return (
            <div className="flex flex-col gap-6">
              <section aria-labelledby="owner-check" className="frost rounded-[24px] p-5 md:p-6">
                <div className="flex flex-wrap items-start gap-4">
                  <span className="grid size-11 shrink-0 place-items-center rounded-full bg-stone text-charcoal">
                    <Icon className="size-5" aria-hidden />
                  </span>
                  <div className="min-w-0 flex-1 basis-60">
                    <p className="field-label">Owner check</p>
                    <h2 id="owner-check" className="mt-0.5 text-lg font-semibold">
                      {copy.title}
                    </h2>
                    <p className="mt-0.5 text-sm text-muted">{copy.body}</p>
                  </div>
                  {canSend(ownerStatus) && (
                    <Button onClick={() => setDialog({ kind: 'owner', property: null })}>
                      {ownerStatus === 'rejected' ? 'Send new documents' : 'Get verified'}
                    </Button>
                  )}
                </div>
                {ownerRequest && <Documents request={ownerRequest} />}
              </section>

              <section aria-labelledby="property-checks">
                <h2 id="property-checks" className="text-lg font-semibold">
                  Property checks
                </h2>
                <p className="mt-0.5 mb-3 text-sm text-muted">Optional. Verified listings show a badge on their photos.</p>
                {properties.length === 0 ? (
                  <div className="rounded-md border border-dashed border-line bg-page px-6 py-8 text-center text-sm text-muted">
                    Add a property first.{' '}
                    <Link to={ROUTES.owner.newProperty} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
                      Add a property
                    </Link>
                  </div>
                ) : (
                  <ul className="flex flex-col gap-3">
                    {properties.map((property) => {
                      const request = latestFor(property.id)
                      return (
                        <li key={property.id} className="frost rounded-[24px] p-4">
                          <div className="flex flex-wrap items-center gap-x-3 gap-y-2">
                            <Building className="size-4 shrink-0 text-muted" aria-hidden />
                            <h3 className="min-w-0 flex-1 basis-40 truncate font-medium">{property.name}</h3>
                            <VerificationBadge status={property.verificationStatus} />
                            {canSend(property.verificationStatus) && (
                              <Button variant="outline" size="sm" onClick={() => setDialog({ kind: 'property', property })}>
                                {property.verificationStatus === 'rejected' ? 'Send new documents' : 'Verify'}
                              </Button>
                            )}
                          </div>
                          {request && <Documents request={request} />}
                        </li>
                      )
                    })}
                  </ul>
                )}
              </section>
            </div>
          )
        })()
      )}

      <VerificationDialog
        open={dialog !== null}
        onOpenChange={(open) => !open && setDialog(null)}
        kind={dialog?.kind ?? 'owner'}
        context={dialog?.property?.name}
        onSubmit={submit}
      />
    </>
  )
}
