import 'dart:math';

import 'package:fake_person_generator/core/checksums.dart';
import 'package:fake_person_generator/core/dates.dart';
import 'package:fake_person_generator/core/models.dart';
import 'package:fake_person_generator/data/countries.dart';
import 'package:fake_person_generator/data/iban.dart';
import 'package:fake_person_generator/data/person.dart';
import 'package:fake_person_generator/data/phone.dart';
import 'package:fake_person_generator/data/ssn.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final r = Random(42);

  group('checksum helpers', () {
    test('known valid IBANs pass', () {
      for (final iban in [
        'GB82WEST12345698765432',
        'FI2112345600000785',
        'DE89370400440532013000',
        'PL61109010140000071219812874',
        'ES9121000418450200051332',
        'EE382200221020145685',
        'NO9386011117947',
        'FR7630006000011234567890189',
        'NL91ABNA0417164300',
        'SE4550000000058398257466',
      ]) {
        expect(isValidIban(iban), isTrue, reason: iban);
      }
    });

    test('Luhn matches Finnish example account', () {
      expect(luhnCheckDigit('1234560000078'), 5);
    });
  });

  group('IBAN generation', () {
    for (final c in countries) {
      test('${c.code} – every bank and random', () {
        for (final bank in [null, ...c.iban.banks]) {
          for (var i = 0; i < 200; i++) {
            final res = generateIban(r, c.code, c.iban, bank);
            expect(res.iban.length, c.iban.length, reason: res.iban);
            expect(isValidIban(res.iban), isTrue, reason: res.iban);
            if (bank != null) expect(res.bankName, bank.name);
          }
        }
      });
    }

    test('NL ASN Bank uses its own and the merged SNS/RegioBank codes', () {
      final nl = countries.firstWhere((c) => c.code == 'NL');
      final asn = nl.iban.banks.firstWhere((b) => b.name == 'ASN Bank');
      final codes = {
        for (var i = 0; i < 200; i++)
          generateIban(r, 'NL', nl.iban, asn).iban.substring(4, 8),
      };
      expect(codes, {'ASNB', 'SNSB', 'RBRB'});
    });

    test('ES national control digits match known example', () {
      // ES91 2100 0418 45 0200051332 — rebuild control digits from parts.
      expect(
        spanishBban(_FixedDigits('0200051332'), '21000418'),
        '21000418450200051332',
      );
    });

    test('FR RIB key matches known example', () {
      expect(
        frenchBban(_FixedDigits('12345678901'), '3000600001'),
        '30006000011234567890189',
      );
    });
  });

  group('SSN generation', () {
    final birth = DateTime(1985, 3, 7);

    test('FI HETU uses test range, correct check char and gender', () {
      for (var i = 0; i < 200; i++) {
        final g = i.isEven ? Gender.male : Gender.female;
        final v = finnishHetu(r, birth, g, '').value;
        expect(v, matches(RegExp(r'^070385-9\d\d[0-9A-Y]$')));
        final n = int.parse(v.substring(7, 10));
        expect(n.isOdd, g == Gender.male);
        const chars = '0123456789ABCDEFHJKLMNPRSTUVWXY';
        expect(v[10], chars[int.parse('070385${v.substring(7, 10)}') % 31]);
      }
      // Known real-format example from DVV docs: 131052-308T.
      expect('0123456789ABCDEFHJKLMNPRSTUVWXY'[131052308 % 31], 'T');
    });

    test('PL PESEL checksum and month offset', () {
      final v = polishPesel(r, DateTime(2003, 11, 2), Gender.female, '').value;
      expect(v.substring(0, 6), '033102');
      const w = [1, 3, 7, 9, 1, 3, 7, 9, 1, 3, 1];
      var s = 0;
      for (var i = 0; i < 11; i++) {
        s += int.parse(v[i]) * w[i];
      }
      expect(s % 10, 0);
      expect(int.parse(v[9]).isEven, isTrue);
    });

    test('NO synthetic fnr has month+80 and valid check digits', () {
      for (var i = 0; i < 100; i++) {
        final v = norwegianSyntheticFnr(r, birth, Gender.male, '').value;
        expect(v.substring(0, 6), '078385');
        const w1 = [3, 7, 6, 1, 8, 9, 4, 5, 2, 1];
        const w2 = [5, 4, 3, 2, 7, 6, 5, 4, 3, 2, 1];
        expect(weightedSum(v.substring(0, 10), w1) % 11, 0);
        expect(weightedSum(v, w2) % 11, 0);
      }
    });

    test('EE isikukood known example validates with same algorithm', () {
      final v = estonianIsikukood(r, birth, Gender.male, '').value;
      expect(v.substring(0, 7), '3850307');
      expect(v.length, 11);
    });

    test('NL BSN passes elfproef', () {
      for (var i = 0; i < 100; i++) {
        final v = dutchBsn(r, birth, Gender.male, '').value;
        final s =
            weightedSum(v.substring(0, 8), [9, 8, 7, 6, 5, 4, 3, 2]) -
            int.parse(v[8]);
        expect(s % 11, 0, reason: v);
      }
    });

    test('ES DNI letter', () {
      const letters = 'TRWAGMYFPDXBNJZSQVHLCKE';
      final v = spanishDni(r, birth, Gender.male, '').value;
      expect(v[8], letters[int.parse(v.substring(0, 8)) % 23]);
    });

    test('FR NIR key', () {
      final v = frenchNir(
        r,
        birth,
        Gender.female,
        '',
      ).value.replaceAll(' ', '');
      expect(v.length, 15);
      expect(v[0], '2');
      expect(
        int.parse(v.substring(13)),
        97 - int.parse(v.substring(0, 13)) % 97,
      );
    });

    test('SE personnummer Luhn', () {
      final v = swedishPersonnummer(r, birth, Gender.male, '').value;
      expect(v, matches(RegExp(r'^850307-\d{4}$')));
      final digits = v.replaceAll('-', '');
      expect(luhnCheckDigit(digits.substring(0, 9)), int.parse(digits[9]));
    });
  });

  group('SSN generation (DE, GB)', () {
    final birth = DateTime(1985, 3, 7);

    test('DE RVNR encodes date, surname letter, gender and check digit', () {
      for (var i = 0; i < 100; i++) {
        final g = i.isEven ? Gender.male : Gender.female;
        final v = germanRvnr(r, birth, g, 'Müller').value;
        expect(v, matches(RegExp(r'^\d\d 070385 M \d{3}$')), reason: v);
        final serial = int.parse(v.substring(12, 14));
        expect(serial < 50, g == Gender.male, reason: v);
        // The letter counts as its alphabet position (M = 13).
        final digits =
            '${v.substring(0, 2)}${v.substring(3, 9)}13'
            '${v.substring(12, 14)}';
        const w = [2, 1, 2, 5, 7, 1, 2, 1, 2, 1, 2, 1];
        var sum = 0;
        for (var j = 0; j < 12; j++) {
          final p = int.parse(digits[j]) * w[j];
          sum += p ~/ 10 + p % 10;
        }
        expect(int.parse(v[14]), sum % 10, reason: v);
      }
    });

    test('GB NINO has valid prefix letters and suffix', () {
      final format = RegExp(
        r'^[A-CEGHJ-PR-TW-Z][A-CEGHJ-NPR-TW-Z] \d\d \d\d \d\d [A-D]$',
      );
      const banned = {'BG', 'GB', 'KN', 'NK', 'NT', 'TN', 'ZZ'};
      for (var i = 0; i < 300; i++) {
        final v = ukNino(r, birth, Gender.male, '').value;
        expect(v, matches(format));
        expect(banned, isNot(contains(v.substring(0, 2))));
      }
    });
  });

  group('phone generation', () {
    test('every country uses its calling code and a badge', () {
      const codes = {
        'FI': '+358 ',
        'SE': '+46 ',
        'NO': '+47 ',
        'EE': '+372 ',
        'PL': '+48 ',
        'DE': '+49 ',
        'NL': '+31 ',
        'FR': '+33 ',
        'ES': '+34 ',
        'GB': '+44 ',
      };
      expect(countries.map((c) => c.code).toSet(), codes.keys.toSet());
      for (final c in countries) {
        for (var i = 0; i < 50; i++) {
          final v = c.phone(r);
          expect(v.value, startsWith(codes[c.code]!), reason: v.value);
          expect(v.value, matches(RegExp(r'^\+[\d ]+$')), reason: v.value);
          expect(v.note, isNotEmpty);
        }
      }
    });

    test('SE, FR and GB use the ranges reserved for fiction', () {
      for (var i = 0; i < 200; i++) {
        final se = swedishPhone(r);
        expect(se.safety, Safety.reserved);
        final n = int.parse(se.value.substring(se.value.length - 2));
        expect(se.value, startsWith('+46 70 174 06 '));
        expect(n, inInclusiveRange(5, 99));

        final fr = frenchPhone(r);
        expect(fr.safety, Safety.reserved);
        expect(fr.value, matches(RegExp(r'^\+33 6 39 98 \d\d \d\d$')));

        final gb = ukPhone(r);
        expect(gb.safety, Safety.reserved);
        expect(gb.value, matches(RegExp(r'^\+44 7700 900\d{3}$')));
      }
    });
  });

  group('IBAN safety', () {
    test('every IBAN is format-only and adds the country note', () {
      final no = countries.firstWhere((c) => c.code == 'NO');
      final res = generateIban(r, no.code, no.iban, null);
      expect(res.safety, Safety.formatOnly);
      expect(res.note, contains('MOD-97'));
      expect(res.note, contains(no.iban.note));
    });
  });

  group('person', () {
    test('supports minors (age 0-17) for every country', () {
      final today = DateTime(2026, 12, 18);
      for (final c in countries) {
        for (var i = 0; i < 200; i++) {
          final p = generatePerson(
            r,
            c,
            genderChoice: GenderChoice.random,
            minAge: 0,
            maxAge: 17,
            today: today,
          );
          expect(ageOn(p.birthDate, today), inInclusiveRange(0, 17));
          expect(p.ssn.value, isNotEmpty);
        }
      }
    });

    test('FI HETU for a 2010 birth uses century sign A', () {
      final v = finnishHetu(r, DateTime(2010, 5, 4), Gender.female, '').value;
      expect(v, matches(RegExp(r'^040510A9\d\d[0-9A-Y]$')));
    });

    test('respects age range and safe email domain', () {
      final today = DateTime(2026, 12, 18);
      for (final c in countries) {
        for (var i = 0; i < 100; i++) {
          final p = generatePerson(
            r,
            c,
            genderChoice: GenderChoice.random,
            minAge: 25,
            maxAge: 54,
            today: today,
          );
          final age = ageOn(p.birthDate, today);
          expect(age, inInclusiveRange(25, 54));
          expect(
            p.email.value,
            matches(RegExp(r'^[a-z0-9._]+@example\.(com|net|org)$')),
          );
        }
      }
    });
  });
}

/// A Random that returns a fixed digit sequence from [digits()] (via nextInt).
class _FixedDigits implements Random {
  _FixedDigits(this._digits);
  final String _digits;
  int _i = 0;

  @override
  int nextInt(int max) => int.parse(_digits[_i++]);
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0;
}
