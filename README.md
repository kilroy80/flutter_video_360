# video_360

Play 360° videos in Flutter on Android, iOS, and the web. Drag to look around on any platform. Android and iOS also support device motion.

[Installation](#installation) · [Quick start](#how-to-use) · [Web playback](#web-playback) · [Playback controls](#playback-controls) · [Sample code](#sample-code)

## Notice

**Using an older Flutter SDK?** Choose the first release below that supports both your Flutter and Dart versions. Pin that version in `pubspec.yaml` if you need an older release.

| video_360 | Minimum Flutter | Dart SDK |
| --- | --- | --- |
| **1.0.0** | 3.47.0 | `>=3.13.0 <4.0.0` |
| 0.0.11 | 3.24.0 | `>=3.5.0 <4.0.0` |
| 0.0.9 | 3.0.0 | `>=3.0.0 <4.0.0` |

For example, use `video_360: 0.0.11` with Flutter 3.24 and Dart 3.5. For Flutter 2.10.5, use `video_360: 0.0.6`.

## Getting Started

Add a `Video360View` to display the video. Use its `Video360Controller` to control playback and the optional `onPlayInfo` callback to update your UI.

| Platform | Player | 360° rendering |
| --- | --- | --- |
| Android | [AndroidX Media3](https://github.com/androidx/media) ExoPlayer 1.11.2 | Media3 spherical renderer (OpenGL ES) |
| iOS | AVPlayer | SceneKit with a bundled version of [Swifty360Player](https://github.com/abdullahselek/Swifty360Player) based on 0.2.7 |
| Web | HTML video with native HLS or [hls.js](https://github.com/video-dev/hls.js) | WebGL 2 |

## Requirements

For `video_360` 1.0.0, use **Flutter 3.47.0 or later** with **Dart 3.13 or later in the 3.x series**.

| Platform | Minimum app target |
| --- | --- |
| Android | Android 7.0 (API 24) |
| iOS | iOS 15.0 |
| Web | WebGL 2 and a browser decoder for the source codec |

## Installation

Add the plugin to your Flutter app.

```sh
flutter pub add video_360
```

Alternatively, add the dependency to `pubspec.yaml` and run `flutter pub get`.

```yaml
dependencies:
  video_360: ^1.0.0
```

## How to use

Import the plugin.

```dart
import 'package:video_360/video_360.dart';
```

Set `videoUrl` to your 360° video URL. This example starts playback as soon as the controller is ready and loops the video. Omit `loop` to play it once.

```dart
Video360View(
  source: WebUri(videoUrl),
  autoPlay: true,
  loop: true,
  onVideo360ViewCreated: (controller) => debugPrint('Player ready'),
  onPlayInfo: (info) {
    debugPrint('${info.duration} / ${info.total} ms');
  },
)
```

### Local MP4 playback on Android and iOS

Pass the absolute path of a readable video stored on the device. For example, use the path returned by your file picker or the destination of a completed download. The plugin passes the file URI to the native player without reading the video into Dart memory.

```dart
Video360View(
  source: FileUri(localFile.path),
  autoPlay: true,
  onVideo360ViewCreated: (controller) => videoController = controller,
)
```

To switch files on the same view, call `await videoController.load(source: FileUri(nextFile.path), autoPlay: true)`. The repeat and sensor settings are preserved. Both APIs accept raw absolute paths and encoded `file://` URIs. Android also accepts `content://` URIs with read access. On iOS, use an accessible local file such as a video in the app's Documents directory.

The app handles downloads and file access. Keep the file available during playback. To keep the video out of the installation package, omit it from Flutter assets and download or select it after installation.

### Web playback

Use `WebUri` on the web, including for files hosted by your own web server (for example, `WebUri('/videos/tour.mp4')`). Browser playback rejects `FileUri` and device-only `file:` or `content:` URLs with `UnsupportedError`.

Run `flutter run -d chrome` from `example/`. Use the same widget and controller for equirectangular MP4 and HLS (`.m3u8`) video. Drag with a mouse or finger to pan.

- For cross-origin playback, enable CORS on the video server, including HLS playlists, segments, and keys. Serve HTTPS media from HTTPS pages.
- Browsers can block automatic playback with audio. Provide a Play button that calls `controller.play()` on a user gesture.
- MP4 and native HLS playback do not load any external scripts. For HLS on browsers without native support, the plugin uses Media Source Extensions and loads [hls.js light 1.7.5](https://cdn.jsdelivr.net/npm/hls.js@1.7.5/dist/hls.light.min.mjs) from jsDelivr on demand. No script tag is required. If your site uses a Content Security Policy, allow `https://cdn.jsdelivr.net` in `script-src`.
- Request landscape from a user gesture to enter browser fullscreen. Orientation locking depends on browser support. Portrait and system exit fullscreen initiated by the plugin. Use `Video360Orientation.isWebFullscreen` and `Video360Orientation.webFullscreenChanges` to keep controls in sync with Escape.

### Video360View parameters

| Parameter | Type | Required | Default | Description |
| --- | --- | --- | --- | --- |
| `source` | `Video360Source?` | No | `null` | Video URL or mobile file path/URI. Changing it loads the new video. |
| `autoPlay` | `bool` | No | `false` | Start playback when the initial or replacement source loads. |
| `loop` | `bool` | No | `false` | Replay at the end. Changing this setting preserves the current position. |
| `useSensor` | `bool` | No | `true` | Enable device motion alongside touch on Android and iOS. |
| `onVideo360ViewCreated` | `Video360ViewCreatedCallback` | Yes | — | Receives the `Video360Controller` when the player view is created. |
| `onPlayInfo` | `Video360ControllerPlayInfo?` | No | `null` | Receives playback position, duration, and playing state. |
| `useAndroidViewSurface` | `bool?` | No | `true` | Use `AndroidViewSurface` on Android. Ignored on iOS and web. |

Changing `autoPlay` alone leaves the current video unchanged. Use `controller.play()` or `controller.stop()` to control it immediately.

### Playback lifecycle

```mermaid
sequenceDiagram
    participant App as Flutter app
    participant View as Video360View
    participant Player as Platform player
    App->>View: Build with a video URL
    View->>Player: Initialize playback
    View-->>App: onVideo360ViewCreated(controller)
    alt autoPlay is true
        View->>Player: Start playback after initialization
    else Manual playback
        App->>Player: controller.play()
    end
    opt onPlayInfo is set
        Player-->>View: Playback state and position updates
        View-->>App: onPlayInfo(info)
    end
    App->>View: Remove the view
    View->>Player: Cancel updates and release resources
```

`Video360View` disposes its controller when the view is removed. If the view is recreated, use the new controller passed to `onVideo360ViewCreated`.

### Playback controls

On Android and iOS, touch and device motion are enabled by default. Set `useSensor: false` on `Video360View` for touch only. Call `await controller.setUseSensor(true)` to enable motion again or `await controller.setUseSensor(false)` to disable it. Each view keeps its own setting across video changes. Web always uses drag controls.

`Video360View`, `Video360Controller`, and `controller.load()` share the named parameters `source`, `autoPlay`, `loop`, and `useSensor`. Wrap network URLs in `WebUri` and local paths or URIs in `FileUri`. Each load defaults to manual playback and keeps the current loop and sensor settings unless overridden.

```dart
await controller.load(source: WebUri(videoUrl), autoPlay: true, loop: true);
await controller.load(source: FileUri(localFile.path), autoPlay: true, useSensor: false);
await controller.load(source: null); // Clear the video.
```

All time values are in **milliseconds**. Use `jumpTo` for an absolute position and `seekTo` for an offset from the current position.

| Controller method | Effect |
| --- | --- |
| `controller.play()` | Start playback, resume from a pause, or replay from the beginning after the video ends. |
| `controller.stop()` | Pause at the current position. |
| `controller.setLoop(true)` | Enable looping without restarting playback. Pass `false` to disable it. |
| `controller.reset()` | Return to the beginning. |
| `controller.jumpTo(80000)` | Jump to 1 minute and 20 seconds from the start. |
| `controller.seekTo(2000)` | Move forward 2 seconds. |
| `controller.seekTo(-2000)` | Move back 2 seconds. |
| `controller.setOrientation(Video360Orientation.landscape)` | Request landscape without waiting for the phone to turn. |
| `controller.setOrientation(Video360Orientation.portrait)` | Return to upright portrait. |
| `controller.setOrientation(Video360Orientation.system)` | Release the orientation lock and let the operating system choose. |

Orientation changes affect the entire app window, including the controls. Enable both orientations in the host app. Use `MediaQuery.orientationOf(context)` to update the toggle when the window rotates. Keep the same `Video360View` in an expanding container to preserve playback.

**Playback after a reset or seek** depends on the platform.

| Action | Android and web | iOS |
| --- | --- | --- |
| `reset()` | Pauses at the beginning | Plays from the beginning |
| `jumpTo()` or `seekTo()` | Keeps the current play or pause state | Starts or resumes playback |

### Playback information

Use `onPlayInfo` for a progress indicator. For a one-time check, `await` the corresponding controller method.

| `Video360PlayInfo` field | Controller method | Value |
| --- | --- | --- |
| `info.duration` | `getCurrentPosition()` | Current position in milliseconds |
| `info.total` | `getDuration()` | Video length in milliseconds |
| `info.isPlaying` | `isPlaying()` | Whether the video is playing |

### Sample code

The [example app](example/lib/main.dart) uses `material_ui` for its controls. Run `flutter pub add material_ui` to use the same widgets in your app.

The sample below uses a `ValueListenableBuilder` so only the time display rebuilds when playback progress changes.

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
