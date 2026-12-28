import 'dart:math' as math;

import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/scripts/free_camera.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';
import 'package:win32/win32.dart' as win32;

class GameMap {
  GameMap();

  final windowTitle = 'HTG grafik kutubxonasi';
  final windowWidth = 900;
  final windowHeight = 600;
  final ambientLight = const AmbientLight(
    color: ColorRgba(0.72, 0.78, 0.9),
    intensity: 0.25,
  );
  double _fps = 0;
  final scene = GameScene(
    objects: [
      GameObject.plane(
        name: 'Ground',
        scale: Vector3(100, 1, 100),
        color: const ColorRgba(0.12, 0.14, 0.17),
        physics: PhysicsBodyOptions.plane(thickness: 10),
      ),
      GameObject.fromMesh(
        GraphicsObject.grid(width: 10, depth: 10, divisions: 2),
        name: 'Grid',
      ),
      GameObject.cube(
        name: 'Cube',
        color: const ColorRgba(0.2, 0.6, 0.9),
        position: Vector3(1, 1, 1),
        physics: PhysicsBodyOptions.cube(),
      ),
      GameObject.sphere(
        name: 'Sphere',
        scale: Vector3.all(2),
        color: const ColorRgba(0.2, 0.6, 0.9),
        position: Vector3(3, 1, 6),
        physics: PhysicsBodyOptions.sphere(
          radius: 0.5,
          motionType: PhysicsMotionType.dynamic,
        ),
      ),
    ],
  );

  double get fps => _fps;

  DirectionalLight createDirectionalLight() =>
      DirectionalLight(color: const ColorRgba(1, 0.92, 0.78), intensity: 1.1);

  Future<void> run(GraphicsWindow window) async {
    final camera = PerspectiveCamera(
      position: Vector3(0, 8, 11),
      target: Vector3.zero(),
      far: 100000,
    );

    print(camera.position);

    final model = await GameObject.model(
      'assets/television_02.glb',
      scale: Vector3(5, 5, 5),
      physics: PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.dynamic),
    );
    final terrian = await GameObject.model(
      'assets/sant_jeroni.glb',
      physics: PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.static),
    );
    scene.add(terrian);
    scene.add(model);
    scene.camera = camera;
    scene.window = window;

    final directionalLight = createDirectionalLight();
    var shouldExit = false;

    final player = GameObject.cube(
      name: 'Player',
      render: false,
      position: camera.position,
      scriptFixedLoop: (object, deltaSeconds, getIt) {
        final activeScene = getIt<GameScene>();
        if (freeCameraController(activeScene, deltaSeconds)) {
          shouldExit = true;
        }
        final activeCamera = activeScene.camera;
        if (activeCamera != null) {
          object.position = activeCamera.position;
        }
      },
    );
    scene.add(player);
    final timer = Stopwatch()..start();
    var fpsFrames = 0;
    var fpsElapsed = Duration.zero;
    final physics = PhysicsRunner();
    var spawnKeyWasDown = false;
    try {
      for (final object in scene.objects) {
        if (object.active && object.physics != null) {
          physics.add(object);
        }
      }
      ScaneObjectRun(scene);
      var previousFrame = timer.elapsed;
      while (window.pumpEvents()) {
        final now = timer.elapsed;
        final frameTime = now - previousFrame;
        final deltaSeconds =
            frameTime.inMicroseconds / Duration.microsecondsPerSecond;
        previousFrame = now;

        ScaneObjectFixedRun(scene, deltaSeconds.clamp(0, 0.1).toDouble());
        if (shouldExit) break;

        final spawnKeyIsDown = window.isKeyDown(win32.VK_F);
        if (spawnKeyIsDown && !spawnKeyWasDown) {
          final raycastResp = raycast(
            origin: camera.position,
            direction: camera.target - camera.position,
            objects: scene.meshes,
            surfaceOffset: 0.5,
          );
          if (raycastResp != null) {
            final spawnPosition = Vector3(
              raycastResp.x,
              math.max(raycastResp.y + 2, 1.0).toDouble(),
              raycastResp.z,
            );
            final obj = model.clone(
              position: spawnPosition,
              rotation: Quaternion.identity(),
              physics: PhysicsBodyOptions.mesh(
                motionType: PhysicsMotionType.dynamic,
              ),
            );
            scene.add(obj);
            ScaneObjectRun(scene);
            physics.add(obj);
          }
        }
        if (window.isKeyDown(win32.VK_P)) {
          print(camera.position.toString());
        }
        spawnKeyWasDown = spawnKeyIsDown;

        ScaneObjectLoopedRun(scene, deltaSeconds);
        physics.step(deltaSeconds);

        await window.render(
          scene: scene.renderScene(
            background: ColorRgba(0.4, 0.4, 100),
            ambientLight: ambientLight,
            directionalLight: directionalLight,
            time: timer.elapsed.inMicroseconds / Duration.microsecondsPerSecond,
          ),
          camera: camera,
        );

        fpsFrames++;
        fpsElapsed += frameTime;
        if (fpsElapsed >= const Duration(seconds: 1)) {
          _fps =
              fpsFrames /
              (fpsElapsed.inMicroseconds / Duration.microsecondsPerSecond);
          print('FPS: ${_fps.toStringAsFixed(1)}');
          fpsFrames = 0;
          fpsElapsed = Duration.zero;
        }

        await Future<void>.delayed(const Duration(milliseconds: 0));
      }
    } finally {
      physics.dispose();
    }
  }
}
