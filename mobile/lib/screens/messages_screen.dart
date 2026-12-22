import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/enums.dart';
import '../router/routes.dart';
import '../state/messages.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/tab_header.dart';

/// The Messages tab: everyone the person is talking to, newest first, kept live.
/// Ported from src/components/messages/ConversationList.tsx.
class MessagesScreen extends ConsumerStatefulWidget {
  const MessagesScreen({super.key});

  @override
  ConsumerState<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends ConsumerState<MessagesScreen> {
  final _search = TextEditingController();
  var _unreadOnly = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(conversationRowsProvider);
    final owner = ref.watch(sessionProvider.select((s) => s.workspace == Workspace.owner));
    final rows = result.value;

    final List<Widget> body;
    if (result.hasError && rows == null) {
      body = [
        ErrorState(
          message: 'Your conversations didn’t load. Check your connection and try again.',
          onRetry: () => ref.invalidate(conversationsProvider),
        ),
      ];
    } else if (rows == null) {
      body = const [LoadingState(label: 'Loading conversations')];
    } else {
      // A chat someone opened but never wrote in only shows while it is open.
      final started = rows.where((r) => r.conversation.lastMessage != null).toList();
      final unread = started.where((r) => r.unread > 0).length;
      final q = _search.text.trim().toLowerCase();
      final shown = started
          .where(
            (r) =>
                (!_unreadOnly || r.unread > 0) &&
                (q.isEmpty || r.otherName.toLowerCase().contains(q) || r.propertyName.toLowerCase().contains(q)),
          )
          .toList();
      final filtering = q.isNotEmpty || _unreadOnly;
      body = [
        if (started.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search by name or place',
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(LucideIcons.x, size: 18),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('All · ${started.length}'),
                  selected: !_unreadOnly,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _unreadOnly = false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Unread · $unread'),
                  selected: _unreadOnly,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _unreadOnly = true),
                ),
              ],
            ),
          ),
        ],
        if (shown.isEmpty)
          EmptyState(
            icon: LucideIcons.messageSquare,
            title: filtering ? 'No conversations match' : 'No messages yet',
            description: filtering
                ? 'Try another name, or show all conversations.'
                : owner
                ? 'When renters message you or send an inquiry, your chats appear here.'
                : 'Message an owner from any listing, or send an inquiry. Your chats appear here.',
            action: filtering
                ? OutlinedButton(
                    onPressed: () => setState(() {
                      _search.clear();
                      _unreadOnly = false;
                    }),
                    child: const Text('Show all conversations'),
                  )
                : owner
                ? null
                : FilledButton(onPressed: () => context.go(Routes.explore), child: const Text('Find a place')),
          )
        else
          for (final (i, row) in shown.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 76),
            _ConversationTile(key: ValueKey(row.conversation.id), row: row),
          ],
      ];
    }

    return Scaffold(
      appBar: const TabHeader(title: 'Messages'),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(conversationsProvider.future),
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: body),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({super.key, required this.row});

  final ConversationRow row;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final unread = row.unread > 0;
    final last = row.conversation.lastMessage;
    final when = last == null ? '' : formatRelative(row.conversation.lastMessageAt);
    return Semantics(
      button: true,
      label: [
        row.otherName,
        '${row.otherRole}, ${row.propertyName}',
        row.preview,
        when,
        if (unread) pluralize(row.unread, 'unread message'),
      ].join('. '),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.push(Routes.conversation(row.conversation.id)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avatar(name: row.otherName, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            row.otherName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall!.copyWith(fontWeight: unread ? FontWeight.w700 : FontWeight.w500),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          when,
                          style: text.bodySmall!.copyWith(
                            color: unread ? AppColors.coral700 : AppColors.muted,
                            fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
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
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            row.preview,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium!.copyWith(
                              color: unread ? AppColors.ink : AppColors.muted,
                              fontStyle: last?.type == MessageType.system ? FontStyle.italic : FontStyle.normal,
                            ),
                          ),
                        ),
                        if (unread) ...[const SizedBox(width: 8), CountBubble(row.unread)],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
