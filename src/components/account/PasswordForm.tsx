import { zodResolver } from '@hookform/resolvers/zod'
import { useId, useState } from 'react'
import { useForm, useWatch } from 'react-hook-form'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { PasswordInput, PasswordRules } from '@/components/auth/PasswordInput'
import { Button } from '@/components/ui/button'
import { FormAlert, FormField } from '@/components/ui/form'
import { fieldAria } from '@/utils/fieldAria'
import { ROUTES } from '@/constants/routes'
import { changePasswordSchema, type ChangePasswordValues } from '@/features/account/schemas'
import { services } from '@/services'

export function PasswordForm() {
  const id = useId()
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState, reset, control } = useForm<ChangePasswordValues>({
    resolver: zodResolver(changePasswordSchema),
    defaultValues: { currentPassword: '', password: '', confirmPassword: '' },
  })
  const { errors, isSubmitting } = formState
  const password = useWatch({ control, name: 'password' })

  async function submit(values: ChangePasswordValues) {
    setSubmitError(null)
    try {
      await services.auth.changePassword(values.currentPassword, values.password)
      reset()
      toast.success('Password changed')
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Your password wasn’t changed. Try again.')
    }
  }

  return (
    <form onSubmit={handleSubmit(submit)} noValidate className="flex max-w-md flex-col gap-4">
      <FormField
        id={`${id}-current`}
        label="Current password"
        error={errors.currentPassword?.message}
        aside={
          <Link to={ROUTES.forgotPassword} className="-my-2 py-2 text-[0.8125rem] font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
            Forgot it?
          </Link>
        }
      >
        <PasswordInput
          id={`${id}-current`}
          autoComplete="current-password"
          {...fieldAria(`${id}-current`, errors.currentPassword?.message)}
          {...register('currentPassword')}
        />
      </FormField>
      <FormField id={`${id}-new`} label="New password" error={errors.password?.message}>
        <PasswordInput
          id={`${id}-new`}
          autoComplete="new-password"
          aria-invalid={errors.password ? true : undefined}
          aria-describedby={errors.password ? `${id}-new-error` : `${id}-rules`}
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
      <Button type="submit" variant="primary" loading={isSubmitting} className="self-start">
        Change password
      </Button>
    </form>
  )
}
