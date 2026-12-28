import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/scripts/free_camera.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

class DefouldMap {
  DefouldMap();

  final windowTitle = 'HTG - Default Map';
  final windowWidth = 900;
  final windowHeight = 600;
  final ambientLight = const AmbientLight(
    color: ColorRgba(0.72, 0.78, 0.9),
    intensity: 0.25,
  );

  final scene = GameScene(
    objects: [
      GameObject.plane(
        name: 'Ground',
        scale: Vector3(50, 1, 50),
        color: const ColorRgba(0.14, 0.16, 0.2),
        physics: PhysicsBodyOptions.plane(thickness: 4),
      ),
      GameObject.fromMesh(
        GraphicsObject.grid(width: 20, depth: 20, divisions: 10),
        name: 'Grid',
      ),
      GameObject.cube(
        name: 'Cube',
        position: Vector3(0, 3, 0),
        color: const ColorRgba(0.2, 0.6, 0.9),
        physics: PhysicsBodyOptions.cube(),
      ),
    ],
  );

  Future<void> run(GraphicsWindow window) async {
    final camera = PerspectiveCamera(
      position: Vector3(0, 6, 12),
      target: Vector3.zero(),
      far: 1000,
    );
    var shouldExit = false;

    scene
      ..camera = camera
      ..window = window
      ..add(
        GameObject.cube(
          name: 'Player',
          render: false,
          position: camera.position,
          scriptFixedLoop: (object, deltaSeconds, getIt) {
            final activeScene = getIt<GameScene>();
            if (freeCameraController(activeScene, deltaSeconds)) {
              shouldExit = true;
            }
            if (activeScene.camera != null) {
              object.position = activeScene.camera!.position;
            }
          },
        ),
      );

    final directionalLight = DirectionalLight(
      color: const ColorRgba(1, 0.92, 0.78),
      intensity: 1.1,
    );
    final physics = PhysicsRunner();
    final timer = Stopwatch()..start();
    var previousFrame = timer.elapsed;

    try {
      for (final object in scene.objects) {
        if (object.active && object.physics != null) {
          physics.add(object);
        }
      }
      ScaneObjectRun(scene);

      while (window.pumpEvents()) {
        final now = timer.elapsed;
        final deltaSeconds =
            (now - previousFrame).inMicroseconds /
            Duration.microsecondsPerSecond;
        previousFrame = now;
        final clampedDt = deltaSeconds.clamp(0, 0.1).toDouble();

        ScaneObjectFixedRun(scene, clampedDt);
        if (shouldExit) break;

        ScaneObjectLoopedRun(scene, deltaSeconds);
        physics.step(deltaSeconds);

        await window.render(
          scene: scene.renderScene(
            background: const ColorRgba(0.08, 0.1, 0.15),
            ambientLight: ambientLight,
            directionalLight: directionalLight,
            time: now.inMicroseconds / Duration.microsecondsPerSecond,
          ),
          camera: camera,
        );

        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      physics.dispose();
    }
  }
}
