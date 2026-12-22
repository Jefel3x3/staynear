import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../utils/format.dart';

/// Opens a form as a tall bottom sheet over the tabs, like the filters.
Future<T?> showFormSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => FractionallySizedBox(heightFactor: 0.92, child: builder(context)),
);

/// The inside of a form sheet: what it's about, a title and description, the fields,
/// and Cancel plus the main button pinned at the bottom (above the keyboard).
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    this.eyebrow,
    required this.title,
    this.description,
    required this.children,
    required this.primary,
  });

  /// The listing's name, above the title.
  final String? eyebrow;
  final String title;
  final String? description;
  final List<Widget> children;

  /// The main button, e.g. "Send inquiry".
  final Widget primary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                if (eyebrow != null)
                  Text(
                    eyebrow!,
                    style: text.labelMedium!.copyWith(color: AppColors.muted, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 2),
                Semantics(header: true, child: Text(title, style: text.headlineSmall)),
                if (description != null) ...[
                  const SizedBox(height: 4),
                  Text(description!, style: text.bodyMedium!.copyWith(color: AppColors.muted)),
                ],
                const SizedBox(height: 20),
                ...children,
              ],
            ),
          ),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.panelSolid,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 20, 12),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(foregroundColor: AppColors.inkSoft),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: primary),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle selectStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: 15, fontWeight: FontWeight.w400, color: AppColors.ink);

/// A dropdown with a floating label.
class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.helperText,
    this.errorText,
  });

  final String label;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T> onChanged;
  final String? helperText;
  final String? errorText;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    style: selectStyle(context),
    decoration: InputDecoration(
      labelText: label,
      helperText: helperText,
      helperMaxLines: 2,
      errorText: errorText,
      errorMaxLines: 2,
    ),
    items: [
      for (final (v, l) in items)
        DropdownMenuItem(
          value: v,
          child: Text(l, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => onChanged(v as T),
  );
}

/// A date picked from the calendar, from today on. Shows [emptyLabel] when unset and
/// a clear button when set.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.emptyLabel = 'Not set',
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String emptyLabel;

  static DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _pick(BuildContext context) async {
    final today = _today;
    final current = value;
    final picked = await showDatePicker(
      context: context,
      initialDate: current != null && !current.isBefore(today) ? current : today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 730)),
      helpText: label,
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final set = value != null;
    return Semantics(
      button: true,
      label: '$label, ${set ? formatDate(value!) : emptyLabel}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => _pick(context),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(
            labelText: label,
            suffixIcon: set
                ? IconButton(
                    tooltip: 'Clear $label',
                    onPressed: () => onChanged(null),
                    icon: const Icon(LucideIcons.x, size: 18),
                  )
                : const Icon(LucideIcons.calendar, size: 18),
          ),
          child: Text(
            set ? formatDate(value!) : emptyLabel,
            style: selectStyle(context).copyWith(color: set ? AppColors.ink : AppColors.muted),
          ),
        ),
      ),
    );
  }
}

/// "Withdraw this inquiry?" with Cancel and the action. Returns true if confirmed.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String description,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(description),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(foregroundColor: AppColors.inkSoft),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: destructive ? FilledButton.styleFrom(backgroundColor: AppColors.danger) : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return ok ?? false;
}
