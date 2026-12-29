import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/video_360_api.g.dart',
    kotlinOut: 'android/src/main/kotlin/com/kino/video_360/Video360Api.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.kino.video_360'),
    swiftOut: 'ios/video_360/Sources/video_360/Video360Api.g.swift',
  ),
)
class Playback {
  Playback(this.position, this.duration, this.playing);
  int position;
  int duration;
  bool playing;
}

class QualityTrack {
  QualityTrack(this.id, this.width, this.height, this.bitrate);
  int id;
  int width;
  int height;
  int bitrate;
}

class QualitySnapshot {
  QualitySnapshot(this.tracks, this.current);
  List<QualityTrack> tracks;
  QualityTrack? current;
}

@HostApi()
abstract class Video360Host {
  void initialize(String url, double width, double height, bool repeatVideo);
  void setLoop(bool enabled);
  void setUseSensor(bool enabled);
  void dispose();
  void play();
  void stop();
  void reset();
  void jumpTo(double milliseconds);
  void seekTo(double milliseconds);
  void pan(bool start, double x, double y);
  Playback snapshot();
  QualitySnapshot qualitySnapshot();
  void setQuality(int? trackId);

  @asyncCallback
  Stream<QualitySnapshot> qualityEvents();

  @asyncCallback
  Stream<Playback> playbackEvents();
}
