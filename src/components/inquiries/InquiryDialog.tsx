import { zodResolver } from '@hookform/resolvers/zod'
import { UserRound } from 'lucide-react'
import { useId, useState } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { Link } from 'react-router'
import { z } from 'zod'
import { Button } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { Input, NativeSelect, Textarea } from '@/components/ui/input'
import { ROOM_TYPES, labelOf } from '@/constants/property'
import { ROUTES } from '@/constants/routes'
import { isRoomOpen } from '@/features/properties/selectors'
import { services } from '@/services'
import type { Inquiry, Property, User } from '@/types'
import { formatPeso } from '@/utils/format'

const MESSAGE_MAX = 1000

function todayISO(): string {
  const now = new Date()
  return new Date(now.getTime() - now.getTimezoneOffset() * 60_000).toISOString().slice(0, 10)
}

function makeSchema(today: string) {
  return z.object({
    roomId: z.string(),
    moveInDate: z.string().refine((value) => value === '' || value >= today, 'Pick today or a later date.'),
    occupants: z
      .number({ error: 'Enter how many people will stay.' })
      .int('Use a whole number.')
      .min(1, 'At least 1 person.')
      .max(10, 'For more than 10 people, mention it in your message.'),
    message: z
      .string()
      .trim()
      .min(20, 'Write at least 20 characters so the owner knows a bit about you.')
      .max(MESSAGE_MAX, `Keep it under ${MESSAGE_MAX} characters.`),
  })
}

type InquiryForm = z.infer<ReturnType<typeof makeSchema>>

function FieldError({ id, message }: { id: string; message?: string }) {
  if (!message) return null
  return (
    <p id={id} className="text-xs text-danger">
      {message}
    </p>
  )
}

interface InquiryDialogProps {
  property: Property
  user: User
  open: boolean
  onOpenChange: (open: boolean) => void
  /** Room chosen before opening, e.g. from "Inquire about this room" */
  initialRoomId?: string | null
  onSent: (inquiry: Inquiry) => void
}

