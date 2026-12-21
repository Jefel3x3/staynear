/**
 * DEMO FIXTURES — fictional conversations, inquiries, notifications and moderation
 * records for the frontend demo.
 */
import type {
  AppNotification,
  Conversation,
  Inquiry,
  Message,
  Report,
  Review,
  VerificationRequest,
} from '@/types'
import { propertyFixtures } from './properties'
import { daysAgo, hoursAgo, minutesAgo } from './time'
import { DEMO_IDS, userFixtures } from './users'

const { renter: ANDREA, owner: RAMON } = DEMO_IDS

/** Looks up a fixture room id by its name so fixtures don't depend on generated ids. */
function roomId(propertyId: string, roomName: string): string {
  const found = propertyFixtures.find((p) => p.id === propertyId)?.rooms.find((r) => r.name === roomName)
  if (!found) throw new Error(`Demo fixture room not found: ${propertyId} / ${roomName}`)
  return found.id
}

/* ---------- Messages ---------- */

type Line = [senderId: string, minutesAgo: number, text: string, type?: Message['type']]

function thread(conversationId: string, lines: Line[], readBy: Record<string, number>): Message[] {
  // `readBy[userId] = n` marks the first n messages *not* sent by that user as read.
  return lines.map(([senderId, ago, text, type = 'text'], index) => {
    const reader = Object.keys(readBy).find((id) => id !== senderId)
    const readCount = reader ? (readBy[reader] ?? 0) : 0
    const otherMessagesBefore = lines.slice(0, index).filter(([s]) => s !== reader).length
    const read = type === 'system' || otherMessagesBefore < readCount
    return {
      id: `${conversationId}-m${index + 1}`,
      conversationId,
      senderId,
      type,
      text,
      attachmentUrl: null,
      createdAt: minutesAgo(ago),
      readAt: read ? minutesAgo(Math.max(ago - 2, 0)) : null,
    }
  })
}

export const messageFixtures: Message[] = [
  ...thread(
    'c-1',
    [
      [ANDREA, 3000, 'Hi po! Is Private 3B (aircon) still available for next month?'],
      [RAMON, 2950, 'Hi Andrea! Yes, it is free from the 1st. The aircon has its own meter, usually about ₱1,200 a month if you use it at night.'],
      [ANDREA, 2900, 'That is fine. Can I visit on Saturday morning to see the room?'],
      [RAMON, 2880, 'Saturday 10 AM works. Ask for Manang Lorna at the gate, she is our caretaker.'],
      [ANDREA, 2870, 'Thank you po! I will bring my mom too.'],
      [RAMON, 95, 'Ramon accepted your inquiry for Private 3B (aircon).', 'system'],
      [RAMON, 94, 'See you Saturday. Bring a valid ID so we can prepare the contract if you like the room.'],
    ],
    { [ANDREA]: 2, [RAMON]: 3 },
  ),
  ...thread(
    'c-2',
    [
      ['u-paolo', 400, 'Good evening. I work nights at IT Park. Is Studio A quiet during the day?'],
      [RAMON, 380, 'Yes, Studio A faces the garden, not the street. Most of our tenants work regular hours, so daytime is very quiet.'],
      ['u-paolo', 42, 'Great. Is the ₱25,000 deposit refundable when I move out?'],
      ['u-paolo', 41, 'And could I move in on the 15th?'],
    ],
    { 'u-paolo': 1, [RAMON]: 1 },
  ),
  ...thread(
    'c-3',
    [
      ['u-joshua', 1800, 'Hi, is the Wi-Fi fast enough for uploading video? I edit from home.'],
      [RAMON, 1750, 'It is fiber, 200 Mbps shared by six units. Two tenants work from home and have had no problems.'],
      ['u-joshua', 1700, 'Thanks! My partner and I will talk it over and get back to you this week.'],
    ],
    { 'u-joshua': 1, [RAMON]: 2 },
  ),
  ...thread(
    'c-5',
    [['u-mika', 18, 'Hello po, is the boarding house female-only? My mother is asking.']],
    { [RAMON]: 0 },
  ),  ...thread(
    'c-4',
    [
      [ANDREA, 26 * 60, 'Hello! I may do my clinical rotation in Tagbilaran next semester. Is the studio available from June?'],
      ['u-teresita', 25 * 60, 'Hi Andrea, it should be. My current tenant leaves in May. I will confirm by next week.'],
    ],
    { [ANDREA]: 1, 'u-teresita': 1 },
  ),
  ...thread(
    'c-6',
    [
      ['u-bea', 6 * 24 * 60, 'Is Studio B available for a one-year lease?'],
      [RAMON, 6 * 24 * 60 - 120, 'Ramon declined the inquiry.', 'system'],
      [RAMON, 6 * 24 * 60 - 121, 'Sorry Bea, Studio B is promised to a returning tenant. Studio C may open in March.'],
    ],
    { 'u-bea': 2, [RAMON]: 1 },
  ),
]

