import 'dart:ffi';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';
import 'package:win32/win32.dart' as win32;

// Har bir chaqiruv o'rtasida saqlanadigan holatlar.
// Key — sahna + kamera juftligi.
final _states = <_FreeCamKey, _FreeCamState>{};

/// Erkin kamera boshqaruvi (fly camera).
///
/// Oddiy top-level funksiya — class yo'q, instance yo'q.
/// [scriptFixedLoop] lambdasi ichida yoki bevosita loop ichida chaqiriladi:
///
/// ```dart
/// // scriptFixedLoop lambdasida:
/// scriptFixedLoop: (object, dt, getIt) {
///   if (freeCameraController(scene, dt)) shouldExit = true;
/// }
///
/// // yoki loop ichida to'g'ridan-to'g'ri:
/// if (freeCameraController(scene, clampedDt)) break;
/// ```
///
/// [scene]           — sahna (kamera va window manzili).
/// [deltaSeconds]    — kadr vaqti.
/// [moveSpeed]       — m/s.
/// [boostMultiplier] — Shift bosilganda tezlik ko'paytmasi.
/// [lookSensitivity] — radian/piksel.
///
/// ESC bosilsa `true` qaytaradi (chiqish signali).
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
  if (window.isKeyDown(win32.VK_ESCAPE)) return true;

  final st = _stateOf(scene, camera);
  st._init(camera);

  final windowHandle = win32.GetForegroundWindow();
  var mouseDelta = Vector2.zero();
  if (window.isKeyDown(win32.VK_RBUTTON)) {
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
  if (window.isKeyDown(win32.VK_W)) movement.add(forward);
  if (window.isKeyDown(win32.VK_S)) movement.sub(forward);
  if (window.isKeyDown(win32.VK_D)) movement.add(right);
  if (window.isKeyDown(win32.VK_A)) movement.sub(right);
  if (window.isKeyDown(win32.VK_E) || window.isKeyDown(win32.VK_SPACE)) {
    movement.y += 1;
  }
  if (window.isKeyDown(win32.VK_Q) || window.isKeyDown(win32.VK_CONTROL)) {
    movement.y -= 1;
  }

  if (movement.length2 > 0) {
    movement.normalize();
    final speed =
        math.max(moveSpeed, st._targetDistance * 0.02).toDouble() *
        (window.isKeyDown(win32.VK_SHIFT) ? boostMultiplier : 1.0) *
        deltaSeconds;
    camera.position.add(movement * speed);
  }

  camera.target.setFrom(camera.position + forward * st._targetDistance);
  return false;
}

// ---------------------------------------------------------------------------
// Ichki yordamchilar
// ---------------------------------------------------------------------------

_FreeCamState _stateOf(GameScene scene, PerspectiveCamera camera) {
  final key = _FreeCamKey(scene, camera);
  return _states.putIfAbsent(key, _FreeCamState.new);
}

class _FreeCamKey {
  _FreeCamKey(this.scene, this.camera);
  final GameScene scene;
  final PerspectiveCamera camera;

  @override
  bool operator ==(Object other) =>
      other is _FreeCamKey &&
      identical(other.scene, scene) &&
      identical(other.camera, camera);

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

Vector2 _readMouseDelta(win32.HWND windowHandle) {
  final rect = calloc.allocate<win32.RECT>(sizeOf<win32.RECT>());
  final point = calloc.allocate<win32.POINT>(sizeOf<win32.POINT>());
  try {
    win32.GetClientRect(windowHandle, rect);
    point.ref
      ..x = (rect.ref.right - rect.ref.left) ~/ 2
      ..y = (rect.ref.bottom - rect.ref.top) ~/ 2;
    win32.ClientToScreen(windowHandle, point);
    final centerX = point.ref.x;
    final centerY = point.ref.y;
    win32.GetCursorPos(point);
    final delta = Vector2(
      (point.ref.x - centerX).toDouble(),
      (point.ref.y - centerY).toDouble(),
    );
    if (delta.x != 0 || delta.y != 0) win32.SetCursorPos(centerX, centerY);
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
