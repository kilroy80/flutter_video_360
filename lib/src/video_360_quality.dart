/// A video rendition in the current HLS playlist.
/// IDs are scoped to the current source. Unknown dimensions or bitrates are zero.
final class Video360Quality {
  const Video360Quality({
    required this.id,
    required this.width,
    required this.height,
    required this.bitrate,
  });
  final int id;
  final int width;
  final int height;

  /// Advertised bits per second.
  final int bitrate;

  @override
  bool operator ==(Object other) =>
      other is Video360Quality &&
      id == other.id &&
      width == other.width &&
      height == other.height &&
      bitrate == other.bitrate;
  @override
  int get hashCode => Object.hash(id, width, height, bitrate);
}

enum Video360QualityMode { auto, fixed, maximum }
