import 'dart:math';

import '../core/checksums.dart';
import '../core/models.dart';
import '../core/random_utils.dart';

/// A real bank, so that generated IBANs look like ones it would issue.
class Bank {
  const Bank(this.name, this.templates);

  final String name;

  /// Bank-identifying prefixes of the BBAN; each `x` becomes a random digit.
  final List<String> templates;
}

/// How one country builds its IBANs.
class IbanSpec {
  const IbanSpec({
    required this.length,
    required this.banks,
    required this.buildBban,
    this.note,
  });

  final int length;
  final List<Bank> banks;

  /// Builds the BBAN from an expanded bank prefix (empty when [banks] is
  /// empty).
  final String Function(Random r, String prefix) buildBban;

  /// Country-specific caveat, appended to the IBAN's safety note.
  final String? note;
}

const _ibanNote =
    'Passes the IBAN MOD-97 check and the national check digits where they '
    'exist. The account number is random, so it could belong to a real '
    'account. Never send money to it.';

/// A generated IBAN with the bank it was built for.
class IbanResult {
  const IbanResult(this.iban, this.bankName, {this.countryNote});

  /// Compact form, no spaces.
  final String iban;
  final String? bankName;

  /// The [IbanSpec.note] of the country the IBAN was generated for.
  final String? countryNote;

  /// No range is reserved for fictional IBANs, so every IBAN is format-only.
  Safety get safety => Safety.formatOnly;

  String get note =>
      countryNote == null ? _ibanNote : '$_ibanNote\n\n$countryNote';
}

/// Generates an IBAN for [bank], or for a random bank of [spec] when null.
IbanResult generateIban(
  Random r,
  String countryCode,
  IbanSpec spec,
  Bank? bank,
) {
  final chosen = bank ?? (spec.banks.isEmpty ? null : r.pick(spec.banks));
  final prefix = chosen == null ? '' : r.fill(r.pick(chosen.templates));
  final bban = spec.buildBban(r, prefix);
  final iban = '$countryCode${ibanCheckDigits(countryCode, bban)}$bban';
  assert(iban.length == spec.length, '$countryCode IBAN length ${iban.length}');
  assert(isValidIban(iban), '$iban fails the MOD-97 check');
  return IbanResult(iban, chosen?.name, countryNote: spec.note);
}

// ---------------------------------------------------------------------------
// Country BBAN builders
// ---------------------------------------------------------------------------

/// FI: 14 digits; bank-identifying leading digits, Luhn check digit at the end.
String finnishBban(Random r, String prefix) {
  final body = prefix + r.digits(13 - prefix.length);
  return '$body${luhnCheckDigit(body)}';
}

/// SE: 3-digit bank code + 17-digit account.
String swedishBban(Random r, String prefix) => prefix + r.digits(17);

/// NO: 4-digit registry + 6 digits + MOD11 check digit.
String norwegianBban(Random r, String prefix) {
  while (true) {
    final body = '${r.between(1, 9)}${r.digits(9)}';
    final c = 11 - weightedSum(body, const [5, 4, 3, 2, 7, 6, 5, 4, 3, 2]) % 11;
    if (c == 10) continue;
    return '$body${c == 11 ? 0 : c}';
  }
}

/// EE: bank(2) + "00" + domestic account (bank code + 9 digits + 7-3-1 check).
String estonianBban(Random r, String prefix) {
  final account = prefix + r.digits(9);
  var sum = 0;
  const weights = [7, 3, 1];
  for (var i = 0; i < account.length; i++) {
    sum += int.parse(account[account.length - 1 - i]) * weights[i % 3];
  }
  return '${prefix}00$account${(10 - sum % 10) % 10}';
}

/// PL: 8-digit sort code (bank 3 + branch 4 + check) + 16-digit account.
String polishBban(Random r, String prefix) {
  final sort7 = prefix + r.digits(7 - prefix.length);
  final c = (10 - weightedSum(sort7, const [3, 9, 7, 1, 3, 9, 7]) % 10) % 10;
  return '$sort7$c${r.digits(16)}';
}

/// DE: 8-digit BLZ + 10-digit account.
String germanBban(Random r, String prefix) => prefix + r.digits(10);

/// NL: 4-letter bank code + 10-digit account (11-proof except ING).
String dutchBban(Random r, String prefix) {
  if (prefix == 'INGB') return '${prefix}000${r.between(1, 9)}${r.digits(6)}';
  while (true) {
    final first9 = '${r.between(1, 9)}${r.digits(8)}';
    final s = weightedSum(first9, const [10, 9, 8, 7, 6, 5, 4, 3, 2]) % 11;
    final last = (11 - s) % 11;
    if (last == 10) continue;
    return '$prefix$first9$last';
  }
}

/// FR: bank(5) + branch(5) + account(11) + RIB key(2).
String frenchBban(Random r, String prefix) {
  final bank = int.parse(prefix.substring(0, 5));
  final branch = int.parse(prefix.substring(5, 10));
  final account = r.digits(11);
  final rem = (89 * bank + 15 * branch + 3 * int.parse(account)) % 97;
  return '$prefix$account${pad(97 - rem, 2)}';
}

/// ES: bank(4) + branch(4) + 2 control digits + account(10).
String spanishBban(Random r, String prefix) {
  const w = [1, 2, 4, 8, 5, 10, 9, 7, 3, 6];
  int dc(String ten) {
    final v = 11 - weightedSum(ten, w) % 11;
    return v == 11 ? 0 : (v == 10 ? 1 : v);
  }

  final account = r.digits(10);
  return '$prefix${dc('00$prefix')}${dc(account)}$account';
}

/// GB: 4-letter bank code + 6-digit sort code + 8-digit account.
String ukBban(Random r, String prefix) => prefix + r.digits(8);
