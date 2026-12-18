import 'package:web/web.dart' as web;

import 'presets.dart';

PresetStore createPlatformPresetStore() => LocalStoragePresetStore();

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
