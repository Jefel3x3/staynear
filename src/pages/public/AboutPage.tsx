import { BadgeCheck, Flag, House, MessageSquareText, Search, ShieldCheck } from 'lucide-react'
import { Link } from 'react-router'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'

const RENTER_POINTS = [
  { icon: Search, title: 'Search near what matters', body: 'Look up places by city, barangay, school or workplace, and set a radius.' },
  { icon: MessageSquareText, title: 'Talk before you commit', body: 'Send an inquiry with your move-in date, then chat with the owner directly.' },
  { icon: BadgeCheck, title: 'See who’s verified', body: 'Owners can prove their identity and ownership. Their listings show a badge.' },
]

const OWNER_POINTS = [
  { icon: House, title: 'One place for every room', body: 'Set prices, capacity and status per room, so renters only see what’s free.' },
  { icon: MessageSquareText, title: 'Inquiries with context', body: 'Each inquiry comes with the renter’s occupation, school or workplace and budget.' },
  { icon: ShieldCheck, title: 'Reviewed listings', body: 'Every listing is checked by our team before it goes live.' },
]

function PointList({ points }: { points: typeof RENTER_POINTS }) {
  return (
    <ul className="flex flex-col gap-5">
      {points.map((point) => (
        <li key={point.title} className="flex gap-4">
          <span className="grid size-10 shrink-0 place-items-center rounded-full bg-lavender text-navy-800">
            <point.icon className="size-5" aria-hidden />
          </span>
          <div>
            <h3 className="font-medium text-ink">{point.title}</h3>
            <p className="mt-0.5 text-sm text-muted">{point.body}</p>
          </div>
        </li>
      ))}
    </ul>
  )
}

export default function AboutPage() {
  return (
    <div className="flex flex-col">
      <section className="bg-surface">
        <div className="mx-auto max-w-[1280px] px-4 py-12 md:px-6 md:py-16">
          <h1 className="max-w-3xl text-3xl leading-tight font-semibold tracking-tight text-navy-950 md:text-5xl">
            Find a room without scrolling a hundred posts.
          </h1>
          <p className="mt-5 max-w-2xl text-lg text-ink-soft">
            StayNear puts apartments, boarding houses, dorms and bedspaces across the Philippines in one place, with
            monthly prices, real availability and a direct line to the owner.
          </p>
        </div>
      </section>

      <section className="border-y border-line bg-page">
        <div className="mx-auto grid max-w-[1280px] gap-12 px-4 py-12 md:grid-cols-2 md:px-6 md:py-16">
          <div>
            <h2 className="mb-6 text-xl font-semibold tracking-tight">For renters</h2>
            <PointList points={RENTER_POINTS} />
            <Button asChild className="mt-8">
              <Link to={ROUTES.explore}>Start searching</Link>
            </Button>
          </div>
          <div>
            <h2 className="mb-6 text-xl font-semibold tracking-tight">For owners</h2>
            <PointList points={OWNER_POINTS} />
            <Button asChild variant="navy" className="mt-8">
              <Link to={ROUTES.owner.newProperty}>List your place</Link>
            </Button>
          </div>
        </div>
      </section>

      <section className="mx-auto w-full max-w-[1280px] px-4 py-12 md:px-6 md:py-16">
        <div className="grid gap-8 md:grid-cols-[1fr_1.4fr]">
          <div>
            <h2 className="text-xl font-semibold tracking-tight">Staying safe</h2>
            <p className="mt-2 text-sm text-muted">
              StayNear doesn’t handle payments. These habits protect you when you deal with an owner.
            </p>
          </div>
          <ul className="grid gap-3 sm:grid-cols-2">
            {[
              'Visit the place, or ask for a video call, before you pay anything.',
              'Pay the deposit only after you’ve seen the room and the contract.',
              'Keep the conversation in StayNear chat so there is a record.',
              'Be careful with prices far below others nearby.',
            ].map((tip) => (
              <li key={tip} className="rounded-sm border border-line bg-surface p-4 text-sm text-ink-soft">
                {tip}
              </li>
            ))}
          </ul>
        </div>
        <p className="mt-8 flex items-center gap-2 text-sm text-muted">
          <Flag className="size-4" aria-hidden />
          Something looks wrong? Use “Report this listing” on any listing, or{' '}
          <Link to={ROUTES.contact} className="font-medium text-coral-700 hover:underline">
            contact us
          </Link>
          .
        </p>
      </section>
    </div>
  )
}
