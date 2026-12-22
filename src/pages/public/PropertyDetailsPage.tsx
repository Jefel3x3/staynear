import {
  BadgeCheck,
  Building2,
  ChevronLeft,
  ChevronRight,
  DoorOpen,
  EyeOff,
  Flag,
  Loader2,
  Maximize2,
  MessageCircle,
  Pencil,
  Share2,
  Sofa,
  Star,
  type LucideIcon,
} from 'lucide-react'
import { useEffect, useRef, useState } from 'react'
import { Link, useNavigate, useParams, useSearchParams } from 'react-router'
import { toast } from 'sonner'
import { EmptyState, ErrorState } from '@/components/common/states'
import { InquiryDialog } from '@/components/inquiries/InquiryDialog'
import { ReportDialog } from '@/components/inquiries/ReportDialog'
import { FavoriteButton } from '@/components/property/FavoriteButton'
import { LocationLine } from '@/components/property/PropertyBits'
import { AvailabilityPill } from '@/components/property/PropertyCards'
import { PropertyGallery } from '@/components/property/PropertyGallery'
import {
  AmenitiesGrid,
  DetailsTable,
  Description,
  HouseRules,
  LocationSection,
  OwnerSummary,
  ReviewsSection,
  RoomsSection,
  Section,
} from '@/components/property/PropertySections'
import { ArrowButton, Button } from '@/components/ui/button'
import { Skeleton } from '@/components/ui/misc'
import { FURNISHING, LISTING_STATUSES, labelOf, PROPERTY_CATEGORIES } from '@/constants/property'
import { ROUTES } from '@/constants/routes'
import { averageRating, usePropertyReviews } from '@/features/properties/reviews'
import { hasPriceRange, openSlots, propertyTypeLabel, startingPrice } from '@/features/properties/selectors'
import { useAsync } from '@/hooks/useAsync'
import { useLoginHref } from '@/hooks/useLoginHref'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Property } from '@/types'
import { cn } from '@/utils/cn'
import { formatPeso, pluralize } from '@/utils/format'

/* ---------- Data ---------- */

function usePropertyPage(propertyId: string) {
  const userId = useSession((s) => s.user?.id ?? null)
  const property = useAsync(() => services.properties.getListing(propertyId, userId), [propertyId, userId])
  const ownerId = property.state.data?.ownerId ?? null
  const owner = useAsync(
    () => (ownerId ? services.users.getPublicOwner(ownerId) : Promise.resolve(null)),
    [ownerId],
  )
  // An open inquiry replaces the "Send inquiry" button with a link to the chat.
  const openInquiry = useAsync(
    () =>
      userId
        ? services.inquiries
            .listForRenter(userId)
            .then((list) => list.find((i) => i.propertyId === propertyId && (i.status === 'pending' || i.status === 'accepted')) ?? null)
        : Promise.resolve(null),
    [userId, propertyId],
  )
  return {
    property,
    owner: ownerId && owner.state.status !== 'error' ? (owner.state.status === 'success' ? owner.state.data : undefined) : null,
    openInquiry: openInquiry.state.data ?? null,
  }
}

/**
 * Counts one visit per listing opened, and saves it to "Recently viewed" for signed-in
 * people. Owners looking at their own place and admins checking a listing are skipped.
 */
function useRecordView(property: Property | null | undefined) {
  const userId = useSession((s) => s.user?.id ?? null)
  const moderating = useSession((s) => s.workspace === 'admin')
  const id = property?.id
  const viewable = property?.status === 'active' && property.ownerId !== userId && !moderating
  // Keyed on the listing only, so a sign-in or a data refresh doesn't count twice.
  const counted = useRef<string | null>(null)
  useEffect(() => {
    if (!id || !viewable || counted.current === id) return
    counted.current = id
    services.properties.recordView(id, userId).catch(() => {
      // View counts are a convenience; a failure here shouldn't interrupt the page.
    })
  }, [id, viewable, userId])
  useEffect(() => {
    if (!userId || !id || !viewable) return
    services.recentlyViewed.record(userId, id).catch(() => {
      // Recently viewed is a convenience; a failure here shouldn't interrupt the page.
    })
  }, [userId, id, viewable])
}

