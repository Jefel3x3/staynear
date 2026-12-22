import '../../models/activity.dart';
import '../../models/enums.dart';
import '../../models/property.dart';
import '../../models/user.dart';
import '../contracts.dart';
import 'demo_db.dart';

/// DEMO stand-ins for what the backend does around inquiries: opening a chat, posting
/// to it, and notifying the other person. Ported from src/services/mock/messages.ts
/// and notify.ts. Phase 6 builds the chat and notification screens on these.
extension DemoActivity on DemoDb {
  /// One conversation per renter, owner and property: returns it, creating it if needed.
  Conversation findOrCreateConversation(String propertyId, String renterId, String ownerId) {
    for (final c in conversations) {
      if (c.propertyId == propertyId && c.renterId == renterId && c.ownerId == ownerId) return c;
    }
    final inquiry = inquiries.where((i) => i.propertyId == propertyId && i.renterId == renterId).firstOrNull;
    final conversation = Conversation(
      id: newId('c'),
      propertyId: propertyId,
      renterId: renterId,
      ownerId: ownerId,
      participantIds: [renterId, ownerId],
      inquiryId: inquiry?.id,
      lastMessage: null,
      lastMessageAt: DateTime.now().toUtc(),
      unreadCounts: {renterId: 0, ownerId: 0},
      blockedBy: const [],
    );
    conversations.insert(0, conversation);
    return conversation;
  }

  /// Swaps in a changed copy of a conversation.
  Conversation saveConversation(Conversation conversation) {
    final i = conversations.indexWhere((c) => c.id == conversation.id);
    if (i < 0) notFound('Conversation');
    return conversations[i] = conversation;
  }

  /// Adds a message and updates the conversation's preview and unread count.
  void appendMessage(
    String conversationId, {
    required String senderId,
    required MessageType type,
    required String text,
  }) {
    final conversation = conversations.firstWhere((c) => c.id == conversationId);
    final now = DateTime.now().toUtc();
    messages.add(
      Message(
        id: newId('m'),
        conversationId: conversationId,
        senderId: senderId,
        type: type,
        text: text,
        attachmentUrl: null,
        createdAt: now,
        readAt: null,
      ),
    );
    final unread = {...conversation.unreadCounts};
    if (type != MessageType.system) {
      final recipient = conversation.participantIds.firstWhere((id) => id != senderId, orElse: () => senderId);
      unread[recipient] = (unread[recipient] ?? 0) + 1;
    }
    saveConversation(
      Conversation(
        id: conversation.id,
        propertyId: conversation.propertyId,
        renterId: conversation.renterId,
        ownerId: conversation.ownerId,
        participantIds: conversation.participantIds,
        inquiryId: conversation.inquiryId,
        lastMessage: MessagePreview(senderId: senderId, type: type, text: text, createdAt: now),
        lastMessageAt: now,
        unreadCounts: unread,
        blockedBy: conversation.blockedBy,
      ),
    );
  }

  void linkInquiry(String conversationId, String inquiryId) {
    final c = conversations.firstWhere((c) => c.id == conversationId);
    saveConversation(
      Conversation(
        id: c.id,
        propertyId: c.propertyId,
        renterId: c.renterId,
        ownerId: c.ownerId,
        participantIds: c.participantIds,
        inquiryId: inquiryId,
        lastMessage: c.lastMessage,
        lastMessageAt: c.lastMessageAt,
        unreadCounts: c.unreadCounts,
        blockedBy: c.blockedBy,
      ),
    );
  }

