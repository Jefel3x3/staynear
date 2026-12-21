import { z } from 'zod'

export const PASSWORD_RULES = [
  { id: 'length', label: 'At least 8 characters', test: (v: string) => v.length >= 8 },
  { id: 'letter', label: 'A letter', test: (v: string) => /[a-z]/i.test(v) },
  { id: 'number', label: 'A number', test: (v: string) => /\d/.test(v) },
] as const

export const emailField = z.string().trim().min(1, 'Enter your email address.').pipe(z.email('Enter a valid email address.'))

/** Rules for a password someone is choosing (not for signing in). */
export const newPasswordField = z
  .string()
  .max(72, 'Use 72 characters or fewer.')
  .superRefine((value, ctx) => {
    const missing = PASSWORD_RULES.filter((rule) => !rule.test(value))
    if (missing.length > 0) {
      ctx.addIssue({ code: 'custom', message: `Your password needs: ${missing.map((r) => r.label.toLowerCase()).join(', ')}.` })
    }
  })

export const fullNameField = z
  .string()
  .trim()
  .min(2, 'Enter your full name.')
  .max(80, 'Keep your name under 80 characters.')
  .refine((v) => v.includes(' '), 'Enter your first and last name.')

/** Philippine mobile numbers: 09XX XXX XXXX or +63 9XX XXX XXXX. Empty is allowed. */
export const phoneField = z
  .string()
  .trim()
  .refine((v) => v === '' || /^(\+63|0)9\d{9}$/.test(v.replace(/[\s-]/g, '')), 'Use a mobile number like 0917 555 0142.')

/** "0917-555 0142" → "+63 917 555 0142" */
export function normalizePhone(value: string): string | null {
  const digits = value.replace(/[\s-]/g, '')
  if (!digits) return null
  const local = digits.startsWith('+63') ? digits.slice(3) : digits.replace(/^0/, '')
  return `+63 ${local.slice(0, 3)} ${local.slice(3, 6)} ${local.slice(6)}`
}

export const matchPasswords = <T extends { password: string; confirmPassword: string }>(data: T) =>
  data.password === data.confirmPassword
