import { useNavigate } from 'react-router'
import { toast } from 'sonner'
import { useLoginHref } from '@/hooks/useLoginHref'
import { useFavorites } from '@/stores/favorites'
import { useSession } from '@/stores/session'

/**
 * Save/unsave a place. Guests are sent to sign in and brought back afterwards.
 * Returns the current state so every heart on the page stays in step.
 */
export function useFavoriteToggle(propertyId: string) {
  const navigate = useNavigate()
  const loginHref = useLoginHref()
  const status = useSession((s) => s.status)
  const saved = useFavorites((s) => s.ids.includes(propertyId))
  const pending = useFavorites((s) => s.pending.includes(propertyId))
  const toggle = useFavorites((s) => s.toggle)

  async function onToggle() {
    if (status !== 'authenticated') {
      toast('Sign in to save places', { description: 'Your saved places follow you to any device.' })
      navigate(loginHref)
      return
    }
    try {
      const nowSaved = await toggle(propertyId)
      toast.success(nowSaved ? 'Saved to your list' : 'Removed from saved')
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'Could not update your saved places.')
    }
  }

  return { saved, pending, onToggle }
}
