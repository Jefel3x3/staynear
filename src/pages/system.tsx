import { MapPinOff, TriangleAlert } from 'lucide-react'
import { isRouteErrorResponse, Link, useRouteError } from 'react-router'
import { EmptyState } from '@/components/common/states'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'

export function NotFoundPage() {
  return (
    <EmptyState
      icon={MapPinOff}
      title="We couldn’t find that page"
      description="The link may be old, or the listing may have been removed."
      action={
        <>
          <Button asChild>
            <Link to={ROUTES.explore}>Explore places</Link>
          </Button>
          <Button asChild variant="outline">
            <Link to={ROUTES.home}>Home</Link>
          </Button>
        </>
      }
      className="flex-1 py-24"
    />
  )
}

/** Shown when a page crashes or fails to load its code. */
export function RouteErrorPage() {
  const error = useRouteError()
  if (isRouteErrorResponse(error) && error.status === 404) return <NotFoundPage />
  const raw = error instanceof Error ? error.message : ''
  // A page's code can fail to download after an update or on a dropped connection.
  const missingCode = /dynamically imported module|importing a module script failed|error loading dynamically/i.test(raw)
  const message = missingCode
    ? 'This page didn’t download. Check your connection, then reload. StayNear may also have just been updated.'
    : raw || 'Something went wrong while opening this page.'
  return (
    <div className="flex min-h-dvh items-center justify-center">
      <EmptyState
        icon={TriangleAlert}
        title="This page ran into a problem"
        description={message}
        action={
          <>
            <Button onClick={() => window.location.reload()}>Reload</Button>
            <Button asChild variant="outline">
              <a href={ROUTES.home}>Home</a>
            </Button>
          </>
        }
      />
    </div>
  )
}
