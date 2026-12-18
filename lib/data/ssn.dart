import 'dart:math';

import '../core/checksums.dart';
import '../core/dates.dart';
import '../core/models.dart';
import '../core/random_utils.dart';

/// Builds a national ID number. Most formats encode the birth date and
/// gender; Germany's also encodes the first letter of [lastName].
typedef SsnGenerator = GeneratedValue Function(
  Random r,
  DateTime birth,
  Gender gender,
  String lastName,
);

const _formatOnlyNote =
    'Valid format and checksum only. No official test range exists, so it may '
    'coincide with a real person\'s number. Use for testing only.';

String _dd(DateTime b) => pad(b.day, 2);
String _mm(DateTime b) => pad(b.month, 2);
String _yy(DateTime b) => pad(b.year % 100, 2);

/// Finland – henkilötunnus (HETU): DDMMYYCNNNX.
GeneratedValue finnishHetu(Random r, DateTime b, Gender g, String _) {
  final sign = b.year >= 2000 ? 'A' : (b.year >= 1900 ? '-' : '+');
  final n = withParity(
    r.between(900, 999),
    odd: g == Gender.male,
    min: 900,
    max: 999,
  );
  final date = '${_dd(b)}${_mm(b)}${_yy(b)}';
  final idx = int.parse('$date${pad(n, 3)}') % 31;
  const chars = '0123456789ABCDEFHJKLMNPRSTUVWXY';
  return GeneratedValue(
    '$date$sign${pad(n, 3)}${chars[idx]}',
    Safety.testRange,
    'Individual number 900–999 is never assigned as a permanent identity '
        'code by DVV and is the conventional range for test data.',
  );
}

/// Sweden – personnummer: YYMMDD-NNNC (Luhn).
GeneratedValue swedishPersonnummer(Random r, DateTime b, Gender g, String _) {
  final n = withParity(
    r.between(0, 999),
    odd: g == Gender.male,
    min: 0,
    max: 999,
  );
  final payload = '${_yy(b)}${_mm(b)}${_dd(b)}${pad(n, 3)}';
  final sep = ageOn(b, DateTime.now()) >= 100 ? '+' : '-';
  final check = luhnCheckDigit(payload);
  return GeneratedValue(
    '${payload.substring(0, 6)}$sep${payload.substring(6)}$check',
    Safety.formatOnly,
    _formatOnlyNote,
  );
}

int? _mod11(String digits, List<int> weights) {
  final c = 11 - weightedSum(digits, weights) % 11;
  if (c == 11) return 0;
  if (c == 10) return null;
  return c;
}

/// Norway – synthetic fødselsnummer (Skatteetaten "Tenor" convention:
/// month + 80).
GeneratedValue norwegianSyntheticFnr(Random r, DateTime b, Gender g, String _) {
  while (true) {
    final (lo, hi) = b.year >= 2000
        ? (500, 999)
        : b.year >= 1900
        ? (0, 499)
        : (500, 749);
    final ind = withParity(
      r.between(lo, hi),
      odd: g == Gender.male,
      min: lo,
      max: hi,
    );
    final base = '${_dd(b)}${pad(b.month + 80, 2)}${_yy(b)}${pad(ind, 3)}';
    final k1 = _mod11(base, const [3, 7, 6, 1, 8, 9, 4, 5, 2]);
    if (k1 == null) continue;
    final k2 = _mod11('$base$k1', const [5, 4, 3, 2, 7, 6, 5, 4, 3, 2]);
    if (k2 == null) continue;
    return GeneratedValue(
      '$base$k1$k2',
      Safety.testRange,
      'Synthetic test number: 80 is added to the month, as in the Norwegian '
          'Tax Administration\'s test data. Never issued to a real person.',
    );
  }
}

/// Estonia – isikukood: GYYMMDDSSSC.
GeneratedValue estonianIsikukood(Random r, DateTime b, Gender g, String _) {
  final century = b.year >= 2000 ? 5 : (b.year >= 1900 ? 3 : 1);
  final first = century + (g == Gender.male ? 0 : 1);
  final base = '$first${_yy(b)}${_mm(b)}${_dd(b)}${r.digits(3)}';
  var c = weightedSum(base, const [1, 2, 3, 4, 5, 6, 7, 8, 9, 1]) % 11;
  if (c == 10) {
    c = weightedSum(base, const [3, 4, 5, 6, 7, 8, 9, 1, 2, 3]) % 11;
    if (c == 10) c = 0;
  }
  return GeneratedValue('$base$c', Safety.formatOnly, _formatOnlyNote);
}

/// Poland – PESEL: YYMMDDZZZXQ.
GeneratedValue polishPesel(Random r, DateTime b, Gender g, String _) {
  final offset = switch (b.year) {
    < 1900 => 80,
    < 2000 => 0,
    < 2100 => 20,
    _ => 40,
  };
  final sex = r.pick(
    g == Gender.male ? const [1, 3, 5, 7, 9] : const [0, 2, 4, 6, 8],
  );
  final base =
      '${_yy(b)}${pad(b.month + offset, 2)}${_dd(b)}${r.digits(3)}$sex';
  final c =
      (10 - weightedSum(base, const [1, 3, 7, 9, 1, 3, 7, 9, 1, 3]) % 10) % 10;
  return GeneratedValue('$base$c', Safety.formatOnly, _formatOnlyNote);
}