async function share(property: Property) {
  const url = window.location.origin + ROUTES.property(property.id)
  try {
    if (navigator.share) {
      await navigator.share({ title: property.name, text: `${property.name} on StayNear`, url })
      return
    }
    await navigator.clipboard.writeText(url)
    toast.success('Link copied')
  } catch (error) {
    if (error instanceof DOMException && error.name === 'AbortError') return
    toast.error('Couldn’t share this link. Copy it from the address bar instead.')
  }
}

/* ---------- Pieces ---------- */

const circleButton =
  'frost-blur grid size-11 place-items-center rounded-full text-ink transition-colors duration-150 hover:bg-white/85'

/** Back, share and save, floating over the photo on phones. */
function PhotoControls({ property, showSave }: { property: Property; showSave: boolean }) {
  const navigate = useNavigate()
  // Go back to the search the person came from; a shared link opened cold goes to Explore instead.
  const canGoBack = typeof window !== 'undefined' && ((window.history.state as { idx?: number } | null)?.idx ?? 0) > 0
  return (
    <div className="absolute inset-x-4 top-4 z-10 flex items-center gap-2 lg:hidden">
      {canGoBack ? (
        <button type="button" onClick={() => navigate(-1)} className={circleButton} aria-label="Back">
          <ChevronLeft className="size-5" aria-hidden />
        </button>
      ) : (
        <Link to={ROUTES.explore} className={circleButton} aria-label="All places">
          <ChevronLeft className="size-5" aria-hidden />
        </Link>
      )}
      <button type="button" onClick={() => void share(property)} className={cn(circleButton, 'ml-auto')} aria-label="Share this place">
        <Share2 className="size-4.5" aria-hidden />
      </button>
      {showSave && <FavoriteButton propertyId={property.id} propertyName={property.name} />}
    </div>
  )
}

function RatingPill({ rating, count }: { rating: number | null; count: number }) {
  if (rating === null) return null
  return (
    <a
      href="#reviews"
      className="inline-flex h-9 items-center gap-1.5 rounded-full border border-white/85 bg-white/70 px-3.5 text-[0.8125rem] font-semibold text-ink hover:bg-white"
    >
      <Star className="size-3.5 fill-charcoal text-charcoal" aria-hidden />
      <span className="tabular-nums">{rating.toFixed(1)}</span>
      <span className="font-medium text-muted">· {pluralize(count, 'review')}</span>
    </a>
  )
}

function FactTile({ icon: Icon, label, value }: { icon: LucideIcon; label: string; value: string }) {
  return (
    <div className="frost flex flex-col items-start gap-2.5 rounded-[18px] p-3.5 xl:flex-row xl:items-center xl:gap-3">
      <span aria-hidden className="grid size-10 shrink-0 place-items-center rounded-full bg-fog-deep/70 text-charcoal">
        <Icon className="size-4.5" strokeWidth={1.75} />
      </span>
      <div className="min-w-0">
        <p className="text-[0.8125rem] text-muted">{label}</p>
        <p className="leading-snug font-semibold text-ink">{value}</p>
      </div>
    </div>
  )
}

function FactTiles({ property }: { property: Property }) {
  const slots = openSlots(property)
  return (
    <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-4">
      <FactTile icon={Building2} label="Type" value={propertyTypeLabel(property)} />
      <FactTile icon={DoorOpen} label="Open now" value={slots > 0 ? pluralize(slots, 'slot') : 'Full'} />
      <FactTile icon={Maximize2} label="Floor area" value={property.floorAreaSqm ? `${property.floorAreaSqm} m²` : 'Not given'} />
      <FactTile icon={Sofa} label="Furnishing" value={labelOf(FURNISHING, property.furnishing)} />
    </div>
  )
}

