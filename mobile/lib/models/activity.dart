import 'enums.dart';
import 'json.dart';

/* ---------- Messaging ---------- */

class Message {
  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.type,
    required this.text,
    required this.attachmentUrl,
    required this.createdAt,
    required this.readAt,
  });

  Message copyWith({DateTime? readAt}) => Message(
    id: id,
    conversationId: conversationId,
    senderId: senderId,
    type: type,
    text: text,
    attachmentUrl: attachmentUrl,
    createdAt: createdAt,
    readAt: readAt ?? this.readAt,
  );

  final String id;
  final String conversationId;
  final String senderId;
  final MessageType type;
  final String? text;
  final String? attachmentUrl;
  final DateTime createdAt;
  final DateTime? readAt;

  factory Message.fromJson(Json json) => Message(
    id: json['id'] as String,
    conversationId: json['conversationId'] as String,
    senderId: json['senderId'] as String,
    type: parseWire(MessageType.values, json['type'] as String),
    text: json['text'] as String?,
    attachmentUrl: json['attachmentUrl'] as String?,
    createdAt: parseDate(json['createdAt']),
    readAt: parseDateOrNull(json['readAt']),
  );
}

/// The latest message, copied onto the conversation for the chat list.
class MessagePreview {
  const MessagePreview({required this.senderId, required this.type, required this.text, required this.createdAt});

  final String senderId;
  final MessageType type;
  final String? text;
  final DateTime createdAt;

  factory MessagePreview.fromJson(Json json) => MessagePreview(
    senderId: json['senderId'] as String,
    type: parseWire(MessageType.values, json['type'] as String),
    text: json['text'] as String?,
    createdAt: parseDate(json['createdAt']),
  );
}

class Conversation {
  const Conversation({
    required this.id,
    required this.propertyId,
    required this.renterId,
    required this.ownerId,
    required this.participantIds,
    required this.inquiryId,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCounts,
    required this.blockedBy,
  });

  Conversation copyWith({
    String? inquiryId,
    MessagePreview? lastMessage,
    DateTime? lastMessageAt,
    Map<String, int>? unreadCounts,
    List<String>? blockedBy,
  }) => Conversation(
    id: id,
    propertyId: propertyId,
    renterId: renterId,
    ownerId: ownerId,
    participantIds: participantIds,
    inquiryId: inquiryId ?? this.inquiryId,
    lastMessage: lastMessage ?? this.lastMessage,
    lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    unreadCounts: unreadCounts ?? this.unreadCounts,
    blockedBy: blockedBy ?? this.blockedBy,
  );

  final String id;
  final String propertyId;
  final String renterId;
  final String ownerId;
  final List<String> participantIds;
  final String? inquiryId;
  final MessagePreview? lastMessage;
  final DateTime lastMessageAt;
  final Map<String, int> unreadCounts;
  final List<String> blockedBy;

  int unreadFor(String userId) => unreadCounts[userId] ?? 0;

  String otherParticipant(String userId) => userId == renterId ? ownerId : renterId;

  factory Conversation.fromJson(Json json) => Conversation(
    id: json['id'] as String,
    propertyId: json['propertyId'] as String,
    renterId: json['renterId'] as String,
    ownerId: json['ownerId'] as String,
    participantIds: parseStrings(json['participantIds']),
    inquiryId: json['inquiryId'] as String?,
    lastMessage: json['lastMessage'] == null ? null : MessagePreview.fromJson(json['lastMessage'] as Json),
    lastMessageAt: parseDate(json['lastMessageAt']),
    unreadCounts: {for (final e in (json['unreadCounts'] as Json).entries) e.key: toInt(e.value)},
    blockedBy: parseStrings(json['blockedBy']),
  );
}

/* ---------- Inquiries ---------- */

class Inquiry {
  const Inquiry({
    required this.id,
    required this.propertyId,
    required this.roomId,
    required this.renterId,
    required this.ownerId,
    required this.message,
    required this.moveInDate,
    required this.occupants,
    required this.status,
    required this.conversationId,
    required this.createdAt,
  });

  Inquiry copyWith({InquiryStatus? status}) => Inquiry(
    id: id,
    propertyId: propertyId,
    roomId: roomId,
    renterId: renterId,
    ownerId: ownerId,
    message: message,
    moveInDate: moveInDate,
    occupants: occupants,
    status: status ?? this.status,
    conversationId: conversationId,
    createdAt: createdAt,
  );

  /// Pending or accepted: the renter is still waiting or arranging a visit.
  bool get isOpen => status == InquiryStatus.pending || status == InquiryStatus.accepted;

  final String id;
  final String propertyId;
  final String? roomId;
  final String renterId;
  final String ownerId;
  final String message;
  final DateTime? moveInDate;
  final int occupants;
  final InquiryStatus status;
  final String? conversationId;
  final DateTime createdAt;

  factory Inquiry.fromJson(Json json) => Inquiry(
    id: json['id'] as String,
    propertyId: json['propertyId'] as String,
    roomId: json['roomId'] as String?,
    renterId: json['renterId'] as String,
    ownerId: json['ownerId'] as String,
    message: json['message'] as String,
    moveInDate: parseDateOrNull(json['moveInDate']),
    occupants: toInt(json['occupants']),
    status: parseWire(InquiryStatus.values, json['status'] as String),
    conversationId: json['conversationId'] as String?,
    createdAt: parseDate(json['createdAt']),
  );
}

/* ---------- Notifications ---------- */

/// The person behind a notification, copied in when it is created.
class NotificationActor {
  const NotificationActor({required this.id, required this.name, required this.avatarUrl});

