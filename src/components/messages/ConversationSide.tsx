import { CalendarDays, ShieldCheck, UsersRound } from 'lucide-react'
import { Link } from 'react-router'
import { InquiryStatusBadge } from '@/components/owner/OwnerBits'
import { LocationLine, Price, PropertyMeta } from '@/components/property/PropertyBits'
import { ROUTES } from '@/constants/routes'
import { primaryPhoto } from '@/features/properties/selectors'
import type { Conversation, Inquiry, Property } from '@/types'
import { formatDate, pluralize } from '@/utils/format'
import { Img } from '@/components/ui/img'

/** "Matched on this property": the listing and inquiry behind the chat (wide screens). */
export function ConversationSide({
  conversation,
  property,
  inquiry,
  userId,
}: {
  conversation: Conversation
  property: Property | null
  inquiry: Inquiry | null
  userId: string
}) {
  const isOwner = conversation.ownerId === userId
  const photo = property ? primaryPhoto(property) : null
  const room = property?.rooms.find((r) => r.id === inquiry?.roomId)

  return (
    <aside aria-label="About this conversation" className="flex flex-col divide-y divide-line overflow-y-auto px-4">
      <h2 className="pt-4 text-sm font-semibold text-muted">Talking about</h2>
      {property ? (
        <article className="border-t-0! pt-3 pb-4">
          {photo && <Img loading="lazy" decoding="async" src={photo.thumbUrl ?? photo.url} alt="" className="aspect-[3/2] w-full rounded-[18px] object-cover" />}
          <div className="pt-3">
            <PropertyMeta property={property} />
            <h3 className="mt-1 font-semibold">{property.name}</h3>
            <LocationLine property={property} className="mt-0.5" />
            <div className="mt-2 flex items-end justify-between gap-2">
              <Price property={property} size="sm" />
              <Link to={ROUTES.property(property.id)} className="text-[0.8125rem] font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink">
                View listing
              </Link>
            </div>
          </div>
        </article>
      ) : (
        <p className="border-t-0! pt-2 pb-4 text-sm text-muted">This listing is no longer on StayNear.</p>
      )}

      {inquiry && (
        <section aria-label="Inquiry" className="py-4 text-sm">
          <div className="flex items-center justify-between gap-2">
            <span className="font-semibold">Inquiry</span>
            <InquiryStatusBadge status={inquiry.status} perspective={isOwner ? 'owner' : 'renter'} />
          </div>
          {room && <p className="mt-1 text-muted">{room.name}</p>}
          <ul className="mt-2 flex flex-col gap-1 text-ink-soft">
            <li className="flex items-center gap-1.5">
              <CalendarDays className="size-3.5 text-muted" aria-hidden />
              Move-in {inquiry.moveInDate ? formatDate(inquiry.moveInDate) : 'flexible'}
            </li>
            <li className="flex items-center gap-1.5">
              <UsersRound className="size-3.5 text-muted" aria-hidden />
              {pluralize(inquiry.occupants, 'person', 'people')}
            </li>
          </ul>
          <Link
            to={isOwner ? ROUTES.renterProfile(conversation.renterId) : ROUTES.renter.inquiries}
            className="mt-2 inline-block text-[0.8125rem] font-semibold text-ink underline decoration-ink/30 underline-offset-4 hover:decoration-ink"
          >
            {isOwner ? 'View renter profile' : 'All my inquiries'}
          </Link>
        </section>
      )}

      <section aria-label="Safety tips" className="py-4 text-[0.8125rem] text-ink-soft">
        <p className="flex items-center gap-1.5 font-semibold text-ink">
          <ShieldCheck className="size-4" aria-hidden />
          Stay safe
        </p>
        <ul className="mt-1.5 list-disc space-y-1 pl-4">
          {isOwner ? (
            <>
              <li>Meet renters in person and check a valid ID before signing.</li>
              <li>Keep payment records and give receipts.</li>
            </>
          ) : (
            <>
              <li>Visit before paying anything.</li>
              <li>Pay only after you’ve met the owner and read the contract.</li>
            </>
          )}
          <li>Report anyone who asks you to move the chat elsewhere to pay.</li>
        </ul>
      </section>
    </aside>
  )
}
