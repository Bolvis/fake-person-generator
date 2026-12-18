import 'dart:convert';

import 'preset_storage.dart';

/// A generated value the user can show or hide.
enum OutputField {
  fullName('Full name'),
  firstName('First name'),
  lastName('Last name'),
  birthDate('Birth date'),
  email('Email'),
  phone('Phone'),
  nationalId('National ID'),
  iban('IBAN'),
  bank('Bank');

  const OutputField(this.label);

  /// Menu label. The national ID is shown under its country's own name
  /// (PESEL, HETU, …), so this one is generic.
  final String label;

  static const person = [
    fullName,
    firstName,
    lastName,
    birthDate,
    email,
    phone,
    nationalId,
  ];
  static const ibanFields = [iban, bank];
}

/// User preferences that are not part of a preset: they change how the app
/// looks, not what it generates.
class Settings {
  const Settings({this.hiddenFields = const {}});

  final Set<OutputField> hiddenFields;

  bool isVisible(OutputField field) => !hiddenFields.contains(field);

  /// Stores fields by name, so reordering the enum keeps the settings.
  Map<String, Object?> toJson() => {
    'hiddenFields': [for (final f in hiddenFields) f.name],
  };

  /// Unknown or malformed entries are skipped: a field removed in a later
  /// version must not make the whole file unreadable.
  factory Settings.fromJson(Object? json) {
    final hidden = json is Map ? json['hiddenFields'] : null;
    if (hidden is! List) return const Settings();
    return Settings(
      hiddenFields: {
        for (final name in hidden)
          ?OutputField.values.where((f) => f.name == name).firstOrNull,
      },
    );
  }
}

/// Parses the settings file format. Text that is not JSON throws.
Settings decodeSettings(String text) => Settings.fromJson(jsonDecode(text));

String encodeSettings(Settings settings) =>
    const JsonEncoder.withIndent('  ').convert(settings.toJson());

/// Where settings are kept. Errors are not swallowed: callers show them.
///
/// Like presets, a file on desktop and localStorage on the web.
abstract class SettingsStore {
  /// The store the app uses; replaced in tests.
  static SettingsStore instance = createPlatformSettingsStore();

  Future<Settings> load();
  Future<void> save(Settings settings);
}
