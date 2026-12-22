/// Service contracts.
///
/// Every screen talks to data only through these interfaces, as on the website
/// (`src/services/contracts.ts`). Today they are backed by the in-memory demo in
/// `services/mock`; the backend phase swaps the implementations in `services.dart`
/// and nothing else. Admin-only calls are left out: admin tools stay on the website.
///
/// Authorization note: these take the acting user's id for clarity, but a real backend
/// must derive identity and permissions from the verified session, never from
/// arguments the app sends.
library;

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../models/search.dart';
import '../models/user.dart';

/// A failure with a message that is safe to show as is.
class ServiceException implements Exception {
  const ServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/* ---------- Authentication ---------- */

/// The two emails that carry a one-time link.
enum EmailLinkKind { reset, verify }

abstract interface class AuthService {
  Future<User?> getCurrentUser();
  Future<User> signIn(String email, String password);
  Future<User> register({required String fullName, required String email, required String password});
  Future<void> signOut();
  Future<void> sendPasswordReset(String email);
  Future<void> resetPassword(String code, String newPassword);
  Future<void> sendEmailVerification();
  Future<User> confirmEmailVerification(String code);
  Future<void> changePassword(String currentPassword, String newPassword);

  /// Demo only: the link the last email of this kind would have held, as an app path
  /// such as /reset-password?code=…, or null if no email went to that address. No email
  /// leaves the phone in the demo. Remove with the backend phase.
  Future<String?> getDemoEmailLink(String email, EmailLinkKind kind);

  /// Demo only: the accounts a reviewer can try without signing up.
  Future<List<User>> listDemoAccounts();
  Future<User> signInAsDemo(String userId);
}

/* ---------- Users ---------- */

abstract interface class UserService {
  Future<User?> getById(String id);
  Future<List<User>> getMany(List<String> ids);
  Future<PublicOwner?> getPublicOwner(String ownerId);

  /// Public first name and last initial, e.g. for review authors.
  Future<Map<String, String>> getDisplayNames(List<String> ids);

  /// A renter's profile for an owner reviewing their inquiry. Null unless the viewer is
  /// that renter, or an owner who received an inquiry from them.
  Future<RenterCard?> getRenterCard(String renterId, String viewerId);

  /// Leaves out fields given as null; an empty phone number, city or photo clears it.
  Future<User> update(String id, {String? fullName, String? phoneNumber, String? city, String? avatarUrl});
  Future<User> updateRenterProfile(String id, RenterProfile profile);
  Future<User> enableOwner(String id);
}

/* ---------- Properties & rooms ---------- */

abstract interface class PropertyService {
  Future<Paginated<Property>> search(PropertySearchParams params);
  Future<Property?> getById(String id);

  /// A listing as one person may see it: null unless it is live and in search, or the
  /// viewer owns it. The backend must apply the same rule.
  Future<Property?> getListing(String id, String? viewerId);

  /// Counts a visit to a live listing. Owners don't count.
  Future<void> recordView(String id, String? viewerId);
  Future<List<Property>> getMany(List<String> ids);

  /// The owner's listings, most recently changed first.
  Future<List<Property>> listByOwner(String ownerId);

  /// Saves a new listing. With [submit] it goes to review (or straight live when the
  /// platform doesn't review listings); without, it stays a private draft.
  Future<Property> create(String ownerId, PropertyDraft draft, {required bool submit});
  Future<Property> update(String id, PropertyDraft draft, {required bool submit});

  /// A private draft copy with empty rooms.
  Future<Property> duplicate(String id);

