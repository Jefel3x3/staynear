import { zodResolver } from '@hookform/resolvers/zod'
import { Minus, Plus, UserRound } from 'lucide-react'
import { useId, useState, type ReactNode } from 'react'
import { useForm, useWatch, type UseFormRegisterReturn } from 'react-hook-form'
import { Link } from 'react-router'
import { z } from 'zod'
import { LocationLine } from '@/components/property/PropertyBits'
import { ArrowButton } from '@/components/ui/button'
import { Dialog, DialogContent } from '@/components/ui/dialog'
import { Img } from '@/components/ui/img'
import { Input, Textarea } from '@/components/ui/input'
import { ROOM_TYPES, labelOf } from '@/constants/property'
import { ROUTES } from '@/constants/routes'
import { hasPriceRange, isRoomOpen, startingPrice } from '@/features/properties/selectors'
import { services } from '@/services'
import type { Inquiry, Property, User } from '@/types'
import { cn } from '@/utils/cn'
import { formatPeso, pluralize } from '@/utils/format'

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

const stepButton =
  'grid size-11 place-items-center rounded-full border border-line-strong bg-white text-ink transition-colors hover:bg-fog disabled:opacity-40 disabled:hover:bg-white'

/** The local day `offset` days after `fromISO` (YYYY-MM-DD). */
function addDays(fromISO: string, offset: number): Date {
  const [y = 1970, m = 1, d = 1] = fromISO.split('-').map(Number)
  return new Date(y, m - 1, d + offset)
}

function toISO(date: Date): string {
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
}

function nextDays(fromISO: string, count: number) {
  return Array.from({ length: count }, (_, i) => {
    const date = addDays(fromISO, i)
    return {
      iso: toISO(date),
      day: date.getDate(),
      weekday: i === 0 ? 'Today' : date.toLocaleDateString('en-PH', { weekday: 'short' }),
      label: date.toLocaleDateString('en-PH', { weekday: 'long', month: 'long', day: 'numeric' }),
    }
  })
}

function monthOf(iso: string): string {
  return addDays(iso, 0).toLocaleDateString('en-PH', { month: 'long', year: 'numeric' })
}

function DayPill({
  selected,
  label,
  onClick,
  children,
}: {
  selected: boolean
  label?: string
  onClick: () => void
  children: ReactNode
}) {
  return (
    <button
      type="button"
      onClick={onClick}
      aria-pressed={selected}
      aria-label={label}
      className={cn(
        'flex h-[4.5rem] w-14 shrink-0 flex-col items-center justify-center gap-1 rounded-[18px] border transition-colors duration-150',
        selected ? 'border-charcoal bg-charcoal text-white' : 'border-line bg-white text-ink hover:border-line-strong',
      )}
    >
      {children}
    </button>
  )
}

/** One radio choice drawn as a tappable row. */
function ChoiceRow({
  register,
  value,
  title,
  detail,
  aside,
}: {
  register: UseFormRegisterReturn
  value: string
  title: string
  detail: string
  aside?: ReactNode
}) {
  return (
    <label className="flex min-h-14 cursor-pointer items-center gap-3 rounded-[18px] border border-line bg-white px-4 py-3 transition-colors hover:border-line-strong has-checked:border-charcoal has-checked:ring-1 has-checked:ring-charcoal has-focus-visible:outline-2 has-focus-visible:outline-offset-2 has-focus-visible:outline-charcoal">
      <input type="radio" value={value} className="peer sr-only" {...register} />
      <span
        aria-hidden
        className="grid size-5 shrink-0 place-items-center rounded-full border-2 border-line-strong peer-checked:border-charcoal peer-checked:[&>span]:block"
      >
        <span className="hidden size-2.5 rounded-full bg-charcoal" />
      </span>
      <span className="min-w-0 flex-1">
        <span className="block font-semibold text-ink">{title}</span>
        <span className="block text-[0.8125rem] text-muted">{detail}</span>
      </span>
      {aside}
    </label>
  )
}

