/// A video location for a 360-degree player.
sealed class Video360Source {
  const Video360Source(this.value);

  /// Original URL, path or URI provided by the caller.
  final String value;

  /// Location passed to the platform player.
  String get location;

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
