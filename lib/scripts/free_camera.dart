import 'dart:ffi';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/input.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';
import 'package:win32/win32.dart' as win32;

// Har bir (scene, camera) juftligi uchun holat.
final _states = <_FreeCamKey, _FreeCamState>{};

/// Erkin uchar kamera boshqaruvi.
///
/// ESC bosilsa `true` qaytaradi (chiqish signali).
///
/// ```dart
/// // onFixedStep ichida:
/// @override
/// bool onFixedStep(double dt) => freeCameraController(scene, dt);
///
/// // yoki scriptFixedLoop ichida:
/// scriptFixedLoop: (object, dt, getIt) {
///   if (freeCameraController(getIt<GameScene>(), dt)) shouldExit = true;
/// },
/// ```
bool freeCameraController(
  GameScene scene,
  double deltaSeconds, {
  double moveSpeed = 5.0,
  double boostMultiplier = 4.0,
  double lookSensitivity = 0.0025,
}) {
  final camera = scene.camera;
  final window = scene.window;
  if (camera == null || window == null) return false;
  if (!window.isFocused) {
    _stateOf(scene, camera)._mouseLookActive = false;
    return false;
  }

  final input = Input(window);

  if (input.keyDown(Key.escape)) return true;

  final st = _stateOf(scene, camera);
  st._init(camera);

  final windowHandle = win32.GetForegroundWindow();
  var mouseDelta = Vector2.zero();
  if (input.keyDown(Key.mouseRight)) {
    if (st._mouseLookActive) {
      mouseDelta = _readMouseDelta(windowHandle);
    } else {
      _centerCursor(windowHandle);
      st._mouseLookActive = true;
    }
  } else {
    st._mouseLookActive = false;
  }

  st._yaw += mouseDelta.x * lookSensitivity;
  st._pitch = (st._pitch - mouseDelta.y * lookSensitivity)
      .clamp(-1.553, 1.553)
      .toDouble();

  final forward = Vector3(
    math.sin(st._yaw) * math.cos(st._pitch),
    math.sin(st._pitch),
    -math.cos(st._yaw) * math.cos(st._pitch),
  );
  final right = Vector3(math.cos(st._yaw), 0, math.sin(st._yaw));

  final movement = Vector3.zero();
  if (input.keyDown(Key.w)) movement.add(forward);
  if (input.keyDown(Key.s)) movement.sub(forward);
  if (input.keyDown(Key.d)) movement.add(right);
  if (input.keyDown(Key.a)) movement.sub(right);
  if (input.keyDown(Key.e) || input.keyDown(Key.space)) movement.y += 1;
  if (input.keyDown(Key.q) || input.keyDown(Key.ctrl)) movement.y -= 1;

  if (movement.length2 > 0) {
    movement.normalize();
    final speed =
        math.max(moveSpeed, st._targetDistance * 0.02) *
        (input.keyDown(Key.shift) ? boostMultiplier : 1.0) *
        deltaSeconds;
    camera.position.add(movement * speed);
  }

  camera.target.setFrom(camera.position + forward * st._targetDistance);
  return false;
}

// ---------------------------------------------------------------------------
// Ichki holat
// ---------------------------------------------------------------------------

_FreeCamState _stateOf(GameScene scene, PerspectiveCamera camera) =>
    _states.putIfAbsent(_FreeCamKey(scene, camera), _FreeCamState.new);

class _FreeCamKey {
  _FreeCamKey(this.scene, this.camera);
  final GameScene scene;
  final PerspectiveCamera camera;

  @override
  bool operator ==(Object o) =>
      o is _FreeCamKey &&
      identical(o.scene, scene) &&
      identical(o.camera, camera);

  @override
  int get hashCode =>
      Object.hash(identityHashCode(scene), identityHashCode(camera));
}

class _FreeCamState {
  bool _mouseLookActive = false;
  bool _initialized = false;
  double _yaw = 0.0;
  double _pitch = 0.0;
  double _targetDistance = 5.0;

  void _init(PerspectiveCamera camera) {
    if (_initialized) return;
    final dir = camera.target - camera.position;
    _targetDistance = dir.length;
    _yaw = math.atan2(dir.x, -dir.z);
    _pitch = math.asin((dir.y / _targetDistance).clamp(-1.0, 1.0));
    _initialized = true;
  }
}

// ---------------------------------------------------------------------------
// Sichqoncha yordamchilari (win32 faqat shu yerda)
// ---------------------------------------------------------------------------

Vector2 _readMouseDelta(win32.HWND windowHandle) {
  final rect = calloc.allocate<win32.RECT>(sizeOf<win32.RECT>());
  final point = calloc.allocate<win32.POINT>(sizeOf<win32.POINT>());
  try {
    win32.GetClientRect(windowHandle, rect);
    point.ref
      ..x = (rect.ref.right - rect.ref.left) ~/ 2
      ..y = (rect.ref.bottom - rect.ref.top) ~/ 2;
    win32.ClientToScreen(windowHandle, point);
    final cx = point.ref.x;
    final cy = point.ref.y;
    win32.GetCursorPos(point);
    final delta = Vector2(
      (point.ref.x - cx).toDouble(),
      (point.ref.y - cy).toDouble(),
    );
    if (delta.x != 0 || delta.y != 0) win32.SetCursorPos(cx, cy);
    return delta;
  } finally {
    calloc.free(point);
    calloc.free(rect);
  }
}

void _centerCursor(win32.HWND windowHandle) {
  final rect = calloc.allocate<win32.RECT>(sizeOf<win32.RECT>());
  final point = calloc.allocate<win32.POINT>(sizeOf<win32.POINT>());
  try {
    win32.GetClientRect(windowHandle, rect);
    point.ref
      ..x = (rect.ref.right - rect.ref.left) ~/ 2
      ..y = (rect.ref.bottom - rect.ref.top) ~/ 2;
    win32.ClientToScreen(windowHandle, point);
    win32.SetCursorPos(point.ref.x, point.ref.y);
  } finally {
    calloc.free(point);
    calloc.free(rect);
  }
}
