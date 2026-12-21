import type {
  InquiryService,
  NotificationService,
  ReportService,
  ReviewService,
  VerificationService,
} from '@/services/contracts'
import type { Inquiry, VerificationRequest } from '@/types'
import { copy, db, DemoServiceError, emit, newId, notFound, now, on, simulate, topics } from './db'
import { append, findOrCreateConversation } from './messages'
import { notify, quote } from './notify'

/* ---------- Inquiries ---------- */

const byNewest = <T extends { createdAt: string }>(a: T, b: T) => b.createdAt.localeCompare(a.createdAt)

export const mockInquiryService: InquiryService = {
  async listForOwner(ownerId) {
    await simulate()
    return copy(db.inquiries.filter((i) => i.ownerId === ownerId).sort(byNewest))
  },

  async listForRenter(renterId) {
    await simulate()
    return copy(db.inquiries.filter((i) => i.renterId === renterId).sort(byNewest))
  },

  async listAll() {
    await simulate()
    return copy([...db.inquiries].sort(byNewest))
  },

  async create(input) {
    await simulate(400, 700)
    const property = db.properties.find((p) => p.id === input.propertyId) ?? notFound('Listing')
    if (property.ownerId === input.renterId) throw new DemoServiceError('You can’t send an inquiry to your own listing.')
    const duplicate = db.inquiries.find(
      (i) =>
        i.propertyId === input.propertyId &&
        i.renterId === input.renterId &&
        (i.status === 'pending' || i.status === 'accepted'),
    )
    if (duplicate) throw new DemoServiceError('You already have an open inquiry for this place. Check your messages.')
    // The inquiry opens (or reuses) a conversation so both sides can keep talking.
    const conversation = findOrCreateConversation(property.id, input.renterId, property.ownerId)
    const inquiry: Inquiry = {
      ...input,
      id: newId('i'),
      ownerId: property.ownerId,
      status: 'pending',
      conversationId: conversation.id,
      createdAt: now(),
    }
    db.inquiries.unshift(inquiry)
    conversation.inquiryId = inquiry.id
    const room = property.rooms.find((r) => r.id === input.roomId)
    const summary = [
      room ? `Room: ${room.name}` : null,
      input.moveInDate ? `Move-in: ${input.moveInDate}` : null,
      `Occupants: ${input.occupants}`,
    ]
      .filter(Boolean)
      .join(' · ')
    append(conversation, {
      id: newId('m'),
      conversationId: conversation.id,
      senderId: input.renterId,
      type: 'text',
      text: `Inquiry sent — ${summary}\n\n${input.message.trim()}`,
      attachmentUrl: null,
      createdAt: now(),
      readAt: null,
    })
    const renter = db.users.find((u) => u.id === input.renterId)
    notify(property.ownerId, 'inquiry', `sent an inquiry for ${room?.name ?? property.name}`, quote(input.message), '/owner/inquiries', {
      actor: renter,
      property,
    })
    return copy(inquiry)
  },

  async setStatus(id, status) {
    await simulate()
    const inquiry = db.inquiries.find((i) => i.id === id) ?? notFound('Inquiry')
    if (inquiry.status === 'withdrawn') throw new DemoServiceError('The renter withdrew this inquiry.')
    inquiry.status = status
    const property = db.properties.find((p) => p.id === inquiry.propertyId)
    const conversation = inquiry.conversationId ? db.conversations.find((c) => c.id === inquiry.conversationId) : undefined
    if (conversation && (status === 'accepted' || status === 'declined')) {
      const owner = db.users.find((u) => u.id === inquiry.ownerId)
      append(conversation, {
        id: newId('m'),
        conversationId: conversation.id,
        senderId: inquiry.ownerId,
        type: 'system',
        text:
          status === 'accepted'
            ? `${owner?.fullName ?? 'The owner'} accepted the inquiry. You can now arrange a visit.`
            : `${owner?.fullName ?? 'The owner'} declined the inquiry.`,
        attachmentUrl: null,
        createdAt: now(),
        readAt: null,
      })
    }
    if (status === 'accepted' || status === 'declined') {
      const room = property?.rooms.find((r) => r.id === inquiry.roomId)
      const owner = db.users.find((u) => u.id === inquiry.ownerId)
      notify(
        inquiry.renterId,
        'inquiry-update',
        `${status} your inquiry for ${room?.name ?? property?.name ?? 'a listing'}`,
        status === 'accepted' ? 'Their mobile number is now in your chat.' : 'You can still message them, or look for similar places.',
        inquiry.conversationId ? `/messages/${inquiry.conversationId}` : '/renter/inquiries',
        { actor: owner, property },
      )
    }
    return copy(inquiry)
  },

  async withdraw(id, renterId) {
    await simulate()
    const inquiry = db.inquiries.find((i) => i.id === id) ?? notFound('Inquiry')
    if (inquiry.renterId !== renterId) throw new DemoServiceError('You can only withdraw your own inquiries.')
    if (inquiry.status !== 'pending' && inquiry.status !== 'accepted') {
      throw new DemoServiceError('This inquiry is already closed.')
    }
    inquiry.status = 'withdrawn'
    const property = db.properties.find((p) => p.id === inquiry.propertyId)
    const renter = db.users.find((u) => u.id === renterId)
    const conversation = inquiry.conversationId ? db.conversations.find((c) => c.id === inquiry.conversationId) : undefined
    if (conversation) {
      append(conversation, {
        id: newId('m'),
        conversationId: conversation.id,
        senderId: renterId,
        type: 'system',
        text: `${renter?.fullName ?? 'The renter'} withdrew the inquiry.`,
        attachmentUrl: null,
        createdAt: now(),
        readAt: null,
      })
    }
    notify(
      inquiry.ownerId,
      'inquiry-update',
      `withdrew their inquiry for ${property?.name ?? 'your listing'}`,
      '',
      '/owner/inquiries?tab=closed',
      { actor: renter, property },
    )
    return copy(inquiry)
  },
}

