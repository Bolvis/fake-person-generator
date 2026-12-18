import 'dart:convert';

import 'models.dart';
import 'preset_storage.dart';

/// A named set of generator settings for both the person and the IBAN.
///
/// Countries are stored by ISO code and the bank by name, so presets survive
/// app updates that reorder or extend the country data.
class Preset {
  const Preset({
    required this.name,
    required this.personCountry,
    required this.gender,
    required this.minAge,
    required this.maxAge,
    required this.ibanCountry,
    this.bank,
  });

  final String name;
  final String personCountry;
  final GenderChoice gender;
  final int minAge;
  final int maxAge;
  final String ibanCountry;

  /// Bank name; null means a random bank.
  final String? bank;

  Preset copyWith({String? name}) => Preset(
    name: name ?? this.name,
    personCountry: personCountry,
    gender: gender,
    minAge: minAge,
    maxAge: maxAge,
    ibanCountry: ibanCountry,
    bank: bank,
  );

  /// Whether [other] holds the same settings (the name is ignored).
  bool sameSettings(Preset other) =>
      personCountry == other.personCountry &&
      gender == other.gender &&
      minAge == other.minAge &&
      maxAge == other.maxAge &&
      ibanCountry == other.ibanCountry &&
      bank == other.bank;

  Map<String, Object?> toJson() => {
    'name': name,
    'personCountry': personCountry,
    'gender': gender.name,
    'minAge': minAge,
    'maxAge': maxAge,
    'ibanCountry': ibanCountry,
    'bank': bank,
  };

  static Preset? fromJson(Object? json) {
    if (json is! Map) return null;
    final name = json['name'];
    final personCountry = json['personCountry'];
    final ibanCountry = json['ibanCountry'];
    final minAge = json['minAge'];
    final maxAge = json['maxAge'];
    final bank = json['bank'];
    if (name is! String ||
        personCountry is! String ||
        ibanCountry is! String ||
        minAge is! int ||
        maxAge is! int ||
        (bank != null && bank is! String)) {
      return null;
    }
    return Preset(
      name: name,
      personCountry: personCountry,
      gender: GenderChoice.values.firstWhere(
        (g) => g.name == json['gender'],
        orElse: () => GenderChoice.random,
      ),
      minAge: minAge,
      maxAge: maxAge,
      ibanCountry: ibanCountry,
      bank: bank as String?,
    );
  }
}

/// Parses the presets file format: a JSON list of presets. Entries that do
/// not parse are skipped; anything other than a list throws.
List<Preset> decodePresets(String text) {
  final list = jsonDecode(text);
  if (list is! List) throw const FormatException('expected a JSON list');
  return [for (final e in list) ?Preset.fromJson(e)];
}

String encodePresets(List<Preset> presets) =>
    const JsonEncoder.withIndent('  ')
        .convert([for (final p in presets) p.toJson()]);

/// Where presets are kept. Errors are not swallowed: callers show them.
///
/// The app uses a file on desktop and the browser's localStorage on the web
/// (see preset_storage.dart).
abstract class PresetStore {
  /// The store the app uses; replaced in tests.
  static PresetStore instance = createPlatformPresetStore();

  Future<List<Preset>> load();
  Future<void> save(List<Preset> presets);
}
