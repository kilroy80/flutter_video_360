@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:video_360/video_360.dart';
import 'package:video_360/video_360_platform_interface.dart';

class _WebPlayer extends Video360Platform {
  final urls = <String>[];

  @override
  Future<void> init(
    int viewId,
    String url,
    double width,
    double height,
    bool loop,
  ) async {
    urls.add(url);
  }

  @override
  Future<void> dispose(int viewId) async {}
}

void main() {
  test(
    'web accepts server paths and rejects device files before loading',
    () async {
      final original = Video360Platform.instance;
      final player = _WebPlayer();
      Video360Platform.instance = player;
      addTearDown(() => Video360Platform.instance = original);
      const local = Video360FileUri('/tmp/movie.mp4');
      expect(
        () => Video360Controller(id: 1, source: local),
        throwsUnsupportedError,
      );
      const hosted = Video360WebUri('/videos/movie.mp4');
      final controller = Video360Controller(id: 2, source: hosted);
      for (final source in [
        local,
        const Video360WebUri('file:///tmp/movie.mp4'),
        const Video360WebUri('content://media/42'),
      ]) {
        await expectLater(
          controller.load(source: source),
          throwsUnsupportedError,
        );
      }
      expect(controller.source, hosted);
      expect(player.urls, [hosted.value]);
      const asset = Video360AssetUri('assets/blue_360.mp4');
      await controller.load(source: asset);
      expect(player.urls.last, 'assets/assets/blue_360.mp4');
      expect(
        Uri.parse('https://example.org/demo/')
            .resolve(player.urls.last)
            .toString(),
        'https://example.org/demo/assets/assets/blue_360.mp4',
      );
      await controller.load(source: null);
      expect(player.urls.last, isEmpty);
      await controller.dispose();
    },
  );
}
