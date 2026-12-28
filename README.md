# video_360

Play equirectangular 360° videos in Flutter. Drag to look around, or move your phone to change the viewing direction. Use `WebUri` for network video, `AssetUri` for Flutter assets and `FileUri` for files on a mobile device.

[Quick start](#quick-start) · [Flutter assets](#flutter-assets) · [Local files](#local-files-on-android-and-ios) · [Controls](#playback-controls) · [Orientation](#screen-orientation) · [Web setup](#web-setup) · [Full sample](#full-sample) · [Example app](example/lib/main.dart)

## Supported features

| Feature | Android | iOS | Web |
| --- | --- | --- | --- |
| MP4 and HLS (`.m3u8`) via `WebUri` | Yes | Yes | Yes |
| Bundled MP4 via `AssetUri` | Yes | Yes | Yes |
| Local MP4 via `FileUri` | Yes | Yes | No |
| Drag to look around | Touch | Touch | Touch or mouse |
| Optional motion controls | Yes | Yes | No |
| Play, pause, seek, loop and progress updates | Yes | Yes | Yes |
| Display controls | Orientation | Orientation | Browser fullscreen |

Playback depends on the codecs supported by the device or browser.

## Quick start

Use Flutter 3.47.0 or later with Dart 3.13.0 or later in the 3.x series. Target Android 7.0 (API 24) or later, iOS 15.0 or later, or a browser with WebGL 2.

```sh
flutter pub add video_360
```

Import the package and place the view in a widget with a bounded size. For a complete screen with playback buttons, progress and rotation controls, see the [full sample](#full-sample).

```dart
import 'package:flutter/widgets.dart';
import 'package:video_360/video_360.dart';

Widget buildPlayer(ValueChanged<Video360Controller> onReady) {
  return AspectRatio(
    aspectRatio: 16 / 9,
    child: Video360View(
      source: const WebUri(
        'https://naver.github.io/egjs-view360/pano/equirect/m3u8/equi.m3u8',
      ),
      autoPlay: true,
      onVideo360ViewCreated: onReady,
      onPlayInfo: (info) => debugPrint('${info.duration} / ${info.total} ms'),
    ),
  );
}
```

Keep the controller passed to `onVideo360ViewCreated` to control that view. Each view has its own controller, playback position, loop setting and sensor preference.

## Flutter assets

Put the MP4 in your app and declare it under the existing `flutter` section of `pubspec.yaml`.

```yaml
flutter:
  assets:
    - assets/videos/tour.mp4
```

Rebuild the app. Use the same relative key in `Video360View(source: const AssetUri('assets/videos/tour.mp4'), ...)` or switch an existing player to the asset.

```dart
await controller.load(
  source: const AssetUri('assets/videos/tour.mp4'),
  autoPlay: true,
);
```

Pass the key as written in `pubspec.yaml`, including any spaces. Flutter handles the asset directory on each platform. On mobile, bundled videos work offline and increase the installation size. For large videos, consider streaming or downloading them after installation. On the web, the browser requests the deployed asset from the server.

## Local files on Android and iOS

**A file path tells the player where to look. It does not grant permission to read the file.** The simplest option is to download the MP4 into your app’s own storage and pass its absolute path to `FileUri`. This keeps the video out of your installation package and allows offline playback after the download finishes.

| Where is the video? | Can the app play it? |
| --- | --- |
| Your app’s Documents or Application Support directory | Yes. No storage permission prompt is needed for your own files. |
| Your app’s cache or temporary directory | Yes, while the file exists. The system may remove it to free space. |
| A video the user selected in Photos, Files or Downloads | Only while your app has read access. For later playback, copy the selected video into your app’s storage while access is valid. |
| Another app’s private directory | A path alone cannot open it. Obtain a shared or exported copy. |
| A file on the browser user’s device | Unsupported. Serve it from a web server and use `WebUri`. |

Your app handles downloading, file selection and permissions. Wait for the download to finish and keep the file readable throughout playback. The plugin passes the location to the native player without loading the entire video into Dart memory.

```dart
// localFile is a dart:io File that your app can read.
await controller.load(
  source: FileUri(localFile.path),
  autoPlay: true,
);
```

You can also pass `source: FileUri(localFile.path)` when creating the view.

- **Android and iOS** accept an absolute path or an encoded `file://` URI. Pass a raw path directly, even if it contains spaces, Unicode or `#`. The plugin encodes it for you.
- **Android** also accepts a `content://` URI from a picker or content provider. Keep the read grant valid. A saved URI string alone may stop working after an app restart.
- **iOS** may give temporary access to files outside the app’s sandbox. If your picker returns a security-scoped URL, your app or picker must manage access. Copying the file into the app’s directory simplifies reuse.

See [Android app-specific storage](https://developer.android.com/training/data-storage/app-specific) and [Apple security-scoped URLs](https://developer.apple.com/documentation/foundation/nsurl) for platform details.

## View options

| `Video360View` parameter | Default | Behavior |
| --- | --- | --- |
| `onVideo360ViewCreated` | Required | Receives the controller for this view. |
| `source` | `null` | A `WebUri`, `AssetUri` or `FileUri`. Omit it to create an empty player. |
| `autoPlay` | `false` | Start when a new source loads. Changing this alone leaves playback unchanged. |
| `loop` | `false` | Repeat the video when it ends. |
| `useSensor` | `true` | Combine touch and device motion on mobile. Set to `false` for touch only. |
| `onPlayInfo` | `null` | Receive playback state and timing updates. |
| `useAndroidViewSurface` | `true` | Use `AndroidViewSurface` for hybrid composition on Android. |

## Playback controls

Change the widget’s `source` or call `load()` on its controller. Each load defaults to manual playback and preserves the current loop and sensor settings unless you override them.

```dart
await controller.load(source: WebUri(videoUrl), autoPlay: true);
await controller.setUseSensor(false); // Touch only on mobile.
await controller.setLoop(true);
await controller.load(source: null); // Clear the video.
```

All positions and offsets are in **milliseconds**.

| Method | Effect |
| --- | --- |
| `play()` | Start, resume or replay a finished video. |
| `stop()` | Pause at the current position. |
| `reset()` | Return to the beginning. |
| `jumpTo(80000)` | Jump to 1 minute and 20 seconds from the start. |
| `seekTo(2000)` / `seekTo(-2000)` | Move forward or back two seconds. |
| `setLoop(true)` | Enable repeat without reloading. |
| `setUseSensor(true)` | Enable motion alongside touch on mobile. |
| `setOrientation(Video360Orientation.landscape)` | Request landscape or browser fullscreen. See [Screen orientation](#screen-orientation). |

On Android and web, seeking preserves the current play or pause state and `reset()` pauses at the beginning. On iOS, seeking and resetting start playback.

### Screen orientation

**To follow your app’s existing rotation settings, skip `setOrientation()`.** On Android and iOS, motion controls automatically follow the displayed screen orientation, even when you switch modes without turning the phone.

The `Video360Orientation` enum controls the entire app window. A request from one player affects all views in that window.

| Setting | Android and iOS | Web |
| --- | --- | --- |
| No call (default) | Keep the app’s current orientation settings. | Leave fullscreen unchanged. |
| `Video360Orientation.portrait` | Request upright portrait. | Exit fullscreen started by the plugin. |
| `Video360Orientation.landscape` | Request landscape in either direction. | Request fullscreen and try to lock landscape if supported. |
| `Video360Orientation.system` | Clear the orientation preference and let the OS decide. | Exit fullscreen started by the plugin. |

For example, call these methods from separate button handlers.

```dart
Future<void> enterLandscape(Video360Controller controller) =>
    controller.setOrientation(Video360Orientation.landscape);

Future<void> releaseOrientation(Video360Controller controller) =>
    controller.setOrientation(Video360Orientation.system);
```

`system` clears the preference without restoring a previous app-specific lock. If your app normally requires portrait, request `portrait` again when leaving the player. The OS may restrict rotation. Use `MediaQuery.orientationOf(context)` to read the actual layout after a request.

### Playback updates

Use `onPlayInfo` for a progress display or await a controller method for a single reading.

| Callback field | Controller method | Meaning |
| --- | --- | --- |
| `info.duration` | `getCurrentPosition()` | Current position in milliseconds |
| `info.total` | `getDuration()` | Full video length in milliseconds |
| `info.isPlaying` | `isPlaying()` | Whether playback is running |

### App lifecycle

On Android and iOS, playback and motion tracking pause when the app becomes inactive. When the app returns, each view resumes only if it was playing. A manually paused video stays paused. This behavior applies while the view survives. Save the position in your app if you need to restore playback after process termination.

Removing a `Video360View` disposes its controller. If you recreate the view, use the new controller from `onVideo360ViewCreated`.

## Web setup

Use `AssetUri` for a declared Flutter asset or `WebUri` for a server URL. A path such as `WebUri('/videos/tour.mp4')` points to a file served by your website. Passing `FileUri` or a device-only `file:` or `content:` URL throws `UnsupportedError`.

- Serve HTTPS video from HTTPS pages. For cross-origin media, configure CORS for the video, HLS playlists, segments and keys.
- Browsers may block autoplay with audio. Provide a Play button that calls `controller.play()` from a user gesture.
- Browsers with native HLS support play HLS directly. Otherwise, the plugin loads [hls.js light 1.7.5](https://cdn.jsdelivr.net/npm/hls.js@1.7.5/dist/hls.light.min.mjs) on demand. If you use a Content Security Policy, allow `https://cdn.jsdelivr.net` in `script-src`.
- Request fullscreen from a user gesture. Both `portrait` and `system` exit fullscreen initiated by the plugin. Use `Video360Orientation.isWebFullscreen` and `Video360Orientation.webFullscreenChanges` to keep controls in sync when the user presses Escape.

Run the [example app](example/lib/main.dart) from the `example/` directory with `flutter run` on mobile or `flutter run -d chrome` on the web.

## Full sample

Run `flutter pub add material_ui`, then paste this self-contained example into `lib/main.dart`. It uses a single `Video360View` and a `ValueListenableBuilder` so only the time display rebuilds when playback progress changes.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:video_360/video_360.dart';

void main() {
  runApp(const MaterialApp(home: VideoPage()));
}

class VideoPage extends StatefulWidget {
  const VideoPage({super.key});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> {
  Video360Controller? controller;
  final progress = ValueNotifier<Video360PlayInfo?>(null);

  @override
  void dispose() {
    Video360Orientation.system.apply();
    progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return Scaffold(
      appBar: AppBar(
        title: const Text('360° Video'),
        actions: [
          IconButton(
            tooltip: landscape ? 'Switch to portrait' : 'Switch to landscape',
            icon: Icon(landscape ? Icons.fullscreen_exit : Icons.fullscreen),
            onPressed: () {
              if (landscape) {
                controller?.setOrientation(Video360Orientation.portrait);
              } else {
                controller?.setOrientation(Video360Orientation.landscape);
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Video360View(
                source: const WebUri('https://naver.github.io/egjs-view360/pano/equirect/m3u8/equi.m3u8'),
                autoPlay: true,
                loop: true,
                onVideo360ViewCreated: (player) {
                  controller = player;
                },
                onPlayInfo: (info) => progress.value = info,
              ),
            ),
            ValueListenableBuilder<Video360PlayInfo?>(
              valueListenable: progress,
              builder: (context, info, child) {
                final position = (info?.duration ?? 0) ~/ 1000;
                final length = (info?.total ?? 0) ~/ 1000;
                return Text('$position / $length s');
              },
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => controller?.play(),
                  child: const Text('Play'),
                ),
                TextButton(
                  onPressed: () => controller?.stop(),
                  child: const Text('Pause'),
                ),
                TextButton(
                  onPressed: () => controller?.reset(),
                  child: const Text('Reset'),
                ),
                TextButton(
                  onPressed: () => controller?.jumpTo(80000),
                  child: const Text('Go to 1:20'),
                ),
                TextButton(
                  onPressed: () => controller?.seekTo(-2000),
                  child: const Text('-2 s'),
                ),
                TextButton(
                  onPressed: () => controller?.seekTo(2000),
                  child: const Text('+2 s'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
```
