/// Snapshot of the current playback state reported by the native player.
class Video360PlayInfo {
  /// Creates a [Video360PlayInfo] snapshot.
  Video360PlayInfo({
    required this.duration,
    required this.total,
    required this.isPlaying,
  });

  /// Current playback position in milliseconds.
  final int duration;

  /// Total duration of the video in milliseconds.
  final int total;

  /// Whether the video is currently playing.
  final bool isPlaying;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is Video360PlayInfo &&
        other.runtimeType == runtimeType &&
        other.duration == duration &&
        other.total == total &&
        other.isPlaying == isPlaying;
  }

  @override
  int get hashCode => Object.hash(runtimeType, duration, total, isPlaying);

  @override
  String toString() {
    return 'Video360PlayInfo('
        'duration: $duration, '
        'total: $total, '
        'isPlaying: $isPlaying, '
        ')';
  }

  /// Returns a copy of this snapshot with the given fields replaced.
  Video360PlayInfo copyWith({int? duration, int? total, bool? isPlaying}) {
    return Video360PlayInfo(
      duration: duration ?? this.duration,
      total: total ?? this.total,
      isPlaying: isPlaying ?? this.isPlaying,
    );
  }
}
