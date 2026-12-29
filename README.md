# video_360

A Flutter player for 360° MP4 and HLS video on Android, iOS and the web. Use an **equirectangular** panorama, typically with a 2:1 aspect ratio.

[Install](#installation) · [Quick start](#quick-start) · [Video sources](#video-sources) · [View options](#view-options) · [Playback controls](#playback-controls) · [HLS quality](#hls-quality) · [Web setup](#web-setup) · [Migration](#migrating-existing-code) · [Troubleshooting](#troubleshooting) · [Full sample](#full-sample) · [Example app](example/README.md)

## Supported features

| Feature | Android | iOS | Web |
| --- | --- | --- | --- |
| MP4 and HLS (`.m3u8`) via `Video360WebUri` | Yes | Yes | Yes |
| Manual HLS quality selection | Fixed | Preferred maximum (iOS 15+) | Fixed with hls.js |
| Bundled MP4 via `Video360AssetUri` | Yes | Yes | Yes |
| Local MP4 via `Video360FileUri` | Yes | Yes | No |
| Drag to look around | Touch | Touch | Touch or mouse |
| Optional motion controls | Yes | Yes | No |
| Play, pause, seek, loop and progress updates | Yes | Yes | Yes |
| Display controls | Orientation | Orientation | Browser fullscreen |

Playback depends on the codecs supported by the device or browser.

## Installation

| Platform or SDK | Requirement |
| --- | --- |
| Flutter | 3.47.0 or later |
| Dart | 3.13.0 or later in the 3.x series |
| Android | Android 7.0 (API 24) or later |
| iOS | Use a deployment target supported by your Flutter SDK. Manual HLS quality selection requires iOS 15 or later. |
| Web | WebGL 2. See [Web setup](#web-setup). |

Run this command in your Flutter project directory.

```sh
flutter pub add video_360
```

## Quick start

### Optional UI dependency for the examples

Add `material_ui` to run the examples as written. Skip this step if you use your own controls.

```sh
flutter pub add material_ui
```

### Play your first video

Use this code in `lib/main.dart` to play an HLS stream.

```dart
import 'package:material_ui/material_ui.dart';
import 'package:video_360/video_360.dart';

void main() {
  Video360Controller? controller;

  runApp(MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Video360View(
              source: const Video360WebUri(
                'https://naver.github.io/egjs-view360/pano/equirect/m3u8/equi.m3u8',
              ),
              onVideo360ViewCreated: (player) => controller = player,
            ),
          ),
          TextButton(
            onPressed: () => controller?.play(),
            child: const Text('Play'),
          ),
        ]),
      ),
    ),
  ));
}
```

Run `flutter run` on mobile or `flutter run -d chrome` on the web. Tap **Play**, then drag to look around.

`Video360View` needs a bounded size. Here, `Expanded` fills the space above the button. The `onVideo360ViewCreated` callback provides the controller as soon as the view exists. The video may still be buffering.

## Video sources

Set `source` to one of the following types.

| Video location | Source | Platforms |
| --- | --- | --- |
| Direct MP4 or HLS URL | `Video360WebUri(videoUrl)` | Android, iOS, web |
| Flutter asset declared in `pubspec.yaml` | `Video360AssetUri('assets/videos/tour.mp4')` | Android, iOS, web |
| [File the app can read](#local-files-on-android-and-ios) | `Video360FileUri(localFile.absolute.path)` | Android, iOS |

For network playback, use a direct HTTPS link to the media file or `.m3u8` playlist. Links to web pages containing a player will not work.

### Flutter assets

1. Put the file in your project at `assets/videos/tour.mp4`.
2. Add the path under the existing `flutter` section in `pubspec.yaml`.

```yaml
flutter:
  assets:
    - assets/videos/tour.mp4
```

3. Run `flutter pub get` and restart the app with this source.

```dart
source: const Video360AssetUri('assets/videos/tour.mp4'),
```

Use the exact asset key, including spaces. Keys must be relative and cannot contain empty segments, `.` or `..`. Invalid keys throw `ArgumentError`.

### Local files on Android and iOS

**`Video360FileUri` can only play files your app has permission to read.** Providing a path or URI does not grant access. Your app must retain read access throughout playback.

For a readable `dart:io` file named `localFile`, pass its absolute path.

```dart
source: Video360FileUri(localFile.absolute.path),
```

| File location | Access requirements |
| --- | --- |
| Your app’s private storage | The app can read its own files without requesting storage permission. Wait for downloads to finish. |
| Photos, Files, Downloads or a shared folder | Use a system picker or another platform API to obtain read access. A saved path or URI alone may stop working after the app restarts. |
| Another app’s private storage | A direct path is insufficient. Use a copy or a URI shared with your app. |

**Paths and URIs**

- **Android and iOS** — Pass an absolute path or an encoded `file://` URI. Leave spaces and special characters in raw paths unescaped. The plugin encodes them.
- **Android** — You can also pass a `content://` URI while its read grant is valid.
- **iOS** — For a security-scoped URL, your app or file picker must keep access active during playback.
- **Web** — `Video360FileUri` throws `UnsupportedError`. Use a hosted URL or a Flutter asset.

For later playback, copy the file into your app’s persistent storage while you still have access. The system may delete cached files.

See [Android app-specific storage](https://developer.android.com/training/data-storage/app-specific) and [Apple security-scoped URLs](https://developer.apple.com/documentation/foundation/nsurl) for platform details.

## View options

Configure playback and callbacks on `Video360View`.

| `Video360View` parameter | Default | Behavior |
| --- | --- | --- |
| `onVideo360ViewCreated` | Required | Receives the controller for this view. |
| `source` | `null` | A `Video360WebUri`, `Video360AssetUri` or `Video360FileUri`. Omit it to create an empty player. |
| `autoPlay` | `false` | Start when a new source loads. Changing this alone leaves playback unchanged. |
| `loop` | `false` | Repeat the video when it ends. |
| `useSensor` | `true` | Combine touch and device motion on mobile. Set to `false` for touch only. |
| `onPlayInfo` | `null` | Receive [playback updates](#playback-updates) as the video plays or pauses. |
| `onQualityListChanged` | `null` | Receive the available [HLS quality options](#hls-quality) as a list. |
| `onCurrentQualityChanged` | `null` | Receive the active rendition, including automatic switches, or `null` when unknown. |
| `useAndroidViewSurface` | `true` | Use `AndroidViewSurface` for hybrid composition on Android. |

### Playback updates

The `onPlayInfo` callback receives a `Video360PlayInfo` snapshot when the playback position or state changes.

| Field | Meaning |
| --- | --- |
| `info.duration` | **Current position** in milliseconds |
| `info.total` | **Full video length** in milliseconds |
| `info.isPlaying` | Whether the video is playing |

This example converts milliseconds to whole seconds and prints the progress to the debug console.

```dart
onPlayInfo: (info) {
  final seconds = info.duration ~/ 1000;
  final length = info.total ~/ 1000;
  debugPrint('$seconds / $length s');
},
```

See the [full sample](#full-sample) to display the progress below the video.

## Playback controls

Store the controller on your widget’s `State` and pass `onPlayerReady` to `onVideo360ViewCreated`.

```dart
Video360Controller? controller;

void onPlayerReady(Video360Controller player) {
  controller = player;
}

Future<void> changeVideo(String videoUrl) async {
  await controller?.load(source: Video360WebUri(videoUrl), autoPlay: true);
}
```

Switch videos with `load()` or rebuild the view with a new `source`. Rebuilding with the same source type and value preserves the playback position.

Each `load()` defaults to manual playback and keeps the current loop and sensor settings unless you override them.

### Controller methods

Positions and offsets are in **milliseconds**. `jumpTo()` takes an absolute position. `seekTo()` takes a relative offset.

| Method | Effect |
| --- | --- |
| `load(source: Video360WebUri(videoUrl), autoPlay: true)` | Switch to a network video and request playback. |
| `loadFile(path)` | Load a local file on Android or iOS. Pass `autoPlay: true` to start it. |
| `load(source: null)` | Clear the current video. |
| `play()` | Start, resume or replay a finished video. |
| `stop()` | Pause at the current position. |
| `reset()` | Return to the beginning. |
| `jumpTo(80000)` | Jump to 1 minute and 20 seconds from the start. |
| `seekTo(2000)` / `seekTo(-2000)` | Move forward or back two seconds. |
| `getCurrentPosition()` | Read the current position in milliseconds. |
| `getDuration()` | Read the full video length in milliseconds. |
| `isPlaying()` | Check whether the video is playing. |
| `setLoop(true)` | Enable repeat without reloading. |
| `setUseSensor(true)` | Enable motion alongside touch on mobile. |
| `setOrientation(Video360Orientation.landscape)` | Request landscape or browser fullscreen. See [Screen orientation](#screen-orientation). |

On Android and web, seeking preserves the current play or pause state and `reset()` pauses at the beginning. On iOS, seeking and resetting start playback.

## HLS quality

**Auto is the default.** Manual selection requires an HLS master playlist with multiple video qualities (renditions). The app supplies the selection UI.

| Platform | Manual selection |
| --- | --- |
| Android and web with hls.js | Fixed rendition |
| iOS 15 and later | Preferred maximum resolution and bitrate. Playback may use a lower quality. |
| Earlier iOS versions and native browser HLS | Auto only |

### Video360Quality

| Field | Type | Meaning |
| --- | --- | --- |
| `id` | `int` | Identifier within the current quality list |
| `width` | `int` | Video width in pixels |
| `height` | `int` | Video height in pixels |
| `bitrate` | `int` | Advertised bitrate in bits per second |

Unknown dimensions and bitrates are zero. The active quality can have ID `-1` when only the display size is known.

### Quality controls

| Controller API | Behavior |
| --- | --- |
| `await controller.getQualityList()` | Returns the available renditions. The list can be empty while the playlist loads. |
| `await controller.setQuality(choice)` | Requests a rendition from the current list. The switch can take time or briefly buffer. |
| `await controller.setQuality(null)` | Restores Auto. Loading another source also restores Auto. |
| `controller.selectedQuality` | The requested rendition, or `null` in Auto mode. |
| `controller.qualityMode` | Reports `Video360QualityMode.auto`, `.fixed` or `.maximum`. |
| `await controller.getCurrentQuality()` | Returns the active rendition or `null` while unknown. |

Select a rendition from the latest list. Passing an unavailable rendition throws `ArgumentError`.

### View callbacks

Use `onQualityListChanged` for available choices and `onCurrentQualityChanged` for the active quality, including automatic switches. Store both values in your widget’s `State`.

```dart
Video360Controller? controller;
List<Video360Quality> qualities = const [];
Video360Quality? current;
```

Register the callbacks on `Video360View`.

```dart
onVideo360ViewCreated: (player) => controller = player,
onQualityListChanged: (list) => setState(() => qualities = list),
onCurrentQualityChanged: (quality) => setState(() => current = quality),
```

### Optional quality menu

Add this menu to the player’s `Column`. It appears only when at least two qualities are available. The menu maps `-1` to Auto.

```dart
if (qualities.length > 1)
  PopupMenuButton<int>(
    tooltip: 'Video quality',
    onSelected: (id) async {
      final choice = qualities.where((q) => q.id == id).firstOrNull;
      if (id == -1 || choice != null) await controller?.setQuality(choice);
    },
    itemBuilder: (_) => [
      const PopupMenuItem(value: -1, child: Text('Auto')),
      for (final q in qualities)
        PopupMenuItem(value: q.id, child: Text('${q.width} × ${q.height}')),
    ],
    child: Text(current == null ? 'Quality' : 'Playing ${current!.height}p'),
  ),
```

## Sensor controls

Android and iOS combine touch and motion by default. Set `useSensor: false` or call `controller.setUseSensor(false)` for touch only. Each view keeps its own setting across video changes. Web supports mouse and touch only.

## Screen orientation

Orientation requests affect the entire app window. Omit `setOrientation()` to keep your app’s rotation settings.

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

## Playback lifecycle

Each view owns its controller and **disposes it automatically** when removed. Use the new controller from `onVideo360ViewCreated` if the view is recreated.

On Android and iOS, playback and motion tracking pause when the app becomes inactive. Only previously playing videos resume. Save the position separately if you need to restore it after process termination.

## Web setup

Use `Video360WebUri` for hosted videos or `Video360AssetUri` for Flutter assets. Local device files are unsupported.

- **Hosting** — Serve videos over HTTPS. For cross-origin playback, enable CORS for the video, playlists, segments and keys.
- **Autoplay** — Provide a Play button that calls `controller.play()` if the browser blocks autoplay.
- **HLS** — Use a playlist URL ending in `.m3u8`. If hls.js is unavailable, supported browsers use native HLS with automatic quality selection.
- **Fullscreen** — Request fullscreen from a tap or click. Listen to `Video360Orientation.webFullscreenChanges` to detect when the user exits.

### Use a different CDN or host hls.js yourself

The player first checks for a supported `window.Hls` and creates a separate instance for each source. If the global is missing or unusable, the player imports the configured ES module.

Set `Video360WebConfig.hlsScriptUrl` before `runApp()` to load a trusted hls.js ES module from another CDN.

```dart
Video360WebConfig.hlsScriptUrl =
    'https://cdn.example.com/vendor/hls.min.mjs';
```

For self-hosting, use a path such as `js/hls.min.mjs` relative to the page’s base URL. Serve the module with a JavaScript MIME type and allow its origin in your Content Security Policy.

Call `Video360WebConfig.reset()` or assign `null` to restore `Video360WebConfig.defaultHlsScriptUrl`. Changes apply to the next HLS load on web.

## Migrating existing code

| Previous API | Replacement |
| --- | --- |
| `url: videoUrl` | `source: Video360WebUri(videoUrl)` |
| `filePath: path` | `source: Video360FileUri(path)` |
| `isRepeat` | `loop` |

Remove `url` and `filePath` when using `source`.

## Troubleshooting

| Symptom | What to check first |
| --- | --- |
| The player stays still after launch. | Tap Play. Playback starts manually by default. For automatic playback, set `autoPlay: true` when loading the source. |
| There is sound but no visible video. | Give the view a width and height using `Expanded`, `SizedBox` or `AspectRatio`. Check whether the device can decode the video. |
| Manual quality selection is unavailable. | Check that the master playlist advertises at least two playable video renditions. A direct media playlist and native browser HLS playback offer no manual choices. |
| A network video fails on the web. | Check the browser’s Network panel for failed requests. Verify the direct media URL and [web server settings](#web-setup). |
| A bundled video cannot be found. | Match the spelling and capitalization in `Video360AssetUri` and `pubspec.yaml`. Rebuild after adding assets. |
| A downloaded file will not open. | Check that the download finished and the file still exists. A picker’s permission may have expired. See [local file access](#local-files-on-android-and-ios). |
| Moving the phone has no effect. | Check `useSensor` and try a physical Android or iOS device with motion sensors. Dragging is available without sensors. |
| The screen will not rotate. | Check the orientations allowed by the host app and the OS. To follow the app’s normal behavior, omit `setOrientation()`. |
| A controller stops responding after navigation. | Use the controller from the newly created view. The previous one was disposed when its view was removed. |

## Full sample

This [`material_ui`](#optional-ui-dependency-for-the-examples) example combines playback controls, progress updates and orientation handling. For a seek bar and quality menu, see the [example app](example/lib/main.dart).

```dart
import 'package:flutter/foundation.dart' show kIsWeb;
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
  final fullscreenChanges = Video360Orientation.webFullscreenChanges;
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
          StreamBuilder<bool>(
            stream: fullscreenChanges,
            initialData: Video360Orientation.isWebFullscreen,
            builder: (context, snapshot) {
              final expanded = kIsWeb ? snapshot.data == true : landscape;
              return IconButton(
                tooltip: kIsWeb
                    ? (expanded ? 'Exit fullscreen' : 'Enter fullscreen')
                    : (expanded ? 'Switch to portrait' : 'Switch to landscape'),
                icon: Icon(expanded ? Icons.fullscreen_exit : Icons.fullscreen),
                onPressed: () => controller?.setOrientation(
                  expanded
                      ? Video360Orientation.portrait
                      : Video360Orientation.landscape,
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Video360View(
                source: const Video360WebUri(
                  'https://naver.github.io/egjs-view360/pano/equirect/m3u8/equi.m3u8',
                ),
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
