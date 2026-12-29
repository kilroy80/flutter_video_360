# Try video_360

This Flutter app plays an online 360° video using the plugin in the parent directory. Keep the example inside the repository so Flutter can resolve the local dependency.

## Run the app

Check the [Flutter and platform requirements](../README.md#installation). Connect an Android or iOS device, start an emulator or simulator, or use Chrome. The sample stream requires an internet connection.

From the repository root, run the following commands.

```sh
cd example
flutter pub get
flutter run -d chrome
```

For Android or iOS, replace the last command with `flutter run` and select your device. If it does not appear, run `flutter devices` to check which devices Flutter detects.

## Try the controls

1. The app requests autoplay. If playback does not start, tap **Play**.
2. Drag across the video to look around. On a phone with motion sensors, try turning the phone.
3. Drag the timeline or use the buttons to skip forward or back two seconds.
4. Toggle looping to repeat the video. The fullscreen button requests landscape on mobile and fullscreen in a browser.

## Play your own video

Open [lib/main.dart](lib/main.dart) and replace the URL inside `Video360WebUri` with a direct HTTPS link to an MP4 file or an HLS playlist. Restart the app. For bundled assets or local files, follow the [video source guide](../README.md#video-sources).

If the player stays blank, check the [troubleshooting guide](../README.md#troubleshooting).
