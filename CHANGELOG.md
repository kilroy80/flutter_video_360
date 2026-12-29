## 1.0.0

### Migration

* **Web compatibility** — Prefer hls.js for quality selection and fall back to automatic native HLS playback when hls.js is unavailable.
* **Breaking change** — Replace `isRepeat` with `loop` on `Video360View` and `Video360Controller`. Looping and autoplay both default to `false`.
* Use Flutter 3.47.0 or later and Dart 3.13.0 or later in the 3.x series. Android now requires API 24 or later.
* Replace the deprecated `url` and `filePath` view parameters with `source`. See the [migration examples](README.md#migrating-existing-code).

### Features

* Allow apps to choose a CDN or self-host hls.js with `Video360WebConfig.hlsScriptUrl`.
* Add optional HLS quality selection and callbacks for available and active renditions. Auto remains the default. Android and web with hls.js support fixed renditions, while iOS 15 and later support preferred maximums. Try the selector in the example app.
* Play MP4 and HLS videos on Flutter web with WebGL 2, drag controls and browser fullscreen.
* Choose a network video (`Video360WebUri`), Flutter asset (`Video360AssetUri`) or local file (`Video360FileUri`, Android and iOS only).
* Switch videos with `controller.load()` or by updating the view’s `source`. Pass `source: null` to clear the video.
* Use `autoPlay` to start playback when a source loads. Call `play()` after a video ends to replay it from the beginning.
* Change looping and mobile motion controls during playback with `setLoop()` and `setUseSensor()`. The view also picks up changes to `loop`, `useSensor` and `onPlayInfo` when it rebuilds.
* Request portrait, landscape or system orientation with `setOrientation()`. On the web, landscape requests fullscreen.

### Platform changes and fixes

* Replace method channel calls and playback polling with Pigeon 31.1.0 and a playback stream for each view.
* Cancel playback subscriptions and release native resources when a view is replaced or removed.
* Upgrade AndroidX Media3 to 1.11.2. Reuse ExoPlayer when changing videos or resetting playback on Android, and allow pausing while buffering.
* Prevent oversized Metal textures in portrait mode on iOS and adjust the camera’s field of view when the player resizes.
* Stop SceneKit rendering and motion updates on iOS when playback pauses or the app becomes inactive.

## 0.0.11

* Fix packaging of `PrivacyInfo.xcprivacy` with Swift Package Manager on iOS.

## 0.0.10

* Require Dart 3.5.0 or later and Flutter 3.24.0 or later.
* Add Swift Package Manager support on iOS.
* Refactor the platform interface.

## 0.0.9

* Migrate from ExoPlayer to AndroidX Media3.
* Refactor the platform interface.

## 0.0.8

* Fix an Android release build issue.
* Fix an internal timer issue on iOS.

## 0.0.7

* Update Flutter support to version 3.0.0.

## 0.0.6

* Fix a memory leak on Android.

## 0.0.5

* Fix a gyroscope issue on Android.

## 0.0.4

* Update the Android base version to API 31.
* Support only the Flutter stable channel.

## 0.0.3

* Add the 360° video view on iOS.
* Replace the Android video activity with a video view.

## 0.0.2

* Fix a bug.

## 0.0.1

* Release the first version for Android.
