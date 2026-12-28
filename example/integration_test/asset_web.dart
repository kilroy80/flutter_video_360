// Browser smoke test. Build this entry point and serve it over HTTP.
import 'package:material_ui/material_ui.dart';
import 'package:video_360/video_360.dart';

void main() {
  var verified = false;
  runApp(
    MaterialApp(
      home: Video360View(
        source: const AssetUri('assets/blue 360.mp4'),
        autoPlay: true,
        onVideo360ViewCreated: (_) {},
        onPlayInfo: (info) {
          if (!verified &&
              info.isPlaying &&
              info.duration > 250 &&
              info.total == 6000) {
            verified = true;
            debugPrint('AssetUri playback passed at ${info.duration} ms');
          }
        },
      ),
    ),
  );
}
