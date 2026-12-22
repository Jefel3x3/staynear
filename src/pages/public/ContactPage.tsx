import { zodResolver } from '@hookform/resolvers/zod'
import { CircleCheck, CircleHelp, Clock } from 'lucide-react'
import { useId, useState, type ReactNode } from 'react'
import { useForm } from 'react-hook-form'
import { Link } from 'react-router'
import { z } from 'zod'
import { Button } from '@/components/ui/button'
import { Input, NativeSelect, Textarea } from '@/components/ui/input'
import { ROUTES } from '@/constants/routes'
import { IS_DEMO, services, type SupportTopic } from '@/services'
import { useSession } from '@/stores/session'

const TOPICS: { value: SupportTopic; label: string }[] = [
  { value: 'general', label: 'General question' },
  { value: 'listing', label: 'A listing' },
  { value: 'account', label: 'My account' },
  { value: 'safety', label: 'Safety or a scam' },
  { value: 'owners', label: 'Listing my property' },
]

const schema = z.object({
  name: z.string().trim().min(2, 'Enter your name.').max(80, 'Keep your name under 80 characters.'),
  email: z.email('Enter a valid email address.'),
  topic: z.enum(['general', 'listing', 'account', 'safety', 'owners']),
  message: z
    .string()
    .trim()
    .min(20, 'Tell us a bit more (at least 20 characters).')
    .max(2000, 'Keep it under 2,000 characters.'),
})

type ContactForm = z.infer<typeof schema>

function Field({
  id,
  label,
  error,
  children,
}: {
  id: string
  label: string
  error?: string
  children: ReactNode
}) {
  return (
    <div className="flex flex-col gap-1.5">
      <label htmlFor={id} className="field-label">
        {label}
      </label>
      {children}
      {error && (
        <p id={`${id}-error`} className="text-xs text-danger">
          {error}
        </p>
      )}
    </div>
  )
}

export default function ContactPage() {
  const id = useId()
  const user = useSession((s) => s.user)
  const [sent, setSent] = useState<string | null>(null)
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState, reset } = useForm<ContactForm>({
    resolver: zodResolver(schema),
    values: { name: user?.fullName ?? '', email: user?.email ?? '', topic: 'general', message: '' },
    resetOptions: { keepDirtyValues: true },
  })
  const { errors, isSubmitting } = formState

  async function submit(values: ContactForm) {
    setSubmitError(null)
    try {
      const { reference } = await services.support.sendContactMessage(values)
      setSent(reference)
      reset()
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your message wasn’t sent. Try again.')
    }
  }

  const describedBy = (field: keyof ContactForm) => (errors[field] ? `${id}-${field}-error` : undefined)

  return (
    <div className="mx-auto grid w-full max-w-[1280px] gap-10 px-4 py-10 md:px-6 md:py-14 lg:grid-cols-[1fr_1.3fr]">
      <div>
        <h1 className="text-3xl font-semibold tracking-tight text-ink md:text-4xl">Talk to the StayNear team</h1>
        <p className="mt-3 max-w-md text-ink-soft">
          Questions about a listing, your account or listing your property. For a problem with a specific listing, the
          fastest way is “Report this listing” on its page.
        </p>
        <ul className="mt-8 flex flex-col gap-4 text-sm">
          <li className="flex gap-3">
            <Clock className="mt-0.5 size-4 shrink-0 text-charcoal-soft" aria-hidden />
            <span className="text-ink-soft">We reply within one working day.</span>
          </li>
          <li className="flex gap-3">
            <CircleHelp className="mt-0.5 size-4 shrink-0 text-charcoal-soft" aria-hidden />
            <span className="text-ink-soft">
              Many answers are already in{' '}
              <Link to={ROUTES.faq} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
                Questions and answers
              </Link>
              .
            </span>
          </li>
        </ul>
      </div>

      <div className="frost rounded-[24px] p-5 shadow-card md:p-7">
        {sent ? (
          <div role="status" className="flex flex-col items-start gap-3 py-6">
            <CircleCheck className="size-10 text-success" aria-hidden />
            <h2 className="text-xl font-semibold">Message received</h2>
            <p className="text-sm text-ink-soft">
              Your reference is <strong className="font-semibold text-ink">{sent}</strong>.
              {IS_DEMO && ' This is a demo, so the message wasn’t sent to anyone.'}
            </p>
            <Button variant="outline" onClick={() => setSent(null)} className="mt-2">
              Send another message
            </Button>
          </div>
        ) : (
          <form onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-4">
            <div className="grid gap-4 sm:grid-cols-2">
              <Field id={`${id}-name`} label="Your name" error={errors.name?.message}>
                <Input id={`${id}-name`} autoComplete="name" aria-invalid={!!errors.name} aria-describedby={describedBy('name')} {...register('name')} />
              </Field>
              <Field id={`${id}-email`} label="Email" error={errors.email?.message}>
                <Input
                  id={`${id}-email`}
                  type="email"
                  autoComplete="email"
                  aria-invalid={!!errors.email}
                  aria-describedby={describedBy('email')}
                  {...register('email')}
                />
              </Field>
            </div>
            <Field id={`${id}-topic`} label="Topic">
              <NativeSelect id={`${id}-topic`} {...register('topic')}>
                {TOPICS.map((topic) => (
                  <option key={topic.value} value={topic.value}>
                    {topic.label}
                  </option>
                ))}
              </NativeSelect>
            </Field>
            <Field id={`${id}-message`} label="Message" error={errors.message?.message}>
              <Textarea
                id={`${id}-message`}
                rows={6}
                aria-invalid={!!errors.message}
                aria-describedby={describedBy('message')}
                {...register('message')}
              />
            </Field>
            {submitError && (
              <p role="alert" className="rounded-sm bg-danger-soft px-3 py-2 text-sm text-danger">
                {submitError}
              </p>
            )}
            <div className="flex flex-wrap items-center justify-between gap-3">
              {IS_DEMO && <p className="text-xs text-muted">Demo: messages aren’t sent anywhere.</p>}
              <Button type="submit" loading={isSubmitting} className="ml-auto min-w-36">
                Send message
              </Button>
            </div>
          </form>
        )}
      </div>
    </div>
  )
}
