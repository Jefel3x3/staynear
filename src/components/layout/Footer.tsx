import { Link } from 'react-router'
import { Logo } from '@/components/common/Logo'
import { ROUTES } from '@/constants/routes'

const YEAR = new Date().getFullYear()

const LINKS = [
  { label: 'Explore', to: ROUTES.explore },
  { label: 'About', to: ROUTES.about },
  { label: 'Questions', to: ROUTES.faq },
  { label: 'Contact', to: ROUTES.contact },
]

/** Footer on the fog ground: logo, a short link row, and the tagline. */
export function Footer() {
  return (
    <footer className="border-t border-fog-deep">
      <div className="mx-auto flex max-w-[1280px] flex-col gap-6 px-4 py-8 md:flex-row md:items-center md:px-6 md:py-10">
        <Logo size="lg" />
        <nav aria-label="Footer" className="flex flex-wrap gap-x-8 gap-y-2 md:ml-10">
          {LINKS.map((link) => (
            <Link key={link.to} to={link.to} className="-my-2 py-2 text-sm font-medium text-ink underline decoration-transparent underline-offset-4 transition-colors duration-150 hover:decoration-ink/40">
              {link.label}
            </Link>
          ))}
        </nav>
        <p className="text-sm text-muted md:ml-auto md:text-right">
          Find a place. Feel at home.
          <br />© {YEAR} StayNear Philippines
        </p>
      </div>
    </footer>
  )
}
