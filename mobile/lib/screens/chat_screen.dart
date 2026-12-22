import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/activity.dart';
import '../models/enums.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/messages.dart';
import '../state/owner.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/form_bits.dart';
import '../widgets/owner_bits.dart';
import '../widgets/property_bits.dart';
import 'listing_sheets.dart';

const _maxLength = 2000;
const _theirBubble = Color(0xFFECECF0);

/// One conversation. Ported from src/pages/messages/MessagesPage.tsx,
/// MessageThread.tsx, Composer.tsx and ConversationSide.tsx.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final userId = session.user?.id;
    final result = ref.watch(conversationRowsProvider);
    final rows = result.value;
    final row = rows?.where((r) => r.conversation.id == conversationId).firstOrNull;

    if (userId != null && row != null) return _ChatView(key: ValueKey(conversationId), row: row, userId: userId);

    return Scaffold(
      appBar: AppBar(title: const Text('Chat')),
      body: Center(
        child: SingleChildScrollView(
          child: result.hasError && rows == null
              ? ErrorState(
                  title: 'This conversation didn’t load',
                  message: 'Check your connection and try again.',
                  onRetry: () => ref.invalidate(conversationsProvider),
                )
              : rows == null
              ? const LoadingState(label: 'Loading conversation')
              : EmptyState(
                  icon: LucideIcons.messageSquareOff,
                  title: 'This conversation isn’t available',
                  description: 'It may have been removed, or it belongs to another account.',
                  action: OutlinedButton(
                    onPressed: () =>
                        context.go(session.workspace == Workspace.owner ? Routes.ownerMessages : Routes.messages),
                    child: const Text('All conversations'),
                  ),
                ),
        ),
      ),
    );
  }
}

enum _Status { loading, ready, error }

class _ChatView extends ConsumerStatefulWidget {
  const _ChatView({super.key, required this.row, required this.userId});

  final ConversationRow row;
  final String userId;

