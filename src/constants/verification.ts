import type { VerificationKind } from '@/types'

export interface DocumentSlot {
  label: string
  hint: string
  required: boolean
}

/** What StayNear asks for in each kind of check. Labels are stored with the request. */
export const VERIFICATION_DOCUMENTS: Record<VerificationKind, readonly DocumentSlot[]> = {
  owner: [
    { label: 'Government ID', hint: 'Passport, UMID, driver’s licence or PhilSys ID', required: true },
    { label: 'Proof of ownership', hint: 'Land title, tax declaration, or a lease that lets you sublet', required: true },
    { label: 'Business permit', hint: 'If you run the place as a business', required: false },
  ],
  property: [
    { label: 'Barangay permit', hint: 'Or a barangay clearance for the address', required: false },
    { label: 'Mayor’s or business permit', hint: 'For boarding houses and dormitories', required: false },
    { label: 'Fire safety certificate', hint: 'FSIC from the Bureau of Fire Protection', required: false },
    { label: 'Proof of ownership', hint: 'If it differs from the one on your owner check', required: false },
  ],
}

export const VERIFICATION_FILE_TYPES = '.pdf,.jpg,.jpeg,.png,.webp'
export const VERIFICATION_MAX_BYTES = 10 * 1024 * 1024
