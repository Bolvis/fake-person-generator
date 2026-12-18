import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'presets.dart';

PresetStore createPlatformPresetStore() => FilePresetStore();

/// Keeps the presets in `presets.json` in the app's Application Support
/// folder. On macOS that is inside the app's sandbox container:
/// `~/Library/Containers/<bundle id>/Data/Library/Application Support/`
/// `<bundle id>/presets.json`.
class FilePresetStore implements PresetStore {
  FilePresetStore([Future<File> Function()? locate])
    : _locate = locate ?? _defaultLocation;

  final Future<File> Function() _locate;

  static Future<File> _defaultLocation() async =>
      File('${(await getApplicationSupportDirectory()).path}/presets.json');

  @override
  Future<List<Preset>> load() async {
    final file = await _locate();
    if (!await file.exists()) return [];
    return decodePresets(await file.readAsString());
  }

  /// Writes to a temporary file first and renames it over the old one, so a
  /// crash mid-write never leaves a truncated file behind.
  @override
  Future<void> save(List<Preset> presets) async {
    final file = await _locate();
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(encodePresets(presets), flush: true);
    await tmp.rename(file.path);
  }
}
