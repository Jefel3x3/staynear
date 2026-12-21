import type { SettingsService } from '@/services/contracts'
import { copy, db, DemoServiceError, simulate } from './db'

export const mockSettingsService: SettingsService = {
  async get() {
    await simulate(60, 150)
    return copy(db.settings)
  },

  async update(settings) {
    await simulate()
    const threshold = settings.autoHideReportThreshold
    if (threshold !== null && (!Number.isInteger(threshold) || threshold < 1 || threshold > 50)) {
      throw new DemoServiceError('Set the report limit to a whole number from 1 to 50, or turn it off.')
    }
    if (settings.announcement.length > 200) throw new DemoServiceError('Keep the announcement under 200 characters.')
    db.settings = { ...settings, announcement: settings.announcement.trim() }
    return copy(db.settings)
  },
}
