import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_360/src/video_360_controller.dart';
import 'package:video_360/src/video_360_source.dart';
import 'package:video_360/src/video_360_quality.dart';
import 'package:video_360/src/view/video_360_android_view.dart';
import 'package:video_360/src/view/video_360_ios_view.dart';

/// Callback invoked when the underlying [Video360View] platform view is created.
typedef Video360ViewCreatedCallback = void Function(
  Video360Controller controller,
);

/// Widget that embeds a 360-degree video player on Android, iOS, and web.
class Video360View extends StatefulWidget {
  /// Creates a [Video360View].
  const Video360View({
    super.key,
    required this.onVideo360ViewCreated,
    Video360Source? source,
    this.autoPlay = false,
    this.loop = false,
    this.useSensor = true,
    this.useAndroidViewSurface = true,
    this.onPlayInfo,
    this.onQualityListChanged,
    this.onCurrentQualityChanged,
    @Deprecated('Use source instead.') String? url,
    @Deprecated('Use source instead.') String? filePath,
  }) : assert(
         (source == null || (url == null && filePath == null)) &&
             (url == null || filePath == null),
         'Provide only one video source.',
       ),
       _source = source,
       _legacyUrl = url,
       _legacyFilePath = filePath;

  /// Called with a [Video360Controller] when the view is created.
  /// The video may still be loading when this callback runs.
  final Video360ViewCreatedCallback onVideo360ViewCreated;

  final Video360Source? _source;
  final String? _legacyUrl;
  final String? _legacyFilePath;

  /// Use [Video360WebUri] for network playback, [Video360FileUri] for a device file, or
  /// [Video360AssetUri] for a bundled video.
  Video360Source? get source {
    if (_legacyUrl != null) return Video360WebUri(_legacyUrl);
    if (_legacyFilePath != null) return Video360FileUri(_legacyFilePath);
    return _source;
  }

  @Deprecated('Use source instead.')
  String? get url => source is Video360WebUri ? source?.value : null;

  @Deprecated('Use source instead.')
  String? get filePath => source is Video360FileUri ? source?.value : null;

  /// Start playback when the initial or replacement source loads.
  final bool autoPlay;

  /// Repeat the video when it ends. Changes preserve the playback position.
  final bool loop;

  /// Enable device motion alongside touch on Android and iOS.
  final bool useSensor;

  /// Whether to use `AndroidViewSurface` for hybrid composition on Android.
  final bool? useAndroidViewSurface;

  /// Optional callback invoked when playback state changes.
  final Video360ControllerPlayInfo? onPlayInfo;

  /// Available HLS renditions. Empty for non-HLS sources.
  final ValueChanged<List<Video360Quality>>? onQualityListChanged;

  /// Active rendition, including automatic changes. Null until known.
  final ValueChanged<Video360Quality?>? onCurrentQualityChanged;

  @override
  State<Video360View> createState() => _Video360ViewState();
}

class _Video360ViewState extends State<Video360View> {
  final String viewName = 'kino_video_360';
  Video360Controller? controller;
  int? _pendingViewId;

  Size get _viewportSize {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size : Size.zero;
  }

  @override
  void didUpdateWidget(Video360View oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.source?.checkSupported();
    controller?.updateQualityCallbacks(
      widget.onQualityListChanged,
      widget.onCurrentQualityChanged,
    );
    controller?.updateCallback(widget.onPlayInfo);
    final sensorChanged = widget.useSensor != oldWidget.useSensor;
    if (widget.source != oldWidget.source) {
      final size = _viewportSize;
      controller?.load(
        source: widget.source,
        autoPlay: widget.autoPlay,
        loop: widget.loop != oldWidget.loop ? widget.loop : null,
        useSensor: sensorChanged ? widget.useSensor : null,
        width: size.width,
        height: size.height,
      );
      return;
    }
    if (sensorChanged) controller?.setUseSensor(widget.useSensor);
    if (widget.loop != oldWidget.loop) controller?.setLoop(widget.loop);
  }

  @override
  void dispose() {
    controller?.dispose();
    controller = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    widget.source?.checkSupported();
    if (kIsWeb) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (details) => _pan(true, details.localPosition),
        onPanUpdate: (details) => _pan(false, details.localPosition),
        child: HtmlElementView(
          viewType: viewName,
          onPlatformViewCreated: _onPlatformViewCreated,
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _createAndroidView();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      return GestureDetector(
        child: Video360IOSView(
          viewType: viewName,
          onPlatformViewCreated: _onPlatformViewCreated,
        ),
        onPanStart: (details) => _pan(true, details.localPosition),
        onPanUpdate: (details) => _pan(false, details.localPosition),
      );
    }
    return Center(
      child: Text(
        '$defaultTargetPlatform is not supported by the video360_view plugin',
      ),
    );
  }

  void _pan(bool start, Offset point) {
    controller?.onPanUpdate(start, point.dx, point.dy);
  }

  Future<void> _onPlatformViewCreated(int id) async {
    if (!mounted || controller?.id == id || _pendingViewId == id) return;
    _pendingViewId = id;
    // UIKit can finish creating the view before Flutter's first layout.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || _pendingViewId != id) return;
    _pendingViewId = null;
    controller?.dispose();
    final size = _viewportSize;

    final createdController = Video360Controller(
      id: id,
      source: widget.source,
      autoPlay: widget.autoPlay,
      loop: widget.loop,
      useSensor: widget.useSensor,
      onPlayInfo: widget.onPlayInfo,
      onQualityListChanged: widget.onQualityListChanged,
      onCurrentQualityChanged: widget.onCurrentQualityChanged,
      width: size.width,
      height: size.height,
    );

    controller = createdController;
    widget.onVideo360ViewCreated(createdController);
  }

  Widget _createAndroidView() {
    return widget.useAndroidViewSurface == true
        ? PlatformViewLink(
            viewType: viewName,
            surfaceFactory: (context, controller) {
              return AndroidViewSurface(
                controller: controller as AndroidViewController,
                gestureRecognizers:
                    const <Factory<OneSequenceGestureRecognizer>>{},
                hitTestBehavior: PlatformViewHitTestBehavior.opaque,
              );
            },
            onCreatePlatformView: (params) {
              return PlatformViewsService.initSurfaceAndroidView(
                  id: params.id,
                  viewType: viewName,
                  layoutDirection: TextDirection.ltr,
                  creationParams: <String, dynamic>{},
                  creationParamsCodec: const StandardMessageCodec(),
                  onFocus: () {
                    params.onFocusChanged(true);
                  },
                )
                ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
                ..addOnPlatformViewCreatedListener(_onPlatformViewCreated)
                ..create();
            },
          )
        : Video360AndroidView(
            viewType: viewName,
            onPlatformViewCreated: _onPlatformViewCreated,
          );
  }
}
