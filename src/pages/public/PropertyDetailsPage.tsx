import { ChevronLeft, ChevronRight, EyeOff, Flag, MessageCircle, Pencil, Send, Share2 } from 'lucide-react'
import { useEffect, useRef, useState } from 'react'
import { Link, useNavigate, useParams, useSearchParams } from 'react-router'
import { toast } from 'sonner'
import { EmptyState, ErrorState } from '@/components/common/states'
import { InquiryDialog } from '@/components/inquiries/InquiryDialog'
import { ReportDialog } from '@/components/inquiries/ReportDialog'
import { FavoriteButton } from '@/components/property/FavoriteButton'
import { LocationLine, Price, PropertyMeta, VerifiedBadge } from '@/components/property/PropertyBits'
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
import { Button } from '@/components/ui/button'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/menu'
import { Badge, Skeleton } from '@/components/ui/misc'
import { LISTING_STATUSES, labelOf, PROPERTY_CATEGORIES } from '@/constants/property'
import { ROUTES } from '@/constants/routes'
import { openSlots } from '@/features/properties/selectors'
import { useAsync } from '@/hooks/useAsync'
import { useLoginHref } from '@/hooks/useLoginHref'
import { useMediaQuery } from '@/hooks/useMediaQuery'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'
import type { Property } from '@/types'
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

/* ---------- Actions ---------- */

interface ActionsState {
  openInquiryConversation: string | null | undefined
  hasOpenInquiry: boolean
  onInquire: (roomId?: string) => void
  onMessage: () => void
  messaging: boolean
  onReport: () => void
}

function ContactActions({ hasOpenInquiry, openInquiryConversation, onInquire, onMessage, messaging, onReport }: ActionsState) {
  return (
    <div className="flex flex-col gap-2">
      {hasOpenInquiry ? (
        <Button asChild variant="soft" size="lg">
          <Link to={openInquiryConversation ? ROUTES.conversation(openInquiryConversation) : ROUTES.renter.inquiries}>
            <Send aria-hidden />
            Inquiry sent · Open chat
          </Link>
        </Button>
      ) : (
        <Button size="lg" onClick={() => onInquire()}>
          <Send aria-hidden />
          Send inquiry
        </Button>
      )}
      <Button variant="outline" size="lg" onClick={onMessage} loading={messaging}>
        <MessageCircle aria-hidden />
        Message owner
      </Button>
      <button
        type="button"
        onClick={onReport}
        className="mt-1 inline-flex items-center justify-center gap-1.5 self-center text-xs text-muted hover:text-danger"
      >
        <Flag className="size-3.5" aria-hidden />
        Report this listing
      </button>
    </div>
  )
}

