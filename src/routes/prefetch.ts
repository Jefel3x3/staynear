/**
 * Downloads the two pages most visits lead to (search and a listing) once the browser
 * is idle, so opening them doesn't wait on the network. Skipped on data-saver connections.
 */
export function prefetchCommonPages(): void {
  const connection = (navigator as Navigator & { connection?: { saveData?: boolean } }).connection
  if (connection?.saveData) return
  const run = () => {
    void import('@/pages/public/ExplorePage')
    void import('@/pages/public/PropertyDetailsPage')
  }
  if ('requestIdleCallback' in window) window.requestIdleCallback(run, { timeout: 4000 })
  else setTimeout(run, 2500)
}
