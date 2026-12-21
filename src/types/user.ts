export type ISODateString = string

export type AccountStatus = 'active' | 'suspended'

export type VerificationStatus = 'unverified' | 'pending' | 'verified' | 'rejected'

/** Which dashboard the person is currently using. One account can rent and own. */
export type WorkspaceRole = 'renter' | 'owner' | 'admin'

export type Occupation = 'student' | 'employed' | 'self-employed' | 'other'

/** What a renter shares with owners when they send an inquiry. */
export interface RenterProfile {
  budgetMonthly: number
  occupation: Occupation
  /** "BS Nursing, 3rd year" or "Customer support, night shift" */
  occupationDetail: string
  schoolOrWorkplace: string
  preferredMoveIn: ISODateString | null
  occupants: number
  presentation: string
  /** Set by StayNear after an ID check. Never set from the client in production. */
  certified: boolean
}

export interface User {
  id: string
  fullName: string
  email: string
  phoneNumber: string | null
  avatarUrl: string | null
  city: string | null
  accountStatus: AccountStatus
  ownerEnabled: boolean
  ownerVerificationStatus: VerificationStatus
  /** Authorization must come from the backend. Here it only drives the demo UI. */
  isAdmin: boolean
  renterProfile: RenterProfile | null
  emailVerified: boolean
  createdAt: ISODateString
  updatedAt: ISODateString
}

/** The part of an owner that is safe to show on a public listing. */
export interface PublicOwner {
  id: string
  fullName: string
  avatarUrl: string | null
  verified: boolean
  memberSince: ISODateString
  responseTime: string | null
}

/**
 * What an owner sees about a renter who sent them an inquiry.
 * Never includes the renter's email. The phone number follows the rule on `phoneNumber`.
 */
export interface RenterCard {
  id: string
  fullName: string
  avatarUrl: string | null
  city: string | null
  memberSince: ISODateString
  emailVerified: boolean
  profile: RenterProfile | null
  /** Only for the renter themself, or an owner who accepted one of their inquiries. */
  phoneNumber: string | null
}
