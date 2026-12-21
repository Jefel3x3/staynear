import { z } from 'zod'
import { fullNameField, matchPasswords, newPasswordField, phoneField } from '@/features/auth/schemas'

export const profileSchema = z.object({
  fullName: fullNameField,
  phoneNumber: phoneField,
  city: z.string().trim().max(60, 'Keep it under 60 characters.'),
})
export type ProfileValues = z.infer<typeof profileSchema>

export function makeRenterProfileSchema(today: string) {
  return z.object({
    budgetMonthly: z
      .number({ error: 'Enter your monthly budget in pesos.' })
      .int('Use whole pesos.')
      .min(500, 'Budgets start at ₱500.')
      .max(200_000, 'That’s above what StayNear lists.'),
    occupation: z.enum(['student', 'employed', 'self-employed', 'other']),
    occupationDetail: z.string().trim().max(80, 'Keep it under 80 characters.'),
    schoolOrWorkplace: z.string().trim().max(100, 'Keep it under 100 characters.'),
    preferredMoveIn: z.string().refine((v) => v === '' || v >= today, 'Pick today or a later date.'),
    occupants: z
      .number({ error: 'Enter how many people will stay.' })
      .int('Use a whole number.')
      .min(1, 'At least 1 person.')
      .max(10, 'Up to 10 people.'),
    presentation: z.string().trim().max(600, 'Keep it under 600 characters.'),
  })
}
export type RenterProfileValues = z.infer<ReturnType<typeof makeRenterProfileSchema>>

export const changePasswordSchema = z
  .object({
    currentPassword: z.string().min(1, 'Enter your current password.'),
    password: newPasswordField,
    confirmPassword: z.string().min(1, 'Type your new password again.'),
  })
  .refine(matchPasswords, { path: ['confirmPassword'], message: 'The passwords don’t match.' })
export type ChangePasswordValues = z.infer<typeof changePasswordSchema>

export function todayISO(): string {
  const now = new Date()
  return new Date(now.getTime() - now.getTimezoneOffset() * 60_000).toISOString().slice(0, 10)
}