  final String id;
  final String name;
  final String? avatarUrl;

  factory NotificationActor.fromJson(Json json) => NotificationActor(
    id: json['id'] as String,
    name: json['name'] as String,
    avatarUrl: json['avatarUrl'] as String?,
  );
}

/// The place a notification is about, copied in the same way.
class NotificationPlace {
  const NotificationPlace({required this.id, required this.name, required this.photoUrl});

  final String id;
  final String name;
  final String? photoUrl;

  factory NotificationPlace.fromJson(Json json) =>
      NotificationPlace(id: json['id'] as String, name: json['name'] as String, photoUrl: json['photoUrl'] as String?);
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.actor,
    required this.place,
    required this.title,
    required this.body,
    required this.link,
    required this.read,
    required this.createdAt,
  });

  AppNotification copyWith({bool? read}) => AppNotification(
    id: id,
    userId: userId,
    type: type,
    actor: actor,
    place: place,
    title: title,
    body: body,
    link: link,
    read: read ?? this.read,
    createdAt: createdAt,
  );

  final String id;
  final String userId;
  final NotificationType type;

  /// Null when the notification comes from StayNear itself.
  final NotificationActor? actor;
  final NotificationPlace? place;

  /// Reads after the actor's name ("accepted your inquiry…"), or on its own.
  final String title;

  /// A quote or one detail under the sentence. Empty when there is nothing to add.
  final String body;

  /// The website route it opens, e.g. `/messages/c-1`. The app maps it to a screen.
  final String? link;
  final bool read;
  final DateTime createdAt;

  factory AppNotification.fromJson(Json json) => AppNotification(
    id: json['id'] as String,
    userId: json['userId'] as String,
    type: parseWire(NotificationType.values, json['type'] as String),
    actor: json['actor'] == null ? null : NotificationActor.fromJson(json['actor'] as Json),
    place: json['place'] == null ? null : NotificationPlace.fromJson(json['place'] as Json),
    title: json['title'] as String,
    body: json['body'] as String,
    link: json['link'] as String?,
    read: json['read'] as bool,
    createdAt: parseDate(json['createdAt']),
  );
}

/* ---------- Moderation ---------- */

class Report {
  const Report({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.reporterId,
    required this.reason,
    required this.details,
    required this.status,
    required this.resolutionNote,
    required this.createdAt,
  });

  final String id;
  final ReportTarget targetType;
  final String targetId;
  final String reporterId;
  final ReportReason reason;
  final String details;
  final ReportStatus status;
  final String? resolutionNote;
  final DateTime createdAt;

  factory Report.fromJson(Json json) => Report(
    id: json['id'] as String,
    targetType: parseWire(ReportTarget.values, json['targetType'] as String),
    targetId: json['targetId'] as String,
    reporterId: json['reporterId'] as String,
    reason: parseWire(ReportReason.values, json['reason'] as String),
    details: json['details'] as String,
    status: parseWire(ReportStatus.values, json['status'] as String),
    resolutionNote: json['resolutionNote'] as String?,
    createdAt: parseDate(json['createdAt']),
  );
}

class Review {
  const Review({
    required this.id,
    required this.propertyId,
    required this.authorId,
    required this.rating,
    required this.text,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String propertyId;
  final String authorId;

  /// 1 to 5
  final int rating;
  final String text;
  final ReviewStatus status;
  final DateTime createdAt;

  factory Review.fromJson(Json json) => Review(
    id: json['id'] as String,
    propertyId: json['propertyId'] as String,
    authorId: json['authorId'] as String,
    rating: toInt(json['rating']),
    text: json['text'] as String,
    status: parseWire(ReviewStatus.values, json['status'] as String),
    createdAt: parseDate(json['createdAt']),
  );
}

class VerificationDocument {
  const VerificationDocument({required this.label, required this.fileName});

  final String label;
  final String fileName;

  factory VerificationDocument.fromJson(Json json) =>
      VerificationDocument(label: json['label'] as String, fileName: json['fileName'] as String);
}

class VerificationRequest {
  const VerificationRequest({
    required this.id,
    required this.kind,
    required this.subjectId,
    required this.submittedBy,
    required this.documents,
    required this.status,
    required this.note,
    required this.submittedAt,
    required this.reviewedAt,
  });

  final String id;
  final VerificationKind kind;

  /// User id for owner checks, property id for property checks
  final String subjectId;
  final String submittedBy;
  final List<VerificationDocument> documents;
  final VerificationStatus status;
  final String? note;
  final DateTime submittedAt;
  final DateTime? reviewedAt;

  factory VerificationRequest.fromJson(Json json) => VerificationRequest(
    id: json['id'] as String,
    kind: parseWire(VerificationKind.values, json['kind'] as String),
    subjectId: json['subjectId'] as String,
    submittedBy: json['submittedBy'] as String,
    documents: parseList(json['documents'], VerificationDocument.fromJson),
    status: parseWire(VerificationStatus.values, json['status'] as String),
    note: json['note'] as String?,
    submittedAt: parseDate(json['submittedAt']),
    reviewedAt: parseDateOrNull(json['reviewedAt']),
  );
}

/// Platform-wide switches an administrator controls on the website.
class PlatformSettings {
  const PlatformSettings({
    required this.announcement,
    required this.requireListingReview,
    required this.autoHideReportThreshold,
  });

  /// Shown to everyone in a bar at the top. Empty hides the bar.
  final String announcement;
  final bool requireListingReview;

  /// Live listings with this many open reports leave search until reviewed. null turns it off.
  final int? autoHideReportThreshold;
}