/* ---------- Conversations ---------- */

function conversation(
  id: string,
  propertyId: string,
  renterId: string,
  ownerId: string,
  inquiryId: string | null,
): Conversation {
  const messages = messageFixtures.filter((m) => m.conversationId === id)
  const last = messages.at(-1)
  if (!last) throw new Error(`Demo conversation ${id} has no messages`)
  const unreadFor = (userId: string) => messages.filter((m) => m.senderId !== userId && m.type !== 'system' && !m.readAt).length
  return {
    id,
    propertyId,
    renterId,
    ownerId,
    participantIds: [renterId, ownerId],
    inquiryId,
    lastMessage: { senderId: last.senderId, type: last.type, text: last.text, createdAt: last.createdAt },
    lastMessageAt: last.createdAt,
    unreadCounts: { [renterId]: unreadFor(renterId), [ownerId]: unreadFor(ownerId) },
    blockedBy: [],
  }
}

export const conversationFixtures: Conversation[] = [
  conversation('c-1', 'sn-001', ANDREA, RAMON, 'i-1'),
  conversation('c-2', 'sn-002', 'u-paolo', RAMON, 'i-2'),
  conversation('c-3', 'sn-002', 'u-joshua', RAMON, 'i-3'),
  conversation('c-4', 'sn-009', ANDREA, 'u-teresita', 'i-6'),
  conversation('c-5', 'sn-001', 'u-mika', RAMON, 'i-4'),
  conversation('c-6', 'sn-002', 'u-bea', RAMON, 'i-5'),
]

/* ---------- Inquiries ---------- */

export const inquiryFixtures: Inquiry[] = [
  {
    id: 'i-1', propertyId: 'sn-001', roomId: roomId('sn-001', 'Private 3B (aircon)'), renterId: ANDREA, ownerId: RAMON,
    message: 'Hi po! Is Private 3B (aircon) still available for next month?',
    moveInDate: daysAgo(-21), occupants: 1, status: 'accepted', conversationId: 'c-1', createdAt: minutesAgo(3000),
  },
  {
    id: 'i-2', propertyId: 'sn-002', roomId: roomId('sn-002', 'Studio A'), renterId: 'u-paolo', ownerId: RAMON,
    message: 'Good evening. I work nights at IT Park. Is Studio A quiet during the day?',
    moveInDate: daysAgo(-10), occupants: 1, status: 'pending', conversationId: 'c-2', createdAt: minutesAgo(400),
  },
  {
    id: 'i-3', propertyId: 'sn-002', roomId: roomId('sn-002', 'Studio C (garden view)'), renterId: 'u-joshua', ownerId: RAMON,
    message: 'Hi, is the Wi-Fi fast enough for uploading video? I edit from home.',
    moveInDate: daysAgo(-14), occupants: 2, status: 'pending', conversationId: 'c-3', createdAt: minutesAgo(1800),
  },
  {
    id: 'i-4', propertyId: 'sn-001', roomId: roomId('sn-001', 'Bedspace 2A'), renterId: 'u-mika', ownerId: RAMON,
    message: 'Hello po, is the boarding house female-only? My mother is asking.',
    moveInDate: daysAgo(-30), occupants: 1, status: 'pending', conversationId: 'c-5', createdAt: minutesAgo(18),
  },
  {
    id: 'i-5', propertyId: 'sn-002', roomId: roomId('sn-002', 'Studio B'), renterId: 'u-bea', ownerId: RAMON,
    message: 'Is Studio B available for a one-year lease?',
    moveInDate: daysAgo(-7), occupants: 1, status: 'declined', conversationId: 'c-6', createdAt: daysAgo(6),
  },
  {
    id: 'i-6', propertyId: 'sn-009', roomId: roomId('sn-009', 'Studio'), renterId: ANDREA, ownerId: 'u-teresita',
    message: 'Hello! I may do my clinical rotation in Tagbilaran next semester. Is the studio available from June?',
    moveInDate: daysAgo(-60), occupants: 1, status: 'pending', conversationId: 'c-4', createdAt: hoursAgo(26),
  },
]

