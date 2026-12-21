import { useLocation } from 'react-router'
import { ROUTES } from '@/constants/routes'

/** Sign-in link that brings people back to the page they were on. */
export function useLoginHref(): string {
  const { pathname, search } = useLocation()
  const next = pathname.startsWith('/login') || pathname.startsWith('/register') ? '' : `${pathname}${search}`
  return next && next !== '/' ? `${ROUTES.login}?next=${encodeURIComponent(next)}` : ROUTES.login
}
