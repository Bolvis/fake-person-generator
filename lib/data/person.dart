import 'dart:math';

import '../core/models.dart';
import '../core/random_utils.dart';
import 'countries.dart';

/// One generated identity. Email, phone and ID number carry their safety
/// badge, because how safe they are depends on the country.
class Person {
  const Person({
    required this.firstName,
    required this.lastName,
    required this.gender,
    required this.birthDate,
    required this.email,
    required this.phone,
    required this.ssn,
  });

  final String firstName;
  final String lastName;
  final Gender gender;
  final DateTime birthDate;
  final GeneratedValue email;
  final GeneratedValue phone;
  final GeneratedValue ssn;

  String get fullName => '$firstName $lastName';
}

/// Uniformly random birth date for someone aged [minAge]..[maxAge] on [today].
DateTime randomBirthDate(Random r, int minAge, int maxAge, DateTime today) {
  final latest = DateTime.utc(today.year - minAge, today.month, today.day);
  final earliest = DateTime.utc(
    today.year - maxAge - 1,
    today.month,
    today.day,
  ).add(const Duration(days: 1));
  final span = latest.difference(earliest).inDays;
  final d = earliest.add(Duration(days: r.nextInt(span + 1)));
  return DateTime(d.year, d.month, d.day);
}

/// An email address on a domain reserved by RFC 2606, so it can never reach
/// a real inbox.
GeneratedValue safeEmail(Random r, String first, String last) {
  final f = asciiSlug(first);
  final l = asciiSlug(last);
  final local = r.pick([
    '$f.$l',
    '$f$l',
    '${f[0]}.$l',
    '${f}_$l',
    '$f.$l${r.between(1, 99)}',
    '$l.$f',
  ]);
  final domain = r.pick(const ['example.com', 'example.net', 'example.org']);
  return GeneratedValue(
    '$local@$domain',
    Safety.reserved,
    'Uses a domain reserved for documentation by RFC 2606, so mail to it '
        'can never reach a real inbox.',
  );
}

/// Generates a person from [c]'s name lists and ID rules. [today] can be
/// fixed so that tests are repeatable.
Person generatePerson(
  Random r,
  CountryProfile c, {
  required GenderChoice genderChoice,
  required int minAge,
  required int maxAge,
  DateTime? today,
}) {
  final now = today ?? DateTime.now();
  final gender = switch (genderChoice) {
    GenderChoice.male => Gender.male,
    GenderChoice.female => Gender.female,
    GenderChoice.random => r.nextBool() ? Gender.male : Gender.female,
  };
  final first = r.pick(
    gender == Gender.male ? c.maleFirstNames : c.femaleFirstNames,
  );
  String surname() {
    final s = r.pick(c.lastNames);
    return c.feminineSurname?.call(s, gender) ?? s;
  }

  final primarySurname = surname();
  var last = primarySurname;
  if (c.doubleSurname) {
    var second = surname();
    while (second == primarySurname) {
      second = surname();
    }
    last = '$primarySurname $second';
  }
  final birth = randomBirthDate(r, minAge, maxAge, now);
  return Person(
    firstName: first,
    lastName: last,
    gender: gender,
    birthDate: birth,
    email: safeEmail(r, first, primarySurname),
    phone: c.phone(r),
    ssn: c.ssn(r, birth, gender, primarySurname),
  );
}
