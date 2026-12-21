import type { ISODateString, VerificationStatus } from './user'

/* ---------- Messaging ---------- */

export type MessageType = 'text' | 'image' | 'system'

export interface Message {
  id: string
  conversationId: string
  senderId: string
  type: MessageType
  text: string | null
  attachmentUrl: string | null
  createdAt: ISODateString
  readAt: ISODateString | null
}

export interface Conversation {
  id: string
  propertyId: string
  renterId: string
  ownerId: string
  participantIds: [string, string]
  inquiryId: string | null
  lastMessage: Pick<Message, 'senderId' | 'type' | 'text' | 'createdAt'> | null
  lastMessageAt: ISODateString
  unreadCounts: Record<string, number>
  blockedBy: string[]
}

/* ---------- Inquiries ---------- */

export type InquiryStatus = 'pending' | 'accepted' | 'declined' | 'withdrawn'

export interface Inquiry {
  id: string
  propertyId: string
  roomId: string | null
  renterId: string
  ownerId: string
  message: string
  moveInDate: ISODateString | null
  occupants: number
  status: InquiryStatus
  conversationId: string | null
  createdAt: ISODateString
}

/* ---------- Notifications ---------- */

export type NotificationType =
  | 'message'
  | 'inquiry'
  | 'inquiry-update'
  | 'listing-approved'
  | 'listing-rejected'
  | 'verification'
  | 'availability'

/** The person behind a notification, copied in when it is created so lists need no lookups. */
export interface NotificationActor {
  id: string
  name: string
  avatarUrl: string | null
}

/** The place a notification is about, copied in the same way. */
export interface NotificationPlace {
  id: string
  name: string
  photoUrl: string | null
}

export interface AppNotification {
  id: string
  userId: string
  type: NotificationType
  /** Null when the notification comes from StayNear itself. */
  actor: NotificationActor | null
  place: NotificationPlace | null
  /** Reads after the actor's name ("accepted your inquiry…"), or on its own when there is no actor. */
  title: string
  /** A quote or one detail under the sentence. Empty when there is nothing to add. */
  body: string
  /** In-app route to open when the notification is clicked */
  link: string | null
  read: boolean
  createdAt: ISODateString
}

/* ---------- Moderation ---------- */

export type ReportTarget = 'property' | 'user' | 'conversation'

export type ReportReason =
  | 'misleading'
  | 'wrong-price'
  | 'not-available'
  | 'scam'
  | 'inappropriate'
  | 'harassment'
  | 'other'

export type ReportStatus = 'open' | 'resolved' | 'dismissed'

export interface Report {
  id: string
  targetType: ReportTarget
  targetId: string
  reporterId: string
  reason: ReportReason
  details: string
  status: ReportStatus
  resolutionNote: string | null
  createdAt: ISODateString
}

export type ReviewStatus = 'published' | 'hidden' | 'flagged'

export interface Review {
  id: string
  propertyId: string
  authorId: string
  rating: 1 | 2 | 3 | 4 | 5
  text: string
  status: ReviewStatus
  createdAt: ISODateString
}

export type VerificationKind = 'owner' | 'property'

export interface VerificationDocument {
  label: string
  fileName: string
}

export interface VerificationRequest {
  id: string
  kind: VerificationKind
  /** User id for owner checks, property id for property checks */
  subjectId: string
  submittedBy: string
  documents: VerificationDocument[]
  status: VerificationStatus
  note: string | null
  submittedAt: ISODateString
  reviewedAt: ISODateString | null
}