/* ---------- Notifications ---------- */

/** Copies of a person and a place, as the backend would store them on a notification. */
function actor(userId: string): AppNotification['actor'] {
  const user = userFixtures.find((u) => u.id === userId)
  return user ? { id: user.id, name: user.fullName, avatarUrl: user.avatarUrl } : null
}
function place(propertyId: string): AppNotification['place'] {
  const property = propertyFixtures.find((p) => p.id === propertyId)
  const photo = property?.photos[0]
  return property ? { id: property.id, name: property.name, photoUrl: photo ? (photo.thumbUrl ?? photo.url) : null } : null
}

export const notificationFixtures: AppNotification[] = [
  {
    id: 'n-1', userId: ANDREA, type: 'message', actor: actor(RAMON), place: place('sn-001'),
    title: 'sent you a message',
    body: '“See you Saturday. Bring a valid ID so we can prepare the contract…”',
    link: '/messages/c-1', read: false, createdAt: minutesAgo(94),
  },
  {
    id: 'n-2', userId: ANDREA, type: 'inquiry-update', actor: actor(RAMON), place: place('sn-001'),
    title: 'accepted your inquiry for Private 3B',
    body: 'Their mobile number is now in your chat.',
    link: '/messages/c-1', read: false, createdAt: minutesAgo(95),
  },
  {
    id: 'n-3', userId: ANDREA, type: 'availability', actor: null, place: place('sn-010'),
    title: 'Double 302 at Krus na Ligas Student Dorm is free again',
    body: 'You saved this place.',
    link: '/properties/sn-010', read: true, createdAt: daysAgo(2),
  },
  {
    id: 'n-4', userId: ANDREA, type: 'verification', actor: null, place: null,
    title: 'Your renter profile is certified',
    body: 'Owners see the certified mark on your inquiries.',
    link: '/account', read: true, createdAt: daysAgo(9),
  },
  {
    id: 'n-5', userId: RAMON, type: 'inquiry', actor: actor('u-mika'), place: place('sn-001'),
    title: 'sent an inquiry for Bedspace 2A',
    body: '“Hello po, is the boarding house female-only? My mother is asking.”',
    link: '/owner/inquiries', read: false, createdAt: minutesAgo(18),
  },
  {
    id: 'n-6', userId: RAMON, type: 'message', actor: actor('u-paolo'), place: place('sn-002'),
    title: 'sent you 2 messages',
    body: '“And could I move in on the 15th?”',
    link: '/messages/c-2', read: false, createdAt: minutesAgo(41),
  },
  {
    id: 'n-7', userId: RAMON, type: 'listing-rejected', actor: null, place: place('sn-005'),
    title: 'Kamputhaw Room for Rent needs a few changes',
    body: 'The only photo doesn’t match the room described. Add at least three recent photos of the room and bathroom.',
    link: '/owner/properties', read: false, createdAt: daysAgo(7),
  },
  {
    id: 'n-8', userId: RAMON, type: 'listing-approved', actor: null, place: place('sn-003'),
    title: 'Apas Workers Dorm is live',
    body: 'Renters can find it in search now.',
    link: '/properties/sn-003', read: true, createdAt: daysAgo(46),
  },
  {
    id: 'n-9', userId: RAMON, type: 'verification', actor: null, place: null,
    title: 'You’re a verified owner',
    body: 'Your listings now show the verified badge.',
    link: '/owner/verification', read: true, createdAt: daysAgo(400),
  },
]

/* ---------- Moderation ---------- */