  /// Also drops it from everyone's saved places.
  Future<void> delete(String id);
}

abstract interface class RoomService {
  /// Adds the room when its id is empty, else replaces it. Renters who saved the place
  /// are notified when a room opens up.
  Future<Property> save(String propertyId, Room room);
  Future<Property> remove(String propertyId, String roomId);
}

/* ---------- Favorites & recently viewed ---------- */

abstract interface class FavoriteService {
  Future<List<String>> getFavoriteIds(String userId);
  Future<void> add(String userId, String propertyId);
  Future<void> remove(String userId, String propertyId);
}

abstract interface class RecentlyViewedService {
  Future<List<String>> list(String userId);
  Future<void> record(String userId, String propertyId);
  Future<void> remove(String userId, String propertyId);
  Future<void> clear(String userId);
}

/* ---------- Messaging ---------- */

class MessagePage {
  const MessagePage({required this.messages, required this.nextCursor});

  final List<Message> messages;

  /// Pass to `getMessages` to load older messages; null when there are none.
  final String? nextCursor;
}

abstract interface class MessageService {
  Future<List<Conversation>> listConversations(String userId);
  Future<Conversation?> getConversation(String id);

  /// Returns the existing conversation for this renter, owner and property, or creates one.
  Future<Conversation> startConversation({
    required String propertyId,
    required String renterId,
    required String ownerId,
  });
  Future<MessagePage> getMessages(String conversationId, {String? cursor, int limit = 30});
  Future<Message> sendMessage(String conversationId, String senderId, {String? text, String? attachmentUrl});
  Future<void> markRead(String conversationId, String userId);
  Future<Conversation> block(String conversationId, String userId);
  Future<Conversation> unblock(String conversationId, String userId);

  /// Live updates for one conversation's messages.
  Stream<Message> watchMessages(String conversationId);

  /// Live updates for the conversation list.
  Stream<List<Conversation>> watchConversations(String userId);

  /// Who is typing in a conversation right now (null when nobody is).
  Stream<String?> watchTyping(String conversationId);
}

/* ---------- Inquiries ---------- */

abstract interface class InquiryService {
  Future<List<Inquiry>> listForOwner(String ownerId);
  Future<List<Inquiry>> listForRenter(String renterId);
  Future<Inquiry> create({
    required String propertyId,
    required String? roomId,
    required String renterId,
    required String message,
    required DateTime? moveInDate,
    required int occupants,
  });

  /// Owner: accept or decline.
  Future<Inquiry> setStatus(String id, InquiryStatus status);

  /// Renter: take back a pending or accepted inquiry. The owner is told in the chat.
  Future<Inquiry> withdraw(String id, String renterId);
}

/* ---------- Notifications ---------- */

abstract interface class NotificationService {
  Future<List<AppNotification>> list(String userId);
  Future<void> markRead(String id);
  Future<void> markAllRead(String userId);
  Stream<List<AppNotification>> watch(String userId);
}

/* ---------- Verification, reports & reviews ---------- */

abstract interface class VerificationService {
  /// An owner's own requests, newest first.
  Future<List<VerificationRequest>> listForSubmitter(String userId);
  Future<VerificationRequest?> getForSubject(String subjectId);
  Future<VerificationRequest> submit({
    required VerificationKind kind,
    required String subjectId,
    required String submittedBy,
    required List<VerificationDocument> documents,
  });
}

abstract interface class ReportService {
  Future<Report> create({
    required ReportTarget targetType,
    required String targetId,
    required String reporterId,
    required ReportReason reason,
    required String details,
  });
}

abstract interface class ReviewService {
  Future<List<Review>> listForProperty(String propertyId);
}

/* ---------- Support ---------- */

enum SupportTopic {
  general('general', 'General question'),
  listing('listing', 'A listing'),
  account('account', 'My account'),
  safety('safety', 'Safety or a scam'),
  owners('owners', 'Listing my property');

  const SupportTopic(this.wire, this.label);

  final String wire;
  final String label;
}

abstract interface class SupportService {
  /// Sends a message to the StayNear team. Returns a reference the person can quote in
  /// follow-ups, e.g. `SN-4F2A9C`.
  Future<String> sendContactMessage({
    required String name,
    required String email,
    required SupportTopic topic,
    required String message,
  });
}

/* ---------- Platform settings ---------- */

abstract interface class SettingsService {
  /// Public: the announcement and other switches the app reads.
  Future<PlatformSettings> get();
}
