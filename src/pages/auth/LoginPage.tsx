import { zodResolver } from '@hookform/resolvers/zod'
import { FlaskConical } from 'lucide-react'
import { useId, useState } from 'react'
import { useForm } from 'react-hook-form'
import { Link, Navigate, useSearchParams } from 'react-router'
import { toast } from 'sonner'
import { z } from 'zod'
import { AuthShell } from '@/components/auth/AuthShell'
import { PasswordInput } from '@/components/auth/PasswordInput'
import { Button } from '@/components/ui/button'
import { FormAlert, FormField } from '@/components/ui/form'
import { fieldAria } from '@/utils/fieldAria'
import { Input } from '@/components/ui/input'
import { ROUTES } from '@/constants/routes'
import { homeFor, safeNext, withNext } from '@/features/auth/redirect'
import { emailField } from '@/features/auth/schemas'
import { IS_DEMO } from '@/services'
import { DEMO_IDS, DEMO_PASSWORD } from '@/services/demo'
import { useSession } from '@/stores/session'

const schema = z.object({
  email: emailField,
  password: z.string().min(1, 'Enter your password.'),
})

type LoginForm = z.infer<typeof schema>

const DEMO_ACCOUNTS = [
  { id: DEMO_IDS.renter, label: 'Renter', who: 'Andrea' },
  { id: DEMO_IDS.owner, label: 'Owner', who: 'Ramon' },
  { id: DEMO_IDS.admin, label: 'Admin', who: 'Kim' },
] as const

/** DEMO ONLY: quick sign-in with the sample accounts. */
function DemoAccounts({ onError }: { onError: (message: string) => void }) {
  const signInAsDemo = useSession((s) => s.signInAsDemo)
  const [busy, setBusy] = useState<string | null>(null)

  async function use(id: string) {
    setBusy(id)
    try {
      await signInAsDemo(id)
    } catch (error) {
      onError(error instanceof Error ? error.message : 'Couldn’t open the demo account.')
      setBusy(null)
    }
  }

  return (
    <section aria-labelledby="demo-accounts" className="mt-6 border-t border-line pt-5">
      <h2 id="demo-accounts" className="flex items-center gap-2 text-sm font-semibold text-charcoal-strong">
        <FlaskConical className="size-4" aria-hidden />
        Try a demo account
      </h2>
      <p className="mt-1 text-sm text-muted">
        Or sign in with any sample email and the password <code className="rounded-xs bg-stone px-1.5 py-0.5 font-mono text-[0.8125rem] whitespace-nowrap text-ink">{DEMO_PASSWORD}</code>.
      </p>
      <div className="mt-3 grid grid-cols-3 gap-2">
        {DEMO_ACCOUNTS.map((account) => (
          <Button
            key={account.id}
            type="button"
            variant="outline"
            size="sm"
            className="h-auto min-h-13 flex-col gap-0 py-2"
            loading={busy === account.id}
            disabled={busy !== null}
            onClick={() => void use(account.id)}
          >
            <span>{account.label}</span>
            <span className="text-xs font-normal text-muted">{account.who}</span>
          </Button>
        ))}
      </div>
    </section>
  )
}

export default function LoginPage() {
  const id = useId()
  const [params] = useSearchParams()
  const next = safeNext(params.get('next'))
  const status = useSession((s) => s.status)
  const user = useSession((s) => s.user)
  const signIn = useSession((s) => s.signIn)
  const [submitError, setSubmitError] = useState<string | null>(null)
  const { register, handleSubmit, formState } = useForm<LoginForm>({
    resolver: zodResolver(schema),
    defaultValues: { email: '', password: '' },
  })
  const { errors, isSubmitting } = formState

  // Signed in (now or already): go where they were headed.
  if (status === 'authenticated') {
    return <Navigate to={next ?? homeFor(user)} replace />
  }

  async function submit(values: LoginForm) {
    setSubmitError(null)
    try {
      const signedIn = await signIn(values.email, values.password)
      toast.success(`Welcome back, ${signedIn.fullName.split(' ')[0]}`)
    } catch (error) {
      setSubmitError(error instanceof Error ? error.message : 'Sign-in failed. Try again.')
    }
  }

  return (
    <AuthShell
      title="Sign in"
      description={next ? 'Sign in to continue where you left off.' : 'Welcome back to StayNear.'}
      footer={
        <>
          New to StayNear?{' '}
          <Link to={withNext(ROUTES.register, next)} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
            Create an account
          </Link>
        </>
      }
    >
      <form onSubmit={handleSubmit(submit)} noValidate className="flex flex-col gap-4">
        <FormField id={`${id}-email`} label="Email" error={errors.email?.message}>
          <Input
            id={`${id}-email`}
            type="email"
            autoComplete="email"
            inputMode="email"
            autoFocus
            {...fieldAria(`${id}-email`, errors.email?.message)}
            {...register('email')}
          />
        </FormField>
        <FormField
          id={`${id}-password`}
          label="Password"
          error={errors.password?.message}
          aside={
            <Link to={ROUTES.forgotPassword} className="-my-2 py-2 text-[0.8125rem] font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
              Forgot password?
            </Link>
          }
        >
          <PasswordInput
            id={`${id}-password`}
            autoComplete="current-password"
            {...fieldAria(`${id}-password`, errors.password?.message)}
            {...register('password')}
          />
        </FormField>
        {submitError && <FormAlert>{submitError}</FormAlert>}
        <Button type="submit" size="lg" loading={isSubmitting} className="mt-1">
          Sign in
        </Button>
      </form>
      {IS_DEMO && <DemoAccounts onError={setSubmitError} />}
    </AuthShell>
  )
}
