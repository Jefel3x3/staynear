import { BadgeCheck, Briefcase, CalendarDays, GraduationCap, Lock, MailCheck, MapPin, UsersRound, Wallet } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link, useParams } from 'react-router'
import { EmptyState, ErrorState, LoadingState } from '@/components/common/states'
import { Button } from '@/components/ui/button'
import { Avatar, Badge } from '@/components/ui/misc'
import { OCCUPATIONS } from '@/constants/people'
import { labelOf } from '@/constants/property'
import { ROUTES } from '@/constants/routes'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { useSession } from '@/stores/session'
import { formatDate, formatPeso, pluralize } from '@/utils/format'

function Fact({ icon: Icon, label, children }: { icon: typeof Wallet; label: string; children: ReactNode }) {
  return (
    <div className="flex gap-3">
      <Icon className="mt-0.5 size-5 shrink-0 text-charcoal-soft" strokeWidth={1.6} aria-hidden />
      <div>
        <dt className="text-xs text-muted">{label}</dt>
        <dd className="text-sm font-medium text-ink">{children}</dd>
      </div>
    </div>
  )
}

/** The renter's profile as an owner reviewing their inquiry sees it. */
export default function RenterProfilePage() {
  const { renterId = '' } = useParams()
  const viewer = useSession((s) => s.user)
  const viewerId = viewer?.id ?? ''
  const { state, reload } = useAsync(() => services.users.getRenterCard(renterId, viewerId), [renterId, viewerId])
  const isSelf = viewerId === renterId

  if (state.status === 'error' && !state.data) {
    return <ErrorState error={state.error} onRetry={reload} title="This profile didn’t load" className="flex-1" />
  }
  if (state.data === undefined) return <LoadingState className="flex-1" />

  const card = state.data
  if (card === null) {
    return (
      <EmptyState
        icon={Lock}
        title="This profile is private"
        description="Renters share their profile with an owner when they send an inquiry about one of the owner’s places."
        action={
          <Button asChild variant="outline">
            <Link to={viewer?.ownerEnabled ? ROUTES.owner.inquiries : ROUTES.explore}>
              {viewer?.ownerEnabled ? 'Back to inquiries' : 'Explore places'}
            </Link>
          </Button>
        }
        className="flex-1 py-24"
      />
    )
  }

  const profile = card.profile
  const occupation = profile ? labelOf(OCCUPATIONS, profile.occupation) : null

  return (
    <div className="mx-auto w-full max-w-3xl px-4 py-8 md:px-6 md:py-12">
      {isSelf && (
        <p className="mb-6 rounded-[18px] bg-stone px-4 py-3 text-sm text-ink">
          This is how owners see your profile.{' '}
          <Link to={`${ROUTES.account}#renter-profile`} className="font-medium underline underline-offset-2">
            Edit it
          </Link>
        </p>
      )}

      <div className="frost rounded-[24px] p-5 shadow-card md:p-8">
        <div className="flex flex-col gap-4 sm:flex-row sm:items-center">
          <Avatar name={card.fullName} src={card.avatarUrl} size={72} />
          <div className="min-w-0 flex-1">
            <h1 className="text-2xl font-semibold tracking-tight text-ink">{card.fullName}</h1>
            <p className="mt-0.5 text-sm text-muted">
              {[occupation, card.city].filter(Boolean).join(' · ') || 'Renter'} · On StayNear since {formatDate(card.memberSince)}
            </p>
            <div className="mt-2 flex flex-wrap gap-2">
              {profile?.certified && (
                <Badge tone="ink">
                  <BadgeCheck aria-hidden />
                  ID checked by StayNear
                </Badge>
              )}
              {card.emailVerified ? (
                <Badge tone="success">
                  <MailCheck aria-hidden />
                  Email confirmed
                </Badge>
              ) : (
                <Badge>Email not confirmed</Badge>
              )}
            </div>
          </div>
        </div>

        {profile ? (
          <>
            <dl className="mt-8 grid gap-5 border-t border-line pt-6 sm:grid-cols-2">
              <Fact icon={Wallet} label="Monthly budget">
                {formatPeso(profile.budgetMonthly)}
              </Fact>
              <Fact icon={UsersRound} label="People staying">
                {pluralize(profile.occupants, 'person', 'people')}
              </Fact>
              <Fact icon={profile.occupation === 'student' ? GraduationCap : Briefcase} label={occupation ?? 'Occupation'}>
                {profile.occupationDetail || 'Not given'}
              </Fact>
              <Fact icon={MapPin} label={profile.occupation === 'student' ? 'School' : 'Workplace'}>
                {profile.schoolOrWorkplace || 'Not given'}
              </Fact>
              <Fact icon={CalendarDays} label="Preferred move-in">
                {profile.preferredMoveIn ? formatDate(profile.preferredMoveIn) : 'Flexible'}
              </Fact>
            </dl>
            {profile.presentation && (
              <section aria-labelledby="about-renter" className="mt-8 border-t border-line pt-6">
                <h2 id="about-renter" className="text-base font-semibold">
                  About {card.fullName.split(' ')[0]}
                </h2>
                <p className="mt-2 text-sm leading-relaxed whitespace-pre-line text-ink-soft">{profile.presentation}</p>
              </section>
            )}
          </>
        ) : (
          <p className="mt-8 border-t border-line pt-6 text-sm text-muted">
            {isSelf ? (
              <>
                You haven’t filled in a renter profile yet.{' '}
                <Link to={`${ROUTES.account}#renter-profile`} className="font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
                  Add one
                </Link>
              </>
            ) : (
              'This renter hasn’t filled in a profile yet. Ask about them in the chat.'
            )}
          </p>
        )}
      </div>

      {!isSelf && viewer?.ownerEnabled && (
        <div className="mt-6 flex flex-wrap gap-2">
          <Button asChild variant="primary">
            <Link to={ROUTES.owner.inquiries}>Back to inquiries</Link>
          </Button>
          <Button asChild variant="outline">
            <Link to={ROUTES.messages}>Messages</Link>
          </Button>
        </div>
      )}
    </div>
  )
}
