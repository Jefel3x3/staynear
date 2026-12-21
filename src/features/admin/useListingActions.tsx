import { useState } from 'react'
import { toast } from 'sonner'
import { ReasonDialog } from '@/components/admin/ReasonDialog'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import type { Property } from '@/types'

const REJECT_REASONS = [
  'The photos don’t match the description.',
  'The price, deposit or advance isn’t clear.',
  'We couldn’t confirm the address.',
  'This repeats another listing.',
] as const

const TAKE_DOWN_REASONS = [
  'Several renters reported this listing as a scam.',
  'The place is no longer for rent.',
  'The listing breaks StayNear’s rules.',
] as const

type Pending = { kind: 'reject' | 'take-down' | 'restore'; property: Property } | null

/** Approve, reject, take down and restore listings, with the dialogs those need. */
export function useListingActions() {
  const [pending, setPending] = useState<Pending>(null)
  const [approving, setApproving] = useState<string | null>(null)

  async function approve(property: Property) {
    setApproving(property.id)
    try {
      await services.properties.setStatus(property.id, 'active')
      invalidateData()
      toast.success(`${property.name} is live`, { description: 'The owner has been notified.' })
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
    } finally {
      setApproving(null)
    }
  }

  async function apply(status: 'rejected' | 'archived' | 'active', property: Property, reason?: string) {
    await services.properties.setStatus(property.id, status, reason)
    invalidateData()
    setPending(null)
    toast.success(
      status === 'rejected' ? 'Sent back to the owner' : status === 'archived' ? `${property.name} was taken down` : `${property.name} is live again`,
      { description: 'The owner has been notified.' },
    )
  }

  const dialogs = (
    <>
      <ReasonDialog
        open={pending?.kind === 'reject'}
        onOpenChange={(open) => !open && setPending(null)}
        title={`Send ${pending?.property.name ?? 'this listing'} back?`}
        description="The owner sees your note and can fix the listing, then submit it again."
        label="What should the owner change?"
        confirmLabel="Send back"
        suggestions={REJECT_REASONS}
        onConfirm={(reason) => apply('rejected', pending!.property, reason)}
      />
      <ReasonDialog
        open={pending?.kind === 'take-down'}
        onOpenChange={(open) => !open && setPending(null)}
        title={`Take down ${pending?.property.name ?? 'this listing'}?`}
        description="It leaves search and saved lists right away. The owner sees your reason."
        label="Reason"
        confirmLabel="Take down"
        destructive
        suggestions={TAKE_DOWN_REASONS}
        onConfirm={(reason) => apply('archived', pending!.property, reason)}
      />
      <ConfirmDialog
        open={pending?.kind === 'restore'}
        onOpenChange={(open) => !open && setPending(null)}
        title={`Put ${pending?.property.name ?? 'this listing'} back live?`}
        description="It returns to search. The owner is notified."
        confirmLabel="Put back live"
        onConfirm={async () => {
          try {
            await apply('active', pending!.property)
          } catch (error) {
            toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
            throw error
          }
        }}
      />
    </>
  )

  return {
    approve,
    approving,
    reject: (property: Property) => setPending({ kind: 'reject', property }),
    takeDown: (property: Property) => setPending({ kind: 'take-down', property }),
    restore: (property: Property) => setPending({ kind: 'restore', property }),
    dialogs,
  }
}
