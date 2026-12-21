import { FileCheck2, Paperclip, X } from 'lucide-react'
import { useId, useRef, useState } from 'react'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { FormAlert } from '@/components/ui/form'
import { VERIFICATION_DOCUMENTS, VERIFICATION_FILE_TYPES, VERIFICATION_MAX_BYTES, type DocumentSlot } from '@/constants/verification'
import type { VerificationDocument, VerificationKind } from '@/types'

interface VerificationDialogProps {
  open: boolean
  onOpenChange: (open: boolean) => void
  kind: VerificationKind
  /** Shown above the title, e.g. the property name */
  context?: string
  onSubmit: (documents: VerificationDocument[]) => Promise<void>
}

function Slot({ slot, file, onPick, onClear }: { slot: DocumentSlot; file: string | null; onPick: (name: string) => void; onClear: () => void }) {
  const id = useId()
  const inputRef = useRef<HTMLInputElement>(null)
  const [error, setError] = useState<string | null>(null)

  return (
    <li className="flex flex-wrap items-center gap-x-3 gap-y-2 py-3">
      <div className="min-w-0 flex-1 basis-48">
        <p id={`${id}-label`} className="text-sm font-medium">
          {slot.label}
          {!slot.required && <span className="ml-1 font-normal text-muted">(optional)</span>}
        </p>
        {file ? (
          <p className="mt-0.5 flex items-center gap-1 text-xs text-success">
            <FileCheck2 className="size-3.5 shrink-0" aria-hidden />
            <span className="truncate">{file}</span>
          </p>
        ) : (
          <p className="mt-0.5 text-xs text-muted">{slot.hint}</p>
        )}
        {error && <p className="mt-0.5 text-xs text-danger">{error}</p>}
      </div>
      <input
        ref={inputRef}
        type="file"
        accept={VERIFICATION_FILE_TYPES}
        className="sr-only"
        tabIndex={-1}
        aria-hidden
        onChange={(event) => {
          const picked = event.target.files?.[0]
          event.target.value = ''
          if (!picked) return
          if (picked.size > VERIFICATION_MAX_BYTES) {
            setError('That file is over 10 MB.')
            return
          }
          setError(null)
          onPick(picked.name)
        }}
      />
      {file ? (
        <Button variant="ghost" size="sm" onClick={onClear} aria-label={`Remove ${slot.label} file`}>
          <X aria-hidden />
          Remove
        </Button>
      ) : (
        <Button variant="outline" size="sm" onClick={() => inputRef.current?.click()} aria-describedby={`${id}-label`}>
          <Paperclip aria-hidden />
          Choose file
        </Button>
      )}
    </li>
  )
}

function VerificationForm({ kind, context, onSubmit, onCancel }: Omit<VerificationDialogProps, 'open' | 'onOpenChange'> & { onCancel: () => void }) {
  const slots = VERIFICATION_DOCUMENTS[kind]
  const [files, setFiles] = useState<Record<string, string>>({})
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  async function submit() {
    const missing = slots.filter((s) => s.required && !files[s.label])
    const documents = slots.flatMap((s) => (files[s.label] ? [{ label: s.label, fileName: files[s.label]! }] : []))
    if (missing.length) return setError(`Add your ${missing.map((s) => s.label.toLowerCase()).join(' and ')}.`)
    if (!documents.length) return setError('Add at least one document.')
    setError(null)
    setBusy(true)
    try {
      await onSubmit(documents)
    } catch (e) {
      setError(e instanceof Error ? e.message : 'The documents weren’t sent. Try again.')
      setBusy(false)
    }
  }

  return (
    <DialogContent
      eyebrow={context}
      title={kind === 'owner' ? 'Verify your identity' : 'Verify this property'}
      description={
        kind === 'owner'
          ? 'StayNear checks that you are who you say and that you may rent the place out.'
          : 'Permits show renters the place meets local rules. Add whatever you have.'
      }
      footer={
        <>
          <Button variant="ghost" onClick={onCancel}>
            Cancel
          </Button>
          <Button onClick={submit} loading={busy}>
            Send for review
          </Button>
        </>
      }
    >
      <ul className="divide-y divide-line">
        {slots.map((slot) => (
          <Slot
            key={slot.label}
            slot={slot}
            file={files[slot.label] ?? null}
            onPick={(name) => setFiles((f) => ({ ...f, [slot.label]: name }))}
            onClear={() =>
              setFiles((f) => {
                const next = { ...f }
                delete next[slot.label]
                return next
              })
            }
          />
        ))}
      </ul>
      <p className="mt-3 text-xs text-muted">PDF, JPG, PNG or WebP, up to 10 MB each. Only the file names are kept in this demo; nothing is uploaded.</p>
      {error && (
        <div className="mt-3">
          <FormAlert>{error}</FormAlert>
        </div>
      )}
    </DialogContent>
  )
}

export function VerificationDialog({ open, onOpenChange, ...rest }: VerificationDialogProps) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      {open && <VerificationForm {...rest} onCancel={() => onOpenChange(false)} />}
    </Dialog>
  )
}
