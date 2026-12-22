import { History, X } from 'lucide-react'
import { useState } from 'react'
import { Link } from 'react-router'
import { toast } from 'sonner'
import { ConfirmDialog } from '@/components/common/ConfirmDialog'
import { EmptyState, ErrorState } from '@/components/common/states'
import { PageHeader } from '@/components/layout/DashboardLayout'
import { PropertyCardSkeleton, PropertyPhotoCard } from '@/components/property/PropertyCards'
import { Button } from '@/components/ui/button'
import { ROUTES } from '@/constants/routes'
import { useAsync } from '@/hooks/useAsync'
import { services } from '@/services'
import { invalidateData } from '@/stores/dataVersion'
import { useSession } from '@/stores/session'

export default function RecentlyViewedPage() {
  const userId = useSession((s) => s.user!.id)
  const { state, reload } = useAsync(async () => {
    const ids = await services.recentlyViewed.list(userId)
    // getMany keeps the order of the ids: most recent first.
    return (await services.properties.getMany(ids)).filter((p) => p.status === 'active')
  }, [userId])
  const [confirming, setConfirming] = useState(false)
  const properties = state.data ?? []

  async function remove(propertyId: string, name: string) {
    try {
      await services.recentlyViewed.remove(userId, propertyId)
      invalidateData()
      toast.success(`Removed ${name} from your history`)
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'That didn’t go through. Try again.')
    }
  }

  async function clear() {
    try {
      await services.recentlyViewed.clear(userId)
      invalidateData()
      toast.success('History cleared')
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'History wasn’t cleared. Try again.')
      throw error
    }
  }

  return (
    <>
      <PageHeader
        title="Recently viewed"
        description="The last places you opened, newest first. Only you can see this."
        actions={
          properties.length > 0 && (
            <Button variant="ghost" onClick={() => setConfirming(true)}>
              Clear history
            </Button>
          )
        }
      />
      {state.status === 'error' && !state.data ? (
        <ErrorState error={state.error} onRetry={reload} />
      ) : !state.data ? (
        <ul className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3" aria-busy="true" aria-label="Loading recently viewed places">
          {[0, 1, 2].map((n) => (
            <li key={n}>
              <PropertyCardSkeleton variant="photo" />
            </li>
          ))}
        </ul>
      ) : properties.length === 0 ? (
        <EmptyState
          icon={History}
          title="Nothing viewed yet"
          description="Places you open while signed in show up here, so you can find them again."
          action={
            <Button asChild>
              <Link to={ROUTES.explore}>Find a place</Link>
            </Button>
          }
        />
      ) : (
        <ul className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-3">
          {properties.map((property, index) => (
            <li key={property.id}>
              <PropertyPhotoCard
                property={property}
                eager={index < 3}
                footer={
                  <Button variant="ghost" size="sm" className="text-ink-soft" onClick={() => void remove(property.id, property.name)}>
                    <X aria-hidden />
                    Remove from history
                  </Button>
                }
              />
            </li>
          ))}
        </ul>
      )}
      <ConfirmDialog
        open={confirming}
        onOpenChange={setConfirming}
        title="Clear your viewing history?"
        description="Your saved places and inquiries stay as they are."
        confirmLabel="Clear history"
        onConfirm={clear}
      />
    </>
  )
}
