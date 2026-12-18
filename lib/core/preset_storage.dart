// Picks the preset storage for the platform: a file on desktop (dart:io),
// localStorage in the browser, where there is no file system.
export 'preset_storage_io.dart'
    if (dart.library.js_interop) 'preset_storage_web.dart';