  /// What a backend would send the other person.
  void notify(
    String userId,
    NotificationType type,
    String title,
    String body,
    String? link, {
    User? actor,
    Property? property,
  }) {
    final photo = property?.primaryPhoto;
    notifications.insert(
      0,
      AppNotification(
        id: newId('n'),
        userId: userId,
        type: type,
        actor: actor == null ? null : NotificationActor(id: actor.id, name: actor.fullName, avatarUrl: actor.avatarUrl),
        place: property == null
            ? null
            : NotificationPlace(id: property.id, name: property.name, photoUrl: photo?.thumb),
        title: title,
        body: body,
        link: link,
        read: false,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }
}

/// Shortens a message for a notification preview and wraps it in quotes.
String quote(String text, {int max = 110}) {
  final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return '“${clean.length > max ? '${clean.substring(0, max - 1).trimRight()}…' : clean}”';
}

String _isoDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int _newestFirst(Inquiry a, Inquiry b) => b.createdAt.compareTo(a.createdAt);

/// DEMO inquiries, ported from src/services/mock/activity.ts.
class MockInquiryService implements InquiryService {
  MockInquiryService(this._db);

  final DemoDb _db;

  Inquiry _find(String id) => _db.inquiries.where((i) => i.id == id).firstOrNull ?? _db.notFound('Inquiry');

  Inquiry _save(Inquiry inquiry) {
    final i = _db.inquiries.indexWhere((x) => x.id == inquiry.id);
    return _db.inquiries[i] = inquiry;
  }

  @override
  Future<List<Inquiry>> listForOwner(String ownerId) async {
    await _db.simulate();
    return _db.inquiries.where((i) => i.ownerId == ownerId).toList()..sort(_newestFirst);
  }

  @override
  Future<List<Inquiry>> listForRenter(String renterId) async {
    await _db.simulate();
    return _db.inquiries.where((i) => i.renterId == renterId).toList()..sort(_newestFirst);
  }

  @override
  Future<Inquiry> create({
    required String propertyId,
    required String? roomId,
    required String renterId,
    required String message,
    required DateTime? moveInDate,
    required int occupants,
  }) async {
    await _db.simulate();
    final property = _db.propertyById(propertyId) ?? _db.notFound('Listing');
    if (property.ownerId == renterId) {
      throw const ServiceException('You can’t send an inquiry to your own listing.');
    }
    if (_db.inquiries.any((i) => i.propertyId == propertyId && i.renterId == renterId && i.isOpen)) {
      throw const ServiceException('You already have an open inquiry for this place. Check your messages.');
    }
    // The inquiry opens (or reuses) a conversation so both sides can keep talking.
    final conversation = _db.findOrCreateConversation(propertyId, renterId, property.ownerId);
    final inquiry = Inquiry(
      id: _db.newId('i'),
      propertyId: propertyId,
      roomId: roomId,
      renterId: renterId,
      ownerId: property.ownerId,
      message: message.trim(),
      moveInDate: moveInDate,
      occupants: occupants,
      status: InquiryStatus.pending,
      conversationId: conversation.id,
      createdAt: DateTime.now().toUtc(),
    );
    _db.inquiries.insert(0, inquiry);
    _db.linkInquiry(conversation.id, inquiry.id);
    final room = property.rooms.where((r) => r.id == roomId).firstOrNull;
    final summary = [
      if (room != null) 'Room: ${room.name}',
      if (moveInDate != null) 'Move-in: ${_isoDay(moveInDate)}',
      'Occupants: $occupants',
    ].join(' · ');
    _db.appendMessage(
      conversation.id,
      senderId: renterId,
      type: MessageType.text,
      text: 'Inquiry sent — $summary\n\n${message.trim()}',
    );
    _db.notify(
      property.ownerId,
      NotificationType.inquiry,
      'sent an inquiry for ${room?.name ?? property.name}',
      quote(message),
      '/owner/inquiries',
      actor: _db.userById(renterId),
      property: property,
    );
    return inquiry;
  }

  @override
  Future<Inquiry> setStatus(String id, InquiryStatus status) async {
    await _db.simulate();
    final inquiry = _find(id);
    if (inquiry.status == InquiryStatus.withdrawn) throw const ServiceException('The renter withdrew this inquiry.');
    final updated = _save(inquiry.copyWith(status: status));
    final property = _db.propertyById(inquiry.propertyId);
    final owner = _db.userById(inquiry.ownerId);
    final accepted = status == InquiryStatus.accepted;
    if (accepted || status == InquiryStatus.declined) {
      final who = owner?.fullName ?? 'The owner';
      if (inquiry.conversationId != null) {
        _db.appendMessage(
          inquiry.conversationId!,
          senderId: inquiry.ownerId,
          type: MessageType.system,
          text: accepted ? '$who accepted the inquiry. You can now arrange a visit.' : '$who declined the inquiry.',
        );
      }
      final room = property?.rooms.where((r) => r.id == inquiry.roomId).firstOrNull;
      _db.notify(
        inquiry.renterId,
        NotificationType.inquiryUpdate,
        '${status.wire} your inquiry for ${room?.name ?? property?.name ?? 'a listing'}',
        accepted
            ? 'Their mobile number is now in your chat.'
            : 'You can still message them, or look for similar places.',
        inquiry.conversationId != null ? '/messages/${inquiry.conversationId}' : '/renter/inquiries',
        actor: owner,
        property: property,
      );
    }
    return updated;
  }

  @override
  Future<Inquiry> withdraw(String id, String renterId) async {
    await _db.simulate();
    final inquiry = _find(id);
    if (inquiry.renterId != renterId) throw const ServiceException('You can only withdraw your own inquiries.');
    if (!inquiry.isOpen) throw const ServiceException('This inquiry is already closed.');
    final updated = _save(inquiry.copyWith(status: InquiryStatus.withdrawn));
    final property = _db.propertyById(inquiry.propertyId);
    final renter = _db.userById(renterId);
    if (inquiry.conversationId != null) {
      _db.appendMessage(
        inquiry.conversationId!,
        senderId: renterId,
        type: MessageType.system,
        text: '${renter?.fullName ?? 'The renter'} withdrew the inquiry.',
      );
    }
    _db.notify(
      inquiry.ownerId,
      NotificationType.inquiryUpdate,
      'withdrew their inquiry for ${property?.name ?? 'your listing'}',
      '',
      '/owner/inquiries?tab=closed',
      actor: renter,
      property: property,
    );
    return updated;
  }
}

/// DEMO reports. Only creating one is in the app; reviewing them stays on the website.
class MockReportService implements ReportService {
  MockReportService(this._db);

  final DemoDb _db;

  @override
  Future<Report> create({
    required ReportTarget targetType,
    required String targetId,
    required String reporterId,
    required ReportReason reason,
    required String details,
  }) async {
    await _db.simulate();
    final report = Report(
      id: _db.newId('rep'),
      targetType: targetType,
      targetId: targetId,
      reporterId: reporterId,
      reason: reason,
      details: details.trim(),
      status: ReportStatus.open,
      resolutionNote: null,
      createdAt: DateTime.now().toUtc(),
    );
    _db.reports.insert(0, report);
    if (targetType == ReportTarget.property) {
      final property = _db.propertyById(targetId);
      if (property != null) {
        final i = _db.properties.indexOf(property);
        _db.properties[i] = property.copyWith(reportCount: property.reportCount + 1);
      }
    }
    return report;
  }
}

/// DEMO: verification requests. Only the file names are kept; nothing is uploaded.
/// Mirrors `mockVerificationService` in `src/services/mock/activity.ts`.
class MockVerificationService implements VerificationService {
  MockVerificationService(this._db);

  final DemoDb _db;

  @override
  Future<List<VerificationRequest>> listForSubmitter(String userId) async {
    await _db.simulate();
    return _db.verifications.where((v) => v.submittedBy == userId).toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
  }

  @override
  Future<VerificationRequest?> getForSubject(String subjectId) async {
    await _db.simulate();
    final found = _db.verifications.where((v) => v.subjectId == subjectId).toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return found.firstOrNull;
  }

  @override
  Future<VerificationRequest> submit({
    required VerificationKind kind,
    required String subjectId,
    required String submittedBy,
    required List<VerificationDocument> documents,
  }) async {
    await _db.simulate();
    if (documents.isEmpty) throw const ServiceException('Add at least one document.');
    final request = VerificationRequest(
      id: _db.newId('v'),
      kind: kind,
      subjectId: subjectId,
      submittedBy: submittedBy,
      documents: documents,
      status: VerificationStatus.pending,
      note: null,
      submittedAt: DateTime.now().toUtc(),
      reviewedAt: null,
    );
    _db.verifications.insert(0, request);
    if (kind == VerificationKind.owner) {
      final user = _db.userById(subjectId);
      if (user != null) _db.saveUser(user.copyWith(ownerVerificationStatus: VerificationStatus.pending));
    } else {
      final i = _db.properties.indexWhere((p) => p.id == subjectId);
      if (i >= 0) {
        _db.properties[i] = _db.properties[i].copyWith(verificationStatus: VerificationStatus.pending);
      }
    }
    return request;
  }
}
