/// App-wide settings for future HLS loads on Flutter web.
/// Configure before runApp. Android and iOS use their native players.
abstract final class Video360WebConfig {
  static const defaultHlsScriptUrl =
      'https://cdn.jsdelivr.net/npm/hls.js@1.7.5/dist/hls.light.min.mjs';
  static String _scriptUrl = defaultHlsScriptUrl;

  /// Full URL of a trusted hls.js ES module, or a self-hosted relative path.
  /// Assign null to restore the default CDN URL.
  static String get hlsScriptUrl => _scriptUrl;
  static set hlsScriptUrl(String? value) {
    if (value != null && value.trim().isEmpty) {
      throw ArgumentError.value(value, 'hlsScriptUrl', 'Expected a module URL');
    }
    _scriptUrl = value ?? defaultHlsScriptUrl;
  }

  static void reset() => hlsScriptUrl = null;
}
