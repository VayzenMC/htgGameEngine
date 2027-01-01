import 'dart:ffi';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:get_it/get_it.dart';
import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/input.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';
import 'package:win32/win32.dart' as win32;

// Har bir (scene, player) juftligi uchun holat.
final _states = <_FpsKey, _FpsState>{};

/// Birinchi shaxs FPS kamera boshqaruvi.
///
/// [scriptFixedLoop] lambdasi ichida chaqiriladi:
///
/// ```dart
/// scriptFixedLoop: (object, dt, getIt) {
///   fpsController(
///     object, dt, getIt,
///     scene: scene,
///     physics: physics,
///     shouldExitRef: exitFlag,
///   );
/// },
/// ```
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
  double stepHeight = 0.0,
}) {
  final window = scene.window;
  final camera = scene.camera;
  if (window == null || camera == null) return;
  if (!window.isFocused) {
    _stateOf(scene, player)._mouseLookActive = false;
    return;
  }

  final input = (getIt is GetIt && getIt.isRegistered<Input>())
      ? getIt<Input>()
      : Input(window);

  if (input.keyDown(Key.escape)) {
    if (shouldExitRef != null) shouldExitRef.value = true;
    return;
  }

  final st = _stateOf(scene, player);
  st._initYawPitch(camera);

  // --- Sichqoncha ---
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

  final sinYaw = math.sin(st._yaw);
  final cosYaw = math.cos(st._yaw);
  final forward = Vector3(
    sinYaw * math.cos(st._pitch),
    math.sin(st._pitch),
    -cosYaw * math.cos(st._pitch),
  );
  final flatForward = Vector3(sinYaw, 0, -cosYaw)..normalize();
  final right = Vector3(cosYaw, 0, sinYaw);

  camera.position.setFrom(player.position + Vector3(0, eyeHeight, 0));
  camera.target.setFrom(camera.position + forward);

  final sprinting = input.keyDown(Key.shift);
  final speed = moveSpeed * (sprinting ? sprintMultiplier : 1.0);

  if (physics == null) {
    // Fizikasiz harakat
    final movement = Vector3.zero();
    if (input.keyDown(Key.w)) movement.add(flatForward);
    if (input.keyDown(Key.s)) movement.sub(flatForward);
    if (input.keyDown(Key.d)) movement.add(right);
    if (input.keyDown(Key.a)) movement.sub(right);
    if (input.keyDown(Key.space)) movement.y += 1;
    if (input.keyDown(Key.ctrl)) movement.y -= 1;
    if (movement.length2 > 0) {
      movement.normalize();
      player.position = player.position + movement * (speed * dt);
    }
    return;
  }

  // Fizika bilan harakat
  final moveDir = Vector3.zero();
  if (input.keyDown(Key.w)) moveDir.add(flatForward);
  if (input.keyDown(Key.s)) moveDir.sub(flatForward);
  if (input.keyDown(Key.d)) moveDir.add(right);
  if (input.keyDown(Key.a)) moveDir.sub(right);

  final isMoving = moveDir.length2 > 0;
  final targetXZ = isMoving ? (moveDir..normalize()) * speed : Vector3.zero();
  final vel = physics.getLinearVelocity(player);
  if (vel == null) return;

  // --- Kapsula o'lchamlari ---
  final capsuleHalfH = player.physics?.shape == PhysicsShapeType.capsule
      ? (player.physics!.halfExtents?.y ?? 0.5)
      : 0.5;
  final capsuleR = player.physics?.shape == PhysicsShapeType.capsule
      ? player.physics!.radius
      : 0.5;

  // --- Yerda turganligini aniqlash ---
  // Kapsula markazidan oyoq ostiga pastga ray otamiz.
  // capsuleHalfH + capsuleR = kapsula pastki nuqtasi; + 0.12 m zapas.
  final onGround =
      physics.raycast(
        player.position,
        Vector3(0, -1, 0),
        capsuleHalfH + capsuleR + 0.12,
        ignore: player,
      ) !=
      null;

  var vx = targetXZ.x;
  var vz = targetXZ.z;
  var vy = vel.y;

  // --- Devor sliding ---
  // Harakat yo'nalishida kapsula radiusiga qadar ray otamiz.
  // To'siqqa tegsa, harakat vektorini devor normaliga proyeksiya qilamiz
  // (v - (v·n)·n) — o'yinchi devorda siljib o'tadi, yopishib qolmaydi.
  if (isMoving) {
    final moveDir2D = Vector3(vx, 0, vz);
    final wallHit = physics.raycast(
      player.position,
      moveDir2D,
      capsuleR + 0.08,
      ignore: player,
    );
    if (wallHit != null) {
      final wn = Vector3(wallHit.normal.x, 0, wallHit.normal.z);
      if (wn.length2 > 0.001) {
        wn.normalize();
        final dot = moveDir2D.dot(wn);
        if (dot < 0) {
          vx -= dot * wn.x;
          vz -= dot * wn.z;
        }
      }
    }
  }

  // --- Step climbing ---
  // Faqat yerda turgan va harakat bor paytda, oldinda past to'siq bo'lsa
  // bir step uchun yuqoriga tezlik beriladi.
  if (stepHeight > 0 && isMoving && onGround) {
    final stepHit = physics.raycast(
      player.position + Vector3(0, stepHeight * 0.5, 0),
      Vector3(vx, 0, vz),
      capsuleR + 0.15,
      ignore: player,
    );
    if (stepHit != null) {
      vy = stepHeight / dt;
    }
  }

  physics.setLinearVelocity(player, Vector3(vx, vy, vz));

  // --- Sakrash ---
  // Raycast bilan aniqlangan onGround ishlatiladi — havoda sakranmaydi.
  // Cooldown: bir marta bosishda bir marta sakranadi.
  if (input.keyDown(Key.space) && onGround && st._canJump) {
    st._canJump = false;
    st._jumpCooldown = 0.3;
    final v = physics.getLinearVelocity(player);
    if (v != null) {
      physics.setLinearVelocity(player, Vector3(v.x, jumpImpulse, v.z));
    }
  }

  // Cooldown sanagich
  if (!st._canJump) {
    st._jumpCooldown -= dt;
    if (st._jumpCooldown <= 0) st._canJump = true;
  }
}

// ---------------------------------------------------------------------------
// Ichki holat
// ---------------------------------------------------------------------------

_FpsState _stateOf(GameScene scene, GameObject player) =>
    _states.putIfAbsent(_FpsKey(scene, player), _FpsState.new);

class _FpsKey {
  _FpsKey(this.scene, this.player);
  final GameScene scene;
  final GameObject player;

  @override
  bool operator ==(Object o) =>
      o is _FpsKey && identical(o.scene, scene) && identical(o.player, player);

  @override
  int get hashCode =>
      Object.hash(identityHashCode(scene), identityHashCode(player));
}

class _FpsState {
  bool _mouseLookActive = false;
  bool _initialized = false;
  double _yaw = 0.0;
  double _pitch = 0.0;
  bool _canJump = true;
  double _jumpCooldown = 0.0;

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

// ---------------------------------------------------------------------------
// Chiqish flagi
// ---------------------------------------------------------------------------

/// ESC bosilganda `true` bo'ladigan oddiy wrapper.
class ShouldExitRef {
  ShouldExitRef(this.value);
  bool value;
}

ShouldExitRef makeShouldExit() => ShouldExitRef(false);
