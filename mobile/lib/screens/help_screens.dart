import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../content/faq.dart';
import '../models/enums.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart' show FormAlert, SubmitButton;
import '../widgets/form_bits.dart';

/* ---------- About ---------- */

const _renterPoints = [
  (
    LucideIcons.search,
    'Search near what matters',
    'Look up places by city, barangay, school or workplace, and set a radius.',
  ),
  (
    LucideIcons.messageSquareText,
    'Talk before you commit',
    'Send an inquiry with your move-in date, then chat with the owner directly.',
  ),
  (
    LucideIcons.badgeCheck,
    'See who’s verified',
    'Owners can prove their identity and ownership. Their listings show a badge.',
  ),
];

const _ownerPoints = [
  (
    LucideIcons.house,
    'One place for every room',
    'Set prices, capacity and status per room, so renters only see what’s free.',
  ),
  (
    LucideIcons.messageSquareText,
    'Inquiries with context',
    'Each inquiry comes with the renter’s occupation, school or workplace and budget.',
  ),
  (LucideIcons.shieldCheck, 'Reviewed listings', 'Every listing is checked by our team before it goes live.'),
];

const _safetyTips = [
  'Visit the place, or ask for a video call, before you pay anything.',
  'Pay the deposit only after you’ve seen the room and the contract.',
  'Keep the conversation in StayNear chat so there is a record.',
  'Be careful with prices far below others nearby.',
];

/// What StayNear is, for renters and owners. Ported from src/pages/public/AboutPage.tsx.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  /// Owners go straight to a new listing; everyone else to "List your property".
  void _listPlace(BuildContext context, WidgetRef ref) {
    final session = ref.read(sessionProvider);
    if (!session.canOwn) {
      context.push(Routes.listYourProperty);
      return;
    }
    final router = GoRouter.of(context);
    ref.read(sessionProvider.notifier).switchWorkspace(Workspace.owner);
    router
      ..go(Routes.ownerHome)
      ..push(Routes.ownerNewProperty);
  }

  void _search(BuildContext context, WidgetRef ref) {
    ref.read(sessionProvider.notifier).switchWorkspace(Workspace.renter);
    context.go(Routes.explore);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Find a room without scrolling a hundred posts.',
                  style: text.headlineMedium!.copyWith(color: AppColors.charcoalStrong, height: 1.2),
                ),
                const SizedBox(height: 12),
                Text(
                  'StayNear puts apartments, boarding houses, dorms and bedspaces across the Philippines in one place, '
                  'with monthly prices, real availability and a direct line to the owner.',
                  style: text.bodyLarge!.copyWith(color: AppColors.inkSoft, height: 1.5),
                ),
              ],
            ),
          ),
          Container(
            color: AppColors.page,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Heading('For renters'),
                for (final p in _renterPoints) _Point(p),
                const SizedBox(height: 8),
                FilledButton(onPressed: () => _search(context, ref), child: const Text('Start searching')),
                const SizedBox(height: 32),
                _Heading('For owners'),
                for (final p in _ownerPoints) _Point(p),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => _listPlace(context, ref),
                  style: FilledButton.styleFrom(backgroundColor: AppColors.charcoal),
                  child: const Text('List your place'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Heading('Staying safe', bottom: 6),
                Text(
                  'StayNear doesn’t handle payments. These habits protect you when you deal with an owner.',
                  style: text.bodyMedium!.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                for (final tip in _safetyTips)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.line),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Text(tip, style: text.bodyMedium!.copyWith(color: AppColors.inkSoft)),
                  ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(LucideIcons.flag, size: 16, color: AppColors.muted),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Something looks wrong? Use “Report this listing” on any listing, or contact us.',
                        style: text.bodyMedium!.copyWith(color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => context.push(Routes.contact),
                  icon: const Icon(LucideIcons.mail, size: 18),
                  label: const Text('Contact us'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.bottom = 16});

  final String text;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: bottom),
    child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
  );
}

class _Point extends StatelessWidget {
  const _Point(this.point);

