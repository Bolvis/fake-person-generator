// Picks the storage for presets and settings by platform: files on desktop
// (dart:io), localStorage in the browser, where there is no file system.
export 'preset_storage_io.dart'
    if (dart.library.js_interop) 'preset_storage_web.dart';
