import { ImagePlus, Send, X } from 'lucide-react'
import { useId, useRef, useState, type FormEvent, type KeyboardEvent } from 'react'
import { toast } from 'sonner'
import { Button } from '@/components/ui/button'
import type { SendMessageInput } from '@/services'

const MAX_LENGTH = 2000
const MAX_PHOTO_BYTES = 8 * 1024 * 1024

/** Message box: Enter sends on a keyboard, Shift+Enter adds a line. Photos stay in this tab in the demo. */
export function Composer({ onSend, otherName }: { onSend: (input: SendMessageInput) => Promise<unknown>; otherName: string }) {
  const id = useId()
  const fileRef = useRef<HTMLInputElement>(null)
  const textRef = useRef<HTMLTextAreaElement>(null)
  const [text, setText] = useState('')
  const [photo, setPhoto] = useState<string | null>(null)
  const [sending, setSending] = useState(false)
  const canSend = (text.trim().length > 0 || photo !== null) && !sending

  async function submit(event?: FormEvent) {
    event?.preventDefault()
    if (!canSend) return
    setSending(true)
    try {
      await onSend({ text: text.trim() || undefined, attachmentUrl: photo ?? undefined })
      setText('')
      setPhoto(null)
      textRef.current?.focus()
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'Your message wasn’t sent. Try again.')
    } finally {
      setSending(false)
    }
  }

  function onKeyDown(event: KeyboardEvent<HTMLTextAreaElement>) {
    // On touch keyboards Enter adds a line; the Send button sends.
    const coarse = window.matchMedia('(pointer: coarse)').matches
    if (event.key === 'Enter' && !event.shiftKey && !coarse && !event.nativeEvent.isComposing) {
      event.preventDefault()
      void submit()
    }
  }

  return (
    <form onSubmit={submit} className="border-t border-line bg-surface px-3 py-3 md:px-4">
      {photo && (
        <div className="mb-2 flex items-start gap-2">
          <img src={photo} alt="Photo to send" className="h-20 rounded-sm border border-line object-cover" />
          <Button variant="ghost" size="icon-sm" aria-label="Remove photo" onClick={() => setPhoto(null)}>
            <X />
          </Button>
        </div>
      )}
      <div className="flex items-end gap-2">
        <input
          ref={fileRef}
          type="file"
          accept="image/jpeg,image/png,image/webp"
          className="sr-only"
          tabIndex={-1}
          aria-hidden
          onChange={(e) => {
            const file = e.target.files?.[0]
            e.target.value = ''
            if (!file) return
            if (!file.type.startsWith('image/') || file.size > MAX_PHOTO_BYTES) {
              toast.error('Use a JPG, PNG or WebP photo up to 8 MB.')
              return
            }
            setPhoto(URL.createObjectURL(file))
          }}
        />
        <Button variant="ghost" size="icon" aria-label="Add a photo" onClick={() => fileRef.current?.click()} disabled={sending}>
          <ImagePlus />
        </Button>
        <label htmlFor={`${id}-text`} className="sr-only">
          Message {otherName}
        </label>
        <textarea
          ref={textRef}
          id={`${id}-text`}
          rows={1}
          value={text}
          maxLength={MAX_LENGTH}
          onChange={(e) => setText(e.target.value)}
          onKeyDown={onKeyDown}
          placeholder={`Message ${otherName}`}
          className="field-sizing-content max-h-36 min-h-10 flex-1 resize-none rounded-sm border border-line-strong bg-surface px-3 py-2 text-[0.9375rem] leading-snug placeholder:text-muted focus:border-charcoal-soft focus:outline-none"
        />
        <Button type="submit" disabled={!canSend} loading={sending} className="shrink-0">
          <Send aria-hidden />
          <span className="max-sm:sr-only">Send</span>
        </Button>
      </div>
      {text.length > MAX_LENGTH - 200 && (
        <p className="mt-1 text-right text-xs text-muted" aria-live="polite">
          {MAX_LENGTH - text.length} characters left
        </p>
      )}
    </form>
  )
}
