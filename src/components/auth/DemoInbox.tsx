import { Inbox } from 'lucide-react'
import { Link } from 'react-router'
import { useAsync } from '@/hooks/useAsync'
import { IS_DEMO, services } from '@/services'

/**
 * DEMO ONLY. No email leaves the browser, so this shows the link the email would
 * have contained. Remove with the backend phase.
 */
export function DemoInbox({ email, kind, refreshKey = 0 }: { email: string; kind: 'reset' | 'verify'; refreshKey?: number }) {
  const { state } = useAsync(
    () => services.auth.getDemoEmailLink?.(email, kind) ?? Promise.resolve(null),
    [email, kind, refreshKey],
  )
  if (!IS_DEMO || !services.auth.getDemoEmailLink) return null
  const link = state.data

  return (
    <div className="flex gap-3 rounded-sm border border-dashed border-lavender-strong bg-lavender/50 p-3.5 text-sm">
      <Inbox className="mt-0.5 size-4 shrink-0 text-navy-800" aria-hidden />
      <div>
        <p className="font-medium text-navy-900">Demo inbox</p>
        {link ? (
          <p className="mt-0.5 text-ink-soft">
            The demo doesn’t send email. Here is the link it would contain:{' '}
            <Link to={link} className="font-medium text-coral-700 underline underline-offset-2">
              {kind === 'reset' ? 'Choose a new password' : 'Verify my email'}
            </Link>
          </p>
        ) : (
          <p className="mt-0.5 text-ink-soft">
            {state.status === 'loading' ? 'Checking…' : 'No email for this address. Demo emails only go to existing accounts.'}
          </p>
        )}
      </div>
    </div>
  )
}
