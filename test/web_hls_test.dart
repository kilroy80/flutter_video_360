@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:video_360/src/web/video_360_web_hls.dart';
import 'package:video_360/video_360.dart';

String module(String code) =>
    Uri.dataFromString(code, mimeType: 'text/javascript').toString();

void main() {
  tearDown(Video360WebConfig.reset);
  final unsupported = module('export function isSupported() { return false; }');
  final unavailable = module('throw new Error("module unavailable");');

  test('hls.js takes priority even on browsers with native HLS', () async {
    Video360WebConfig.hlsScriptUrl = module('''
        export function isSupported() { return true; }
        export default class Hls { destroy() {} }
      ''');
    final hls = await Video360WebHls.create(
      (_) => fail('Native support should only be checked on fallback'),
    );
    expect(hls, isNotNull);
    hls?.dispose();
  });

  test(
    'use native playback when hls.js is unsupported or cannot load',
    () async {
      for (final url in [unsupported, unavailable]) {
        Video360WebConfig.hlsScriptUrl = url;
        for (final type in [
          'application/vnd.apple.mpegurl',
          'application/x-mpegURL',
        ]) {
          expect(
            await Video360WebHls.create((mime) => mime == type ? 'maybe' : ''),
            isNull,
          );
        }
      }
    },
  );

  test(
    'report unsupported playback when neither backend is available',
    () async {
      Video360WebConfig.hlsScriptUrl = unsupported;
      await expectLater(
        Video360WebHls.create((_) => ''),
        throwsUnsupportedError,
      );
    },
  );
}
