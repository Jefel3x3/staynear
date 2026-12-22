import { BadgeCheck, Building, LogOut } from 'lucide-react'
import { useState } from 'react'
import { Link, useNavigate } from 'react-router'
import { toast } from 'sonner'
import { PasswordForm } from '@/components/account/PasswordForm'
import { ProfileForm } from '@/components/account/ProfileForm'
import { RenterProfileForm } from '@/components/account/RenterProfileForm'
import { SettingsSection } from '@/components/account/SettingsSection'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { Button } from '@/components/ui/button'
import { Badge, type BadgeTone } from '@/components/ui/misc'
import { ROUTES } from '@/constants/routes'
import { services } from '@/services'
import { useSession } from '@/stores/session'
import type { User, VerificationStatus } from '@/types'
import { formatDate } from '@/utils/format'

const OWNER_STATUS: Record<VerificationStatus, { label: string; tone: BadgeTone }> = {
  unverified: { label: 'Not verified', tone: 'neutral' },
  pending: { label: 'Under review', tone: 'warning' },
  verified: { label: 'Verified owner', tone: 'success' },
  rejected: { label: 'Not approved', tone: 'danger' },
}

function OwnerTools({ user }: { user: User }) {
  const navigate = useNavigate()
  const setUser = useSession((s) => s.setUser)
  const setWorkspace = useSession((s) => s.setWorkspace)
  const [busy, setBusy] = useState(false)

  async function enable() {
    setBusy(true)
    try {
      setUser(await services.users.enableOwner(user.id))
      setWorkspace('owner')
      toast.success('Owner tools are on', { description: 'Add your first property to start getting inquiries.' })
      navigate(ROUTES.owner.overview)
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'Owner tools weren’t turned on. Try again.')
      setBusy(false)
    }
  }

  if (!user.ownerEnabled) {
    return (
      <div className="flex flex-col items-start gap-3 rounded-sm border border-line p-4 sm:flex-row sm:items-center">
        <Building className="size-8 shrink-0 text-charcoal-soft" strokeWidth={1.5} aria-hidden />
        <p className="flex-1 text-sm text-ink-soft">
          Have a room or apartment to rent out? Owner tools add listings, rooms and inquiries to this same account.
        </p>
        <Button variant="primary" loading={busy} onClick={() => void enable()}>
          Turn on owner tools
        </Button>
      </div>
    )
  }

  const status = OWNER_STATUS[user.ownerVerificationStatus]
  return (
    <div className="flex flex-col gap-4 rounded-sm border border-line p-4">
      <div className="flex flex-wrap items-center gap-2 text-sm">
        <span className="text-ink-soft">Owner verification:</span>
        <Badge tone={status.tone}>
          {user.ownerVerificationStatus === 'verified' && <BadgeCheck aria-hidden />}
          {status.label}
        </Badge>
      </div>
      <div className="flex flex-wrap gap-2">
        <Button asChild variant="primary" size="sm">
          <Link to={ROUTES.owner.overview}>Owner dashboard</Link>
        </Button>
        {user.ownerVerificationStatus !== 'verified' && (
          <Button asChild variant="outline" size="sm">
            <Link to={ROUTES.owner.verification}>Get verified</Link>
          </Button>
        )}
      </div>
    </div>
  )
}

export default function AccountPage() {
  const navigate = useNavigate()
  const user = useSession((s) => s.user)
  const signOut = useSession((s) => s.signOut)
  // RequireAuth wraps this route, so a user is always present here.
  if (!user) return null

  async function handleSignOut() {
    await signOut()
    toast.success('You’re signed out.')
    navigate(ROUTES.home)
  }

  return (
    // Keyed by user so the forms reset when the demo switches accounts.
    <div key={user.id} className="max-w-4xl">
      <PageHeader title="Profile & settings" description={`Member since ${formatDate(user.createdAt)}`} />

      <SettingsSection id="profile" title="Your details" description="Your name and photo appear on inquiries and messages.">
        <ProfileForm user={user} />
      </SettingsSection>

      <SettingsSection
        id="renter-profile"
        title="Renter profile"
        description="Owners see this when you send an inquiry. A complete profile gets faster replies."
      >
        <RenterProfileForm user={user} />
      </SettingsSection>

      <SettingsSection id="owner" title="Renting out a place">
        <OwnerTools user={user} />
      </SettingsSection>

      <SettingsSection id="password" title="Password">
        <PasswordForm />
      </SettingsSection>

      <SettingsSection id="session" title="Sign out" description="Sign out of StayNear on this device.">
        <Button variant="outline" onClick={() => void handleSignOut()}>
          <LogOut aria-hidden />
          Sign out
        </Button>
      </SettingsSection>
    </div>
  )
}