  final (IconData, String, String) point;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (icon, title, body) = point;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppColors.stone, shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: AppColors.charcoal),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(body, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ---------- Questions and answers ---------- */

/// Ported from src/pages/public/FaqPage.tsx. Topic chips jump to their section.
class FaqScreen extends StatefulWidget {
  const FaqScreen({super.key});

  @override
  State<FaqScreen> createState() => _FaqScreenState();
}

class _FaqScreenState extends State<FaqScreen> {
  final _keys = [for (final _ in faq) GlobalKey()];

  void _jump(int i) {
    final target = _keys[i].currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(target, duration: AppMotion.medium, curve: AppMotion.smooth);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Questions & answers')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How renting and listing work on StayNear, and how to stay safe.',
              style: text.bodyMedium!.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, group) in faq.indexed) ActionChip(label: Text(group.title), onPressed: () => _jump(i)),
              ],
            ),
            for (final (i, group) in faq.indexed) ...[
              const SizedBox(height: 28),
              Semantics(
                key: _keys[i],
                header: true,
                child: Text(group.title, style: text.titleMedium),
              ),
              const SizedBox(height: 10),
              Material(
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  side: const BorderSide(color: AppColors.line),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (j, item) in group.items.indexed) ...[
                      if (j > 0) const Divider(height: 1),
                      ExpansionTile(
                        title: Text(item.question, style: text.titleSmall),
                        shape: const Border(),
                        collapsedShape: const Border(),
                        iconColor: AppColors.muted,
                        collapsedIconColor: AppColors.muted,
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          for (final (k, paragraph) in item.answer.indexed)
                            Padding(
                              padding: EdgeInsets.only(top: k == 0 ? 0 : 8),
                              child: Text(
                                paragraph,
                                style: text.bodyMedium!.copyWith(color: AppColors.inkSoft, height: 1.5),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppColors.stone, borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(LucideIcons.messageCircleQuestion, size: 30, color: AppColors.charcoal),
                  const SizedBox(height: 10),
                  Text('Didn’t find your answer?', style: text.titleMedium!.copyWith(color: AppColors.charcoalStrong)),
                  const SizedBox(height: 4),
                  Text(
                    'Send us a message and we’ll get back to you.',
                    style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => context.push(Routes.contact),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.charcoal),
                    child: const Text('Contact us'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ---------- Contact ---------- */

/// A message to the StayNear team. Ported from src/pages/public/ContactPage.tsx.
class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key});

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: ref.read(sessionProvider).user?.fullName ?? '');
  late final _email = TextEditingController(text: ref.read(sessionProvider).user?.email ?? '');
  final _message = TextEditingController();
  var _topic = SupportTopic.general;
  var _autovalidate = AutovalidateMode.disabled;
  var _busy = false;
  String? _error;

  /// The reference once the message is sent.
  String? _sent;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final reference = await ref
          .read(servicesProvider)
          .support
          .sendContactMessage(
            name: _name.text.trim(),
            email: _email.text.trim(),
            topic: _topic,
            message: _message.text.trim(),
          );
      if (!mounted) return;
      _message.clear();
      setState(() {
        _sent = reference;
        _autovalidate = AutovalidateMode.disabled;
      });
    } on ServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Your message wasn’t sent. Try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sent = _sent;
    return Scaffold(
      appBar: AppBar(title: const Text('Contact us')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Text('Talk to the StayNear team', style: text.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Questions about a listing, your account or listing your property. For a problem with a specific listing, '
            'the fastest way is “Report this listing” on its page.',
            style: text.bodyMedium!.copyWith(color: AppColors.inkSoft, height: 1.5),
          ),
          const SizedBox(height: 16),
          const _InfoLine(LucideIcons.clock, 'We reply within one working day.'),
          const SizedBox(height: 4),
          Row(
            children: [
              const Expanded(child: _InfoLine(LucideIcons.circleHelp, 'Many answers are already in Questions.')),
              TextButton(
                onPressed: () => context.push(Routes.faq),
                style: TextButton.styleFrom(foregroundColor: AppColors.charcoal),
                child: const Text('Open'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (sent != null)
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(LucideIcons.circleCheck, size: 40, color: AppColors.success),
                    const SizedBox(height: 12),
                    Text('Message received', style: text.titleLarge),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
                        children: [
                          const TextSpan(text: 'Your reference is '),
                          TextSpan(
                            text: sent,
                            style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink),
                          ),
                          const TextSpan(text: '. This is a demo, so the message wasn’t sent to anyone.'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => setState(() => _sent = null),
                      child: const Text('Send another message'),
                    ),
                  ],
                ),
              ),
            )
          else
            Form(
              key: _form,
              autovalidateMode: _autovalidate,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    textInputAction: TextInputAction.next,
                    validator: validateContactName,
                    decoration: const InputDecoration(labelText: 'Your name'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    validator: validateEmail,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 16),
                  SelectField<SupportTopic>(
                    label: 'Topic',
                    value: _topic,
                    items: [for (final t in SupportTopic.values) (t, t.label)],
                    onChanged: (t) => setState(() => _topic = t),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _message,
                    minLines: 5,
                    maxLines: 10,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    validator: validateContactMessage,
                    decoration: const InputDecoration(labelText: 'Message', alignLabelWithHint: true),
                  ),
                  if (_error != null) ...[const SizedBox(height: 8), FormAlert(_error!)],
                  const SizedBox(height: 16),
                  SubmitButton(label: 'Send message', busy: _busy, onPressed: _submit),
                  const SizedBox(height: 10),
                  Text(
                    'Demo: messages aren’t sent anywhere.',
                    textAlign: TextAlign.center,
                    style: text.bodySmall!.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 16, color: AppColors.charcoalSoft),
      const SizedBox(width: 10),
      Expanded(
        child: Text(label, style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
      ),
    ],
  );
}
