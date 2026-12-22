import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../models/property.dart';
import '../router/routes.dart';
import '../services/services.dart';
import 'session.dart';

/// A first load, then every live update. Updates that arrive before the first load
/// finishes are dropped: the load reads the store last, so it already has them.
Stream<T> _live<T>(Future<T> Function() load, Stream<T> updates) {
  late final StreamController<T> controller;
  StreamSubscription<T>? subscription;
  var loaded = false;
  controller = StreamController<T>(
    onListen: () {
      subscription = updates.listen((value) {
        if (loaded) controller.add(value);
      }, onError: controller.addError);
      load().then((value) {
        loaded = true;
        if (!controller.isClosed) controller.add(value);
      }, onError: controller.addError);
    },
    onCancel: () => subscription?.cancel(),
  );
  return controller.stream;
}

/* ---------- Conversations ---------- */

/// The signed-in person's conversations, newest first, kept live. Also feeds the dot on
/// the Messages tab, so it stays alive while signed in.
final conversationsProvider = StreamProvider<List<Conversation>>((ref) {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return Stream.value(const []);
  final messages = ref.read(servicesProvider).messages;
  return _live(() => messages.listConversations(userId), messages.watchConversations(userId));
});

/// Conversations with something unread, for the tab dot.
final unreadChatCountProvider = Provider<int>((ref) {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  final list = ref.watch(conversationsProvider).value ?? const [];
  return userId == null ? 0 : list.where((c) => c.unreadFor(userId) > 0).length;
});

/// The people and places the conversations are with. Only refetched when that set
/// changes, not on every new message.
final _chatSubjectsProvider = Provider<String>((ref) {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  final list = ref.watch(conversationsProvider).value ?? const [];
  if (userId == null) return '';
  final people = {for (final c in list) c.otherParticipant(userId)}.toList()..sort();
  final places = {for (final c in list) c.propertyId}.toList()..sort();
  return '${people.join(',')}|${places.join(',')}';
});

class ChatSubjects {
  const ChatSubjects({required this.names, required this.properties});

  /// "Ramon C.", by user id.
  final Map<String, String> names;
  final Map<String, Property> properties;
}

final chatSubjectsProvider = FutureProvider<ChatSubjects>((ref) async {
  final key = ref.watch(_chatSubjectsProvider);
  if (key.isEmpty || key == '|') return const ChatSubjects(names: {}, properties: {});
  final [people, places] = key.split('|');
  final services = ref.read(servicesProvider);
  final names = await services.users.getDisplayNames(people.isEmpty ? const [] : people.split(','));
  final properties = await services.properties.getMany(places.isEmpty ? const [] : places.split(','));
  return ChatSubjects(names: names, properties: {for (final p in properties) p.id: p});
});

/// One conversation as the list and the chat show it, from the viewer's side.
class ConversationRow {
  const ConversationRow({
    required this.conversation,
    required this.otherId,
    required this.otherName,
    required this.otherIsOwner,
    required this.property,
    required this.unread,
    required this.preview,
  });

  final Conversation conversation;
  final String otherId;

  /// First name and last initial, e.g. "Ramon C."
  final String otherName;
  final bool otherIsOwner;
  final Property? property;
  final int unread;

  /// One line for the list, e.g. "You: See you Saturday"
  final String preview;

  String get otherFirstName => otherName.split(' ').first;
  String get otherRole => otherIsOwner ? 'Owner' : 'Renter';
  String get propertyName => property?.name ?? 'Listing';
}

String _previewOf(Conversation conversation, String userId) {
  final last = conversation.lastMessage;
  if (last == null) return 'No messages yet';
  final body = last.type == MessageType.image && (last.text ?? '').isEmpty
      ? 'Sent a photo'
      : (last.text ?? '').replaceAll(RegExp(r'\s+'), ' ');
  if (last.type == MessageType.system) return body;
  return last.senderId == userId ? 'You: $body' : body;
}

/// The conversations with names and listings, ready to show. Loading until both are in.
final conversationRowsProvider = Provider<AsyncValue<List<ConversationRow>>>((ref) {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  final conversations = ref.watch(conversationsProvider);
  final subjects = ref.watch(chatSubjectsProvider);
  if (userId == null) return const AsyncData([]);
  if (conversations.hasError && !conversations.hasValue) {
    return AsyncError(conversations.error!, conversations.stackTrace ?? StackTrace.current);
  }
  if (subjects.hasError && !subjects.hasValue) {
    return AsyncError(subjects.error!, subjects.stackTrace ?? StackTrace.current);
  }
  final list = conversations.value;
  final details = subjects.value;
  if (list == null || details == null) return const AsyncLoading();
  return AsyncData([
    for (final c in list)
      ConversationRow(
        conversation: c,
        otherId: c.otherParticipant(userId),
        otherName: details.names[c.otherParticipant(userId)] ?? 'StayNear member',
        otherIsOwner: c.ownerId != userId,
        property: details.properties[c.propertyId],
        unread: c.unreadFor(userId),
        preview: _previewOf(c, userId),
      ),
  ]);
});

/// The inquiry behind a chat, as its owner or renter sees it.
final chatInquiryProvider = FutureProvider.autoDispose.family<Inquiry?, (String, bool)>((ref, key) async {
  final (inquiryId, isOwner) = key;
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return null;
  final inquiries = ref.read(servicesProvider).inquiries;
  final list = isOwner ? await inquiries.listForOwner(userId) : await inquiries.listForRenter(userId);
  return list.where((i) => i.id == inquiryId).firstOrNull;
});

/* ---------- Notifications ---------- */

/// The signed-in person's notifications, newest first, kept live.
final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
  if (userId == null) return Stream.value(const []);
  final notifications = ref.read(servicesProvider).notifications;
  return _live(() => notifications.list(userId), notifications.watch(userId));
});

final unreadNotificationCountProvider = Provider<int>(
  (ref) => (ref.watch(notificationsProvider).value ?? const []).where((n) => !n.read).length,
);

/// Where a notification leads in the app. Notifications carry website paths, which
/// mostly match the app's; the rest are mapped here. Null when there is nowhere to go.
String? appPathForLink(String? link, {required Workspace workspace}) {
  if (link == null || link.isEmpty) return null;
  final uri = Uri.parse(link);
  final path = uri.path;
  final segments = uri.pathSegments;
  if (segments.length == 2 && segments.first == 'messages') return Routes.conversation(segments[1]);
  if (path == '/messages') return workspace == Workspace.owner ? Routes.ownerMessages : Routes.messages;
  if (path == '/renter/inquiries') return Routes.renterInquiries;
  if (path.startsWith(Routes.ownerInquiries)) return Routes.ownerInquiries;
  if (segments.length == 2 && segments.first == 'properties') return Routes.property(segments[1]);
  const known = {
    Routes.account,
    Routes.ownerHome,
    Routes.ownerProperties,
    Routes.ownerRooms,
    Routes.ownerVerification,
    Routes.verifyEmail,
    Routes.renterInquiries,
    Routes.recent,
  };
  if (known.contains(path) || path.startsWith('${Routes.ownerProperties}/')) return path;
  return null;
}
