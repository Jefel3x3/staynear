import { z } from 'zod'
import type { PlatformSettings } from '@/types'

export const ANNOUNCEMENT_MAX = 200

export const settingsSchema = z
  .object({
    announcement: z.string().trim().max(ANNOUNCEMENT_MAX, `Keep it under ${ANNOUNCEMENT_MAX} characters.`),
    requireListingReview: z.boolean(),
    autoHide: z.boolean(),
    threshold: z.string().trim(),
  })
  .superRefine((values, ctx) => {
    if (!values.autoHide) return
    const n = Number(values.threshold)
    if (!/^\d+$/.test(values.threshold) || n < 1 || n > 50) {
      ctx.addIssue({ code: 'custom', path: ['threshold'], message: 'Use a whole number from 1 to 50.' })
    }
  })

export type SettingsValues = z.infer<typeof settingsSchema>

export function toSettingsValues(settings: PlatformSettings): SettingsValues {
  return {
    announcement: settings.announcement,
    requireListingReview: settings.requireListingReview,
    autoHide: settings.autoHideReportThreshold !== null,
    threshold: String(settings.autoHideReportThreshold ?? 3),
  }
}

export function toPlatformSettings(values: SettingsValues): PlatformSettings {
  return {
    announcement: values.announcement.trim(),
    requireListingReview: values.requireListingReview,
    autoHideReportThreshold: values.autoHide ? Number(values.threshold) : null,
  }
}
