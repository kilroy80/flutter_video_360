## 1.0.0

* Add WebGL 2 playback on Flutter web with MP4, HLS, drag controls, and fullscreen.
* Replay from the beginning when `play()` is called after a non-looping video ends.
* Require Flutter 3.47.0, Dart 3.13.0, and Android API 24 or later.
* Update : Upgrade AndroidX Media3 to 1.11.2.
* Refactor : Replace MethodChannel calls and playback polling with Pigeon 31.1.0 and per-view playback streams.
* **Breaking**: Replace `isRepeat` with `loop` on `Video360View` and `Video360Controller`.
* Add `autoPlay` and `controller.setLoop(bool)`. Both automatic playback and looping default to off.
* Apply changes to `url`, `loop`, and `onPlayInfo` when `Video360View` rebuilds.
* Fix : Cancel playback subscriptions and release native resources when a view is replaced or removed.
* Fix : Reuse ExoPlayer when changing videos or resetting playback on Android, and allow pausing while buffering.
* Fix : Prevent oversized Metal textures in portrait mode on iOS and adjust the camera field of view when the player resizes.
* Fix : Stop SceneKit rendering and motion updates on iOS when playback pauses or the app becomes inactive.

## 0.0.11

* Fix : Bundling PrivacyInfo.xcprivacy when using SPM on iOS

## 0.0.10

* Require minimum Dart 3.5.0 and Flutter 3.24.0
* Feat : Support iOS Swift Package Manager
* Refactor: Platform Interface

## 0.0.9

* Feat : Replace Exoplayer -> AndroidX Media3
* Refactor: Platform Interface

## 0.0.8

* Fix : Android release build bug
* Fix : iOS Inner Timer bug

## 0.0.7

* Feat : Upgrade Flutter support version 3.0.0

## 0.0.6

* Fix : Fixed an Android Memory Leak

## 0.0.5

* Fix : Fixed an Android Gyroscope Bug

## 0.0.4

* Feat : Upgrade Android Base Version 31
* Fix : Only Flutter Stable Branch Support

## 0.0.3

* Feat : iOS 360 View Add
* Refactor : Android Video Activity > Video View

## 0.0.2

* Bug fix

## 0.0.1

* First release with Android Only.