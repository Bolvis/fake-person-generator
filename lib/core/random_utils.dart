import 'dart:math';

/// Shorthands that keep the generators readable.
extension RandomX on Random {
  T pick<T>(List<T> items) => items[nextInt(items.length)];

  /// Random int in [min, max], both inclusive.
  int between(int min, int max) => min + nextInt(max - min + 1);

  /// [count] random digits; leading zeros are kept.
  String digits(int count) =>
      List.generate(count, (_) => nextInt(10).toString()).join();

  /// Replaces every `x` in [template] with a random digit.
  String fill(String template) =>
      template.split('').map((c) => c == 'x' ? '${nextInt(10)}' : c).join();
}

/// [value] with leading zeros up to [width] digits.
String pad(int value, int width) => value.toString().padLeft(width, '0');

/// Returns [n] nudged by one (within [min, max]) so that its parity is odd
/// when [odd] is true and even otherwise.
int withParity(int n, {required bool odd, required int min, required int max}) {
  if (n.isOdd == odd) return n;
  return n + 1 <= max ? n + 1 : n - 1;
}

const _translit = {
  'ä': 'a',
  'å': 'a',
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ą': 'a',
  'ö': 'o',
  'ø': 'o',
  'ó': 'o',
  'ô': 'o',
  'õ': 'o',
  'ü': 'u',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'ę': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ç': 'c',
  'ć': 'c',
  'ł': 'l',
  'ñ': 'n',
  'ń': 'n',
  'ś': 's',
  'š': 's',
  'ß': 'ss',
  'ź': 'z',
  'ż': 'z',
  'ž': 'z',
  'æ': 'ae',
};

final _asciiAlnum = RegExp(r'^[a-z0-9]+$');

/// Lowercase ASCII-only version of [input] (diacritics transliterated,
/// everything else that is not a-z/0-9 removed).
String asciiSlug(String input) {
  final buf = StringBuffer();
  for (final ch in input.toLowerCase().split('')) {
    final t = _translit[ch] ?? ch;
    if (_asciiAlnum.hasMatch(t)) buf.write(t);
  }
  return buf.toString();
}