export const reportFixtures: Report[] = [
  {
    id: 'rep-1', targetType: 'property', targetId: 'sn-017', reporterId: 'u-bea', reason: 'wrong-price',
    details: 'The owner told me the rent is ₱15,000, not ₱13,000 as listed.', status: 'open', resolutionNote: null, createdAt: daysAgo(3),
  },
  {
    id: 'rep-2', targetType: 'property', targetId: 'sn-017', reporterId: ANDREA, reason: 'not-available',
    details: 'Says available but the owner replied it was taken last month.', status: 'open', resolutionNote: null, createdAt: daysAgo(1),
  },
  {
    id: 'rep-3', targetType: 'user', targetId: 'u-carlo', reporterId: 'u-teresita', reason: 'harassment',
    details: 'Sent repeated rude messages after I declined his inquiry.', status: 'resolved',
    resolutionNote: 'Account suspended after review of the conversation.', createdAt: daysAgo(6),
  },
  {
    id: 'rep-4', targetType: 'conversation', targetId: 'c-3', reporterId: 'u-joshua', reason: 'other',
    details: 'Testing the report button, please ignore.', status: 'dismissed', resolutionNote: 'No issue found.', createdAt: daysAgo(12),
  },
]

export const reviewFixtures: Review[] = [
  { id: 'rv-1', propertyId: 'sn-001', authorId: 'u-mika', rating: 5, text: 'Caretaker is kind and the place is always clean. Very close to USC.', status: 'published', createdAt: daysAgo(40) },
  { id: 'rv-2', propertyId: 'sn-001', authorId: 'u-paolo', rating: 4, text: 'Good value. Wi-Fi slows down at night when everyone is online.', status: 'published', createdAt: daysAgo(90) },
  { id: 'rv-3', propertyId: 'sn-002', authorId: 'u-joshua', rating: 5, text: 'Quiet studio and the garden is lovely. Owner replies fast.', status: 'published', createdAt: daysAgo(20) },
  { id: 'rv-4', propertyId: 'sn-010', authorId: 'u-bea', rating: 4, text: 'Study hall saved my thesis year. Bathrooms get busy at 7 AM.', status: 'published', createdAt: daysAgo(55) },
  { id: 'rv-5', propertyId: 'sn-017', authorId: 'u-carlo', rating: 1, text: 'Worst place ever, owner is a scammer!!! Contact me for a better deal.', status: 'flagged', createdAt: daysAgo(8) },
  { id: 'rv-6', propertyId: 'sn-007', authorId: 'u-nina', rating: 5, text: 'Feels like home. Tita Teresita checks on us every night.', status: 'published', createdAt: daysAgo(14) },
]

export const verificationFixtures: VerificationRequest[] = [
  {
    id: 'v-1', kind: 'owner', subjectId: 'u-liza', submittedBy: 'u-liza',
    documents: [{ label: 'Government ID', fileName: 'umid-front.jpg' }, { label: 'Proof of ownership', fileName: 'tax-declaration-2026.pdf' }],
    status: 'pending', note: null, submittedAt: daysAgo(2), reviewedAt: null,
  },
  {
    id: 'v-2', kind: 'owner', subjectId: 'u-marco', submittedBy: 'u-marco',
    documents: [{ label: 'Government ID', fileName: 'drivers-license.jpg' }, { label: 'Business permit', fileName: 'mayors-permit.pdf' }],
    status: 'pending', note: null, submittedAt: daysAgo(1), reviewedAt: null,
  },
  {
    id: 'v-3', kind: 'owner', subjectId: RAMON, submittedBy: RAMON,
    documents: [{ label: 'Government ID', fileName: 'passport.jpg' }, { label: 'Proof of ownership', fileName: 'land-title.pdf' }],
    status: 'verified', note: 'Documents match. Approved.', submittedAt: daysAgo(405), reviewedAt: daysAgo(400),
  },
  {
    id: 'v-4', kind: 'property', subjectId: 'sn-003', submittedBy: RAMON,
    documents: [{ label: 'Barangay permit', fileName: 'brgy-apas-permit.pdf' }, { label: 'Fire safety certificate', fileName: 'fsic-2026.pdf' }],
    status: 'pending', note: null, submittedAt: daysAgo(5), reviewedAt: null,
  },
  {
    id: 'v-5', kind: 'property', subjectId: 'sn-009', submittedBy: 'u-teresita',
    documents: [{ label: 'Barangay permit', fileName: 'taloto-permit.pdf' }],
    status: 'pending', note: null, submittedAt: daysAgo(4), reviewedAt: null,
  },
]

/* ---------- Per-user lists ---------- */

export const favoriteFixtures: Record<string, string[]> = {
  [ANDREA]: ['sn-002', 'sn-007', 'sn-010'],
}

export const recentlyViewedFixtures: Record<string, string[]> = {
  [ANDREA]: ['sn-001', 'sn-002', 'sn-003', 'sn-009'],
}
