# video_360

Play 360° video in Flutter on Android, iOS and the web. Drag to look around, or turn your phone to change the view. Use an **equirectangular** video, a flat panorama that covers the whole sphere and is usually twice as wide as it is tall.

**Want to try it first?** [Run the example app](example/README.md) from a checkout of this repository. It includes playback controls and uses an online video.

[Install](#installation) · [Quick start](#quick-start) · [Video sources](#video-sources) · [View options](#view-options) · [Playback controls](#playback-controls) · [HLS quality](#hls-quality) · [Web setup](#web-setup) · [Troubleshooting](#troubleshooting) · [Full sample](#full-sample)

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

Use Flutter 3.47.0 or later with Dart 3.13.0 or later in the 3.x series.

- **Android** requires Android 7.0 (API 24) or later.
- **iOS** users can follow the example app, which targets iOS 15.0. The plugin declares iOS 12.0 in its native package files. Use a deployment target supported by your Flutter SDK and dependencies.
- **Web** requires a browser with WebGL 2. For streaming requirements, see [Web setup](#web-setup).

Add `video_360` from the directory containing your app’s `pubspec.yaml`.

```sh
flutter pub add video_360
```

## Quick start

### Optional UI dependency for the examples

The examples on this page use `material_ui` for buttons and layout. If you use your own controls, skip this step. To run the examples unchanged, add `material_ui` to your app if you haven’t already.

```sh
flutter pub add material_ui
```

### Play your first video

Replace `lib/main.dart` in a test app with the code below. It streams a public video over the internet using HTTP Live Streaming (HLS). You do not need to download a video first.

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

Run `flutter run` with a mobile device connected or `flutter run -d chrome` for the web. Once the player appears, **tap Play** and drag across the video. Playback starts manually by default. If a browser blocks playback while the stream loads, tap Play again.

### How the player works

1. `Video360View` displays the video. `Expanded` gives it the space above the button.
2. `source` tells the view where to find the video. Change this line to play your own video.
3. `onVideo360ViewCreated` gives you the controller for this view. The button uses it to start playback. The callback signals that the view exists. The video may still be buffering.

## Video sources

Pass one `Video360Source` to the view’s `source` parameter. Choose the type based on where the video is stored.

| Where is the video? | Source | When to use it |
| --- | --- | --- |
| On a server | `Video360WebUri(videoUrl)` | Stream without bundling the video. |
| In your Flutter project | `Video360AssetUri('assets/videos/tour.mp4')` | Ship a video that is available immediately after installation. |
| Already on the phone | `Video360FileUri(localFile.absolute.path)` | Play a completed download or a file selected by the user. Mobile only. |

### Network videos

Despite its name, `Video360WebUri` works on all three platforms. Pass the direct HTTPS URL of an MP4 file or an HLS playlist (`.m3u8`). A link to a page containing a video player usually points to HTML and cannot be played directly.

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

Use the exact asset key from `pubspec.yaml`, including spaces. Use forward slashes and omit any leading slash, `./` or `../`. Invalid keys throw `ArgumentError`. On mobile, the video works offline and increases the installation size. On the web, Flutter serves the asset with your site. For large videos that users may never watch, consider streaming or downloading them on demand.

### Local files on Android and iOS

Use `Video360FileUri` when your app already has a readable file. For example, if your download code returns a `dart:io` file named `localFile`, pass its absolute path. The following snippet assumes that `localFile` is already in scope.

```dart
source: Video360FileUri(localFile.absolute.path),
```

**A file path tells the player where to look. It does not grant read access.** For offline playback without a storage permission prompt, download the MP4 into your app’s own Documents or Application Support directory. Your app handles downloads, file selection and permissions. Wait for the download to finish before starting playback.

| Where is the video? | Can the app play it? |
| --- | --- |
| Your app’s Documents or Application Support directory | Yes. No storage permission prompt is needed for your own files. |
| Your app’s cache or temporary directory | Yes, while the file exists. The system may remove it to free space. |
| A video the user selected in Photos, Files or Downloads | Only while your app has read access. For later playback, copy the selected video into your app’s storage while access is valid. |
| Another app’s private directory | A path alone cannot open it. Obtain a shared or exported copy. |
| A file on the browser user’s device | Unsupported. Serve it from a web server and use `Video360WebUri`. |

Keep the file readable throughout playback. The plugin passes its location to the native player without loading the entire video into Dart memory.

- **Android and iOS** accept an absolute path or an encoded `file://` URI. Pass a raw path directly, even if it contains spaces, Unicode or `#`. The plugin encodes it for you.
- **Android** also accepts a `content://` URI from a picker or content provider. Keep the read grant valid. A saved URI string alone may stop working after an app restart.
- **iOS** may give temporary access to files outside the app’s sandbox. If your picker returns a security-scoped URL, your app or picker must manage access. Copying the file into the app’s directory simplifies reuse.

See [Android app-specific storage](https://developer.android.com/training/data-storage/app-specific) and [Apple security-scoped URLs](https://developer.apple.com/documentation/foundation/nsurl) for platform details.

### Migrating existing code

Replace the deprecated `url: videoUrl` with `source: Video360WebUri(videoUrl)` and `filePath: path` with `source: Video360FileUri(path)`. Remove the old argument when you add `source`. If you used `isRepeat`, rename it to `loop`.

## View options

Use these parameters when creating a `Video360View`. For example, add `autoPlay: true` and `loop: true` to start automatically and repeat the video.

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

Add `onPlayInfo` to the `Video360View` in the [quick start](#quick-start), just below `onVideo360ViewCreated`. Each time the playback position or state changes, the callback receives a `Video360PlayInfo` snapshot.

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

The quick start stores the controller in a local variable. In a `StatefulWidget`, keep it in a field on your `State` class so it survives rebuilds. Add these fields and methods inside your `State` class.

```dart
Video360Controller? controller;

void onPlayerReady(Video360Controller player) {
  controller = player;
}

Future<void> changeVideo(String videoUrl) async {
  await controller?.load(source: Video360WebUri(videoUrl), autoPlay: true);
}
```

Set `onVideo360ViewCreated: onPlayerReady` on the view. Call `changeVideo(videoUrl)` from a button or menu when the user chooses another video. Alternatively, update the widget’s `source` and rebuild it. Rebuilding with the same source type and value keeps the current position. To replay from the beginning, call `reset()` and then `play()`.

Each `load()` defaults to manual playback and keeps the current loop and sensor settings unless you override them. Use `controller?.load(source: null)` to clear the video.

### Controller methods

Call these methods on the controller, for example `await controller?.stop()`. All positions and offsets are in **milliseconds**. Use `jumpTo` for a point on the timeline and `seekTo` for a change relative to the current position.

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

**Auto is the default.** The player adapts to network conditions without any extra code. The plugin never adds a quality menu to your view. To offer a choice, use an HLS master playlist that lists several video qualities. Each version of the same video is called a rendition.

The quick start uses a single rendition. To try the menu, open the [example app](example/README.md#try-the-quality-menu) and select **360° flight (quality demo)** from the playback options. The flight stream offers four resolutions from 480 × 240 to 1024 × 512.

### Show an optional menu

Keep these fields in your widget’s `State` class.

```dart
Video360Controller? controller;
List<Video360Quality> qualities = const [];
Video360Quality? current;
```

Add these arguments to `Video360View`. The first callback supplies the choices. The second reports what the player is showing, even in Auto mode.

```dart
onVideo360ViewCreated: (player) => controller = player,
onQualityListChanged: (list) => setState(() => qualities = list),
onCurrentQualityChanged: (quality) => setState(() => current = quality),
```

Place this widget in the same `Column` as the player. It hides the menu for MP4, an empty player and a single rendition. The example uses `-1` as a menu value for Auto because selecting a null popup item would dismiss the menu.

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

### Control quality without a menu

| Controller API | Behavior |
| --- | --- |
| `await controller.getQualityList()` | Returns the available renditions. The list can be empty while the playlist loads. |
| `await controller.setQuality(choice)` | Requests a rendition from the current list. The switch can take time or briefly buffer. |
| `await controller.setQuality(null)` | Restores Auto. Loading another source also restores Auto. |
| `controller.selectedQuality` | The requested rendition, or `null` in Auto mode. |
| `controller.qualityMode` | Reports `Video360QualityMode.auto`, `.fixed` or `.maximum`. |
| `await controller.getCurrentQuality()` | Returns the active rendition or `null` while unknown. |

On Android and web with hls.js, a manual selection fixes the rendition until you return to Auto or load another video. On iOS 15 and later, AVPlayer treats the resolution and bitrate as preferred upper limits. It may play a lower resolution. Label the choice **Max** on iOS. Earlier iOS versions retain automatic playback.

`Video360Quality` provides `width` and `height` in pixels, `bitrate` in bits per second and an `id` local to the current list. Unknown values are zero. When the player can only identify the displayed dimensions, the current quality may have ID `-1`. Always select an entry from the latest list. Passing an unavailable rendition throws `ArgumentError`.

## Sensor controls

Dragging works on every platform. On Android and iOS, device motion is also enabled by default. Set `useSensor: false` on the view for touch only. To change the setting during playback, call `await controller?.setUseSensor(false)` or `await controller?.setUseSensor(true)`.

Each player keeps its own sensor setting. Changing it leaves the playback position unchanged. The web uses mouse or touch gestures only.

## Screen orientation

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

## Playback lifecycle

Each `Video360View` has its own controller and playback position. If you display multiple videos, store each controller separately.

On Android and iOS, playback and motion tracking pause when the app becomes inactive. When the app returns, each view resumes only if it was playing. A manually paused video stays paused. This behavior applies while the view survives. Save the position in your app if you need to restore playback after process termination.

Removing a `Video360View` disposes its controller. If you recreate the view, use the new controller from `onVideo360ViewCreated`.

## Web setup

Use `Video360AssetUri` for a declared Flutter asset or `Video360WebUri` for a server URL. A path such as `Video360WebUri('/videos/tour.mp4')` points to a file served by your website. Passing `Video360FileUri` or a device-only `file:` or `content:` URL throws `UnsupportedError`.

- Serve HTTPS video from HTTPS pages. For cross-origin media, configure Cross-Origin Resource Sharing (CORS) to allow your app’s origin to fetch the video, HLS playlists, segments and keys.
- Browsers may block autoplay with audio. Provide a Play button that calls `controller.play()` from a user gesture.
- For HLS, use a URL path ending in `.m3u8`. Query parameters are fine. By default, both JavaScript and WebAssembly builds use [hls.js 1.7.5 (Full)](https://cdn.jsdelivr.net/npm/hls.js@1.7.5/dist/hls.min.mjs) on demand. The Full build supports HLS streams with separate audio playlists, including the 360° flight demo. If hls.js is unsupported or fails to load, the plugin uses native HLS when the browser supports it. Native playback uses Auto only. The quality list stays empty and the example hides the menu. If you use a Content Security Policy, allow the module origin (by default `https://cdn.jsdelivr.net`) in `script-src`.
- Request fullscreen from a user gesture. Both `portrait` and `system` exit fullscreen initiated by the plugin. Use `Video360Orientation.isWebFullscreen` and `Video360Orientation.webFullscreenChanges` to keep controls in sync when the user presses Escape.

### Use a different CDN or host hls.js yourself

The default URL is available as `Video360WebConfig.defaultHlsScriptUrl`. To change the CDN or release, set the full URL of a trusted hls.js ES module before `runApp()`. Replace the example URL with your module URL. The video playlist still goes in `Video360WebUri`.

```dart
Video360WebConfig.hlsScriptUrl =
    'https://cdn.example.com/vendor/hls.min.mjs';
```

For a self-hosted copy at `web/js/hls.min.mjs`, set `Video360WebConfig.hlsScriptUrl = 'js/hls.min.mjs'`. Relative paths resolve against the page’s base URL. Serve the module with a JavaScript MIME type and allow its origin in your Content Security Policy.

Call `Video360WebConfig.reset()` or assign `null` to restore the default URL. Changes apply to the next HLS load across all web players. Active streams, MP4 playback and native Android and iOS players are unaffected.

## Troubleshooting

| Symptom | What to check first |
| --- | --- |
| The player stays still after launch. | Tap Play. Playback starts manually by default. For automatic playback, set `autoPlay: true` when loading the source. |
| There is sound but no visible video. | Give the view a width and height using `Expanded`, `SizedBox` or `AspectRatio`. Check whether the device can decode the video. |
| No quality menu appears in the example. | Check that the master playlist advertises at least two playable video renditions. A direct media playlist and native browser HLS playback offer no manual choices. |
| A network video fails on the web. | Check the browser’s Network panel for failed requests. Verify the direct media URL and [web server settings](#web-setup). |
| A bundled video cannot be found. | Match the spelling and capitalization in `Video360AssetUri` and `pubspec.yaml`. Rebuild after adding assets. |
| A downloaded file will not open. | Check that the download finished and the file still exists. A picker’s permission may have expired. See [local file access](#local-files-on-android-and-ios). |
| Moving the phone has no effect. | Check `useSensor` and try a physical Android or iOS device with motion sensors. Dragging is available without sensors. |
| The screen will not rotate. | Check the orientations allowed by the host app and the OS. To follow the app’s normal behavior, omit `setOrientation()`. |
| A controller stops responding after navigation. | Use the controller from the newly created view. The previous one was disposed when its view was removed. |

## Full sample

This example uses [`material_ui`](#optional-ui-dependency-for-the-examples) for playback buttons, elapsed time and display controls. The video loops. Tap Play if the browser blocks autoplay.

Paste the code below into `lib/main.dart`. The `ValueListenableBuilder` rebuilds only the time display when progress changes.

For a more complete interface with a timeline slider, see the [example app](example/lib/main.dart). Follow the [example app instructions](example/README.md) to run it.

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
