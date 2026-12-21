import type { Occupation } from '@/types'

export const OCCUPATIONS: readonly { value: Occupation; label: string; detailHint: string }[] = [
  { value: 'student', label: 'Student', detailHint: 'Course and year, e.g. BS Nursing, 3rd year' },
  { value: 'employed', label: 'Employed', detailHint: 'Job title, e.g. Customer support, night shift' },
  { value: 'self-employed', label: 'Self-employed', detailHint: 'What you do, e.g. Freelance graphic designer' },
  { value: 'other', label: 'Other', detailHint: 'A short description' },
]