  @override
  ConsumerState<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<_ChatView> {
  final _scroll = ScrollController();
  var _messages = <Message>[];
  var _status = _Status.loading;
  String? _olderCursor;
  var _loadingOlder = false;
  String? _typingUserId;
  var _showJump = false;
  var _marking = false;
  StreamSubscription<Message>? _messageSub;
  StreamSubscription<String?>? _typingSub;

  Conversation get _conversation => widget.row.conversation;
  String get _id => _conversation.id;
  bool get _isOwner => _conversation.ownerId == widget.userId;
  bool get _blockedByMe => _conversation.blockedBy.contains(widget.userId);
  bool get _blockedByThem => _conversation.blockedBy.any((id) => id != widget.userId);
  MessageService get _service => ref.read(servicesProvider).messages;

  @override
  void initState() {
    super.initState();
    _messageSub = _service.watchMessages(_id).listen(_received);
    _typingSub = _service.watchTyping(_id).listen((id) {
      if (mounted) setState(() => _typingUserId = id == widget.userId ? null : id);
    });
    _load();
    _scroll.addListener(() {
      if (_showJump && _scroll.hasClients && _scroll.offset < 40) setState(() => _showJump = false);
    });
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    _typingSub?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Inserts or replaces by id, keeping the thread in time order.
  void _upsert(Iterable<Message> incoming) {
    final byId = {for (final m in _messages) m.id: m};
    for (final m in incoming) {
      byId[m.id] = m;
    }
    _messages = byId.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  Future<void> _load() async {
    setState(() => _status = _Status.loading);
    try {
      final page = await _service.getMessages(_id);
      if (!mounted) return;
      setState(() {
        _upsert(page.messages);
        _olderCursor = page.nextCursor;
        _status = _Status.ready;
      });
      _markRead(force: widget.row.unread > 0);
    } on Exception {
      if (mounted) setState(() => _status = _Status.error);
    }
  }

  Future<void> _loadOlder() async {
    final cursor = _olderCursor;
    if (cursor == null || _loadingOlder) return;
    setState(() => _loadingOlder = true);
    try {
      final page = await _service.getMessages(_id, cursor: cursor);
      if (!mounted) return;
      setState(() {
        _upsert(page.messages);
        _olderCursor = page.nextCursor;
      });
    } on Exception {
      if (mounted) _toast('Earlier messages didn’t load. Try again.');
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  void _received(Message message) {
    if (!mounted) return;
    final isNew = !_messages.any((m) => m.id == message.id);
    setState(() {
      _upsert([message]);
      // Follow new messages only when already near the bottom; otherwise offer a jump.
      if (isNew && message.senderId != widget.userId && _scroll.hasClients && _scroll.offset > 160) {
        _showJump = true;
      }
    });
    if (isNew && message.senderId != widget.userId) HapticFeedback.lightImpact();
    _markRead();
  }

  /// Marks the thread read while it is on screen and something new came from the other side.
  void _markRead({bool force = false}) {
    if (_marking) return;
    final unread = _messages.any(
      (m) => m.senderId != widget.userId && m.type != MessageType.system && m.readAt == null,
    );
    if (!unread && !force) return;
    _marking = true;
    _service.markRead(_id, widget.userId).catchError((Object _) {}).whenComplete(() => _marking = false);
  }

  void _jumpToLatest() {
    setState(() => _showJump = false);
    if (_scroll.hasClients) _scroll.animateTo(0, duration: AppMotion.medium, curve: AppMotion.smooth);
  }

  Future<void> _send({String? text, String? photo}) async {
    final message = await _service.sendMessage(_id, widget.userId, text: text, attachmentUrl: photo);
    if (!mounted) return;
    setState(() => _upsert([message]));
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleBlock() async {
    final name = widget.row.otherName;
    final block = !_blockedByMe;
    if (block) {
      final ok = await confirmAction(
        context,
        title: 'Block $name?',
        description:
            'They won’t be able to message you in this conversation. They aren’t told. '
            'You can unblock them any time.',
        confirmLabel: 'Block',
        destructive: true,
      );
      if (!ok || !mounted) return;
    }
    try {
      if (block) {
        await _service.block(_id, widget.userId);
      } else {
        await _service.unblock(_id, widget.userId);
      }
      if (mounted) _toast(block ? '$name is blocked.' : '$name is unblocked.');
    } on ServiceException catch (e) {
      if (mounted) _toast(e.message);
    } on Exception {
      if (mounted) _toast('That didn’t go through. Try again.');
    }
  }

  Future<void> _report() async {
    final sent = await showConversationReportSheet(
      context,
      conversationId: _id,
      otherName: widget.row.otherName,
      reporterId: widget.userId,
    );
    if (sent && mounted) _toast('Report sent. Our team will look into it. Thank you for keeping StayNear safe.');
  }

  void _showDetails(Inquiry? inquiry) {
    // Otherwise the keyboard comes back when the sheet closes.
    FocusManager.instance.primaryFocus?.unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ChatDetails(row: widget.row, inquiry: inquiry, isOwner: _isOwner),
    );
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final inquiryId = _conversation.inquiryId;
    final inquiry = inquiryId == null ? null : ref.watch(chatInquiryProvider((inquiryId, _isOwner))).value;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        titleSpacing: 0,
        shape: const Border(bottom: BorderSide(color: AppColors.line)),
        title: Semantics(
          header: true,
          label: '${row.otherName}, ${row.otherRole} at ${row.propertyName}',
          excludeSemantics: true,
          child: Row(
            children: [
              Avatar(name: row.otherName, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.otherName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '${row.otherRole} · ${row.propertyName}'.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.5,
                        color: AppColors.navy800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'About this conversation',
            icon: const Icon(LucideIcons.info),
            onPressed: () => _showDetails(inquiry),
          ),
          PopupMenuButton<String>(
            tooltip: 'Conversation options',
            onOpened: () => FocusManager.instance.primaryFocus?.unfocus(),
            icon: const Icon(LucideIcons.ellipsisVertical),
            onSelected: (action) => switch (action) {
              'listing' => context.push(Routes.property(_conversation.propertyId)),
              'renter' => context.push(Routes.renterProfile(_conversation.renterId)),
              'block' => _toggleBlock(),
              _ => _report(),
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'listing', child: _MenuLabel(LucideIcons.eye, 'View listing')),
              if (_isOwner)
                const PopupMenuItem(value: 'renter', child: _MenuLabel(LucideIcons.userRound, 'View renter profile')),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'block',
                child: _MenuLabel(
                  LucideIcons.ban,
                  _blockedByMe ? 'Unblock ${row.otherName}' : 'Block ${row.otherName}',
                ),
              ),
              const PopupMenuItem(
                value: 'report',
                child: _MenuLabel(LucideIcons.flag, 'Report conversation', color: AppColors.danger),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: _thread(context)),
                if (_showJump)
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: FilledButton.icon(
                        onPressed: _jumpToLatest,
                        style: FilledButton.styleFrom(backgroundColor: AppColors.navy800, elevation: 3),
                        icon: const Icon(LucideIcons.arrowDown, size: 16),
                        label: const Text('New messages'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_isOwner && inquiry?.status == InquiryStatus.pending && !_blockedByMe)
            _InquiryBar(inquiry: inquiry!, row: row),
          if (_blockedByMe)
            _ClosedBar(
              text: 'You blocked ${row.otherName}. They can’t message you here.',
              action: OutlinedButton(onPressed: _toggleBlock, child: const Text('Unblock')),
            )
          else if (_blockedByThem)
            const _ClosedBar(text: 'This conversation is closed. You can’t send messages here.')
          else
            _Composer(otherFirstName: row.otherFirstName, onSend: _send),
        ],
      ),
    );
  }

  Widget _thread(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_status == _Status.error) {
      return Center(
        child: SingleChildScrollView(
          child: ErrorState(
            title: 'This conversation didn’t load',
            message: 'Check your connection and try again.',
            onRetry: _load,
          ),
        ),
      );
    }
    if (_status == _Status.loading) return const LoadingState(label: 'Loading messages');

    final lastMineId = _messages
        .where((m) => m.senderId == widget.userId && m.type != MessageType.system)
        .lastOrNull
        ?.id;

    // Oldest first, then shown in a reversed list so the newest sit at the bottom.
    final items = <Widget>[
      if (!_isOwner && _olderCursor == null) const _SafetyNote(),
      if (_olderCursor != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Center(
            child: OutlinedButton(
              onPressed: _loadingOlder ? null : _loadOlder,
              child: _loadingOlder
                  ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Load earlier messages'),
            ),
          ),
        ),
      if (_messages.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
          child: Text(
            _isOwner
                ? 'Say hello. Answer their questions about the place, or suggest a time to visit.'
                : 'Say hello. Ask about the room, the house rules, or when you can visit.',
            textAlign: TextAlign.center,
            style: text.bodyMedium!.copyWith(color: AppColors.muted),
          ),
        ),
      for (final (i, m) in _messages.indexed) ...[
        if (i == 0 || formatDay(_messages[i - 1].createdAt) != formatDay(m.createdAt))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Semantics(
              header: true,
              child: Text(
                formatDay(m.createdAt).toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.6,
                  color: AppColors.muted,
                ),
              ),
            ),
          ),
        _Bubble(key: ValueKey(m.id), message: m, mine: m.senderId == widget.userId),
        if (m.id == lastMineId && m.readAt != null)
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Text(
              'Seen',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
        const SizedBox(height: 6),
      ],
      if (_typingUserId != null) _TypingDots(name: widget.row.otherFirstName),
    ];

    return ListView(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      children: items.reversed.toList(),
    );
  }
}

class _MenuLabel extends StatelessWidget {
  const _MenuLabel(this.icon, this.label, {this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: color ?? AppColors.inkSoft),
      const SizedBox(width: 12),
      Flexible(
        child: Text(label, style: TextStyle(color: color)),
      ),
    ],
  );
}

class _SafetyNote extends StatelessWidget {
  const _SafetyNote();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: AppColors.lavender, borderRadius: BorderRadius.circular(AppRadius.sm)),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(LucideIcons.shieldAlert, size: 16, color: AppColors.navy900),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Don’t send a deposit or any payment before you’ve visited the place and met the owner.',
            style: TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.navy900),
          ),
        ),
      ],
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message, required this.mine});

  final Message message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    if (message.type == MessageType.system) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          constraints: const BoxConstraints(maxWidth: 320),
          decoration: BoxDecoration(color: AppColors.page, borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(LucideIcons.info, size: 14, color: AppColors.muted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  message.text ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, height: 1.35, color: AppColors.muted),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final fg = mine ? Colors.white : AppColors.ink;
    final photo = message.attachmentUrl;
    final width = MediaQuery.sizeOf(context).width;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width * 0.8),
        child: Semantics(
          label: '${mine ? 'You' : 'They'} said: ${message.text ?? 'a photo'}, ${formatTime(message.createdAt)}',
          excludeSemantics: photo == null,
          child: Container(
            padding: EdgeInsets.fromLTRB(photo == null ? 14 : 4, photo == null ? 8 : 4, photo == null ? 14 : 4, 6),
            decoration: BoxDecoration(
              color: mine ? AppColors.navy800 : _theirBubble,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(14),
                topRight: const Radius.circular(14),
                bottomLeft: Radius.circular(mine ? 14 : 4),
                bottomRight: Radius.circular(mine ? 4 : 14),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (photo != null)
                  Semantics(
                    button: true,
                    label: mine ? 'Photo you sent. Open full size' : 'Photo they sent. Open full size',
                    child: GestureDetector(
                      onTap: () => _openPhoto(context, photo),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 240, minWidth: 160),
                          child: Image(
                            image: ResizeImage(
                              imageProvider(photo),
                              width: (width * 0.8 * MediaQuery.devicePixelRatioOf(context)).round(),
                            ),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) => const SizedBox(
                              height: 120,
                              child: Center(child: Icon(LucideIcons.imageOff, color: AppColors.muted)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if ((message.text ?? '').isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      photo == null ? 0 : 10,
                      photo == null ? 0 : 6,
                      photo == null ? 0 : 10,
                      0,
                    ),
                    child: Text(message.text!, style: TextStyle(fontSize: 15, height: 1.35, color: fg)),
                  ),
                Padding(
                  padding: EdgeInsets.only(top: 2, right: photo == null ? 0 : 8),
                  child: Text(
                    formatTime(message.createdAt),
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : AppColors.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static void _openPhoto(BuildContext context, String url) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: const Text('Photo', style: TextStyle(color: Colors.white)),
        ),
        body: InteractiveViewer(
          maxScale: 4,
          child: Center(
            child: Image(image: imageProvider(url), semanticLabel: 'Photo from the conversation, full size'),
          ),
        ),
      ),
    ),
  );
}

class _TypingDots extends StatefulWidget {
  const _TypingDots({required this.name});

  final String name;

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void initState() {
    super.initState();
    // Still dots for people who turned animations off.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !MediaQuery.disableAnimationsOf(context)) _controller.repeat();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: '${widget.name} is typing',
    excludeSemantics: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: const BoxDecoration(
              color: _theirBubble,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
                bottomRight: Radius.circular(14),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Transform.translate(
                      offset: Offset(0, -3 * _bounce((_controller.value - i * 0.15) % 1)),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: AppColors.navy700.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('${widget.name} is typing…', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      ),
    ),
  );

  static double _bounce(double t) => t < 0.3 ? Curves.easeOut.transform(t / 0.3) : (t < 0.6 ? 1 - (t - 0.3) / 0.3 : 0);
}

class _ClosedBar extends StatelessWidget {
  const _ClosedBar({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.page,
      border: Border(top: BorderSide(color: AppColors.line)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.inkSoft)),
            ),
            if (action != null) ...[const SizedBox(width: 12), action!],
          ],
        ),
      ),
    ),
  );
}