/** The description, cut to a few lines on long listings with a button to show the rest. */
function AboutSection({ property }: { property: Property }) {
  const [expanded, setExpanded] = useState(false)
  const long = property.description.length > 360
  return (
    <Section title="About this place" id="about">
      <div id="about-text" className={cn(long && !expanded && 'line-clamp-5')}>
        <Description property={property} />
      </div>
      {long && (
        <button
          type="button"
          onClick={() => setExpanded((v) => !v)}
          aria-expanded={expanded}
          aria-controls="about-text"
          className="mt-3 text-sm font-semibold text-ink underline underline-offset-4 hover:text-charcoal-soft"
        >
          {expanded ? 'Show less' : 'Read more'}
        </button>
      )}
    </Section>
  )
}

/** The landlord, with a dark chat button like the reference. Owners see their own tools instead. */
function LandlordCard({
  owner,
  canContact,
  property,
  onMessage,
  messaging,
}: {
  owner: Parameters<typeof OwnerSummary>[0]['owner']
  canContact: boolean
  property: Property
  onMessage: () => void
  messaging: boolean
}) {
  return (
    <section aria-labelledby="landlord-title" className="frost rounded-[24px] p-4 md:p-5">
      <h2 id="landlord-title" className="sr-only">
        Owner
      </h2>
      <div className="flex items-center gap-3">
        <div className="min-w-0 flex-1">
          <OwnerSummary owner={owner} />
        </div>
        {canContact && (
          <button
            type="button"
            onClick={onMessage}
            disabled={messaging}
            aria-busy={messaging || undefined}
            aria-label="Message owner"
            title="Message owner"
            className="grid size-12 shrink-0 place-items-center rounded-full bg-charcoal text-white transition-colors hover:bg-charcoal-strong disabled:opacity-70"
          >
            {messaging ? <Loader2 className="size-5 animate-spin" aria-hidden /> : <MessageCircle className="size-5" aria-hidden />}
          </button>
        )}
      </div>
      {!canContact && (
        <div className="mt-4 border-t border-line pt-4">
          <OwnerTools property={property} />
        </div>
      )}
    </section>
  )
}

function OwnerTools({ property }: { property: Property }) {
  return (
    <div className="flex flex-col gap-2 sm:flex-row sm:items-center">
      <p className="text-sm text-muted sm:mr-auto">This is your listing.</p>
      <Button asChild>
        <Link to={ROUTES.owner.editProperty(property.id)}>
          <Pencil aria-hidden />
          Edit listing
        </Link>
      </Button>
      <Button asChild variant="outline">
        <Link to={ROUTES.owner.inquiries}>See inquiries</Link>
      </Button>
    </div>
  )
}

function ReportLink({ onReport, className }: { onReport: () => void; className?: string }) {
  return (
    <button
      type="button"
      onClick={onReport}
      className={cn('inline-flex min-h-11 items-center justify-center gap-1.5 text-[0.8125rem] text-muted hover:text-danger', className)}
    >
      <Flag className="size-3.5" aria-hidden />
      Report this listing
    </button>
  )
}

/** "₱5,500 /mo", with "from" when rooms differ in price. */
function MonthlyRent({ property, size }: { property: Property; size: 'md' | 'lg' }) {
  return (
    <p className="whitespace-nowrap text-ink">
      {hasPriceRange(property) && <span className="mr-1 text-[0.8125rem] text-muted">from</span>}
      <span className={cn('font-bold tracking-tight tabular-nums', size === 'lg' ? 'text-[2rem]' : 'text-xl')}>
        {formatPeso(startingPrice(property))}
      </span>
      <span className="ml-1 text-sm text-muted">/mo</span>
    </p>
  )
}

/** Money asked before moving in, paid to the owner directly. */
function MoveInCosts({ property }: { property: Property }) {
  const { terms } = property
  const rows: [string, string][] = [
    ['Advance', terms.advancePayment > 0 ? formatPeso(terms.advancePayment) : 'None'],
    ['Security deposit', terms.securityDeposit > 0 ? formatPeso(terms.securityDeposit) : 'None'],
    ['Minimum stay', pluralize(terms.minimumStayMonths, 'month')],
  ]
  return (
    <dl className="divide-y divide-line text-sm">
      {rows.map(([label, value]) => (
        <div key={label} className="flex justify-between gap-4 py-2.5">
          <dt className="text-muted">{label}</dt>
          <dd className="font-semibold text-ink tabular-nums">{value}</dd>
        </div>
      ))}
    </dl>
  )
}

