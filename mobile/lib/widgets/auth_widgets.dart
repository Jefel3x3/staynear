import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../router/routes.dart';
import '../services/contracts.dart';
import '../services/services.dart';
import '../state/session.dart';
import '../theme/colors.dart';
import '../utils/validators.dart';
import 'logo.dart';

/// Where to go back to after signing in, or null if [from] isn't a safe in-app path.
/// Sign-in pages are never a destination, so people don't land back on a form.
String? safeReturnTo(String? from) {
  if (from == null || !from.startsWith('/') || from.startsWith('//')) return null;
  for (final page in [Routes.signIn, Routes.register, Routes.forgotPassword]) {
    if (from.startsWith(page)) return null;
  }
  return from;
}

/// Adds `?from=` so the next sign-in page knows where the person came from.
/// [path] may already have a query, e.g. an email link's `?code=`.
String withReturnTo(String path, String? returnTo) {
  if (returnTo == null) return path;
  final uri = Uri.parse(path);
  return uri.replace(queryParameters: {...uri.queryParameters, 'from': returnTo}).toString();
}

/// Leaves the sign-in pages once someone is signed in: back to where they were asked to
/// sign in, or else to their workspace's first tab.
///
/// Going back to a renting page (a listing they tried to save, the Saved tab) keeps them
/// in renting, even on an account that also owns; they can switch from the menu.
void leaveAuth(BuildContext context, WidgetRef ref, String? returnTo) {
  if (returnTo != null) {
    final owning = Routes.isOwnerPath(Uri.parse(returnTo).path);
    ref.read(sessionProvider.notifier).switchWorkspace(owning ? Workspace.owner : Workspace.renter);
  }
  if (returnTo != null && context.canPop()) {
    context.pop();
  } else if (returnTo != null) {
    context.go(returnTo);
  } else {
    final owner = ref.read(sessionProvider).workspace == Workspace.owner;
    context.go(owner ? Routes.ownerHome : Routes.explore);
  }
}

/// The layout every sign-in page shares: an optional logo or icon, a title, a short
/// description, the form, and a line under it ("New to StayNear? Create an account").
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.iconColor = AppColors.charcoalSoft,
    this.showLogo = false,
    required this.children,
    this.footer,
  });

  final String title;
  final String? description;

  /// A large outline icon above the title, for "Check your email" and other status pages.
  /// Use the light set (LucideIcons300), like the website's thin status icons.
  final IconData? icon;
  final Color iconColor;
  final bool showLogo;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
          children: [
            if (showLogo) ...[const Align(alignment: Alignment.centerLeft, child: Logo()), const SizedBox(height: 24)],
            if (icon != null) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Icon(icon, size: 40, color: iconColor),
              ),
              const SizedBox(height: 16),
            ],
            Semantics(header: true, child: Text(title, style: text.headlineMedium)),
            if (description != null) ...[
              const SizedBox(height: 6),
              Text(description!, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
            ],
            const SizedBox(height: 24),
            ...children,
            if (footer != null) ...[
              const SizedBox(height: 28),
              const Divider(height: 1),
              const SizedBox(height: 12),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}

/// "New to StayNear? Create an account": a question and a link, centred.
class AuthFooter extends StatelessWidget {
  const AuthFooter({super.key, this.question, required this.action, required this.onPressed});

  final String? question;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (question != null) Text(question!, style: text.bodyMedium!.copyWith(color: AppColors.inkSoft)),
        TextButton(onPressed: onPressed, child: Text(action)),
      ],
    );
  }
}

/// The main button of a form. Shows a spinner while the form is being sent.
class SubmitButton extends StatelessWidget {
  const SubmitButton({super.key, required this.label, required this.busy, required this.onPressed});

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
    child: busy
        ? Semantics(
            label: '$label, sending',
            child: const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
          )
        : Text(label),
  );
}

