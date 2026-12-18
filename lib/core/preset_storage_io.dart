import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'presets.dart';
import 'settings.dart';

PresetStore createPlatformPresetStore() => FilePresetStore();

SettingsStore createPlatformSettingsStore() => FileSettingsStore();

/// A file in the app's Application Support folder. On macOS that is inside
/// the app's sandbox container:
/// `~/Library/Containers/<bundle id>/Data/Library/Application Support/`
/// `<bundle id>/<name>`.
Future<File> _supportFile(String name) async =>
    File('${(await getApplicationSupportDirectory()).path}/$name');

/// Writes to a temporary file first and renames it over the old one, so a
/// crash mid-write never leaves a truncated file behind.
Future<void> _writeAtomically(File file, String text) async {
  await file.parent.create(recursive: true);
  final tmp = File('${file.path}.tmp');
  await tmp.writeAsString(text, flush: true);
  await tmp.rename(file.path);
}

/// Keeps the presets in `presets.json` in the Application Support folder.
class FilePresetStore implements PresetStore {
  FilePresetStore([Future<File> Function()? locate])
    : _locate = locate ?? (() => _supportFile('presets.json'));

  final Future<File> Function() _locate;

  @override
  Future<List<Preset>> load() async {
    final file = await _locate();
    if (!await file.exists()) return [];
    return decodePresets(await file.readAsString());
  }

  @override
  Future<void> save(List<Preset> presets) async =>
      _writeAtomically(await _locate(), encodePresets(presets));
}

/// Keeps the settings in `settings.json` in the Application Support folder.
class FileSettingsStore implements SettingsStore {
  FileSettingsStore([Future<File> Function()? locate])
    : _locate = locate ?? (() => _supportFile('settings.json'));

  final Future<File> Function() _locate;

  @override
  Future<Settings> load() async {
    final file = await _locate();
    if (!await file.exists()) return const Settings();
    return decodeSettings(await file.readAsString());
  }

  @override
  Future<void> save(Settings settings) async =>
      _writeAtomically(await _locate(), encodeSettings(settings));
}
