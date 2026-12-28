import 'package:flutter/services.dart';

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
  Future<void> apply() => SystemChrome.setPreferredOrientations(_orientations);
}
