import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'platform/video_360_fullscreen_stub.dart'
    if (dart.library.js_interop) 'web/video_360_web_fullscreen.dart'
    as browser;

/// Requests an orientation for the app window or controls browser fullscreen.
/// The OS may restrict rotation in multi-window mode.
enum Video360Orientation {
  /// Return control to the operating system.
  system([]),

  /// Request upright portrait.
  portrait([DeviceOrientation.portraitUp]),

  /// Request landscape on mobile or fullscreen on the web.
  landscape([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  const Video360Orientation(this._orientations);
  final List<DeviceOrientation> _orientations;

  /// Requests the display change. Check `MediaQuery` for the resulting layout
  /// or [webFullscreenChanges] for browser fullscreen events.
  Future<void> apply() => kIsWeb
      ? browser.applyFullscreen(this == landscape)
      : SystemChrome.setPreferredOrientations(_orientations);

  /// Whether the browser is currently displaying the app in fullscreen.
  static bool get isWebFullscreen => browser.isFullscreen;

  /// Browser fullscreen changes, including exits triggered by Escape.
  static Stream<bool> get webFullscreenChanges => browser.fullscreenChanges;
}
