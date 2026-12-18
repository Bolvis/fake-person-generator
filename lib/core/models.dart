enum Gender { male, female }

enum GenderChoice { random, male, female }

/// How safe a generated value is to use as test data.
enum Safety {
  /// From a range officially reserved for fiction/examples, so it never
  /// belongs to anyone.
  reserved,

  /// From a range reserved for test identities.
  testRange,

  /// Only structurally valid (format + checksum); could coincide with a real
  /// value.
  formatOnly,
}

/// A generated value that carries its [safety], so the UI can never show
/// one without its badge.
class GeneratedValue {
  const GeneratedValue(this.value, this.safety, this.note);

  final String value;
  final Safety safety;

  /// Short explanation shown as a tooltip.
  final String note;
}
