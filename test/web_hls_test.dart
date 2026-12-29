@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:video_360/src/web/video_360_web_hls.dart';

String module(String code) =>
    Uri.dataFromString(code, mimeType: 'text/javascript').toString();

void main() {
  final unsupported = module('export function isSupported() { return false; }');
  final unavailable = module('throw new Error("module unavailable");');

  test('hls.js takes priority even on browsers with native HLS', () async {
    final hls = await Video360WebHls.create(
      (_) => fail('Native support should only be checked on fallback'),
      moduleUrl: module('''
        export function isSupported() { return true; }
        export default class Hls { destroy() {} }
      '''),
    );
    expect(hls, isNotNull);
    hls?.dispose();
  });

  test(
    'use native playback when hls.js is unsupported or cannot load',
    () async {
      for (final url in [unsupported, unavailable]) {
        for (final type in [
          'application/vnd.apple.mpegurl',
          'application/x-mpegURL',
        ]) {
          expect(
            await Video360WebHls.create(
              (mime) => mime == type ? 'maybe' : '',
              moduleUrl: url,
            ),
            isNull,
          );
        }
      }
    },
  );

  test(
    'report unsupported playback when neither backend is available',
    () async {
      await expectLater(
        Video360WebHls.create((_) => '', moduleUrl: unsupported),
        throwsUnsupportedError,
      );
    },
  );
}
