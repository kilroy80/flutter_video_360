import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

typedef _GL = web.WebGL2RenderingContext;

// Project a camera ray directly into an equirectangular video. No sphere mesh
// or additional JS rendering library is required.
const _vertex = '''#version 300 es
out vec2 screen;
void main() {
  screen = vec2(gl_VertexID == 1 ? 3.0 : -1.0, gl_VertexID == 2 ? 3.0 : -1.0);
  gl_Position = vec4(screen, 0.0, 1.0);
}
''';

const _fragment = '''#version 300 es
precision highp float;
in vec2 screen;
out vec4 color;
uniform sampler2D frame;
uniform vec2 camera;
uniform vec2 scale;
const float pi = 3.14159265359;
void main() {
  vec3 ray = normalize(vec3(screen * scale, 1.0));
  float s = sin(camera.y), c = cos(camera.y);
  ray.yz = mat2(c, -s, s, c) * ray.yz;
  vec2 uv = vec2(0.5 + (atan(ray.x, ray.z) + camera.x) / (2.0 * pi),
                 0.5 - asin(clamp(ray.y, -1.0, 1.0)) / pi);
  color = texture(frame, uv);
}
''';

class Panorama {
  Panorama(this.canvas, this.video) {
    final context = canvas.getContext('webgl2');
    if (context == null) throw UnsupportedError('WebGL 2 is required');
    gl = context as _GL;
    _initialize();
    canvas.addEventListener('webglcontextlost', _lost);
    canvas.addEventListener('webglcontextrestored', _restored);
    _resize.observe(canvas);
  }

  final web.HTMLCanvasElement canvas;
  final web.HTMLVideoElement video;
  late final web.WebGL2RenderingContext gl;
  late web.WebGLProgram _program;
  late web.WebGLTexture _texture;
  late web.WebGLUniformLocation? _camera;
  late web.WebGLUniformLocation? _scale;
  late final _lost = ((web.Event e) => e.preventDefault()).toJS;
  late final _restored = (() {
    _initialize();
    redraw();
  }).toJS;
  late final _resize = web.ResizeObserver(_scheduleDraw.toJS);
  double _yaw = 0, _pitch = 0, _x = 0, _y = 0;
  int? _animation;
  int? _videoFrame;
  late final _onAnimation = _render.toJS;
  late final _onVideoFrame = (() {
    _videoFrame = null;
    redraw();
  }).toJS;
  late final _supportsVideoFrames = video.has('requestVideoFrameCallback');
  bool _disposed = false;
  bool _needsUpload = true;

  void _initialize() {
    _program = gl.createProgram()!;
    void attach(int type, String source) {
      final shader = gl.createShader(type)!;
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      if (!(gl.getShaderParameter(
        shader,
        _GL.COMPILE_STATUS,
      ) as JSBoolean).toDart) {
        throw StateError(
          gl.getShaderInfoLog(shader) ?? 'Shader compilation failed',
        );
      }
      gl.attachShader(_program, shader);
      gl.deleteShader(shader);
    }

    attach(_GL.VERTEX_SHADER, _vertex);
    attach(_GL.FRAGMENT_SHADER, _fragment);
    gl.linkProgram(_program);
    if (!(gl.getProgramParameter(
      _program,
      _GL.LINK_STATUS,
    ) as JSBoolean).toDart) {
      throw StateError(
        gl.getProgramInfoLog(_program) ?? 'WebGL program failed',
      );
    }
    gl.useProgram(_program);
    _camera = gl.getUniformLocation(_program, 'camera');
    _scale = gl.getUniformLocation(_program, 'scale');
    _texture = gl.createTexture()!;
    gl.bindTexture(_GL.TEXTURE_2D, _texture);
    gl.texParameteri(_GL.TEXTURE_2D, _GL.TEXTURE_MIN_FILTER, _GL.LINEAR);
    gl.texParameteri(_GL.TEXTURE_2D, _GL.TEXTURE_WRAP_T, _GL.CLAMP_TO_EDGE);
  }

  void pan(bool start, double x, double y) {
    final longest = math.max(canvas.clientWidth, canvas.clientHeight);
    if (!start && longest > 0) {
      final sensitivity = math.pi / (2 * longest);
      _yaw += (_x - x) * sensitivity;
      _pitch = (_pitch + (y - _y) * sensitivity).clamp(
        -math.pi / 2,
        math.pi / 2,
      );
      _scheduleDraw();
    }
    _x = x;
    _y = y;
  }

  // Camera and size changes reuse the texture until a video frame arrives.
  void redraw() {
    _needsUpload = true;
    _scheduleDraw();
  }

  void _scheduleDraw() {
    if (_disposed || _animation != null) return;
    _animation = web.window.requestAnimationFrame(_onAnimation);
  }

  void _render(double time) {
    _animation = null;
    if (_disposed || gl.isContextLost()) return;
    // Resizing or clearing the canvas during a seek flashes a blank frame.
    // The seeked/loadeddata events request a redraw once a frame is available.
    if (video.seeking) return;
    final width = canvas.clientWidth;
    final height = canvas.clientHeight;
    final longest = math.max(width, height);
    if (width == 0 || height == 0) return;
    final ratio = math.min(web.window.devicePixelRatio, 4096 / longest);
    final w = (width * ratio).round(), h = (height * ratio).round();
    if (canvas.width != w) canvas.width = w;
    if (canvas.height != h) canvas.height = h;
    gl.viewport(0, 0, w, h);
    if (video.readyState < 2) {
      _needsUpload = true;
      gl.clear(_GL.COLOR_BUFFER_BIT);
      return;
    }
    gl.uniform2f(_camera, _yaw, _pitch);
    gl.uniform2f(_scale, width / longest, height / longest);
    if (_needsUpload) {
      gl.texImage2D(
        _GL.TEXTURE_2D,
        0,
        _GL.RGBA,
        _GL.RGBA.toJS,
        _GL.UNSIGNED_BYTE.toJS,
        video,
      );
      _needsUpload = false;
    }
    gl.drawArrays(_GL.TRIANGLES, 0, 3);
    if (!video.paused && !video.ended) {
      if (_supportsVideoFrames) {
        _videoFrame ??= video.requestVideoFrameCallback(_onVideoFrame);
      } else {
        redraw();
      }
    }
  }

  void dispose() {
    _disposed = true;
    if (_animation != null) web.window.cancelAnimationFrame(_animation!);
    if (_videoFrame != null) video.cancelVideoFrameCallback(_videoFrame!);
    _resize.disconnect();
    canvas.removeEventListener('webglcontextlost', _lost);
    canvas.removeEventListener('webglcontextrestored', _restored);
    gl.deleteTexture(_texture);
    gl.deleteProgram(_program);
  }
}
