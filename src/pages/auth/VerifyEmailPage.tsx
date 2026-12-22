import { CircleCheck, MailCheck, MailWarning } from 'lucide-react'
import { useEffect, useState } from 'react'
import { Link, Navigate, useLocation, useSearchParams } from 'react-router'
import { toast } from 'sonner'
import { AuthShell } from '@/components/auth/AuthShell'
import { DemoInbox } from '@/components/auth/DemoInbox'
import { LoadingState } from '@/components/common/states'
import { Button } from '@/components/ui/button'
import { FormAlert } from '@/components/ui/form'
import { ROUTES } from '@/constants/routes'
import { homeFor, safeNext, withNext } from '@/features/auth/redirect'
import { services } from '@/services'
import { useSession } from '@/stores/session'

const RESEND_WAIT_SECONDS = 30

/** Opened from the email link: confirms the code with one click. */
function ConfirmCode({ code, next }: { code: string; next: string | null }) {
  const user = useSession((s) => s.user)
  const setUser = useSession((s) => s.setUser)
  const [state, setState] = useState<'idle' | 'working' | 'done'>('idle')
  const [error, setError] = useState<string | null>(null)

  async function confirm() {
    setState('working')
    setError(null)
    try {
      const verified = await services.auth.confirmEmailVerification(code)
      if (user?.id === verified.id) setUser(verified)
      setState('done')
    } catch (failure) {
      setError(failure instanceof Error ? failure.message : 'We couldn’t confirm your email. Try again.')
      setState('idle')
    }
  }

  if (state === 'done') {
    return (
      <AuthShell title="Email verified">
        <div role="status" className="flex flex-col gap-4">
          <CircleCheck className="size-10 text-success" strokeWidth={1.5} aria-hidden />
          <p className="text-sm text-ink-soft">Thanks. Owners will see that your email is confirmed.</p>
          <Button asChild size="lg">
            <Link to={user ? (next ?? homeFor(user)) : withNext(ROUTES.login, next)}>{user ? 'Continue' : 'Sign in'}</Link>
          </Button>
        </div>
      </AuthShell>
    )
  }

  return (
    <AuthShell title="Confirm your email" description="One click and you’re done.">
      <div className="flex flex-col gap-4">
        {error && (
          <FormAlert>
            {error}{' '}
            {user && (
              <Link to={withNext(ROUTES.verifyEmail, next)} className="font-medium underline">
                Send a new link
              </Link>
            )}
          </FormAlert>
        )}
        <Button size="lg" loading={state === 'working'} onClick={() => void confirm()}>
          Confirm my email
        </Button>
      </div>
    </AuthShell>
  )
}

/** After sign-up, or from the account page: "check your inbox". */
function CheckInbox({ next }: { next: string | null }) {
  const user = useSession((s) => s.user)
  const status = useSession((s) => s.status)
  const { pathname, search } = useLocation()
  const [sends, setSends] = useState(0)
  const [wait, setWait] = useState(0)
  const [sending, setSending] = useState(false)

  useEffect(() => {
    if (wait <= 0) return
    const timer = setTimeout(() => setWait((w) => w - 1), 1000)
    return () => clearTimeout(timer)
  }, [wait])

  if (status === 'loading') return <LoadingState className="flex-1" />
  if (!user) return <Navigate to={withNext(ROUTES.login, pathname + search)} replace />
  const continueTo = next ?? homeFor(user)

  if (user.emailVerified) {
    return (
      <AuthShell title="Your email is verified">
        <div className="flex flex-col gap-4">
          <CircleCheck className="size-10 text-success" strokeWidth={1.5} aria-hidden />
          <p className="text-sm text-ink-soft">{user.email} is confirmed.</p>
          <Button asChild size="lg">
            <Link to={continueTo}>Continue</Link>
          </Button>
        </div>
      </AuthShell>
    )
  }

  async function resend() {
    setSending(true)
    try {
      await services.auth.sendEmailVerification()
      setSends((n) => n + 1)
      setWait(RESEND_WAIT_SECONDS)
      toast.success('We sent a new link')
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'We couldn’t send the link. Try again.')
    } finally {
      setSending(false)
    }
  }

  return (
    <AuthShell
      title="Check your inbox"
      footer={
        <Link to={continueTo} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
          Skip for now
        </Link>
      }
    >
      <div className="flex flex-col gap-4">
        <MailCheck className="size-10 text-charcoal-soft" strokeWidth={1.5} aria-hidden />
        <p className="text-sm text-ink-soft">
          We sent a link to <strong className="font-medium text-ink">{user.email}</strong>. Open it to confirm your email.
          Owners reply sooner to renters with a confirmed email.
        </p>
        <DemoInbox email={user.email} kind="verify" refreshKey={sends} />
        <div className="flex flex-wrap items-center gap-3">
          <Button variant="outline" onClick={() => void resend()} loading={sending} disabled={wait > 0}>
            {wait > 0 ? `Send again in ${wait}s` : 'Send the link again'}
          </Button>
          <p className="flex items-center gap-1.5 text-xs text-muted">
            <MailWarning className="size-3.5" aria-hidden />
            Check your spam folder too.
          </p>
        </div>
      </div>
    </AuthShell>
  )
}

export default function VerifyEmailPage() {
  const [params] = useSearchParams()
  const code = params.get('code')?.trim()
  const next = safeNext(params.get('next'))
  return code ? <ConfirmCode code={code} next={next} /> : <CheckInbox next={next} />
}
