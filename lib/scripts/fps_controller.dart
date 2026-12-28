import 'dart:ffi';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';
import 'package:win32/win32.dart' as win32;

// Har bir chaqiruv o'rtasida saqlanadigan holatlar.
// Key — sahna + player juftligi (bir xaritada bir nechta player bo'lsa ham ishlaydi).
final _states = <_FpsKey, _FpsState>{};

/// Birinchi shaxs kamera boshqaruvi (FPS).
///
/// Oddiy top-level funksiya — class yo'q, instance yo'q.
/// [scriptFixedLoop] lambdasi ichida chaqiriladi:
///
/// ```dart
/// scriptFixedLoop: (object, dt, getIt) {
///   fpsController(
///     object, dt, getIt,
///     scene: scene,
///     physics: physics,       // ixtiyoriy
///     shouldExitRef: exitFlag, // ixtiyoriy
///   );
/// }
/// ```
///
/// [scene]      — sahna (kamera va window manzili).
/// [physics]    — Jolt fizika runner; null bo'lsa harakatni to'g'ridan-to'g'ri pozitsiyaga qo'shadi.
/// [shouldExitRef] — ESC bosilganda `true` qilib beriladigan `_Ref<bool>` obyelkti.
/// [moveSpeed]  — m/s.
/// [sprintMultiplier] — Shift bosilganda tezlik ko'paytmasi.
/// [lookSensitivity] — radian/piksel.
/// [jumpImpulse]— sakrash vertikal tezligi (m/s).
/// [eyeHeight]  — kamera ko'zining player pastidan balandligi (m).
void fpsController(
  GameObject player,
  double dt,
  Object getIt, {
  required GameScene scene,
  PhysicsRunner? physics,
  ShouldExitRef? shouldExitRef,
  double moveSpeed = 5.0,
  double sprintMultiplier = 2.0,
  double lookSensitivity = 0.0025,
  double jumpImpulse = 5.0,
  double eyeHeight = 0.9,
}) {
  final window = scene.window;
  final camera = scene.camera;
  if (window == null || camera == null) return;

  if (!window.isFocused) {
    _stateOf(scene, player)._mouseLookActive = false;
    return;
  }
  if (window.isKeyDown(win32.VK_ESCAPE)) {
    if (shouldExitRef != null) shouldExitRef.value = true;
    return;
  }

  final st = _stateOf(scene, player);
  st._initYawPitch(camera);

  // --- Sichqoncha ---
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

  final sinYaw = math.sin(st._yaw);
  final cosYaw = math.cos(st._yaw);
  final sinPitch = math.sin(st._pitch);
  final cosPitch = math.cos(st._pitch);

  final forward = Vector3(sinYaw * cosPitch, sinPitch, -cosYaw * cosPitch);
  final flatForward = Vector3(sinYaw, 0, -cosYaw)..normalize();
  final right = Vector3(cosYaw, 0, sinYaw);

  // Kamera pozitsiyasini player ustiga qo'yamiz
  camera.position.setFrom(player.position + Vector3(0, eyeHeight, 0));
  camera.target.setFrom(camera.position + forward);

  if (physics == null) {
    // --- Fizikasiz harakat ---
    final movement = Vector3.zero();
    if (window.isKeyDown(win32.VK_W)) movement.add(flatForward);
    if (window.isKeyDown(win32.VK_S)) movement.sub(flatForward);
    if (window.isKeyDown(win32.VK_D)) movement.add(right);
    if (window.isKeyDown(win32.VK_A)) movement.sub(right);
    if (window.isKeyDown(win32.VK_SPACE)) movement.y += 1;
    if (window.isKeyDown(win32.VK_CONTROL)) movement.y -= 1;
    if (movement.length2 > 0) {
      movement.normalize();
      final speed =
          moveSpeed *
          (window.isKeyDown(win32.VK_SHIFT) ? sprintMultiplier : 1.0) *
          dt;
      player.position = player.position + movement * speed;
    }
    return;
  }

  // --- Fizika bilan harakat ---
  final speed =
      moveSpeed * (window.isKeyDown(win32.VK_SHIFT) ? sprintMultiplier : 1.0);
  final moveDir = Vector3.zero();
  if (window.isKeyDown(win32.VK_W)) moveDir.add(flatForward);
  if (window.isKeyDown(win32.VK_S)) moveDir.sub(flatForward);
  if (window.isKeyDown(win32.VK_D)) moveDir.add(right);
  if (window.isKeyDown(win32.VK_A)) moveDir.sub(right);

  final targetXZ = moveDir.length2 > 0
      ? (moveDir..normalize()) * speed
      : Vector3.zero();
  final currentVel = physics.getLinearVelocity(player);
  if (currentVel != null) {
    physics.setLinearVelocity(
      player,
      Vector3(targetXZ.x, currentVel.y, targetXZ.z),
    );
  }

  // Sakrash — faqat yerda turganda (vertikal tezlik kichik)
  if (window.isKeyDown(win32.VK_SPACE)) {
    final vel = physics.getLinearVelocity(player);
    if (vel != null && vel.y.abs() < 0.5) {
      physics.setLinearVelocity(player, Vector3(vel.x, jumpImpulse, vel.z));
    }
  }
}

// ---------------------------------------------------------------------------
// Ichki yordamchilar
// ---------------------------------------------------------------------------

_FpsState _stateOf(GameScene scene, GameObject player) {
  final key = _FpsKey(scene, player);
  return _states.putIfAbsent(key, _FpsState.new);
}

class _FpsKey {
  _FpsKey(this.scene, this.player);
  final GameScene scene;
  final GameObject player;

  @override
  bool operator ==(Object other) =>
      other is _FpsKey &&
      identical(other.scene, scene) &&
      identical(other.player, player);

  @override
  int get hashCode =>
      Object.hash(identityHashCode(scene), identityHashCode(player));
}

class _FpsState {
  bool _mouseLookActive = false;
  bool _initialized = false;
  double _yaw = 0.0;
  double _pitch = 0.0;

  void _initYawPitch(PerspectiveCamera camera) {
    if (_initialized) return;
    final dir = camera.target - camera.position;
    final len = dir.length;
    if (len > 0.001) {
      _yaw = math.atan2(dir.x, -dir.z);
      _pitch = math.asin((dir.y / len).clamp(-1.0, 1.0));
    }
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

/// ESC yoki boshqa chiqish signali uchun oddiy ref obyelkti.
///
/// ```dart
/// final exitFlag = makeShouldExit();
/// // lambda ichida:
/// shouldExitRef: exitFlag,
/// // loop ichida:
/// if (exitFlag.value) break;
/// ```
class ShouldExitRef {
  ShouldExitRef(this.value);
  bool value;
}

/// [fpsController] da ishlatiladigan [ShouldExitRef] ni yaratish uchun.
ShouldExitRef makeShouldExit() => ShouldExitRef(false);
