import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool _requested = false;

bool get isFullscreen => web.document.fullscreenElement != null;
Stream<bool> get fullscreenChanges =>
    const web.EventStreamProvider<web.Event>('fullscreenchange')
        .forTarget(web.document)
        .map((_) => isFullscreen);

Future<void> applyFullscreen(bool landscape) async {
  final doc = web.document;
  if (!doc.fullscreenEnabled) return;
  if (landscape) {
    if (isFullscreen) return;
    try {
      await doc.documentElement!.requestFullscreen().toDart;
      _requested = true;
      fullscreenChanges
          .firstWhere((active) => !active)
          .then((_) => _requested = false);
      await web.window.screen.orientation.lock('landscape').toDart;
    } catch (_) {
      // Desktop browsers may allow fullscreen without an orientation lock.
    }
  } else if (_requested) {
    _requested = false;
    if (isFullscreen && doc.fullscreenElement == doc.documentElement) {
      await doc.exitFullscreen().toDart;
    }
  }
}
