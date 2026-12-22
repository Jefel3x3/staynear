import { BadgeCheck, MapPin, MessageSquareText } from 'lucide-react'
import type { ReactNode } from 'react'
import { Link } from 'react-router'
import { LogoMark } from '@/components/common/Logo'
import { Img } from '@/components/ui/img'
import { ROUTES } from '@/constants/routes'
import { AUTH_PHOTO } from '@/content/site'

const POINTS = [
  { icon: MapPin, text: 'Search near your school or workplace' },
  { icon: MessageSquareText, text: 'Message owners before you visit' },
  { icon: BadgeCheck, text: 'See which owners are verified' },
]

/** Sign-in pages: a form card, with a photo panel beside it on large screens. */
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
    <div className="flex flex-1 items-start justify-center px-4 py-6 md:items-center md:py-14">
      <div className="grid w-full max-w-[56rem] overflow-hidden rounded-[28px] border border-white/85 bg-panel-solid shadow-card lg:grid-cols-[1fr_1.15fr]">
        <aside className="relative isolate hidden flex-col justify-between overflow-hidden bg-fog-deep p-8 text-white lg:flex">
          <Img
            src={AUTH_PHOTO.url}
            srcSet={`${AUTH_PHOTO.thumbUrl} 640w, ${AUTH_PHOTO.url} 1280w`}
            sizes="420px"
            alt=""
            className="absolute inset-0 -z-10 size-full object-cover"
          />
          <div className="absolute inset-0 -z-10 bg-[rgb(18_18_16/0.35)]" aria-hidden />
          <div className="photo-scrim absolute inset-x-0 bottom-0 -z-10 h-[80%]" aria-hidden />
          <Link to={ROUTES.home} className="frost-blur inline-flex items-center gap-2 self-start rounded-full py-1.5 pr-4 pl-1.5 text-ink">
            <span className="grid size-9 place-items-center rounded-full bg-white text-charcoal">
              <LogoMark className="size-6" />
            </span>
            <span className="text-base font-semibold">StayNear</span>
          </Link>
          <div>
            <p className="text-[2.25rem] leading-[1.05] font-bold tracking-[-0.03em]">
              Find a place.
              <br />
              Feel at home.
            </p>
            <ul className="mt-6 flex flex-col gap-3 text-[0.9375rem] text-white/90">
              {POINTS.map((point) => (
                <li key={point.text} className="flex items-center gap-3">
                  <point.icon className="size-5 shrink-0" aria-hidden />
                  {point.text}
                </li>
              ))}
            </ul>
            <a
              href={AUTH_PHOTO.credit.source}
              target="_blank"
              rel="noreferrer"
              className="mt-8 inline-block text-xs text-white/75 underline decoration-white/30 underline-offset-2 hover:text-white"
            >
              Photo: {AUTH_PHOTO.credit.author}, {AUTH_PHOTO.credit.license}
            </a>
          </div>
        </aside>
        <div className="flex flex-col px-5 py-7 sm:px-10 sm:py-10">
          <h1 className="text-[1.75rem] leading-tight font-semibold tracking-[-0.02em] text-ink">{title}</h1>
          {description && <p className="mt-1.5 text-[0.9375rem] text-muted">{description}</p>}
          <div className="mt-6">{children}</div>
          {footer && <div className="mt-6 border-t border-line pt-5 text-center text-[0.9375rem] text-ink-soft">{footer}</div>}
        </div>
      </div>
    </div>
  )
}
