/**
 * Service contracts.
 *
 * Every screen talks to data only through these interfaces. Today they are backed by
 * the in-memory demo implementations in `services/mock`. The backend phase replaces
 * the implementations in `services/index.ts` and nothing else.
 *
 * Authorization note: these interfaces take the acting user's id for clarity, but a real
 * backend must derive identity and permissions from the verified session, never from
 * arguments the browser sends.
 */
import type {
  AccountStatus,
  AppNotification,
  Conversation,
  Inquiry,
  InquiryStatus,
  ListingStatus,
  Message,
  PlatformSettings,
  Paginated,
  Property,
  PropertyDraft,
  PropertySearchParams,
  PublicOwner,
  RenterCard,
  RenterProfile,
  Report,
  ReportReason,
  ReportStatus,
  ReportTarget,
  Review,
  ReviewStatus,
  Room,
  User,
  VerificationDocument,
  VerificationKind,
  VerificationRequest,
  VerificationStatus,
} from '@/types'

export type Unsubscribe = () => void

/* ---------- Authentication ---------- */

export interface RegisterInput {
  fullName: string
  email: string
  password: string
}

export interface AuthService {
  getCurrentUser(): Promise<User | null>
  signIn(email: string, password: string): Promise<User>
  register(input: RegisterInput): Promise<User>
  signOut(): Promise<void>
  sendPasswordReset(email: string): Promise<void>
  resetPassword(code: string, newPassword: string): Promise<void>
  sendEmailVerification(): Promise<void>
  /** Called from the link in the verification email. */
  confirmEmailVerification(code: string): Promise<User>
  changePassword(currentPassword: string, newPassword: string): Promise<void>
  /** Demo only: lets the reviewer try each dashboard without separate accounts. */
  listDemoAccounts?(): Promise<User[]>
  signInAsDemo?(userId: string): Promise<User>
  /**
   * Demo only: no email is sent, so this returns the in-app link the last
   * reset or verification email would have contained.
   */
  getDemoEmailLink?(email: string, kind: 'reset' | 'verify'): Promise<string | null>
}

/* ---------- Users ---------- */

export type UserUpdate = Partial<Pick<User, 'fullName' | 'phoneNumber' | 'avatarUrl' | 'city'>>

export interface UserService {
  getById(id: string): Promise<User | null>
  getMany(ids: string[]): Promise<User[]>
  getPublicOwner(ownerId: string): Promise<PublicOwner | null>
  /** Public first name and last initial, e.g. for review authors. Never exposes contact details. */
  getDisplayNames(ids: string[]): Promise<Record<string, string>>
  /**
   * A renter's profile for an owner reviewing their inquiry. Returns null unless the
   * viewer is that renter, an admin, or an owner who received an inquiry from them.
   */
  getRenterCard(renterId: string, viewerId: string): Promise<RenterCard | null>
  update(id: string, update: UserUpdate): Promise<User>
  updateRenterProfile(id: string, profile: RenterProfile): Promise<User>
  enableOwner(id: string): Promise<User>
  /** Admin */
  list(): Promise<User[]>
  /** Admin */
  setAccountStatus(id: string, status: AccountStatus): Promise<User>
}

/* ---------- Properties & rooms ---------- */

export interface PropertyService {
  search(params: PropertySearchParams): Promise<Paginated<Property>>
  getById(id: string): Promise<Property | null>
  /**
   * A listing as one person may see it: null unless it is live and in search, or the
   * viewer owns it or is an administrator. The backend must apply the same rule.
   */
  getListing(id: string, viewerId: string | null): Promise<Property | null>
  /** Counts a visit to a live listing. Owners and administrators don't count. */
  recordView(id: string, viewerId: string | null): Promise<void>
  getMany(ids: string[]): Promise<Property[]>
  listByOwner(ownerId: string): Promise<Property[]>
  create(ownerId: string, draft: PropertyDraft, submit: boolean): Promise<Property>
  update(id: string, draft: PropertyDraft, submit: boolean): Promise<Property>
  duplicate(id: string): Promise<Property>
  delete(id: string): Promise<void>
  /** Admin */
  listAll(): Promise<Property[]>
  /** Admin: approve, reject (with reason), archive */
  setStatus(id: string, status: ListingStatus, reason?: string): Promise<Property>
  /** Admin */
  setVerification(id: string, status: VerificationStatus): Promise<Property>
}

export interface RoomService {
  save(propertyId: string, room: Room): Promise<Property>
  remove(propertyId: string, roomId: string): Promise<Property>
}

/* ---------- Favorites & recently viewed ---------- */

export interface FavoriteService {
  getFavoriteIds(userId: string): Promise<string[]>
  add(userId: string, propertyId: string): Promise<void>
  remove(userId: string, propertyId: string): Promise<void>
}

export interface RecentlyViewedService {
  list(userId: string): Promise<string[]>
  record(userId: string, propertyId: string): Promise<void>
  remove(userId: string, propertyId: string): Promise<void>
  clear(userId: string): Promise<void>
}

/* ---------- Messaging ---------- */

export interface MessagePage {
  messages: Message[]
  /** Pass to `getMessages` to load older messages; null when there are none. */
  nextCursor: string | null
}

