import type { SupportService } from '@/services/contracts'
import { DemoServiceError, simulate } from './db'

/** DEMO: nothing is sent anywhere. The reference only exists in this tab. */
export const mockSupportService: SupportService = {
  async sendContactMessage(input) {
    await simulate(500, 900)
    if (input.message.trim().length < 10) throw new DemoServiceError('Add a few more details so we can help.')
    return { reference: `SN-${crypto.randomUUID().slice(0, 6).toUpperCase()}` }
  },
}
