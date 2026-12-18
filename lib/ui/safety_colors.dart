import 'package:material_ui/material_ui.dart';

import '../core/models.dart';

/// Badge colours for each [Safety] level.
///
/// The ColorScheme has no "safe", "test" or "caution" roles, so these
/// colours live in a theme extension. That way light and dark mode each get
/// a variant with enough contrast, and widgets never hard-code a colour.
@immutable
class SafetyColors extends ThemeExtension<SafetyColors> {
  const SafetyColors({
    required this.reserved,
    required this.testRange,
    required this.formatOnly,
  });

  static final light = SafetyColors(
    reserved: Colors.green.shade800,
    testRange: Colors.teal.shade800,
    formatOnly: Colors.orange.shade900,
  );

  static final dark = SafetyColors(
    reserved: Colors.green.shade200,
    testRange: Colors.teal.shade200,
    formatOnly: Colors.orange.shade200,
  );

  final Color reserved;
  final Color testRange;
  final Color formatOnly;

  /// The theme's colours, falling back to the defaults for its brightness.
  static SafetyColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<SafetyColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  Color forSafety(Safety safety) => switch (safety) {
    Safety.reserved => reserved,
    Safety.testRange => testRange,
    Safety.formatOnly => formatOnly,
  };

  @override
  SafetyColors copyWith({
    Color? reserved,
    Color? testRange,
    Color? formatOnly,
  }) => SafetyColors(
    reserved: reserved ?? this.reserved,
    testRange: testRange ?? this.testRange,
    formatOnly: formatOnly ?? this.formatOnly,
  );

  @override
  SafetyColors lerp(SafetyColors? other, double t) {
    if (other == null) return this;
    return SafetyColors(
      reserved: Color.lerp(reserved, other.reserved, t) ?? reserved,
      testRange: Color.lerp(testRange, other.testRange, t) ?? testRange,
      formatOnly: Color.lerp(formatOnly, other.formatOnly, t) ?? formatOnly,
    );
  }
}
