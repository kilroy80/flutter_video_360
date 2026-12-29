@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:video_360/src/web/video_360_web_hls.dart';
import 'package:video_360/video_360.dart';

String module(String code) =>
    Uri.dataFromString(code, mimeType: 'text/javascript').toString();

void main() {
  tearDown(Video360WebConfig.reset);
  final unsupported = module('export function isSupported() { return false; }');
  final unavailable = module('throw new Error("module unavailable");');

  Future<void> installGlobal(String support) async {
    final previous = globalContext['Hls'];
    addTearDown(() => globalContext['Hls'] = previous);
    await importModule(
      module('''
      globalThis.Hls = class {
        static isSupported() { return $support; }
        destroy() {}
      };
    ''').toJS,
    ).toDart;
  }

  test('reuse a supported global even when the module cannot load', () async {
    await installGlobal('true');
    Video360WebConfig.hlsScriptUrl = unavailable;
    final hls = await Video360WebHls.create((_) => '');
    expect(hls, isNotNull);
    hls?.dispose();
  });

  test('fall back to the module when the global is unsupported', () async {
    await installGlobal('false');
    Video360WebConfig.hlsScriptUrl = module('''
      export function isSupported() { return true; }
      export default class Hls { destroy() {} }
    ''');
    final hls = await Video360WebHls.create((_) => '');
    expect(hls, isNotNull);
    hls?.dispose();
  });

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
