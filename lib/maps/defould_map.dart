import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/maps/base_game_scene.dart';
import 'package:htg/scripts/free_camera.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

class DefouldMap extends BaseGameScene {
  DefouldMap() {
    scene.objects.addAll([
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
    ]);
  }

  @override
  String get windowTitle => 'HTG - Default Map';
  @override
  int get windowWidth => 900;
  @override
  int get windowHeight => 600;

  @override
  PerspectiveCamera get camera => PerspectiveCamera(
    position: Vector3(0, 6, 12),
    target: Vector3.zero(),
    far: 1000,
  );

  var _shouldExit = false;

  @override
  Future<void> onInit(PhysicsRunner physics) async {
    scene.add(
      GameObject.cube(
        name: 'Player',
        render: false,
        position: camera.position,
        scriptFixedLoop: (object, dt, getIt) {
          final activeScene = getIt<GameScene>();
          if (freeCameraController(activeScene, dt)) _shouldExit = true;
          if (activeScene.camera != null) {
            object.position = activeScene.camera!.position;
          }
        },
      ),
    );
  }

  @override
  bool onFixedStep(double clampedDt) => _shouldExit;

  @override
  SceneRenderConfig renderConfig(double time) => SceneRenderConfig(
    background: const ColorRgba(0.08, 0.1, 0.15),
    ambientLight: const AmbientLight(
      color: ColorRgba(0.72, 0.78, 0.9),
      intensity: 0.25,
    ),
    directionalLight: DirectionalLight(
      color: const ColorRgba(1, 0.92, 0.78),
      intensity: 1.1,
    ),
    time: time,
  );
}
