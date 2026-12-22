import 'dart:async';
import 'dart:math';

import '../../models/activity.dart';
import '../../models/enums.dart';
import '../contracts.dart';
import 'demo_db.dart';
import 'mock_activity.dart';

/// DEMO MESSAGING: conversations live in memory for this run of the app only.
/// To show what a live chat feels like, the other person sends a labelled auto-reply a
/// few seconds after you write. The backend phase replaces this with live listeners.
/// Ported from src/services/mock/messages.ts.
class MockMessageService implements MessageService {
  MockMessageService(this._db);

  final DemoDb _db;
  final _random = Random();

  static const _demoReplies = [
    'Thanks for your message! I will get back to you shortly.',
    'Noted, thank you. Let me check and reply later today.',
    'Got it! Feel free to send more questions anytime.',
  ];

  /// The backend enforces this from the session; the demo checks the id it is given.
  Conversation _asParticipant(String id, String userId) {
    final conversation = _db.conversationById(id);
    if (!conversation.participantIds.contains(userId)) {
      throw const ServiceException('You aren’t part of this conversation.');
    }
    return conversation;
  }

  List<Conversation> _listFor(String userId) =>
      _db.conversations.where((c) => c.participantIds.contains(userId)).toList()
        ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));

  List<Message> _thread(String conversationId) =>
      _db.messages.where((m) => m.conversationId == conversationId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  void _setTyping(String conversationId, String? userId) {
    _db.typing[conversationId] = userId;
    _db.emit('typing:$conversationId');
  }

  void _scheduleDemoReply(Conversation conversation, String senderId) {
    if (!_db.demoReplies || conversation.blockedBy.isNotEmpty) return;
    final replierId = conversation.otherParticipant(senderId);
    Timer(const Duration(milliseconds: 900), () => _setTyping(conversation.id, replierId));
    Timer(const Duration(milliseconds: 3200), () {
      _setTyping(conversation.id, null);
      // Someone may have blocked the other in the meantime.
      if (_db.conversationById(conversation.id).blockedBy.isNotEmpty) return;
      final text = _demoReplies[_random.nextInt(_demoReplies.length)];
      _db.appendMessage(conversation.id, senderId: replierId, type: MessageType.text, text: '$text (demo auto-reply)');
    });
  }

  @override
  Future<List<Conversation>> listConversations(String userId) async {
    await _db.simulate();
    return _listFor(userId);
  }

  @override
  Future<Conversation?> getConversation(String id) async {
    await _db.simulate();
    return _db.conversations.where((c) => c.id == id).firstOrNull;
  }

  @override
  Future<Conversation> startConversation({
    required String propertyId,
    required String renterId,
    required String ownerId,
  }) async {
    await _db.simulate();
    if (renterId == ownerId) throw const ServiceException('You can’t message yourself about your own listing.');
    return _db.findOrCreateConversation(propertyId, renterId, ownerId);
  }

  @override
  Future<MessagePage> getMessages(String conversationId, {String? cursor, int limit = 30}) async {
    await _db.simulate();
    final all = _thread(conversationId);
    // The cursor is the id of the oldest message already loaded; return the page before it.
    final end = cursor == null ? all.length : all.indexWhere((m) => m.id == cursor);
    final stop = end < 0 ? all.length : end;
    final start = max(0, stop - limit);
    return MessagePage(messages: all.sublist(start, stop), nextCursor: start > 0 ? all[start].id : null);
  }

  @override
  Future<Message> sendMessage(String conversationId, String senderId, {String? text, String? attachmentUrl}) async {
    await _db.simulate();
    final conversation = _asParticipant(conversationId, senderId);
    if (conversation.blockedBy.isNotEmpty) {
      throw const ServiceException('Messages can’t be sent in a blocked conversation.');
    }
    final trimmed = text?.trim();
    final body = trimmed == null || trimmed.isEmpty ? null : trimmed;
    if (body == null && attachmentUrl == null) throw const ServiceException('Write a message or add a photo first.');
    if (body != null && body.length > 2000) throw const ServiceException('Keep messages under 2,000 characters.');
    final message = _db.appendMessage(
      conversationId,
      senderId: senderId,
      type: attachmentUrl != null ? MessageType.image : MessageType.text,
      text: body,
      attachmentUrl: attachmentUrl,
    );
    _db.notify(
      conversation.otherParticipant(senderId),
      NotificationType.message,
      body != null ? 'sent you a message' : 'sent you a photo',
      body != null ? quote(body) : '',
      '/messages/$conversationId',
      actor: _db.userById(senderId),
      property: _db.propertyById(conversation.propertyId),
    );
    _scheduleDemoReply(conversation, senderId);
    return message;
  }

  @override
  Future<void> markRead(String conversationId, String userId) async {
    await _db.simulate();
    final conversation = _asParticipant(conversationId, userId);
    final readAt = DateTime.now().toUtc();
    var changed = conversation.unreadFor(userId) > 0;
    for (var i = 0; i < _db.messages.length; i++) {
      final m = _db.messages[i];
      if (m.conversationId == conversationId && m.senderId != userId && m.readAt == null) {
        _db.messages[i] = m.copyWith(readAt: readAt);
        changed = true;
      }
    }
    if (changed) _db.saveConversation(conversation.copyWith(unreadCounts: {...conversation.unreadCounts, userId: 0}));
    // Reading the chat also clears its "new message" notifications.
    var cleared = false;
    for (var i = 0; i < _db.notifications.length; i++) {
      final n = _db.notifications[i];
      if (n.userId == userId &&
          n.type == NotificationType.message &&
          !n.read &&
          n.link == '/messages/$conversationId') {
        _db.notifications[i] = n.copyWith(read: true);
        cleared = true;
      }
    }
    if (cleared) _db.emit('notifications:$userId');
  }

  @override
  Future<Conversation> block(String conversationId, String userId) async {
    await _db.simulate();
    final conversation = _asParticipant(conversationId, userId);
    if (conversation.blockedBy.contains(userId)) return conversation;
    return _db.saveConversation(conversation.copyWith(blockedBy: [...conversation.blockedBy, userId]));
  }

  @override
  Future<Conversation> unblock(String conversationId, String userId) async {
    await _db.simulate();
    final conversation = _asParticipant(conversationId, userId);
    return _db.saveConversation(
      conversation.copyWith(blockedBy: conversation.blockedBy.where((id) => id != userId).toList()),
    );
  }

  /// New and changed messages (read receipts); listeners insert or replace by id.
  @override
  Stream<Message> watchMessages(String conversationId) {
    final since = DateTime.now().toUtc().subtract(const Duration(seconds: 1));
    return _db
        .on('messages:$conversationId')
        .expand((_) => _thread(conversationId).where((m) => !m.createdAt.isBefore(since) || m.readAt != null));
  }

  @override
  Stream<List<Conversation>> watchConversations(String userId) =>
      _db.on('conversations:$userId').map((_) => _listFor(userId));

  @override
  Stream<String?> watchTyping(String conversationId) =>
      _db.on('typing:$conversationId').map((_) => _db.typing[conversationId]);
}

/// DEMO notifications. Ported from `mockNotificationService` in src/services/mock/activity.ts.
class MockNotificationService implements NotificationService {
  MockNotificationService(this._db);

  final DemoDb _db;

  List<AppNotification> _for(String userId) =>
      _db.notifications.where((n) => n.userId == userId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<AppNotification>> list(String userId) async {
    await _db.simulate();
    return _for(userId);
  }

  @override
  Future<void> markRead(String id) async {
    await _db.simulate();
    final i = _db.notifications.indexWhere((n) => n.id == id);
    if (i < 0 || _db.notifications[i].read) return;
    final n = _db.notifications[i] = _db.notifications[i].copyWith(read: true);
    _db.emit('notifications:${n.userId}');
  }

  @override
  Future<void> markAllRead(String userId) async {
    await _db.simulate();
    for (var i = 0; i < _db.notifications.length; i++) {
      final n = _db.notifications[i];
      if (n.userId == userId && !n.read) _db.notifications[i] = n.copyWith(read: true);
    }
    _db.emit('notifications:$userId');
  }

  @override
  Stream<List<AppNotification>> watch(String userId) => _db.on('notifications:$userId').map((_) => _for(userId));
}
