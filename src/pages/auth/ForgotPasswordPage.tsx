import { zodResolver } from '@hookform/resolvers/zod'
import { MailCheck } from 'lucide-react'
import { useId, useState } from 'react'
import { useForm } from 'react-hook-form'
import { Link } from 'react-router'
import { z } from 'zod'
import { AuthShell } from '@/components/auth/AuthShell'
import { DemoInbox } from '@/components/auth/DemoInbox'
import { Button } from '@/components/ui/button'
import { FormAlert, FormField } from '@/components/ui/form'
import { fieldAria } from '@/utils/fieldAria'
import { Input } from '@/components/ui/input'
import { ROUTES } from '@/constants/routes'
import { emailField } from '@/features/auth/schemas'
import { services } from '@/services'

const schema = z.object({ email: emailField })
type ForgotForm = z.infer<typeof schema>

export default function ForgotPasswordPage() {
  const id = useId()
  const [sentTo, setSentTo] = useState<string | null>(null)
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState } = useForm<ForgotForm>({
    resolver: zodResolver(schema),
    defaultValues: { email: '' },
  })
  const { errors, isSubmitting } = formState

  async function submit({ email }: ForgotForm) {
    setSubmitError(null)
    try {
      await services.auth.sendPasswordReset(email)
      setSentTo(email.trim())
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'We couldn’t send the link. Try again.')
    }
  }

  const backToSignIn = (
    <Link to={ROUTES.login} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
      Back to sign in
    </Link>
  )

  if (sentTo) {
    return (
      <AuthShell title="Check your email" footer={backToSignIn}>
        <div role="status" className="flex flex-col gap-4">
          <MailCheck className="size-10 text-charcoal-soft" strokeWidth={1.5} aria-hidden />
          <p className="text-sm text-ink-soft">
            If an account uses <strong className="font-medium text-ink">{sentTo}</strong>, we sent it a link to choose a
            new password. The link works for 30 minutes.
          </p>
          <DemoInbox email={sentTo} kind="reset" />
          <Button variant="outline" onClick={() => setSentTo(null)} className="self-start">
            Use a different email
          </Button>
        </div>
      </AuthShell>
    )
  }

  return (
    <AuthShell
      title="Forgot your password?"
      description="Enter the email you signed up with and we’ll send you a link to choose a new one."
      footer={backToSignIn}
    >
      <form onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-4">
        <FormField id={`${id}-email`} label="Email" error={errors.email?.message}>
          <Input
            id={`${id}-email`}
            type="email"
            inputMode="email"
            autoComplete="email"
            autoFocus
            {...fieldAria(`${id}-email`, errors.email?.message)}
            {...register('email')}
          />
        </FormField>
        {submitError && <FormAlert>{submitError}</FormAlert>}
        <Button type="submit" size="lg" loading={isSubmitting}>
          Send reset link
        </Button>
      </form>
    </AuthShell>
  )
}
