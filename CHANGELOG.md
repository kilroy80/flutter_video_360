## 1.0.0

* **Flutter web support** — Play 360° MP4 and HLS videos with WebGL 2 in JavaScript and WebAssembly builds.
* **HLS quality selection** — Auto is the default. Select a fixed quality on Android and web with hls.js, or set a preferred maximum on iOS 15 and later.
* **Web streaming** — Support HLS playback with native fallback and a configurable hls.js script URL.
* **Video sources** — Play network streams and bundled Flutter assets on all platforms, plus local files on Android and iOS. Switch videos with `controller.load()`.
* **Playback controls** — Start videos automatically with `autoPlay`, toggle looping with `setLoop()` and call `play()` to replay a finished video.
* **Mobile controls** — Toggle motion tracking per player with `setUseSensor()` and request a screen orientation with `setOrientation()`.
* **Playback lifecycle** — Replace polling with per-view playback streams. On mobile, pause when the app becomes inactive and resume only videos that were playing.
* **Breaking change** — Replace `isRepeat` with `loop` on `Video360View` and `Video360Controller`. Both `loop` and `autoPlay` default to `false`.
* **Deprecation** — Replace `url: videoUrl` with `source: Video360WebUri(videoUrl)`. Existing `url` calls still work.
* **Minimum requirements** — Flutter 3.47.0, Dart 3.13.0 and Android API 24.

## 0.0.11

* Bundle `PrivacyInfo.xcprivacy` with Swift Package Manager on iOS.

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
