import { useAsync, type AsyncResult } from '@/hooks/useAsync'
import { services } from '@/services'
import type { Review } from '@/types'

export interface PropertyReviews {
  reviews: Review[]
  names: Record<string, string>
}

/** A listing's reviews and their authors' names; the page shares one copy between the rating pill and the list. */
export function usePropertyReviews(propertyId: string): AsyncResult<PropertyReviews> {
  return useAsync(async () => {
    const reviews = await services.reviews.listForProperty(propertyId)
    const names = await services.users.getDisplayNames([...new Set(reviews.map((r) => r.authorId))])
    return { reviews, names }
  }, [propertyId])
}

export function averageRating(reviews: Review[]): number | null {
  if (reviews.length === 0) return null
  return reviews.reduce((sum, r) => sum + r.rating, 0) / reviews.length
}
