import 'dart:math';

import '../core/models.dart';
import '../core/random_utils.dart';

/// Builds a mobile number in international format, grouped for reading.
/// Reserved fiction ranges are used where the country has one.
typedef PhoneGenerator = GeneratedValue Function(Random r);

const _formatOnlyNote =
    'Valid mobile format only. This country has no officially reserved fiction '
    'range, so the number may belong to a real person. Do not call or text it.';

GeneratedValue _formatOnly(String v) =>
    GeneratedValue(v, Safety.formatOnly, _formatOnlyNote);

GeneratedValue finnishPhone(Random r) {
  final d = r.digits(7);
  return _formatOnly(
    '+358 ${r.pick(const ['40', '41', '44', '45', '46', '50'])} '
    '${d.substring(0, 3)} ${d.substring(3)}',
  );
}

GeneratedValue swedishPhone(Random r) => GeneratedValue(
  '+46 70 174 06 ${pad(r.between(5, 99), 2)}',
  Safety.reserved,
  'From 070-174 06 05 … 99, the mobile range the Swedish Post and Telecom '
      'Authority (PTS) reserves for use in fiction.',
);

GeneratedValue norwegianPhone(Random r) {
  final d = '${r.pick(const ['4', '9'])}${r.digits(7)}';
  return _formatOnly(
    '+47 ${d.substring(0, 3)} ${d.substring(3, 5)} ${d.substring(5)}',
  );
}

GeneratedValue estonianPhone(Random r) {
  final d = '5${r.digits(7)}';
  return _formatOnly('+372 ${d.substring(0, 4)} ${d.substring(4)}');
}

GeneratedValue polishPhone(Random r) {
  final d =
      r.pick(const [
        '50',
        '51',
        '53',
        '57',
        '60',
        '66',
        '69',
        '72',
        '73',
        '78',
        '79',
        '88',
      ]) +
      r.digits(7);
  return _formatOnly(
    '+48 ${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}',
  );
}

GeneratedValue germanPhone(Random r) {
  final prefix = r.pick(const [
    '151',
    '152',
    '157',
    '160',
    '162',
    '163',
    '170',
    '171',
    '172',
    '173',
    '174',
    '175',
    '176',
    '177',
    '178',
    '179',
  ]);
  final rest = r.digits(prefix.startsWith('15') ? 8 : 7);
  return _formatOnly('+49 $prefix $rest');
}

GeneratedValue dutchPhone(Random r) {
  final d = r.digits(8);
  return _formatOnly('+31 6 ${d.substring(0, 4)} ${d.substring(4)}');
}

GeneratedValue frenchPhone(Random r) {
  final d = r.digits(4);
  return GeneratedValue(
    '+33 6 39 98 ${d.substring(0, 2)} ${d.substring(2)}',
    Safety.reserved,
    'From 06 39 98 xx xx, a block commonly documented as set aside by the '
        'French regulator (ARCEP) for fiction.',
  );
}

GeneratedValue spanishPhone(Random r) {
  final d = '6${r.digits(8)}';
  return _formatOnly(
    '+34 ${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}',
  );
}

GeneratedValue ukPhone(Random r) => GeneratedValue(
  '+44 7700 900${r.digits(3)}',
  Safety.reserved,
  'From 07700 900000 … 900999, the mobile range Ofcom reserves for TV, '
      'film and radio drama.',
);
