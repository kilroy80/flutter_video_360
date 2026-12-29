import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'platform/video_360_fullscreen_stub.dart'
    if (dart.library.js_interop) 'web/video_360_web_fullscreen.dart'
    as browser;

/// Requests a native orientation for the window containing the player.
/// The OS may restrict rotation in multi-window mode.
enum Video360Orientation {
  /// Return control to the operating system.
  system([]),

  /// Request upright portrait.
  portrait([DeviceOrientation.portraitUp]),

  /// Request landscape without waiting for the phone to turn.
  landscape([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  const Video360Orientation(this._orientations);
  final List<DeviceOrientation> _orientations;

  /// Completes when the request is sent. Observe MediaQuery for the new size.
  Future<void> apply() => kIsWeb
      ? browser.applyFullscreen(this == landscape)
      : SystemChrome.setPreferredOrientations(_orientations);

  /// Whether the browser is currently displaying the app in fullscreen.
  static bool get isWebFullscreen => browser.isFullscreen;

  /// Browser fullscreen changes, including exits triggered by Escape.
  static Stream<bool> get webFullscreenChanges => browser.fullscreenChanges;
}
