import 'package:flutter_test/flutter_test.dart';
import 'package:video_360/video_360.dart';

void main() {
  tearDown(Video360WebConfig.reset);

  test('uses the full custom CDN URL and restores the default', () {
    const defaultUrl =
        'https://cdn.jsdelivr.net/npm/hls.js@1.7.5/dist/hls.light.min.mjs';
    const customUrl = 'https://cdn.example.org/vendor/player.mjs?key=a%2Fb&v=2';
    expect(Video360WebConfig.hlsScriptUrl, defaultUrl);
    Video360WebConfig.hlsScriptUrl = customUrl;
    expect(Video360WebConfig.hlsScriptUrl, customUrl);
    Video360WebConfig.reset();
    expect(Video360WebConfig.hlsScriptUrl, defaultUrl);
  });

  test('accepts self-hosted paths and rejects blank overrides', () {
    Video360WebConfig.hlsScriptUrl = '/js/hls.mjs';
    expect(() => Video360WebConfig.hlsScriptUrl = ' ', throwsArgumentError);
    expect(Video360WebConfig.hlsScriptUrl, '/js/hls.mjs');
    Video360WebConfig.hlsScriptUrl = null;
    expect(
      Video360WebConfig.hlsScriptUrl,
      Video360WebConfig.defaultHlsScriptUrl,
    );
  });
}
