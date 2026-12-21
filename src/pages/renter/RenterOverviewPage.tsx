import { ChevronRight, CircleCheck, Heart, MailCheck, MessageCircle, Search, Send, UserRound } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link } from 'react-router'
import { ErrorState, LoadingState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { InquiryStatusBadge, StatTile } from '@/components/owner/OwnerBits'
import { PropertyGridCard } from '@/components/property/PropertyCards'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { useFavorites } from '@/stores/favorites'
import { useUnreadMessageCount } from '@/stores/live'
import { useSession } from '@/stores/session'
import type { Property } from '@/types'
import { formatRelative } from '@/utils/format'

interface Step {
  key: string
  icon: typeof Send
  text: ReactNode
  to: string
  action: string
}

async function loadOverview(userId: string, savedIds: string[]) {
  const [inquiries, recentIds] = await Promise.all([services.inquiries.listForRenter(userId), services.recentlyViewed.list(userId)])
  const ids = [...new Set([...inquiries.map((i) => i.propertyId), ...recentIds.slice(0, 6), ...savedIds])]
  const properties = await services.properties.getMany(ids)
  const owners = await services.users.getDisplayNames([...new Set(inquiries.map((i) => i.ownerId))])
  return { inquiries, recentIds, properties: new Map(properties.map((p) => [p.id, p])), owners }
}

function SectionHead({ id, title, to, linkText }: { id: string; title: string; to: string; linkText: string }) {
  return (
    <div className="mb-3 flex items-baseline justify-between gap-4">
      <h2 id={id} className="text-lg font-semibold">
        {title}
      </h2>
      <Link to={to} className="text-sm font-medium text-coral-700 hover:underline">
        {linkText}
      </Link>
    </div>
  )
}

export default function RenterOverviewPage() {
  const user = useSession((s) => s.user!)
  const savedIds = useFavorites((s) => s.ids)
  const favoritesLoaded = useFavorites((s) => s.loaded)
  const unread = useUnreadMessageCount(user.id)
  const { state, reload } = useAsync(() => loadOverview(user.id, savedIds), [user.id, savedIds.join(',')])
  const firstName = user.fullName.split(' ')[0]

  if (state.status === 'error' && !state.data) return <ErrorState error={state.error} onRetry={reload} />
  if (!state.data || !favoritesLoaded) return <LoadingState label="Loading your overview" />

  const { inquiries, recentIds, properties, owners } = state.data
  const open = inquiries.filter((i) => i.status === 'pending' || i.status === 'accepted')
  const accepted = inquiries.filter((i) => i.status === 'accepted')
  const live = (ids: string[]) => ids.map((id) => properties.get(id)).filter((p): p is Property => p?.status === 'active')
  const recent = live(recentIds).slice(0, 3)
  const allSavedWithRoom = live(savedIds).filter((p) => p.rooms.some((r) => r.status === 'available'))
  const savedWithRoom = allSavedWithRoom.slice(0, 3)

  const steps: Step[] = []
  if (!user.renterProfile) {
    steps.push({
      key: 'profile',
      icon: UserRound,
      text: 'Add your renter profile. Owners see it with every inquiry and reply faster.',
      to: `${ROUTES.account}#renter-profile`,
      action: 'Add',
    })
  }
  if (!user.emailVerified) {
    steps.push({ key: 'email', icon: MailCheck, text: 'Confirm your email so owners know you’re reachable.', to: ROUTES.verifyEmail, action: 'Confirm' })
  }
  for (const inquiry of accepted) {
    const owner = owners[inquiry.ownerId] ?? 'The owner'
    steps.push({
      key: inquiry.id,
      icon: MessageCircle,
      text: `${owner} accepted your inquiry for ${properties.get(inquiry.propertyId)?.name ?? 'a place'}. Arrange a visit.`,
      to: inquiry.conversationId ? ROUTES.conversation(inquiry.conversationId) : ROUTES.renter.inquiries,
      action: 'Message',
    })
  }

  return (
    <>
      <PageHeader
        title={`Hi, ${firstName}`}
        description="Pick up where you left off."
        actions={
          <Button asChild>
            <Link to={ROUTES.explore}>
              <Search aria-hidden />
              Find a place
            </Link>
          </Button>
        }
      />

      <div className="grid grid-cols-2 gap-3 md:grid-cols-3">
        <StatTile icon={Heart} label="Saved places" value={savedIds.length} note={`${allSavedWithRoom.length} with a room open`} />
        <StatTile icon={Send} label="Open inquiries" value={open.length} note={`${accepted.length} accepted`} />
        <StatTile icon={MessageCircle} label="Unread messages" value={unread} note="Across all chats" className="col-span-2 md:col-span-1" />
      </div>

      <div className="mt-8 grid grid-cols-1 gap-8 lg:grid-cols-2">
        <section aria-labelledby="next-steps">
          <h2 id="next-steps" className="mb-3 text-lg font-semibold">
            Next steps
          </h2>
          {steps.length ? (
            <ul className="divide-y divide-line rounded-md border border-line bg-surface">
              {steps.map((step) => {
                const Icon = step.icon
                return (
                  <li key={step.key}>
                    <Link to={step.to} className="flex items-center gap-3 px-4 py-3 hover:bg-page">
                      <span className="grid size-9 shrink-0 place-items-center rounded-full bg-lavender text-navy-800">
                        <Icon className="size-4" aria-hidden />
                      </span>
                      <span className="min-w-0 flex-1 text-sm">{step.text}</span>
                      <span className="flex shrink-0 items-center text-sm font-medium text-coral-700">
                        {step.action}
                        <ChevronRight className="size-4" aria-hidden />
                      </span>
                    </Link>
                  </li>
                )
              })}
            </ul>
          ) : (
            <div className="flex items-center gap-3 rounded-md border border-line bg-surface px-4 py-5 text-sm">
              <CircleCheck className="size-5 shrink-0 text-success" aria-hidden />
              You’re ready. Your profile is complete and nothing is waiting on you.
            </div>
          )}
        </section>

        <section aria-labelledby="latest-inquiries">
          <SectionHead id="latest-inquiries" title="Latest inquiries" to={ROUTES.renter.inquiries} linkText="See all" />
          {inquiries.length ? (
            <ul className="divide-y divide-line rounded-md border border-line bg-surface">
              {inquiries.slice(0, 3).map((inquiry) => (
                <li key={inquiry.id} className="flex items-center gap-3 px-4 py-3">
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-medium">{properties.get(inquiry.propertyId)?.name ?? 'A removed listing'}</p>
                    <p className="truncate text-xs text-muted">
                      {owners[inquiry.ownerId] ?? 'Owner'} · {formatRelative(inquiry.createdAt)}
                    </p>
                  </div>
                  <InquiryStatusBadge status={inquiry.status} perspective="renter" />
                </li>
              ))}
            </ul>
          ) : (
            <div className="rounded-md border border-dashed border-line bg-page px-4 py-6 text-center text-sm text-muted">
              When you ask an owner about a place, it shows here.
            </div>
          )}
        </section>
      </div>

      {savedWithRoom.length > 0 && (
        <section aria-labelledby="saved-open" className="mt-8">
          <SectionHead id="saved-open" title="Saved places with a room open" to={ROUTES.renter.saved} linkText="All saved" />
          <ul className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3">
            {savedWithRoom.map((property) => (
              <li key={property.id}>
                <PropertyGridCard property={property} />
              </li>
            ))}
          </ul>
        </section>
      )}

      {recent.length > 0 && (
        <section aria-labelledby="recent" className="mt-8">
          <SectionHead id="recent" title="Recently viewed" to={ROUTES.renter.recent} linkText="See all" />
          <ul className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3">
            {recent.map((property) => (
              <li key={property.id}>
                <PropertyGridCard property={property} />
              </li>
            ))}
          </ul>
        </section>
      )}
    </>
  )
}