function OwnerTools({ property }: { property: Property }) {
  return (
    <div className="flex flex-col gap-2">
      <p className="text-sm text-muted">This is your listing.</p>
      <Button asChild variant="navy">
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

/* ---------- Page ---------- */

function DetailsSkeleton() {
  return (
    <div className="mx-auto w-full max-w-[1280px] md:px-6 md:pt-6">
      <Skeleton className="aspect-[3/2] w-full rounded-none md:max-w-[62%] md:rounded-sm" />
      <div className="space-y-3 px-4 pt-5 md:px-0">
        <Skeleton className="h-3 w-40" />
        <Skeleton className="h-7 w-2/3" />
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
  const isDesktop = useMediaQuery('(min-width: 1024px)')
  const status = useSession((s) => s.status)
  const user = useSession((s) => s.user)
  const { property: propertyResult, owner, openInquiry } = usePropertyPage(propertyId)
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

  const actions: ActionsState = {
    hasOpenInquiry: !!openInquiry,
    openInquiryConversation: openInquiry?.conversationId,
    onInquire,
    onMessage: () => void onMessage(),
    messaging,
    onReport,
  }
  const slots = openSlots(property)
  const roomInquire = canContact ? (roomId: string) => onInquire(roomId) : undefined

  const infoSections = (
    <>
      <Section title="Details" id="details">
        <DetailsTable property={property} />
      </Section>
      <Section title="Rooms and prices" id="rooms">
        <RoomsSection property={property} onInquire={openInquiry ? undefined : roomInquire} />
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
    </>
  )

  return (
    <div className="pb-24 lg:pb-12">
      {property.status !== 'active' && (
        <div className="border-b border-line bg-page px-4 py-2.5 text-center text-sm text-ink-soft">
          {isOwner ? 'Only you' : 'Only you and the listing owner'} can see this page. Status:{' '}
          <strong>{labelOf(LISTING_STATUSES, property.status)}</strong>
          {property.rejectionReason && ` — ${property.rejectionReason}`}
        </div>
      )}

      <div className="mx-auto w-full max-w-[1280px] lg:px-6">
        {/* Breadcrumb and page actions */}
        <div className="flex flex-wrap items-center gap-x-4 gap-y-2 px-4 py-3 lg:px-0 lg:py-4">
          <Link to={ROUTES.explore} className="inline-flex items-center gap-1 text-sm text-ink hover:text-coral-700 sm:hidden">
            <ChevronLeft className="size-4" aria-hidden />
            All places
          </Link>
          <nav aria-label="Breadcrumb" className="hidden min-w-0 flex-1 sm:block">
            <ol className="flex items-center gap-1 text-xs text-muted">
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
          <div className="ml-auto flex items-center gap-4">
            <button type="button" onClick={() => void share(property)} className="inline-flex items-center gap-1.5 text-sm text-ink hover:text-coral-700">
              <Share2 className="size-4" aria-hidden />
              Share
            </button>
            {!isOwner && <FavoriteButton propertyId={property.id} propertyName={property.name} variant="text" />}
          </div>
        </div>

        <div className="grid gap-x-10 lg:grid-cols-[minmax(0,1fr)_22rem]">
          <div className="min-w-0">
            <PropertyGallery photos={property.photos} name={property.name} />

            <header className="px-4 pt-5 pb-6 lg:px-0">
              <div className="flex flex-wrap items-center gap-2">
                <PropertyMeta property={property} />
              </div>
              <h1 className="mt-1.5 text-2xl leading-tight font-semibold tracking-tight text-ink md:text-[1.75rem]">{property.name}</h1>
              <LocationLine property={property} className="mt-1.5 text-sm" />
              <div className="mt-3 flex flex-wrap gap-2">
                {property.verificationStatus === 'verified' && <VerifiedBadge label="Verified listing" />}
                {property.category !== 'general' && <Badge tone="coral">For {labelOf(PROPERTY_CATEGORIES, property.category).toLowerCase()}</Badge>}
                <Badge>{slots > 0 ? `${pluralize(slots, 'slot')} open` : 'Full right now'}</Badge>
              </div>
              <div className="mt-4 flex items-end gap-4 lg:hidden">
                <Price property={property} size="lg" />
                <p className="pb-1 text-xs text-muted">
                  Deposit {formatPeso(property.terms.securityDeposit)} · {property.terms.minimumStayMonths} mo minimum
                </p>
              </div>
            </header>

            <div className="px-4 lg:px-0">
              {isDesktop ? (
                <>
                  <Section title="About this place" id="about">
                    <Description property={property} />
                  </Section>
                  <div className="border-t border-line pt-6">{infoSections}</div>
                </>
              ) : (
                <Tabs defaultValue="info">
                  <TabsList>
                    <TabsTrigger value="info">Property info</TabsTrigger>
                    <TabsTrigger value="description">Description</TabsTrigger>
                  </TabsList>
                  <TabsContent value="info" className="pt-6">
                    {infoSections}
                  </TabsContent>
                  <TabsContent value="description" className="pt-6">
                    <Description property={property} />
                  </TabsContent>
                </Tabs>
              )}

              {/* Owner on phones (the desktop sidebar has its own) */}
              <Section title="Owner" id="owner-mobile" className="border-t lg:hidden">
                <OwnerSummary owner={owner} />
                {canContact ? (
                  <div className="mt-4 flex flex-col gap-2">
                    <Button variant="outline" onClick={() => void onMessage()} loading={messaging}>
                      <MessageCircle aria-hidden />
                      Message owner
                    </Button>
                    <button type="button" onClick={onReport} className="inline-flex items-center justify-center gap-1.5 py-2 text-xs text-muted hover:text-danger">
                      <Flag className="size-3.5" aria-hidden />
                      Report this listing
                    </button>
                  </div>
                ) : (
                  <div className="mt-4">
                    <OwnerTools property={property} />
                  </div>
                )}
              </Section>

              <Section title="Reviews" id="reviews" className="border-t first:border-t">
                <ReviewsSection propertyId={property.id} />
              </Section>
            </div>
          </div>

          {/* Desktop sidebar */}
          <aside className="hidden lg:block" aria-label="Price and owner">
            <div className="sticky top-22 flex flex-col gap-5 rounded-sm border border-line bg-surface p-5 shadow-card">
              <div>
                <Price property={property} size="lg" />
                <p className="mt-1 text-xs text-muted">
                  Deposit {formatPeso(property.terms.securityDeposit)} · Advance {formatPeso(property.terms.advancePayment)} ·{' '}
                  {property.terms.minimumStayMonths} mo minimum
                </p>
              </div>
              <div className="border-t border-line pt-4">
                <OwnerSummary owner={owner} />
              </div>
              {canContact ? <ContactActions {...actions} /> : <OwnerTools property={property} />}
            </div>
          </aside>
        </div>
      </div>

      {/* Phone action bar */}
      {canContact && (
        <div className="fixed inset-x-0 bottom-0 z-40 flex items-center gap-3 border-t border-line bg-surface px-4 py-3 shadow-bar pb-safe lg:hidden">
          <Price property={property} size="md" className="min-w-0 flex-1" />
          {openInquiry ? (
            <Button asChild variant="soft">
              <Link to={openInquiry.conversationId ? ROUTES.conversation(openInquiry.conversationId) : ROUTES.renter.inquiries}>
                Open chat
              </Link>
            </Button>
          ) : (
            <Button onClick={() => onInquire()} className="min-w-36">
              <Send aria-hidden />
              Send inquiry
            </Button>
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
