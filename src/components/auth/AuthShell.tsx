import { BadgeCheck, MapPin, MessageSquareText } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link } from 'react-router'
import { LogoMark } from '@/components/common/Logo'
import { ROUTES } from '@/constants/routes'

const POINTS = [
  { icon: MapPin, text: 'Search near your school or workplace' },
  { icon: MessageSquareText, text: 'Message owners before you visit' },
  { icon: BadgeCheck, text: 'See which owners are verified' },
]

/** Sign-in pages: a form card, with a brand panel beside it on large screens. */
export function AuthShell({
  title,
  description,
  children,
  footer,
}: {
  title: ReactNode
  description?: ReactNode
  children: ReactNode
  /** Line under the card, e.g. "New here? Create an account" */
  footer?: ReactNode
}) {
  return (
    <div className="flex flex-1 items-start justify-center bg-page px-4 py-8 md:items-center md:py-14">
      <div className="grid w-full max-w-[56rem] overflow-hidden rounded-md border border-line bg-surface shadow-card lg:grid-cols-[1fr_1.15fr]">
        <aside className="hidden flex-col justify-between bg-navy-900 p-10 text-white lg:flex">
          <Link to={ROUTES.home} className="inline-flex items-center gap-2 self-start rounded-xs">
            <span className="grid size-10 place-items-center rounded-sm bg-white text-navy-800">
              <LogoMark className="size-7" />
            </span>
            <span className="text-lg font-semibold">StayNear</span>
          </Link>
          <div>
            <p className="text-3xl leading-tight font-semibold tracking-tight">
              Find a place.
              <br />
              <span className="text-coral-400">Feel at home.</span>
            </p>
            <ul className="mt-8 flex flex-col gap-4 text-sm text-white/80">
              {POINTS.map((point) => (
                <li key={point.text} className="flex items-center gap-3">
                  <point.icon className="size-5 shrink-0 text-coral-400" aria-hidden />
                  {point.text}
                </li>
              ))}
            </ul>
          </div>
          <p className="text-xs text-white/50">Apartments, boarding houses, dorms and rooms across the Philippines.</p>
        </aside>
        <div className="flex flex-col px-5 py-7 sm:px-10 sm:py-10">
          <h1 className="text-2xl font-semibold tracking-tight text-ink">{title}</h1>
          {description && <p className="mt-1.5 text-sm text-muted">{description}</p>}
          <div className="mt-6">{children}</div>
          {footer && <div className="mt-6 border-t border-line pt-5 text-center text-sm text-ink-soft">{footer}</div>}
        </div>
      </div>
    </div>
  )
}
