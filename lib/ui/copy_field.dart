import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import 'safety_colors.dart';

/// Copies [text] and confirms it with a short snack bar naming [label].
Future<void> copyToClipboard(
  BuildContext context,
  String label,
  String text,
) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: text));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Copied $label'),
        duration: const Duration(milliseconds: 1200),
        behavior: SnackBarBehavior.floating,
        width: 280,
      ),
    );
}

/// One labelled, selectable value with an optional safety badge and a
/// copy-to-clipboard button.
class CopyField extends StatelessWidget {
  const CopyField({
    super.key,
    required this.label,
    required this.value,
    this.labelTooltip,
    this.safety,
    this.note,
    this.copyText,
  });

  CopyField.generated({
    super.key,
    required this.label,
    required GeneratedValue generated,
  }) : value = generated.value,
       safety = generated.safety,
       note = generated.note,
       labelTooltip = null,
       copyText = null;

  final String label;

  /// The full name behind an abbreviated [label], shown on hover.
  final String? labelTooltip;
  final String value;
  final Safety? safety;

  /// Details shown in the safety badge's tooltip.
  final String? note;

  /// What is copied, if different from the displayed [value].
  final String? copyText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelText = Text(
      label,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    return Row(
      children: [
        SizedBox(
          width: 170,
          child: switch (labelTooltip) {
            final tooltip? => Tooltip(
              message: tooltip,
              child: Align(alignment: Alignment.centerLeft, child: labelText),
            ),
            null => labelText,
          },
        ),
        Expanded(
          child: SelectableText(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontFamily: 'monospace',
              fontFamilyFallback: const ['Menlo', 'Consolas', 'Courier New'],
            ),
          ),
        ),
        if (safety case final safety?) ...[
          SafetyBadge(safety: safety, note: note),
          const SizedBox(width: 4),
        ],
        _CopyButton(label: label, text: copyText ?? value),
      ],
    );
  }
}

class _CopyButton extends StatefulWidget {
  const _CopyButton({required this.label, required this.text});

  final String label;
  final String text;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await copyToClipboard(context, widget.label, widget.text);
    if (!mounted) return;
    setState(() => _copied = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Copy ${widget.label}',
      iconSize: 20,
      onPressed: _copy,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        child: _copied
            ? Icon(
                Icons.check,
                key: const ValueKey('ok'),
                color: Theme.of(context).colorScheme.primary,
              )
            : const Icon(Icons.copy_rounded, key: ValueKey('copy')),
      ),
    );
  }
}

/// A small pill that says how safe a value is; [note] explains why in a
/// tooltip.
class SafetyBadge extends StatelessWidget {
  const SafetyBadge({super.key, required this.safety, this.note});

  final Safety safety;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (label, icon) = switch (safety) {
      Safety.reserved => ('Reserved', Icons.verified_user_outlined),
      Safety.testRange => ('Test range', Icons.science_outlined),
      Safety.formatOnly => ('Format only', Icons.warning_amber_rounded),
    };
    final fg = SafetyColors.of(context).forSafety(safety);
    return Tooltip(
      message: note ?? '',
      waitDuration: const Duration(milliseconds: 300),
      constraints: const BoxConstraints(maxWidth: 360),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: fg.withValues(alpha: dark ? 0.18 : 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 12, color: fg)),
          ],
        ),
      ),
    );
  }
}
