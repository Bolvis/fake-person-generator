import 'package:web/web.dart' as web;

import 'presets.dart';
import 'settings.dart';

PresetStore createPlatformPresetStore() => LocalStoragePresetStore();

SettingsStore createPlatformSettingsStore() => LocalStorageSettingsStore();

/// Keeps the presets in the browser's localStorage, in the same JSON format
/// as the desktop file. localStorage is per origin (scheme, host and port).
class LocalStoragePresetStore implements PresetStore {
  static const _key = 'fakePersonGenerator.presets';

  @override
  Future<List<Preset>> load() async {
    final text = web.window.localStorage.getItem(_key);
    return text == null ? [] : decodePresets(text);
  }

  @override
  Future<void> save(List<Preset> presets) async =>
      web.window.localStorage.setItem(_key, encodePresets(presets));
}

/// Keeps the settings in localStorage, like [LocalStoragePresetStore].
class LocalStorageSettingsStore implements SettingsStore {
  static const _key = 'fakePersonGenerator.settings';

  @override
  Future<Settings> load() async {
    final text = web.window.localStorage.getItem(_key);
    return text == null ? const Settings() : decodeSettings(text);
  }

  @override
  Future<void> save(Settings settings) async =>
      web.window.localStorage.setItem(_key, encodeSettings(settings));
}