/// A password field with a show/hide button.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.newPassword = false,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.onChanged,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;

  /// A password being chosen, so the keyboard can offer a strong one.
  final bool newPassword;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: widget.controller,
    obscureText: !_visible,
    enableSuggestions: false,
    autocorrect: false,
    autofocus: widget.autofocus,
    keyboardType: _visible ? TextInputType.visiblePassword : TextInputType.text,
    autofillHints: [widget.newPassword ? AutofillHints.newPassword : AutofillHints.password],
    textInputAction: widget.textInputAction,
    onFieldSubmitted: widget.onSubmitted,
    onChanged: widget.onChanged,
    validator: widget.validator,
    maxLength: 72,
    buildCounter: (context, {required currentLength, required isFocused, required maxLength}) => null,
    decoration: InputDecoration(
      labelText: widget.label,
      suffixIcon: IconButton(
        onPressed: () => setState(() => _visible = !_visible),
        tooltip: _visible ? 'Hide password' : 'Show password',
        isSelected: _visible,
        icon: Icon(_visible ? LucideIcons.eyeOff : LucideIcons.eye, size: 20),
      ),
    ),
  );
}

/// The live checklist under a new-password field.
class PasswordRulesList extends StatelessWidget {
  const PasswordRulesList({super.key, required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall!;
    return Semantics(
      container: true,
      label: 'Password requirements',
      child: Wrap(
        spacing: 16,
        runSpacing: 4,
        children: [
          for (final rule in passwordRules)
            Builder(
              builder: (context) {
                final met = rule.test(value);
                final color = met ? AppColors.success : AppColors.muted;
                return Semantics(
                  label: '${rule.label}, ${met ? 'done' : 'missing'}',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.check, size: 14, color: met ? color : color.withValues(alpha: 0.35)),
                      const SizedBox(width: 4),
                      Text(rule.label, style: style.copyWith(color: color)),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// A red box for an error that isn't about one field, e.g. a wrong password.
class FormAlert extends StatelessWidget {
  const FormAlert(this.message, {super.key, this.action});

  final String message;

  /// Optional link under the message, e.g. "Send a new link".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(LucideIcons.circleAlert, size: 16, color: AppColors.danger),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message, style: text.bodyMedium!.copyWith(color: AppColors.danger)),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// DEMO ONLY. No email leaves the phone, so this shows the link the email would have
/// held. Tapping it opens the page the link leads to. Remove with the backend phase.
class DemoInbox extends ConsumerStatefulWidget {
  const DemoInbox({super.key, required this.email, required this.kind, this.refreshKey = 0, required this.onOpen});

  final String email;
  final EmailLinkKind kind;

  /// Change it to look for a newer email, e.g. after "Send the link again".
  final int refreshKey;
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<DemoInbox> createState() => _DemoInboxState();
}

class _DemoInboxState extends ConsumerState<DemoInbox> {
  late Future<String?> _link;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(DemoInbox old) {
    super.didUpdateWidget(old);
    if (old.email != widget.email || old.kind != widget.kind || old.refreshKey != widget.refreshKey) _load();
  }

  void _load() => _link = ref.read(servicesProvider).auth.getDemoEmailLink(widget.email, widget.kind);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.stone.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.fogDeep),
      ),
      child: FutureBuilder<String?>(
        future: _link,
        builder: (context, snapshot) {
          final link = snapshot.data;
          final loading = snapshot.connectionState != ConnectionState.done;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(LucideIcons.inbox, size: 16, color: AppColors.charcoal),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Demo inbox', style: text.titleSmall!.copyWith(color: AppColors.charcoalStrong)),
                    const SizedBox(height: 2),
                    Text(
                      loading
                          ? 'Checking…'
                          : link != null
                          ? 'The demo doesn’t send email. This is the link it would contain:'
                          : 'No email for this address. Demo emails only go to existing accounts.',
                      style: text.bodyMedium!.copyWith(color: AppColors.inkSoft),
                    ),
                    if (link != null) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => widget.onOpen(link),
                        icon: const Icon(LucideIcons.mailOpen, size: 18),
                        label: Text(widget.kind == EmailLinkKind.reset ? 'Choose a new password' : 'Verify my email'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