function CostRow({ label, value, strong }: { label: string; value: string; strong?: boolean }) {
  return (
    <div className="flex justify-between gap-4 py-2">
      <dt className={strong ? 'font-semibold text-ink' : 'text-muted'}>{label}</dt>
      <dd className="font-semibold text-ink tabular-nums">{value}</dd>
    </div>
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
  const { register, handleSubmit, formState, control, setValue } = form
  const { errors, isSubmitting } = formState
  const messageLength = useWatch({ control, name: 'message' }).length
  const moveInDate = useWatch({ control, name: 'moveInDate' })
  const occupants = useWatch({ control, name: 'occupants' })
  const days = nextDays(today, 14)
  const monthLabel = monthOf(moveInDate && days.some((d) => d.iso === moveInDate) ? moveInDate : today)

  function setOccupants(next: number) {
    setValue('occupants', Math.min(10, Math.max(1, next)), { shouldDirty: true, shouldValidate: true })
  }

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

  const photo = property.photos[0]
  const { terms } = property
  const moveInTotal = terms.advancePayment + terms.securityDeposit

  return (
    <Dialog
      open={open}
      onOpenChange={(next) => {
        if (!next) setSubmitError(null)
        onOpenChange(next)
      }}
    >
      <DialogContent
        title="Send an inquiry"
        description="The owner gets your message, and a chat opens so you can keep talking."
        footer={
          <ArrowButton type="submit" form={`${id}-form`} loading={isSubmitting} className="w-full">
            Send inquiry
          </ArrowButton>
        }
      >
        <form id={`${id}-form`} onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-6">
          {/* What they're asking about */}
          <div className="flex items-center gap-3 rounded-[20px] border border-line bg-white p-2.5">
            {photo ? (
              <Img src={photo.thumbUrl ?? photo.url} alt="" className="size-16 shrink-0 rounded-[14px] object-cover" />
            ) : (
              <span aria-hidden className="size-16 shrink-0 rounded-[14px] bg-fog-deep" />
            )}
            <div className="min-w-0">
              <p className="truncate font-semibold text-ink">{property.name}</p>
              <LocationLine property={property} className="mt-0.5" />
              <p className="mt-0.5 text-sm text-ink">
                {hasPriceRange(property) && <span className="mr-1 text-xs text-muted">from</span>}
                <span className="font-semibold tabular-nums">{formatPeso(startingPrice(property))}</span>
                <span className="text-muted"> /mo</span>
              </p>
            </div>
          </div>

          {/* Room */}
          <fieldset className="flex flex-col gap-2">
            <legend className="field-label mb-2">Room</legend>
            <ChoiceRow
              register={register('roomId')}
              value=""
              title={rooms.length > 0 ? 'Any open room' : 'Ask about the next opening'}
              detail={rooms.length > 0 ? 'Let the owner suggest one' : 'Every room is taken right now'}
            />
            {rooms.map((room) => {
              const shared = room.type === 'bedspace' || room.type === 'shared'
              const left = room.capacity - room.occupied
              return (
                <ChoiceRow
                  key={room.id}
                  register={register('roomId')}
                  value={room.id}
                  title={room.name}
                  detail={`${labelOf(ROOM_TYPES, room.type)} · ${shared ? `${pluralize(left, 'bed')} left` : 'Open'}`}
                  aside={
                    <span className="text-right whitespace-nowrap">
                      <span className="font-semibold text-ink tabular-nums">{formatPeso(room.price)}</span>
                      <span className="block text-xs text-muted">{shared ? 'per person /mo' : '/mo'}</span>
                    </span>
                  }
                />
              )
            })}
          </fieldset>

          {/* Move-in day */}
          <fieldset className="flex flex-col gap-2.5">
            <div className="flex items-baseline justify-between gap-3">
              <legend className="field-label">
                Move-in date <span className="font-normal text-muted">(optional)</span>
              </legend>
              <span className="text-sm text-muted" aria-hidden>
                {monthLabel}
              </span>
            </div>
            <div className="scrollbar-none -mx-5 flex gap-2 overflow-x-auto px-5 pb-1 sm:-mx-6 sm:px-6">
              <DayPill selected={moveInDate === ''} onClick={() => setValue('moveInDate', '', { shouldDirty: true, shouldValidate: true })}>
                <span className="text-xs">Not</span>
                <span className="text-sm font-semibold">sure</span>
              </DayPill>
              {days.map((day) => (
                <DayPill
                  key={day.iso}
                  selected={moveInDate === day.iso}
                  label={day.label}
                  onClick={() => setValue('moveInDate', day.iso, { shouldDirty: true, shouldValidate: true })}
                >
                  <span className="text-xs">{day.weekday}</span>
                  <span className="text-lg leading-none font-semibold tabular-nums">{day.day}</span>
                </DayPill>
              ))}
            </div>
            <div className="flex items-center gap-3">
              <label htmlFor={`${id}-date`} className="shrink-0 text-sm text-muted">
                Or pick a date
              </label>
              <Input
                id={`${id}-date`}
                type="date"
                min={today}
                className="max-w-48"
                aria-invalid={!!errors.moveInDate}
                aria-describedby={errors.moveInDate ? `${id}-date-error` : undefined}
                {...register('moveInDate')}
              />
            </div>
            <FieldError id={`${id}-date-error`} message={errors.moveInDate?.message} />
          </fieldset>

          {/* People */}
          <div className="flex flex-col gap-1.5">
            <div className="flex items-center justify-between gap-4">
              <div>
                <label htmlFor={`${id}-occupants`} className="field-label">
                  People staying
                </label>
                <p id={`${id}-occupants-hint`} className="text-[0.8125rem] text-muted">
                  Up to 10. For more, say so in your message.
                </p>
              </div>
              <div className="flex shrink-0 items-center gap-1.5">
                <button
                  type="button"
                  onClick={() => setOccupants((Number.isFinite(occupants) ? occupants : 1) - 1)}
                  disabled={occupants <= 1}
                  aria-label="One fewer person"
                  className={stepButton}
                >
                  <Minus className="size-4" aria-hidden />
                </button>
                <Input
                  id={`${id}-occupants`}
                  type="number"
                  inputMode="numeric"
                  min={1}
                  max={10}
                  className="w-14 px-1 text-center text-base font-semibold tabular-nums"
                  aria-invalid={!!errors.occupants}
                  aria-describedby={cn(`${id}-occupants-hint`, errors.occupants && `${id}-occupants-error`)}
                  {...register('occupants', { valueAsNumber: true })}
                />
                <button
                  type="button"
                  onClick={() => setOccupants((Number.isFinite(occupants) ? occupants : 0) + 1)}
                  disabled={occupants >= 10}
                  aria-label="One more person"
                  className={stepButton}
                >
                  <Plus className="size-4" aria-hidden />
                </button>
              </div>
            </div>
            <FieldError id={`${id}-occupants-error`} message={errors.occupants?.message} />
          </div>

          {/* Message */}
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
              rows={4}
              aria-invalid={!!errors.message}
              aria-describedby={errors.message ? `${id}-message-error` : undefined}
              {...register('message')}
            />
            <FieldError id={`${id}-message-error`} message={errors.message?.message} />
          </div>

          {/* Money, so nobody is surprised at move-in */}
          <section aria-labelledby={`${id}-costs`} className="rounded-[20px] bg-fog p-4">
            <h3 id={`${id}-costs`} className="font-semibold text-ink">
              Paid to the owner at move-in
            </h3>
            <dl className="mt-2 divide-y divide-line-strong/60 text-sm">
              <CostRow label="Advance" value={terms.advancePayment > 0 ? formatPeso(terms.advancePayment) : 'None'} />
              <CostRow label="Security deposit" value={terms.securityDeposit > 0 ? formatPeso(terms.securityDeposit) : 'None'} />
              <CostRow label="Total before moving in" value={formatPeso(moveInTotal)} strong />
              <CostRow label="Minimum stay" value={pluralize(terms.minimumStayMonths, 'month')} />
            </dl>
            <p className="mt-2 text-[0.8125rem] text-muted">You pay the owner directly. StayNear never handles payments.</p>
          </section>

          {/* What the owner sees about them */}
          <div className="flex gap-3 rounded-[20px] border border-line bg-white p-3.5 text-sm">
            <UserRound className="mt-0.5 size-4 shrink-0 text-charcoal" aria-hidden />
            {profile ? (
              <p className="text-ink-soft">
                The owner will also see your renter profile: {profile.occupationDetail || 'occupation'},{' '}
                {profile.schoolOrWorkplace || 'school or workplace'} and a {formatPeso(profile.budgetMonthly)} budget.{' '}
                <Link to={`${ROUTES.account}#renter-profile`} className="font-semibold text-ink underline underline-offset-2">
                  Edit profile
                </Link>
              </p>
            ) : (
              <p className="text-ink-soft">
                Owners reply faster when they know who’s asking.{' '}
                <Link to={`${ROUTES.account}#renter-profile`} className="font-semibold text-ink underline underline-offset-2">
                  Add a renter profile
                </Link>
              </p>
            )}
          </div>

          {submitError && (
            <p role="alert" className="rounded-[14px] bg-danger-soft px-3.5 py-2.5 text-sm text-danger">
              {submitError}
            </p>
          )}
        </form>
      </DialogContent>
    </Dialog>
  )
}
