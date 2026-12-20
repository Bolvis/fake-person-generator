import 'package:material_ui/material_ui.dart';

/// A [DropdownMenu] the user can type into to filter its entries.
///
/// Typing narrows the list to entries whose label contains the text (case
/// insensitive). Focusing the field selects its text so typing replaces it,
/// and leaving the field without picking an entry restores the label of the
/// current [value].
class FilterableDropdown<T> extends StatefulWidget {
  const FilterableDropdown({
    super.key,
    required this.label,
    required this.width,
    required this.entries,
    required this.value,
    required this.onSelected,
    this.enabled = true,
    this.menuHeight = 400,
  });

  final String label;
  final double width;
  final List<DropdownMenuEntry<T>> entries;
  final T value;
  final ValueChanged<T> onSelected;
  final bool enabled;
  final double menuHeight;

  @override
  State<FilterableDropdown<T>> createState() => _FilterableDropdownState<T>();
}

class _FilterableDropdownState<T> extends State<FilterableDropdown<T>> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  String? _labelOf(T value) {
    for (final e in widget.entries) {
      if (e.value == value) return e.label;
    }
    return null;
  }

  void _onFocusChange() {
    // Wait a frame: the tap that focused the field places the caret, and a
    // selection made from the menu updates [widget.value] on the next build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_focus.hasFocus) {
        _text.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _text.text.length,
        );
      } else {
        final label = _labelOf(widget.value);
        if (label != null && _text.text != label) {
          _text.value = TextEditingValue(
            text: label,
            selection: TextSelection.collapsed(offset: label.length),
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // A parent that fixes the width (a phone layout's full-width line)
        // overrides [FilterableDropdown.width].
        final expand = constraints.hasTightWidth;
        return DropdownMenu<T>(
          controller: _text,
          focusNode: _focus,
          label: Text(widget.label),
          width: expand ? null : widget.width,
          expandedInsets: expand ? EdgeInsets.zero : null,
          menuHeight: widget.menuHeight,
          initialSelection: widget.value,
          enabled: widget.enabled,
          requestFocusOnTap: true,
          enableFilter: true,
          dropdownMenuEntries: widget.entries,
          onSelected: (v) {
            if (v is T) widget.onSelected(v);
          },
        );
      },
    );
  }
}
