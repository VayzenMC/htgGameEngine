import 'dart:math' as math;

import 'package:get_it/get_it.dart';
import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/input.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

/// Raycast asosida sahna obyektlarini spawn qiluvchi script.
///
/// [scriptFixedLoop] lambdasi ichida chaqiriladi:
///
/// ```dart
/// scriptFixedLoop: (object, dt, getIt) {
///   objectSpawner(getIt, spawnKey: Key.f, template: myModel);
/// },
/// ```
///
/// [spawnKey] bosilganda kamera yo'nalishi bo'yicha raycast otiladi.
/// Hit bo'lsa [template] clone qilinib hit nuqtasiga qo'yiladi.
///
/// [spawnOffsetY]  — spawn nuqtasi hit.y dan qancha yuqori bo'lishi (metr).
/// [minSpawnY]     — spawn nuqtasining minimal Y qiymati.
/// [ignoreNames]   — raycastdan chiqarib tashlanadigan obyekt nomlari.
void objectSpawner(
  GetIt getIt, {
  required Key spawnKey,
  required GameObject template,
  PhysicsBodyOptions? spawnPhysics,
  double spawnOffsetY = 1.0,
  double minSpawnY = 1.0,
  List<String> ignoreNames = const [],
}) {
  final scene = getIt.isRegistered<GameScene>() ? getIt<GameScene>() : null;
  final input = getIt.isRegistered<Input>() ? getIt<Input>() : null;
  if (scene == null || input == null) return;

  if (!input.keyPressed(spawnKey)) return;

  final camera = scene.camera;
  if (camera == null) return;

  // ignoreNames ga kiruvchi obyektlarning meshlari raycastdan chiqariladi
  final ignoredMeshes = ignoreNames.isEmpty
      ? const <MeshInstance>{}
      : {
          for (final obj in scene.objects)
            if (ignoreNames.contains(obj.name))
              for (final mesh in obj.meshes) mesh,
        };

  final castMeshes = ignoredMeshes.isEmpty
      ? scene.meshes
      : scene.meshes.where((m) => !ignoredMeshes.contains(m)).toList();

  final hit = raycast(
    origin: camera.position,
    direction: camera.target - camera.position,
    objects: castMeshes,
    surfaceOffset: 0.5,
  );
  if (hit == null) return;

  final spawnPos = Vector3(
    hit.x,
    math.max(hit.y + spawnOffsetY, minSpawnY),
    hit.z,
  );

  final physics = getIt.isRegistered<PhysicsRunner>()
      ? getIt<PhysicsRunner>()
      : null;

  final obj = template.clone(
    position: spawnPos,
    rotation: Quaternion.identity(),
    physics:
        spawnPhysics ??
        template.physics ??
        PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.dynamic),
  );

  scene.add(obj);
  ScaneObjectRun(scene);
  physics?.add(obj);
}