/// The owner's "Accept inquiry" bar above the message box.
class _InquiryBar extends ConsumerStatefulWidget {
  const _InquiryBar({required this.inquiry, required this.row});

  final Inquiry inquiry;
  final ConversationRow row;

  @override
  ConsumerState<_InquiryBar> createState() => _InquiryBarState();
}

class _InquiryBarState extends ConsumerState<_InquiryBar> {
  var _busy = false;

  Future<void> _decide(InquiryStatus status) async {
    final first = widget.row.otherFirstName;
    final accept = status == InquiryStatus.accepted;
    final ok = await confirmAction(
      context,
      title: accept ? 'Accept $first’s inquiry?' : 'Decline $first’s inquiry?',
      description: accept
          ? '$first is told in this chat, and you’ll see their phone number. Accepting doesn’t reserve a room.'
          : '$first is told in this chat. You can keep messaging each other.',
      confirmLabel: accept ? 'Accept' : 'Decline',
      destructive: !accept,
    );
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(servicesProvider).inquiries.setStatus(widget.inquiry.id, status);
      ref.invalidate(chatInquiryProvider);
      refreshOwnerData(ref);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(accept ? 'You accepted $first’s inquiry.' : 'Inquiry declined.')));
    } on ServiceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } on Exception {
      messenger.showSnackBar(const SnackBar(content: Text('That didn’t go through. Try again.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.row.property?.rooms.where((r) => r.id == widget.inquiry.roomId).firstOrNull;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.lavender,
        border: Border(top: BorderSide(color: AppColors.lavenderStrong)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: const TextStyle(fontSize: 13.5, height: 1.4, color: AppColors.navy900),
              children: [
                TextSpan(
                  text: widget.row.otherFirstName,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text:
                      ' sent an inquiry${room != null ? ' for ${room.name}' : ''}. '
                      'Accept it to see their phone number and arrange a visit.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _decide(InquiryStatus.declined),
                  style: OutlinedButton.styleFrom(backgroundColor: AppColors.surface),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : () => _decide(InquiryStatus.accepted),
                  child: const Text('Accept inquiry'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Message box with a photo button. Enter adds a line; the Send button sends.
class _Composer extends StatefulWidget {
  const _Composer({required this.otherFirstName, required this.onSend});

  final String otherFirstName;
  final Future<void> Function({String? text, String? photo}) onSend;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  String? _photo;
  var _sending = false;

  bool get _canSend => (_text.text.trim().isNotEmpty || _photo != null) && !_sending;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(LucideIcons.images),
              title: const Text('Choose from your photos'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 80);
      if (file != null && mounted) setState(() => _photo = file.path);
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The camera or photos couldn’t be opened. Allow StayNear to use them and try again.'),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!_canSend) return;
    setState(() => _sending = true);
    try {
      await widget.onSend(text: _text.text.trim().isEmpty ? null : _text.text.trim(), photo: _photo);
      if (!mounted) return;
      _text.clear();
      setState(() => _photo = null);
    } on ServiceException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Your message wasn’t sent. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final left = _maxLength - _text.text.length;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_photo != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 0, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Image(
                          image: ResizeImage(imageProvider(_photo!), height: 240),
                          height: 80,
                          fit: BoxFit.cover,
                          semanticLabel: 'Photo to send',
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove photo',
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: _sending ? null : () => setState(() => _photo = null),
                      ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Add a photo',
                    icon: const Icon(LucideIcons.imagePlus),
                    color: AppColors.inkSoft,
                    onPressed: _sending ? null : _pickPhoto,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _text,
                      focusNode: _focus,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: _maxLength,
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        hintText: 'Message ${widget.otherFirstName}',
                        counterText: '',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send',
                    onPressed: _canSend ? _submit : null,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.coral600,
                      disabledBackgroundColor: AppColors.line,
                      minimumSize: const Size(44, 44),
                    ),
                    icon: _sending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(LucideIcons.sendHorizontal, size: 20, color: Colors.white),
                  ),
                ],
              ),
              if (left < 200)
                Padding(
                  padding: const EdgeInsets.only(top: 4, right: 52),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        '${pluralize(left, 'character')} left',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Talking about": the listing and inquiry behind the chat, and safety tips.
class _ChatDetails extends StatelessWidget {
  const _ChatDetails({required this.row, required this.inquiry, required this.isOwner});

  final ConversationRow row;
  final Inquiry? inquiry;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final property = row.property;
    final photo = property?.primaryPhoto;
    final inquiry = this.inquiry;
    final room = property?.rooms.where((r) => r.id == inquiry?.roomId).firstOrNull;
    final tips = isOwner
        ? ['Meet renters in person and check a valid ID before signing.', 'Keep payment records and give receipts.']
        : ['Visit before paying anything.', 'Pay only after you’ve met the owner and read the contract.'];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Text('About this conversation', style: text.titleLarge),
          const SizedBox(height: 16),
          const FieldLabel('Talking about'),
          const SizedBox(height: 8),
          if (property == null)
            Text('This listing is no longer on StayNear.', style: text.bodyMedium!.copyWith(color: AppColors.muted))
          else
            Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: const BorderSide(color: AppColors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                  context.push(Routes.property(property.id));
                },
                child: Row(
                  children: [
                    if (photo != null)
                      SizedBox(width: 96, height: 104, child: PropertyImage(photo.thumb, decodeWidth: 96)),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PropertyMeta(property),
                            const SizedBox(height: 2),
                            Text(property.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                            const SizedBox(height: 2),
                            LocationLine(property),
                            const SizedBox(height: 4),
                            PriceText(property, size: PriceSize.sm),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (inquiry != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Inquiry', style: text.titleSmall)),
                      if (isOwner) OwnerInquiryBadge(inquiry.status) else _RenterBadge(inquiry.status),
                    ],
                  ),
                  if (room != null) ...[
                    const SizedBox(height: 2),
                    Text(room.name, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
                  ],
                  const SizedBox(height: 8),
                  _Detail(
                    LucideIcons.calendarDays,
                    'Move-in ${inquiry.moveInDate != null ? formatDate(inquiry.moveInDate!) : 'flexible'}',
                  ),
                  const SizedBox(height: 4),
                  _Detail(LucideIcons.usersRound, pluralize(inquiry.occupants, 'person', 'people')),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push(isOwner ? Routes.renterProfile(row.otherId) : Routes.renterInquiries);
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 36),
                      foregroundColor: AppColors.coral700,
                    ),
                    child: Text(isOwner ? 'View renter profile' : 'All my inquiries'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.lavender, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(LucideIcons.shieldCheck, size: 16, color: AppColors.navy900),
                    SizedBox(width: 6),
                    Text(
                      'Stay safe',
                      style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.navy900),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final tip in [...tips, 'Report anyone who asks you to move the chat elsewhere to pay.'])
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('•  ', style: TextStyle(color: AppColors.navy900)),
                        Expanded(
                          child: Text(tip, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.navy900)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 15, color: AppColors.muted),
      const SizedBox(width: 6),
      Expanded(
        child: Text(label, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
      ),
    ],
  );
}

class _RenterBadge extends StatelessWidget {
  const _RenterBadge(this.status);

  final InquiryStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (status) {
      InquiryStatus.pending => ('Waiting for the owner', BadgeTone.warning),
      InquiryStatus.accepted => ('Accepted', BadgeTone.success),
      InquiryStatus.declined => ('Declined', BadgeTone.neutral),
      InquiryStatus.withdrawn => ('Withdrawn', BadgeTone.neutral),
    };
    return StatusBadge(label, tone: tone);
  }
}
