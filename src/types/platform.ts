/** Platform-wide switches an administrator controls. */
export interface PlatformSettings {
  /** Shown to everyone in a bar under the header. Empty hides the bar. */
  announcement: string
  /** When off, owners' submitted listings go live without an admin review. */
  requireListingReview: boolean
  /** Live listings with this many open reports leave search until reviewed. null turns it off. */
  autoHideReportThreshold: number | null
}
