import { useId, useState, type ReactNode } from 'react'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { FormField } from '@/components/ui/form'
import { Textarea } from '@/components/ui/input'

interface ReasonDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  title: string
  description: ReactNode
  /** Label above the text box, e.g. "What should the owner change?" */
  label: string
  hint?: string
  confirmLabel: string
  destructive?: boolean
  /** When false, the reason may be left empty. */
  required?: boolean
  /** Quick picks that fill the box */
  suggestions?: readonly string[]
  onConfirm: (reason: string) => Promise<void>
}

function ReasonForm({ title, description, label, hint, confirmLabel, destructive, required = true, suggestions, onConfirm, onCancel }: Omit<ReasonDialogProps, 'open' | 'onOpenChange'> & { onCancel: () => void }) {
  const id = useId()
  const [reason, setReason] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)

  async function submit() {
    const text = reason.trim()
    if (required && text.length < 10) {
      setError('Write at least 10 characters. The person reads this.')
      return
    }
    setError(null)
    setBusy(true)
    try {
      await onConfirm(text)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'That didn’t go through. Try again.')
      setBusy(false)
    }
  }

  return (
    <DialogContent
      title={title}
      description={description}
      footer={
        <>
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
          <Button variant={destructive ? 'danger' : 'primary'} onClick={submit} loading={busy}>
            {confirmLabel}
          </Button>
        </>
      }
    >
      {suggestions && suggestions.length > 0 && (
        <div className="mb-3 flex flex-wrap gap-1.5" role="group" aria-label="Common reasons">
          {suggestions.map((s) => (
            <button
              key={s}
              type="button"
              onClick={() => setReason(s)}
              className="rounded-full border border-line-strong px-3 py-1 text-xs hover:bg-page"
            >
              {s}
            </button>
          ))}
        </div>
      )}
      <FormField id={`${id}-reason`} label={label} hint={hint} error={error ?? undefined} optional={!required}>
        <Textarea
          id={`${id}-reason`}
          rows={4}
          value={reason}
          maxLength={500}
          onChange={(e) => setReason(e.target.value)}
          aria-invalid={error ? true : undefined}
          aria-describedby={error ? `${id}-reason-error` : hint ? `${id}-reason-hint` : undefined}
        />
      </FormField>
    </DialogContent>
  )
}

/** Confirms a moderation action and collects the reason shown to the person affected. */
export function ReasonDialog({ open, onOpenChange, ...rest }: ReasonDialogProps) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      {open && <ReasonForm {...rest} onCancel={() => onOpenChange(false)} />}
    </Dialog>
  )
}