/// Germany – Rentenversicherungsnummer: BB DDMMYY L SSP.
GeneratedValue germanRvnr(Random r, DateTime b, Gender g, String lastName) {
  const areas = [
    '02',
    '03',
    '04',
    '08',
    '09',
    '10',
    '11',
    '12',
    '13',
    '14',
    '15',
    '16',
    '17',
    '18',
    '19',
    '20',
    '21',
    '23',
    '24',
    '25',
    '26',
    '28',
    '29',
    '38',
    '39',
    '40',
    '42',
    '43',
    '44',
    '45',
    '46',
    '47',
    '48',
    '49',
    '50',
    '51',
    '52',
    '53',
    '54',
    '55',
    '56',
    '57',
    '58',
    '59',
    '60',
    '61',
    '62',
    '63',
    '64',
    '65',
    '66',
    '67',
    '68',
    '69',
    '70',
    '71',
    '72',
    '73',
    '74',
    '75',
    '76',
    '77',
    '78',
    '79',
    '80',
    '81',
    '82',
    '89',
  ];
  final area = r.pick(areas);
  final slug = asciiSlug(lastName);
  final letter = slug.isEmpty ? 'X' : slug[0].toUpperCase();
  final letterPos = letter.codeUnitAt(0) - 64;
  final serial = g == Gender.male ? r.between(0, 49) : r.between(50, 99);
  final date = '${_dd(b)}${_mm(b)}${_yy(b)}';
  final digits = '$area$date${pad(letterPos, 2)}${pad(serial, 2)}';
  const weights = [2, 1, 2, 5, 7, 1, 2, 1, 2, 1, 2, 1];
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    final p = int.parse(digits[i]) * weights[i];
    sum += p ~/ 10 + p % 10;
  }
  return GeneratedValue(
    '$area $date $letter ${pad(serial, 2)}${sum % 10}',
    Safety.formatOnly,
    _formatOnlyNote,
  );
}

/// Netherlands – BSN (9 digits, "elfproef").
GeneratedValue dutchBsn(Random r, DateTime b, Gender g, String _) {
  while (true) {
    final first8 = '${r.between(1, 9)}${r.digits(7)}';
    final s = weightedSum(first8, const [9, 8, 7, 6, 5, 4, 3, 2]) % 11;
    if (s == 10) continue;
    return GeneratedValue('$first8$s', Safety.formatOnly, _formatOnlyNote);
  }
}

/// France – NIR (numéro de sécurité sociale): S YY MM DD CCC OOO KK.
GeneratedValue frenchNir(Random r, DateTime b, Gender g, String _) {
  final sex = g == Gender.male ? 1 : 2;
  var dept = r.between(1, 95);
  if (dept == 20) dept = 21; // Corsica uses 2A/2B
  final commune = pad(r.between(1, 990), 3);
  final order = pad(r.between(1, 999), 3);
  final base = '$sex${_yy(b)}${_mm(b)}${pad(dept, 2)}$commune$order';
  final key = pad(97 - int.parse(base) % 97, 2);
  return GeneratedValue(
    '$sex ${_yy(b)} ${_mm(b)} ${pad(dept, 2)} $commune $order $key',
    Safety.formatOnly,
    _formatOnlyNote,
  );
}

/// Spain – DNI: 8 digits + control letter.
GeneratedValue spanishDni(Random r, DateTime b, Gender g, String _) {
  final n = r.between(10000000, 99999999);
  const letters = 'TRWAGMYFPDXBNJZSQVHLCKE';
  return GeneratedValue(
    '$n${letters[n % 23]}',
    Safety.formatOnly,
    _formatOnlyNote,
  );
}

/// United Kingdom – National Insurance number: AB 12 34 56 C.
GeneratedValue ukNino(Random r, DateTime b, Gender g, String _) {
  const first = 'ABCEGHJKLMNOPRSTWXYZ';
  const second = 'ABCEGHJKLMNPRSTWXYZ';
  const banned = {'BG', 'GB', 'KN', 'NK', 'NT', 'TN', 'ZZ'};
  while (true) {
    final prefix =
        '${first[r.nextInt(first.length)]}'
        '${second[r.nextInt(second.length)]}';
    if (banned.contains(prefix)) continue;
    final d = r.digits(6);
    final digits =
        '${d.substring(0, 2)} ${d.substring(2, 4)} ${d.substring(4)}';
    final suffix = 'ABCD'[r.nextInt(4)];
    return GeneratedValue(
      '$prefix $digits $suffix',
      Safety.formatOnly,
      _formatOnlyNote,
    );
  }
}