/** "Send inquiry" — replaces the references' apply flow. Opens a chat with the owner too. */
export function InquiryDialog({ property, user, open, onOpenChange, initialRoomId, onSent }: InquiryDialogProps) {
  const id = useId()
  const [today] = useState(todayISO)
  const [schema] = useState(() => makeSchema(today))
  const [submitError, setSubmitError] = useState<string | null>(null)
  const rooms = property.rooms.filter(isRoomOpen)
  const profile = user.renterProfile
  const firstName = user.fullName.split(' ')[0] ?? user.fullName

  const form = useForm<InquiryForm>({
    resolver: zodResolver(schema),
    values: {
      roomId: rooms.some((r) => r.id === initialRoomId) ? (initialRoomId ?? '') : '',
      moveInDate: profile?.preferredMoveIn && profile.preferredMoveIn.slice(0, 10) >= today ? profile.preferredMoveIn.slice(0, 10) : '',
      occupants: profile?.occupants ?? 1,
      message: `Hi! I’m ${firstName} and I’m interested in ${property.name}. Is it still available, and when can I visit?`,
    },
    resetOptions: { keepDirtyValues: true },
  })
  const { register, handleSubmit, formState, control } = form
  const { errors, isSubmitting } = formState
  const messageLength = useWatch({ control, name: 'message' }).length

  async function submit(values: InquiryForm) {
    setSubmitError(null)
    try {
      const inquiry = await services.inquiries.create({
        propertyId: property.id,
        roomId: values.roomId || null,
        renterId: user.id,
        message: values.message,
        moveInDate: values.moveInDate || null,
        occupants: values.occupants,
      })
      form.reset()
      onSent(inquiry)
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your inquiry wasn’t sent. Try again.')
    }
  }

  return (
    <Dialog
      open={open}
      onOpenChange={(next) => {
        if (!next) setSubmitError(null)
        onOpenChange(next)
      }}
    >
      <DialogContent
        eyebrow={property.name}
        title="Send an inquiry"
        description="The owner gets your message and a chat opens so you can keep talking."
        footer={
          <>
            <Button variant="ghost" onClick={() => onOpenChange(false)}>
              Cancel
            </Button>
            <Button type="submit" form={`${id}-form`} loading={isSubmitting}>
              Send inquiry
            </Button>
          </>
        }
      >
        <form id={`${id}-form`} onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-4">
          <div className="flex flex-col gap-1.5">
            <label htmlFor={`${id}-room`} className="field-label">
              Room
            </label>
            <NativeSelect id={`${id}-room`} {...register('roomId')}>
              <option value="">{rooms.length > 0 ? 'Any open room' : 'Ask about the next opening'}</option>
              {rooms.map((room) => (
                <option key={room.id} value={room.id}>
                  {room.name} · {labelOf(ROOM_TYPES, room.type)} · {formatPeso(room.price)}/mo
                </option>
              ))}
            </NativeSelect>
          </div>

          <div className="grid gap-4 sm:grid-cols-2">
            <div className="flex flex-col gap-1.5">
              <label htmlFor={`${id}-date`} className="field-label">
                Move-in date <span className="font-normal normal-case text-muted">(optional)</span>
              </label>
              <Input
                id={`${id}-date`}
                type="date"
                min={today}
                aria-invalid={!!errors.moveInDate}
                aria-describedby={errors.moveInDate ? `${id}-date-error` : undefined}
                {...register('moveInDate')}
              />
              <FieldError id={`${id}-date-error`} message={errors.moveInDate?.message} />
            </div>
            <div className="flex flex-col gap-1.5">
              <label htmlFor={`${id}-occupants`} className="field-label">
                People staying
              </label>
              <Input
                id={`${id}-occupants`}
                type="number"
                inputMode="numeric"
                min={1}
                max={10}
                aria-invalid={!!errors.occupants}
                aria-describedby={errors.occupants ? `${id}-occupants-error` : undefined}
                {...register('occupants', { valueAsNumber: true })}
              />
              <FieldError id={`${id}-occupants-error`} message={errors.occupants?.message} />
            </div>
          </div>

          <div className="flex flex-col gap-1.5">
            <div className="flex items-baseline justify-between">
              <label htmlFor={`${id}-message`} className="field-label">
                Message
              </label>
              <span className="text-xs text-muted tabular-nums">
                {messageLength}/{MESSAGE_MAX}
              </span>
            </div>
            <Textarea
              id={`${id}-message`}
              rows={5}
              aria-invalid={!!errors.message}
              aria-describedby={errors.message ? `${id}-message-error` : undefined}
              {...register('message')}
            />
            <FieldError id={`${id}-message-error`} message={errors.message?.message} />
          </div>

          <div className="flex gap-3 rounded-sm bg-page p-3 text-sm">
            <UserRound className="mt-0.5 size-4 shrink-0 text-navy-700" aria-hidden />
            {profile ? (
              <p className="text-ink-soft">
                The owner will also see your renter profile: {profile.occupationDetail || 'occupation'},{' '}
                {profile.schoolOrWorkplace || 'school or workplace'} and a {formatPeso(profile.budgetMonthly)} budget.{' '}
                <Link to={`${ROUTES.account}#renter-profile`} className="font-medium text-coral-700 underline-offset-2 hover:underline">
                  Edit profile
                </Link>
              </p>
            ) : (
              <p className="text-ink-soft">
                Owners reply faster when they know who’s asking.{' '}
                <Link to={`${ROUTES.account}#renter-profile`} className="font-medium text-coral-700 underline-offset-2 hover:underline">
                  Add a renter profile
                </Link>
              </p>
            )}
          </div>

          {submitError && (
            <p role="alert" className="rounded-sm bg-danger-soft px-3 py-2 text-sm text-danger">
              {submitError}
            </p>
          )}
        </form>
      </DialogContent>
    </Dialog>
  )
}