/* ---------- Page ---------- */

function DetailsSkeleton() {
  return (
    <div className="mx-auto w-full max-w-[1280px] lg:px-6 lg:pt-6">
      <Skeleton
        style={{ viewTransitionName: 'listing-photo' }}
        className="h-[min(58svh,34rem)] w-full rounded-none lg:aspect-[3/2] lg:h-auto lg:max-w-[62%] lg:rounded-2xl"
      />
      <div className="relative -mt-7 space-y-3 rounded-t-[28px] bg-fog px-4 pt-6 lg:mt-0 lg:px-0">
        <Skeleton className="h-8 w-40 rounded-full" />
        <Skeleton className="h-8 w-2/3" />
        <Skeleton className="h-4 w-1/3" />
      </div>
    </div>
  )
}

export default function PropertyDetailsPage() {
  const { propertyId = '' } = useParams()
  const navigate = useNavigate()
  const loginHref = useLoginHref()
  const [params, setParams] = useSearchParams()
  const status = useSession((s) => s.status)
  const user = useSession((s) => s.user)
  const { property: propertyResult, owner, openInquiry } = usePropertyPage(propertyId)
  const reviews = usePropertyReviews(propertyId)
  const property = propertyResult.state.data
  const [reportOpen, setReportOpen] = useState(false)
  const [messaging, setMessaging] = useState(false)
  useRecordView(property)

  const isOwner = !!user && property?.ownerId === user.id
  const canContact = !isOwner
  const inquireParam = params.get('inquire')
  const inquiryOpen = inquireParam !== null && status === 'authenticated' && canContact && !!property

  // A guest who arrives with ?inquire (e.g. from a swipe) signs in first, then comes back here.
  useEffect(() => {
    if (inquireParam !== null && status === 'guest') {
      toast('Sign in to send an inquiry')
      navigate(loginHref, { replace: true })
    }
  }, [inquireParam, status, navigate, loginHref])

  function setInquiry(roomId: string | null) {
    setParams(
      (current) => {
        const next = new URLSearchParams(current)
        if (roomId === null) next.delete('inquire')
        else next.set('inquire', roomId)
        return next
      },
      { replace: true },
    )
  }

  function requireSignIn(message: string): boolean {
    if (status === 'authenticated') return true
    toast(message)
    navigate(loginHref)
    return false
  }

  function onInquire(roomId?: string) {
    if (status !== 'authenticated') {
      toast('Sign in to send an inquiry')
      navigate(`${ROUTES.login}?next=${encodeURIComponent(`${ROUTES.property(propertyId)}?inquire=${roomId ?? '1'}`)}`)
      return
    }
    setInquiry(roomId ?? '1')
  }

  async function onMessage() {
    if (!property || !requireSignIn('Sign in to message the owner') || !user) return
    setMessaging(true)
    try {
      const conversation = await services.messages.startConversation({
        propertyId: property.id,
        renterId: user.id,
        ownerId: property.ownerId,
      })
      navigate(ROUTES.conversation(conversation.id))
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'Couldn’t open the chat. Try again.')
    } finally {
      setMessaging(false)
    }
  }

  function onReport() {
    if (requireSignIn('Sign in to report a listing')) setReportOpen(true)
  }

  if (propertyResult.state.status === 'error' && !property) {
    return <ErrorState error={propertyResult.state.error} onRetry={propertyResult.reload} title="This listing didn’t load" className="flex-1" />
  }
  if (property === undefined) return <DetailsSkeleton />

  const canSeeHidden = isOwner || !!user?.isAdmin
  if (property === null || (property.status !== 'active' && !canSeeHidden)) {
    return (
      <EmptyState
        icon={EyeOff}
        title="This listing isn’t available"
        description="It may have been rented out, paused by the owner or removed."
        action={
          <Button asChild>
            <Link to={ROUTES.explore}>Find other places</Link>
          </Button>
        }
        className="flex-1 py-24"
      />
    )
  }

  const roomInquire = canContact ? (roomId: string) => onInquire(roomId) : undefined
  const reviewList = reviews.state.data?.reviews ?? []
  const openChatHref = openInquiry
    ? openInquiry.conversationId
      ? ROUTES.conversation(openInquiry.conversationId)
      : ROUTES.renter.inquiries
    : null

  return (
    <div className="fog-ground pb-32 lg:pb-16">
      {property.status !== 'active' && (
        <div className="border-b border-line bg-panel-solid px-4 py-2.5 text-center text-sm text-ink-soft">
          {isOwner ? 'Only you' : 'Only you and the listing owner'} can see this page. Status:{' '}
          <strong>{labelOf(LISTING_STATUSES, property.status)}</strong>
          {property.rejectionReason && ` — ${property.rejectionReason}`}
        </div>
      )}

      <div className="mx-auto w-full max-w-[1280px] lg:px-6">
        {/* Breadcrumb and page actions (wider screens; phones get buttons on the photo) */}
        <div className="hidden items-center gap-4 py-4 lg:flex">
          <nav aria-label="Breadcrumb" className="min-w-0 flex-1">
            <ol className="flex items-center gap-1 text-[0.8125rem] text-muted">
              <li>
                <Link to={ROUTES.explore} className="hover:text-ink">
                  Explore
                </Link>
              </li>
              <ChevronRight className="size-3.5 shrink-0" aria-hidden />
              <li className="shrink-0">
                <Link to={`${ROUTES.explore}?city=${encodeURIComponent(property.location.city)}`} className="hover:text-ink">
                  {property.location.city}
                </Link>
              </li>
              <ChevronRight className="size-3.5 shrink-0" aria-hidden />
              <li aria-current="page" className="truncate text-ink">
                {property.name}
              </li>
            </ol>
          </nav>
          <Button variant="soft" size="sm" onClick={() => void share(property)}>
            <Share2 aria-hidden />
            Share
          </Button>
          {!isOwner && <FavoriteButton propertyId={property.id} propertyName={property.name} variant="text" />}
        </div>

        <div className="grid gap-x-10 lg:grid-cols-[minmax(0,1fr)_23rem]">
          <div className="min-w-0">
            <PropertyGallery
              photos={property.photos}
              name={property.name}
              overlay={<PhotoControls property={property} showSave={!isOwner} />}
            />

            {/* The sheet that rises over the photo on phones */}
            <div className="relative z-10 -mt-7 rounded-t-[28px] bg-fog px-4 pt-6 lg:mt-0 lg:rounded-none lg:bg-transparent lg:px-0 lg:pt-6">
              <header>
                <div className="flex flex-wrap items-center gap-2">
                  <AvailabilityPill property={property} />
                  {property.verificationStatus === 'verified' && (
                    <span className="inline-flex h-8 items-center gap-1.5 rounded-full border border-white/85 bg-white/70 px-3 text-xs font-semibold text-ink">
                      <BadgeCheck className="size-3.5" aria-hidden />
                      Verified listing
                    </span>
                  )}
                  {property.category !== 'general' && (
                    <span className="inline-flex h-8 items-center rounded-full border border-white/85 bg-white/70 px-3 text-xs font-semibold text-ink">
                      For {labelOf(PROPERTY_CATEGORIES, property.category).toLowerCase()}
                    </span>
                  )}
                </div>
                <h1 className="mt-3 text-[1.75rem] leading-[1.1] font-bold tracking-tight text-balance text-ink md:text-[2.25rem]">{property.name}</h1>
                <div className="mt-2 flex flex-wrap items-center gap-x-3 gap-y-2">
                  <LocationLine property={property} className="text-sm text-ink-soft" />
                  <RatingPill rating={averageRating(reviewList)} count={reviewList.length} />
                </div>
              </header>

              <div className="mt-5 flex flex-col gap-4">
                <FactTiles property={property} />
                <AboutSection property={property} />
                <LandlordCard
                  owner={owner}
                  canContact={canContact}
                  property={property}
                  onMessage={() => void onMessage()}
                  messaging={messaging}
                />
                <Section title="Rooms and prices" id="rooms">
                  <RoomsSection property={property} onInquire={openInquiry ? undefined : roomInquire} />
                </Section>
                <Section title="Details" id="details">
                  <DetailsTable property={property} />
                </Section>
                <Section title="Amenities" id="amenities">
                  <AmenitiesGrid property={property} />
                </Section>
                <Section title="House rules" id="rules">
                  <HouseRules property={property} />
                </Section>
                <Section title="Location" id="location">
                  <LocationSection property={property} />
                </Section>
                <Section title="Reviews" id="reviews">
                  <ReviewsSection result={reviews} />
                </Section>
                {canContact && <ReportLink onReport={onReport} className="self-center lg:hidden" />}
              </div>
            </div>
          </div>

          {/* Price and contact, beside the page on wide screens */}
          <aside className="hidden lg:block" aria-label="Price and contact">
            <div className="frost sticky top-24 flex flex-col gap-5 rounded-[28px] p-6 shadow-card">
              <div>
                <p className="text-sm text-muted">Monthly rent</p>
                <MonthlyRent property={property} size="lg" />
              </div>
              <div>
                <p className="text-sm font-semibold text-ink">Paid to the owner at move-in</p>
                <MoveInCosts property={property} />
              </div>
              {canContact ? (
                <div className="flex flex-col gap-2">
                  {openChatHref ? (
                    <ArrowButton to={openChatHref}>Inquiry sent · Open chat</ArrowButton>
                  ) : (
                    <ArrowButton onClick={() => onInquire()}>Send inquiry</ArrowButton>
                  )}
                  <Button variant="outline" size="lg" onClick={() => void onMessage()} loading={messaging}>
                    <MessageCircle aria-hidden />
                    Message owner
                  </Button>
                  <ReportLink onReport={onReport} className="self-center" />
                </div>
              ) : (
                <OwnerTools property={property} />
              )}
            </div>
          </aside>
        </div>
      </div>

      {/* Phone action bar, floating like the tab bar it replaces */}
      {canContact && (
        <div className="frost-blur fixed inset-x-3 bottom-[max(env(safe-area-inset-bottom),0.75rem)] z-40 mx-auto flex max-w-md items-center gap-3 rounded-full py-1.5 pr-1.5 pl-5 shadow-raised lg:hidden">
          <div className="min-w-0 flex-1">
            <p className="text-xs text-muted">Monthly rent</p>
            <MonthlyRent property={property} size="md" />
          </div>
          {openChatHref ? (
            <ArrowButton to={openChatHref} className="pl-5">
              Open chat
            </ArrowButton>
          ) : (
            <ArrowButton onClick={() => onInquire()} className="pl-5">
              Send inquiry
            </ArrowButton>
          )}
        </div>
      )}

      {user && canContact && (
        <>
          <InquiryDialog
            property={property}
            user={user}
            open={inquiryOpen}
            initialRoomId={inquireParam && inquireParam !== '1' ? inquireParam : null}
            onOpenChange={(open) => !open && setInquiry(null)}
            onSent={({ conversationId }) => {
              setInquiry(null)
              invalidateData()
              toast.success('Inquiry sent', {
                description: 'We’ll let you know when the owner replies.',
                action: conversationId ? { label: 'Open chat', onClick: () => navigate(ROUTES.conversation(conversationId)) } : undefined,
              })
            }}
          />
          <ReportDialog
            open={reportOpen}
            onOpenChange={setReportOpen}
            targetType="property"
            targetId={property.id}
            targetName={property.name}
            reporterId={user.id}
          />
        </>
      )}
    </div>
  )
}
