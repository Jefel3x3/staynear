import { zodResolver } from '@hookform/resolvers/zod'
import { CircleCheck, LinkIcon } from 'lucide-react'
import { useId, useState } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { Link, useSearchParams } from 'react-router'
import { z } from 'zod'
import { AuthShell } from '@/components/auth/AuthShell'
import { PasswordInput, PasswordRules } from '@/components/auth/PasswordInput'
import { Button } from '@/components/ui/button'
import { FormAlert, FormField } from '@/components/ui/form'
import { fieldAria } from '@/utils/fieldAria'
import { ROUTES } from '@/constants/routes'
import { matchPasswords, newPasswordField } from '@/features/auth/schemas'
import { services } from '@/services'

const schema = z
  .object({
    password: newPasswordField,
    confirmPassword: z.string().min(1, 'Type your new password again.'),
  })
  .refine(matchPasswords, { path: ['confirmPassword'], message: 'The passwords don’t match.' })

type ResetForm = z.infer<typeof schema>

export default function ResetPasswordPage() {
  const id = useId()
  const [params] = useSearchParams()
  const code = params.get('code')?.trim() ?? ''
  const [done, setDone] = useState(false)
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState, control } = useForm<ResetForm>({
    resolver: zodResolver(schema),
    defaultValues: { password: '', confirmPassword: '' },
  })
  const { errors, isSubmitting } = formState
  const password = useWatch({ control, name: 'password' })

  const requestNew = (
    <Link to={ROUTES.forgotPassword} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
      Ask for a new link
    </Link>
  )

  if (!code) {
    return (
      <AuthShell title="This link is incomplete" footer={requestNew}>
        <div className="flex flex-col gap-3">
          <LinkIcon className="size-10 text-muted" strokeWidth={1.5} aria-hidden />
          <p className="text-sm text-ink-soft">
            Open the link from your email again, or ask for a new one. Links work for 30 minutes.
          </p>
        </div>
      </AuthShell>
    )
  }

  if (done) {
    return (
      <AuthShell title="Password updated">
        <div role="status" className="flex flex-col gap-4">
          <CircleCheck className="size-10 text-success" strokeWidth={1.5} aria-hidden />
          <p className="text-sm text-ink-soft">You can now sign in with your new password.</p>
          <Button asChild size="lg">
            <Link to={ROUTES.login}>Sign in</Link>
          </Button>
        </div>
      </AuthShell>
    )
  }

  async function submit(values: ResetForm) {
    setSubmitError(null)
    try {
      await services.auth.resetPassword(code, values.password)
      setDone(true)
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your password wasn’t changed. Try again.')
    }
  }

  return (
    <AuthShell title="Choose a new password" footer={requestNew}>
      <form onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-4">
        <FormField id={`${id}-password`} label="New password" error={errors.password?.message}>
          <PasswordInput
            id={`${id}-password`}
            autoComplete="new-password"
            autoFocus
            aria-invalid={errors.password ? true : undefined}
            aria-describedby={errors.password ? `${id}-password-error` : `${id}-rules`}
            {...register('password')}
          />
          <PasswordRules value={password} id={`${id}-rules`} />
        </FormField>
        <FormField id={`${id}-confirm`} label="Confirm new password" error={errors.confirmPassword?.message}>
          <PasswordInput
            id={`${id}-confirm`}
            autoComplete="new-password"
            {...fieldAria(`${id}-confirm`, errors.confirmPassword?.message)}
            {...register('confirmPassword')}
          />
        </FormField>
        {submitError && <FormAlert>{submitError}</FormAlert>}
        <Button type="submit" size="lg" loading={isSubmitting}>
          Save new password
        </Button>
      </form>
    </AuthShell>
  )
}