/* ---------- Notifications ---------- */

function notificationsFor(userId: string) {
  return db.notifications.filter((n) => n.userId === userId).sort(byNewest)
}

export const mockNotificationService: NotificationService = {
  async list(userId) {
    await simulate(100, 250)
    return copy(notificationsFor(userId))
  },

  async markRead(id) {
    await simulate(40, 100)
    const notification = db.notifications.find((n) => n.id === id)
    if (notification && !notification.read) {
      notification.read = true
      emit(topics.notifications(notification.userId))
    }
  },

  async markAllRead(userId) {
    await simulate(80, 160)
    for (const notification of db.notifications) if (notification.userId === userId) notification.read = true
    emit(topics.notifications(userId))
  },

  subscribe(userId, onChange) {
    return on(topics.notifications(userId), () => onChange(copy(notificationsFor(userId))))
  },
}

/* ---------- Verification ---------- */

export const mockVerificationService: VerificationService = {
  async list(kind) {
    await simulate()
    return copy(db.verifications.filter((v) => !kind || v.kind === kind).sort((a, b) => b.submittedAt.localeCompare(a.submittedAt)))
  },

  async listForSubmitter(userId) {
    await simulate()
    return copy(db.verifications.filter((v) => v.submittedBy === userId).sort((a, b) => b.submittedAt.localeCompare(a.submittedAt)))
  },

  async getForSubject(subjectId) {
    await simulate()
    const found = db.verifications
      .filter((v) => v.subjectId === subjectId)
      .sort((a, b) => b.submittedAt.localeCompare(a.submittedAt))[0]
    return found ? copy(found) : null
  },

  async submit({ kind, subjectId, submittedBy, documents }) {
    await simulate(500, 900)
    if (documents.length === 0) throw new DemoServiceError('Add at least one document.')
    const request: VerificationRequest = {
      id: newId('v'),
      kind,
      subjectId,
      submittedBy,
      documents,
      status: 'pending',
      note: null,
      submittedAt: now(),
      reviewedAt: null,
    }
    db.verifications.unshift(request)
    if (kind === 'owner') {
      const user = db.users.find((u) => u.id === subjectId)
      if (user) user.ownerVerificationStatus = 'pending'
    } else {
      const property = db.properties.find((p) => p.id === subjectId)
      if (property) property.verificationStatus = 'pending'
    }
    return copy(request)
  },

  async review(id, status, note) {
    await simulate()
    const request = db.verifications.find((v) => v.id === id) ?? notFound('Verification request')
    request.status = status
    request.note = note
    request.reviewedAt = now()
    if (request.kind === 'owner') {
      const user = db.users.find((u) => u.id === request.subjectId)
      if (user) user.ownerVerificationStatus = status
      notify(
        request.submittedBy,
        'verification',
        status === 'verified' ? 'You’re a verified owner' : 'Your owner verification wasn’t approved',
        status === 'verified' ? 'Your listings now show the verified badge.' : (note ?? 'Check your documents and send them again.'),
        '/owner/verification',
      )
    } else {
      const property = db.properties.find((p) => p.id === request.subjectId)
      if (property) property.verificationStatus = status
      const name = property?.name ?? 'Your listing'
      notify(
        request.submittedBy,
        'verification',
        status === 'verified' ? `${name} is verified` : `${name}’s verification wasn’t approved`,
        status === 'verified' ? 'It now shows the verified badge in search.' : (note ?? 'Check the documents and send them again.'),
        '/owner/verification',
        { property },
      )
    }
    return copy(request)
  },
}

/* ---------- Reports ---------- */

export const mockReportService: ReportService = {
  async create(input) {
    await simulate(400, 700)
    const report = { ...input, id: newId('rep'), status: 'open' as const, resolutionNote: null, createdAt: now() }
    db.reports.unshift(report)
    if (input.targetType === 'property') {
      const property = db.properties.find((p) => p.id === input.targetId)
      if (property) property.reportCount += 1
    }
    return copy(report)
  },

  async list() {
    await simulate()
    return copy([...db.reports].sort(byNewest))
  },

  async setStatus(id, status, note) {
    await simulate()
    const report = db.reports.find((r) => r.id === id) ?? notFound('Report')
    report.status = status
    report.resolutionNote = note
    return copy(report)
  },

  async getReportedConversation(reportId) {
    await simulate()
    const report = db.reports.find((r) => r.id === reportId) ?? notFound('Report')
    if (report.targetType !== 'conversation') throw new DemoServiceError('This report isn’t about a conversation.')
    const conversation = db.conversations.find((c) => c.id === report.targetId) ?? notFound('Conversation')
    const messages = db.messages
      .filter((m) => m.conversationId === conversation.id)
      .sort((a, b) => a.createdAt.localeCompare(b.createdAt))
    return copy({ conversation, messages })
  },
}

/* ---------- Reviews ---------- */

export const mockReviewService: ReviewService = {
  async listForProperty(propertyId) {
    await simulate()
    return copy(db.reviews.filter((r) => r.propertyId === propertyId && r.status === 'published').sort(byNewest))
  },

  async list() {
    await simulate()
    return copy([...db.reviews].sort(byNewest))
  },

  async setStatus(id, status) {
    await simulate()
    const review = db.reviews.find((r) => r.id === id) ?? notFound('Review')
    review.status = status
    return copy(review)
  },
}
