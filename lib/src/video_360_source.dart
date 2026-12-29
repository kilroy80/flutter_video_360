import 'package:flutter/foundation.dart' show kIsWeb;

import 'platform/video_360_asset_location.dart'
    if (dart.library.js_interop) 'web/video_360_web_asset_location.dart';

/// A video location for a 360-degree player.
sealed class Video360Source {
  const Video360Source(this.value);

  /// Original URL, path or URI provided by the caller.
  final String value;

  /// Location passed to the platform player.
  String get location;

  /// Reject device-only sources before changing an existing web player.
  void checkSupported() {
    if (!kIsWeb) return;
    if (this is FileUri ||
        RegExp(
          r'^(file|content|asset|flutter-asset):',
          caseSensitive: false,
        ).hasMatch(value.trimLeft())) {
      throw UnsupportedError('Web playback requires a WebUri or AssetUri.');
    }
  }

  // Rebuilding a widget with an equivalent source must not restart playback.
  @override
  bool operator ==(Object other) =>
      other is Video360Source &&
      runtimeType == other.runtimeType &&
      value == other.value;

  @override
  int get hashCode => Object.hash(runtimeType, value);
}

/// A network video URL. Signed URLs are passed through unchanged.
final class WebUri extends Video360Source {
  const WebUri(super.value);

  @override
  String get location => value;
}

/// An absolute device path, file URI or readable Android content URI.
final class FileUri extends Video360Source {
  const FileUri(super.value);

  @override
  String get location => value.startsWith('/')
      ? Uri.file(value, windows: false).toString()
      : value;
}

/// A Flutter asset key declared in pubspec.yaml.
final class AssetUri extends Video360Source {
  const AssetUri(super.value);

  @override
  // Use the same encoded key as Flutter's PlatformAssetBundle.
  String get location => assetLocation(Uri(path: Uri.encodeFull(value)).path);

  @override
  void checkSupported() {
    super.checkSupported();
    if (Uri.tryParse(value)?.hasScheme == true ||
        value
            .split('/')
            .any((part) => part.isEmpty || part == '.' || part == '..')) {
      throw ArgumentError.value(
        value,
        'asset',
        'Expected a relative Flutter asset key.',
      );
    }
  }
}
