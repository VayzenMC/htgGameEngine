import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/scripts/fps_controller.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

/// FPS controller sinovi xaritasi.
///
/// Player kapsulasi Jolt fizikasida harakat qiladi.
/// [fpsController] top-level funksiyasi [scriptFixedLoop] lambdasi
/// ichida chaqiriladi — sahna va fizika argumentlar orqali beriladi.
class FpsTest {
  FpsTest();

  final windowTitle = 'HTG - FPS Test';
  final windowWidth = 1280;
  final windowHeight = 720;

  final _ambientLight = const AmbientLight(
    color: ColorRgba(0.72, 0.78, 0.9),
    intensity: 0.3,
  );

  DirectionalLight _makeDirectionalLight() =>
      DirectionalLight(color: const ColorRgba(1, 0.92, 0.78), intensity: 1.2);

  Future<void> run(GraphicsWindow window) async {
    // --- Sahna ---
    final scene = GameScene(
      objects: [
        GameObject.plane(
          name: 'Ground',
          scale: Vector3(100, 1, 100),
          color: const ColorRgba(0.13, 0.15, 0.18),
          physics: PhysicsBodyOptions.plane(thickness: 4),
        ),
        GameObject.fromMesh(
          GraphicsObject.grid(width: 20, depth: 20, divisions: 10),
          name: 'Grid',
        ),
        GameObject.cube(
          name: 'Box1',
          position: Vector3(5, 0.5, 0),
          color: const ColorRgba(0.9, 0.5, 0.2),
          physics: PhysicsBodyOptions.cube(
            motionType: PhysicsMotionType.dynamic,
          ),
        ),
        GameObject.cube(
          name: 'Box2',
          position: Vector3(-4, 0.5, 3),
          color: const ColorRgba(0.3, 0.7, 0.4),
          physics: PhysicsBodyOptions.cube(
            motionType: PhysicsMotionType.dynamic,
          ),
        ),
        GameObject.sphere(
          name: 'Ball',
          position: Vector3(0, 3, -5),
          color: const ColorRgba(0.95, 0.3, 0.12),
          roughness: 0.35,
          metallic: 0.1,
          physics: PhysicsBodyOptions.sphere(radius: 0.5, restitution: 0.5),
        ),
      ],
    );

    // --- Kamera ---
    final camera = PerspectiveCamera(
      position: Vector3(0, 1.8, 5),
      target: Vector3(0, 1.8, 0),
      far: 1000,
    );

    // --- Fizika ---
    final physics = PhysicsRunner();

    scene
      ..camera = camera
      ..window = window;

    // --- Chiqish flagi ---
    final exitFlag = makeShouldExit();

    // --- Player GameObject (Capsule) ---
    //
    // scriptFixedLoop lambdasi ichida fpsController funksiyasi
    // chaqiriladi; sahna va fizika argument sifatida beriladi.
    final player = GameObject.capsule(
      name: 'Player',
      radius: 0.4,
      halfHeight: 0.5,
      position: Vector3(0, 2, 5),
      color: const ColorRgba(0.4, 0.6, 1.0),
      render: false,
      physics: PhysicsBodyOptions.capsule(
        radius: 0.4,
        halfHeight: 0.5,
        motionType: PhysicsMotionType.dynamic,
        friction: 0.5,
        linearDamping: 0.1,
        angularDamping: 1.0,
        lockRotation: const PhysicsAxisLock(x: true, y: false, z: true),
      ),
      scriptFixedLoop: (object, dt, getIt) {
        fpsController(
          object,
          dt,
          getIt,
          scene: scene,
          physics: physics,
          shouldExitRef: exitFlag,
          moveSpeed: 6.0,
          sprintMultiplier: 2.5,
          lookSensitivity: 0.0025,
          jumpImpulse: 5.5,
          eyeHeight: 0.9,
        );
      },
    );

    scene.add(player);

    final timer = Stopwatch()..start();
    var previousFrame = timer.elapsed;
    var fpsFrames = 0;
    var fpsElapsed = Duration.zero;

    try {
      for (final object in scene.objects) {
        if (object.active && object.physics != null) {
          physics.add(object);
        }
      }
      ScaneObjectRun(scene);

      while (window.pumpEvents()) {
        final now = timer.elapsed;
        final frameTime = now - previousFrame;
        final deltaSeconds =
            frameTime.inMicroseconds / Duration.microsecondsPerSecond;
        previousFrame = now;
        final clampedDt = deltaSeconds.clamp(0.0, 0.1).toDouble();

        ScaneObjectFixedRun(scene, clampedDt);
        if (exitFlag.value) break;

        ScaneObjectLoopedRun(scene, deltaSeconds);
        physics.step(deltaSeconds);

        await window.render(
          scene: scene.renderScene(
            background: const ColorRgba(0.05, 0.07, 0.12),
            ambientLight: _ambientLight,
            directionalLight: _makeDirectionalLight(),
            time: now.inMicroseconds / Duration.microsecondsPerSecond,
          ),
          camera: camera,
        );

        fpsFrames++;
        fpsElapsed += frameTime;
        if (fpsElapsed >= const Duration(seconds: 1)) {
          final fpsVal =
              fpsFrames /
              (fpsElapsed.inMicroseconds / Duration.microsecondsPerSecond);
          print(
            'FPS: ${fpsVal.toStringAsFixed(1)}  '
            'Player: ${player.position}',
          );
          fpsFrames = 0;
          fpsElapsed = Duration.zero;
        }

        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      physics.dispose();
    }
  }
}