export interface SendMessageInput {
  text?: string
  /** Demo: an object URL for the picked image. Backend: an uploaded file URL. */
  attachmentUrl?: string
}

export interface MessageService {
  listConversations(userId: string): Promise<Conversation[]>
  getConversation(id: string): Promise<Conversation | null>
  /** Returns the existing conversation for this renter, owner and property, or creates one. */
  startConversation(input: { propertyId: string; renterId: string; ownerId: string }): Promise<Conversation>
  getMessages(conversationId: string, cursor?: string | null, limit?: number): Promise<MessagePage>
  sendMessage(conversationId: string, senderId: string, input: SendMessageInput): Promise<Message>
  markRead(conversationId: string, userId: string): Promise<void>
  block(conversationId: string, userId: string): Promise<Conversation>
  unblock(conversationId: string, userId: string): Promise<Conversation>
  /** Real-time updates for one conversation's messages. */
  subscribeMessages(conversationId: string, onMessage: (message: Message) => void): Unsubscribe
  /** Real-time updates for the conversation list. */
  subscribeConversations(userId: string, onChange: (conversations: Conversation[]) => void): Unsubscribe
  /** Who is typing in a conversation right now (null when nobody is). */
  subscribeTyping(conversationId: string, onChange: (typingUserId: string | null) => void): Unsubscribe
}

/* ---------- Inquiries ---------- */

export interface CreateInquiryInput {
  propertyId: string
  roomId: string | null
  renterId: string
  message: string
  moveInDate: string | null
  occupants: number
}

export interface InquiryService {
  listForOwner(ownerId: string): Promise<Inquiry[]>
  listForRenter(renterId: string): Promise<Inquiry[]>
  create(input: CreateInquiryInput): Promise<Inquiry>
  /** Owner: accept or decline. */
  setStatus(id: string, status: Extract<InquiryStatus, 'accepted' | 'declined'>): Promise<Inquiry>
  /** Renter: take back a pending or accepted inquiry. The owner is told in the chat. */
  withdraw(id: string, renterId: string): Promise<Inquiry>
  /** Admin: every inquiry, for platform analytics */
  listAll(): Promise<Inquiry[]>
}

/* ---------- Notifications ---------- */

export interface NotificationService {
  list(userId: string): Promise<AppNotification[]>
  markRead(id: string): Promise<void>
  markAllRead(userId: string): Promise<void>
  subscribe(userId: string, onChange: (notifications: AppNotification[]) => void): Unsubscribe
}

/* ---------- Verification, reports & reviews ---------- */

export interface VerificationService {
  /** Admin */
  list(kind?: VerificationKind): Promise<VerificationRequest[]>
  /** An owner's own requests, newest first */
  listForSubmitter(userId: string): Promise<VerificationRequest[]>
  getForSubject(subjectId: string): Promise<VerificationRequest | null>
  submit(input: {
    kind: VerificationKind
    subjectId: string
    submittedBy: string
    documents: VerificationDocument[]
  }): Promise<VerificationRequest>
  /** Admin */
  review(id: string, status: Extract<VerificationStatus, 'verified' | 'rejected'>, note: string | null): Promise<VerificationRequest>
}

export interface ReportService {
  create(input: {
    targetType: ReportTarget
    targetId: string
    reporterId: string
    reason: ReportReason
    details: string
  }): Promise<Report>
  /** Admin */
  list(): Promise<Report[]>
  /** Admin */
  setStatus(id: string, status: ReportStatus, note: string | null): Promise<Report>
  /**
   * Admin: the messages of a reported conversation, for moderation. The backend must
   * allow this only for administrators and only when the report targets a conversation.
   */
  getReportedConversation(reportId: string): Promise<{ conversation: Conversation; messages: Message[] }>
}

export interface ReviewService {
  listForProperty(propertyId: string): Promise<Review[]>
  /** Admin */
  list(): Promise<Review[]>
  /** Admin */
  setStatus(id: string, status: ReviewStatus): Promise<Review>
}

/* ---------- Support ---------- */

export type SupportTopic = 'general' | 'listing' | 'account' | 'safety' | 'owners'

export interface ContactMessageInput {
  name: string
  email: string
  topic: SupportTopic
  message: string
}

export interface SupportService {
  /** Returns a reference the person can quote in follow-ups. */
  sendContactMessage(input: ContactMessageInput): Promise<{ reference: string }>
}

/* ---------- Platform settings ---------- */

export interface SettingsService {
  /** Public: the announcement and other switches the app reads. */
  get(): Promise<PlatformSettings>
  /** Admin */
  update(settings: PlatformSettings): Promise<PlatformSettings>
}

/* ---------- Registry ---------- */

export interface Services {
  auth: AuthService
  users: UserService
  properties: PropertyService
  rooms: RoomService
  favorites: FavoriteService
  recentlyViewed: RecentlyViewedService
  messages: MessageService
  inquiries: InquiryService
  notifications: NotificationService
  verification: VerificationService
  reports: ReportService
  reviews: ReviewService
  support: SupportService
  settings: SettingsService
}
