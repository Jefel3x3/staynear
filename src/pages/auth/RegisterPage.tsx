import { zodResolver } from '@hookform/resolvers/zod'
import { useId, useState } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { Link, Navigate, useSearchParams } from 'react-router'
import { z } from 'zod'
import { AuthShell } from '@/components/auth/AuthShell'
import { PasswordInput, PasswordRules } from '@/components/auth/PasswordInput'
import { Button } from '@/components/ui/button'
import { FormAlert, FormField } from '@/components/ui/form'
import { fieldAria } from '@/utils/fieldAria'
import { Input } from '@/components/ui/input'
import { Checkbox } from '@/components/ui/misc'
import { ROUTES } from '@/constants/routes'
import { homeFor, safeNext, withNext } from '@/features/auth/redirect'
import { emailField, fullNameField, matchPasswords, newPasswordField } from '@/features/auth/schemas'
import { IS_DEMO, services } from '@/services'
import { useSession } from '@/stores/session'

const schema = z
  .object({
    fullName: fullNameField,
    email: emailField,
    password: newPasswordField,
    confirmPassword: z.string().min(1, 'Type your password again.'),
    listProperty: z.boolean(),
  })
  .refine(matchPasswords, { path: ['confirmPassword'], message: 'The passwords don’t match.' })

type RegisterForm = z.infer<typeof schema>

export default function RegisterPage() {
  const id = useId()
  const [params] = useSearchParams()
  const next = safeNext(params.get('next'))
  const status = useSession((s) => s.status)
  const user = useSession((s) => s.user)
  const registerAccount = useSession((s) => s.register)
  const setUser = useSession((s) => s.setUser)
  const [destination, setDestination] = useState<string | null>(null)
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState, control, setValue } = useForm<RegisterForm>({
    resolver: zodResolver(schema),
    defaultValues: { fullName: '', email: '', password: '', confirmPassword: '', listProperty: false },
  })
  const { errors, isSubmitting } = formState
  const password = useWatch({ control, name: 'password' })
  const listProperty = useWatch({ control, name: 'listProperty' })

  // Wait for the whole sign-up (account, then owner tools) before leaving the page.
  if (status === 'authenticated' && !isSubmitting) {
    return <Navigate to={destination ?? next ?? homeFor(user)} replace />
  }

  async function submit(values: RegisterForm) {
    setSubmitError(null)
    try {
      const created = await registerAccount({ fullName: values.fullName, email: values.email, password: values.password })
      if (values.listProperty) setUser(await services.users.enableOwner(created.id))
      const after = next ?? (values.listProperty ? ROUTES.owner.overview : ROUTES.explore)
      setDestination(withNext(ROUTES.verifyEmail, after))
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your account wasn’t created. Try again.')
    }
  }

  return (
    <AuthShell
      title="Create your account"
      description="Save places, send inquiries and message owners."
      footer={
        <>
          Already have an account?{' '}
          <Link to={withNext(ROUTES.login, next)} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
            Sign in
          </Link>
        </>
      }
    >
      <form onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-4">
        <FormField id={`${id}-name`} label="Full name" error={errors.fullName?.message}>
          <Input id={`${id}-name`} autoComplete="name" {...fieldAria(`${id}-name`, errors.fullName?.message)} {...register('fullName')} />
        </FormField>
        <FormField id={`${id}-email`} label="Email" error={errors.email?.message} hint="We’ll send a link to confirm it.">
          <Input
            id={`${id}-email`}
            type="email"
            inputMode="email"
            autoComplete="email"
            {...fieldAria(`${id}-email`, errors.email?.message, true)}
            {...register('email')}
          />
        </FormField>
        <FormField id={`${id}-password`} label="Password" error={errors.password?.message}>
          <PasswordInput
            id={`${id}-password`}
            autoComplete="new-password"
            aria-invalid={errors.password ? true : undefined}
            aria-describedby={errors.password ? `${id}-password-error` : `${id}-rules`}
            {...register('password')}
          />
          <PasswordRules value={password} id={`${id}-rules`} />
        </FormField>
        <FormField id={`${id}-confirm`} label="Confirm password" error={errors.confirmPassword?.message}>
          <PasswordInput
            id={`${id}-confirm`}
            autoComplete="new-password"
            {...fieldAria(`${id}-confirm`, errors.confirmPassword?.message)}
            {...register('confirmPassword')}
          />
        </FormField>
        <label htmlFor={`${id}-owner`} className="flex cursor-pointer items-start gap-3 rounded-sm border border-line p-3">
          <Checkbox
            id={`${id}-owner`}
            checked={listProperty}
            onCheckedChange={(checked) => setValue('listProperty', checked === true)}
            className="mt-0.5"
          />
          <span>
            <span className="block text-sm font-medium text-ink">I also want to list a property</span>
            <span className="block text-xs text-muted">Adds owner tools to this account. You can do this later too.</span>
          </span>
        </label>
        {submitError && <FormAlert>{submitError}</FormAlert>}
        <Button type="submit" size="lg" loading={isSubmitting} className="mt-1">
          Create account
        </Button>
        {IS_DEMO && (
          <p className="text-center text-xs text-muted">Demo: this account only lasts until you reload the page.</p>
        )}
      </form>
    </AuthShell>
  )
}
