import 'random_utils.dart';

/// Sum of each digit times its weight, the core of most national check
/// digit schemes.
int weightedSum(String digits, List<int> weights) {
  assert(digits.length == weights.length);
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    sum += int.parse(digits[i]) * weights[i];
  }
  return sum;
}

/// Standard Luhn (mod 10) check digit for [payload].
int luhnCheckDigit(String payload) {
  var sum = 0;
  var doubleIt = true;
  for (var i = payload.length - 1; i >= 0; i--) {
    var d = int.parse(payload[i]);
    if (doubleIt) {
      d *= 2;
      if (d > 9) d -= 9;
    }
    sum += d;
    doubleIt = !doubleIt;
  }
  return (10 - sum % 10) % 10;
}

/// Remainder of an alphanumeric string mod 97, with letters A=10 … Z=35
/// (ISO 7064 MOD 97-10, as used by IBAN).
int mod97(String alnum) {
  var rem = 0;
  for (final ch in alnum.toUpperCase().split('')) {
    final code = ch.codeUnitAt(0);
    final value = code >= 65 ? (code - 55).toString() : ch;
    for (final d in value.split('')) {
      rem = (rem * 10 + int.parse(d)) % 97;
    }
  }
  return rem;
}

/// The two IBAN check digits that make the whole IBAN pass [isValidIban].
String ibanCheckDigits(String countryCode, String bban) =>
    pad(98 - mod97('$bban${countryCode}00'), 2);

/// Whether [iban] passes the MOD-97 check. Spaces are ignored.
bool isValidIban(String iban) {
  final s = iban.replaceAll(' ', '').toUpperCase();
  if (s.length < 5) return false;
  return mod97(s.substring(4) + s.substring(0, 4)) == 1;
}

/// [iban] in groups of four characters, the usual printed form.
String groupIban(String iban) {
  final s = iban.replaceAll(' ', '');
  final parts = <String>[];
  for (var i = 0; i < s.length; i += 4) {
    parts.add(s.substring(i, i + 4 > s.length ? s.length : i + 4));
  }
  return parts.join(' ');
}
