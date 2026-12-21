import type { ReportReason } from '@/types'

export const REPORT_REASONS: readonly { value: ReportReason; label: string; hint: string }[] = [
  { value: 'misleading', label: 'Photos or details don’t match', hint: 'The place looks or works differently from the listing.' },
  { value: 'wrong-price', label: 'Wrong price', hint: 'The owner asked for a different rent or extra fees.' },
  { value: 'not-available', label: 'No longer available', hint: 'The rooms are taken but the listing is still up.' },
  { value: 'scam', label: 'Possible scam', hint: 'Asked for payment before a visit, or the owner can’t be reached.' },
  { value: 'inappropriate', label: 'Inappropriate content', hint: 'Offensive photos or text.' },
  { value: 'other', label: 'Something else', hint: 'Tell us what happened.' },
]

/** Short labels for every reason, including ones only offered when reporting a person or chat. */
export const REPORT_REASON_LABELS: Record<ReportReason, string> = {
  misleading: 'Photos or details don’t match',
  'wrong-price': 'Wrong price',
  'not-available': 'No longer available',
  scam: 'Possible scam',
  inappropriate: 'Inappropriate content',
  harassment: 'Harassment',
  other: 'Something else',
}
