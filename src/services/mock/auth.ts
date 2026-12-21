/**
 * DEMO AUTH — not authentication. It checks accounts held in memory so the sign-in
 * screens can be tried. Passwords and one-time links live in this tab only and are
 * lost on reload. Real sign-in arrives with the backend phase.
 */
import type { AuthService } from '@/services/contracts'
import type { User } from '@/types'
import { copy, db, DemoServiceError, newId, now, simulate } from './db'
import { DEMO_PASSWORD } from './demoAccounts'

/** Every fixture account starts with this password. Shown on the sign-in page. */
export { DEMO_PASSWORD }

/** Passwords changed or chosen in this tab. Accounts not listed use DEMO_PASSWORD. */
const passwords = new Map<string, string>()

type LinkKind = 'reset' | 'verify'
const LINK_LIFETIME_MS = 30 * 60_000
/** One-time codes, as a real email link would carry. */
const codes = new Map<string, { userId: string; kind: LinkKind; expiresAt: number }>()
/** The last link "emailed" to each address, for the demo inbox. */
const lastLinks = new Map<string, string>()

const linkPath: Record<LinkKind, string> = { reset: '/reset-password', verify: '/verify-email' }

function current(): User | null {
  return db.users.find((u) => u.id === db.session.userId) ?? null
}

function findByEmail(email: string): User | undefined {
  return db.users.find((u) => u.email.toLowerCase() === email.trim().toLowerCase())
}

function passwordOf(user: User): string {
  return passwords.get(user.id) ?? DEMO_PASSWORD
}

function start(user: User): User {
  if (user.accountStatus === 'suspended') {
    throw new DemoServiceError('This account is suspended. Contact StayNear support if you think this is a mistake.')
  }
  db.session.userId = user.id
  return copy(user)
}

/** Creates a one-time code and records the link the email would contain. */
function issueLink(user: User, kind: LinkKind): void {
  // A new link replaces any older one of the same kind.
  for (const [code, entry] of codes) if (entry.userId === user.id && entry.kind === kind) codes.delete(code)
  const code = crypto.randomUUID().replaceAll('-', '')
  codes.set(code, { userId: user.id, kind, expiresAt: Date.now() + LINK_LIFETIME_MS })
  lastLinks.set(`${kind}:${user.email.toLowerCase()}`, `${linkPath[kind]}?code=${code}`)
}

function redeem(code: string, kind: LinkKind): User {
  const entry = codes.get(code.trim())
  const user = entry && db.users.find((u) => u.id === entry.userId)
  if (!entry || entry.kind !== kind || entry.expiresAt < Date.now() || !user) {
    throw new DemoServiceError('This link has expired or was already used. Ask for a new one.')
  }
  codes.delete(code.trim())
  lastLinks.delete(`${kind}:${user.email.toLowerCase()}`)
  return user
}

export const mockAuthService: AuthService = {
  async getCurrentUser() {
    await simulate(60, 140)
    const user = current()
    return user ? copy(user) : null
  },

  async signIn(email, password) {
    await simulate(400, 700)
    const user = findByEmail(email)
    if (!user || password !== passwordOf(user)) {
      throw new DemoServiceError('That email and password don’t match an account.')
    }
    return start(user)
  },

  async register({ fullName, email, password }) {
    await simulate(500, 800)
    if (findByEmail(email)) {
      throw new DemoServiceError('An account with this email already exists. Try signing in.')
    }
    const user: User = {
      id: newId('u'),
      fullName: fullName.trim(),
      email: email.trim(),
      phoneNumber: null,
      avatarUrl: null,
      city: null,
      accountStatus: 'active',
      ownerEnabled: false,
      ownerVerificationStatus: 'unverified',
      isAdmin: false,
      renterProfile: null,
      emailVerified: false,
      createdAt: now(),
      updatedAt: now(),
    }
    db.users.push(user)
    passwords.set(user.id, password)
    issueLink(user, 'verify')
    return start(user)
  },

  async signOut() {
    await simulate(100, 200)
    db.session.userId = null
  },

  async sendPasswordReset(email) {
    await simulate(400, 700)
    // Succeeds either way, so the screen never reveals which emails have accounts.
    const user = findByEmail(email)
    if (user) issueLink(user, 'reset')
  },

  async resetPassword(code, newPassword) {
    await simulate(400, 700)
    const user = redeem(code, 'reset')
    passwords.set(user.id, newPassword)
  },

  async sendEmailVerification() {
    await simulate(300, 500)
    const user = current()
    if (!user) throw new DemoServiceError('Sign in to verify your email.')
    if (!user.emailVerified) issueLink(user, 'verify')
  },

  async confirmEmailVerification(code) {
    await simulate(300, 500)
    const user = redeem(code, 'verify')
    user.emailVerified = true
    user.updatedAt = now()
    return copy(user)
  },

  async changePassword(currentPassword, newPassword) {
    await simulate(400, 700)
    const user = current()
    if (!user) throw new DemoServiceError('Sign in again to change your password.')
    if (currentPassword !== passwordOf(user)) throw new DemoServiceError('Your current password isn’t right.')
    if (newPassword === currentPassword) throw new DemoServiceError('Your new password must be different from your current one.')
    passwords.set(user.id, newPassword)
  },

  async listDemoAccounts() {
    await simulate(60, 120)
    return copy(db.users.filter((u) => ['u-andrea', 'u-ramon', 'u-admin'].includes(u.id)))
  },

  async signInAsDemo(userId) {
    await simulate(150, 300)
    const user = db.users.find((u) => u.id === userId)
    if (!user) throw new DemoServiceError('Demo account not found.')
    return start(user)
  },

  async getDemoEmailLink(email, kind) {
    await simulate(40, 100)
    return lastLinks.get(`${kind}:${email.trim().toLowerCase()}`) ?? null
  },
}
