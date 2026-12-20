import 'package:material_ui/material_ui.dart';

import '../core/presets.dart';

enum PresetAction { update, rename, delete }

/// A row of saved presets. Clicking a chip applies it; right-clicking (or the
/// chip's menu on long press) offers update, rename and delete. The chip whose
/// settings match the current ones is shown as selected.
class PresetBar extends StatelessWidget {
  const PresetBar({
    super.key,
    required this.presets,
    required this.activeIndex,
    required this.describe,
    required this.onApply,
    required this.onSaveNew,
    required this.onAction,
  });

  final List<Preset> presets;

  /// Index of the preset matching the current settings, or null.
  final int? activeIndex;

  /// One-line summary of a preset's settings, shown as a tooltip.
  final String Function(Preset) describe;

  final ValueChanged<int> onApply;
  final VoidCallback onSaveNew;
  final void Function(int index, PresetAction action) onAction;

  Future<void> _showMenu(BuildContext context, int index, Offset at) async {
    final action = await showMenu<PresetAction>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy, at.dx, at.dy),
      items: const [
        PopupMenuItem(
          value: PresetAction.update,
          child: ListTile(
            leading: Icon(Icons.save_as_outlined),
            title: Text('Update to current settings'),
          ),
        ),
        PopupMenuItem(
          value: PresetAction.rename,
          child: ListTile(
            leading: Icon(Icons.edit_outlined),
            title: Text('Rename…'),
          ),
        ),
        PopupMenuItem(
          value: PresetAction.delete,
          child: ListTile(
            leading: Icon(Icons.delete_outline),
            title: Text('Delete'),
          ),
        ),
      ],
    );
    if (action != null) onAction(index, action);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Presets', style: theme.textTheme.titleSmall),
        const SizedBox(width: 4),
        for (var i = 0; i < presets.length; i++)
          _PresetChip(
            name: presets[i].name,
            description: describe(presets[i]),
            shortcut: i < 9 ? '⌘/Ctrl+${i + 1}' : null,
            selected: i == activeIndex,
            onApply: () => onApply(i),
            onMenu: (chipContext, at) => _showMenu(chipContext, i, at),
          ),
        Tooltip(
          message: 'Save the current settings as a preset',
          child: ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('Save preset'),
            onPressed: onSaveNew,
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.name,
    required this.description,
    required this.shortcut,
    required this.selected,
    required this.onApply,
    required this.onMenu,
  });

  final String name;
  final String description;
  final String? shortcut;
  final bool selected;
  final VoidCallback onApply;

  /// Opens the update/rename/delete menu at a global position.
  final void Function(BuildContext context, Offset at) onMenu;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: [
        description,
        ?shortcut,
        'Right-click to update, rename or delete',
      ].join('\n'),
      child: GestureDetector(
        onSecondaryTapDown: (d) => onMenu(context, d.globalPosition),
        onLongPressStart: (d) => onMenu(context, d.globalPosition),
        child: ChoiceChip(
          // The check mark would widen the chip and reflow the presets
          // after it; the fill colour already marks the selection.
          showCheckmark: false,
          label: Text(name),
          selected: selected,
          onSelected: (_) => onApply(),
        ),
      ),
    );
  }
}

/// Asks for a preset name. Returns the trimmed name, or null when cancelled.
Future<String?> askPresetName(
  BuildContext context, {
  required String title,
  required String initial,
  required String confirmLabel,
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _NameDialog(title: title, initial: initial, confirmLabel: confirmLabel),
);

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.initial,
    required this.confirmLabel,
  });

  final String title;
  final String initial;
  final String confirmLabel;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.initial.length,
    );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 320,
        child: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
