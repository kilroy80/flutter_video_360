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

## Try the quality menu

The default 360° video has one rendition. Open **Playback options** (⋯) and choose **Try quality demo (flat video)**. This switches to a public Mux test stream with several resolutions. It is a conventional flat video, so the panorama projection distorts the image. Use it to test quality switching.

1. Tap **Auto** in the top bar. The number beside it shows the current video height in pixels.
2. Select a resolution. Android and browsers using hls.js request a fixed rendition. Browsers using native HLS stay in Auto and hide this menu. On iOS 15 or later, **Max** sets a preferred upper limit.
3. Choose **Auto** to resume adaptive playback. Select **Back to 360° video** in the playback options to return to the panorama.

## Play your own video

Pass a direct HTTPS URL for your MP4 or HLS master playlist when launching the app. Replace the example URL below with your own.

```sh
flutter run -d chrome --dart-define=VIDEO_360_URL=https://example.org/tour/master.m3u8
```

For the native integration test, use a stream with at least two different playable resolutions and a connected Android or iOS device.

```sh
flutter test integration_test/quality_test.dart --dart-define=VIDEO_360_URL=https://example.org/tour/master.m3u8
```

See [the player and menu implementation](lib/main.dart). For bundled assets or local files, follow the [video source guide](../README.md#video-sources).

If the player stays blank, check the [troubleshooting guide](../README.md#troubleshooting).
