import 'package:htg/core/game_object.dart';
import 'package:htg/core/physics/jolt_physics_binding.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/maps/base_game_scene.dart';
import 'package:htg/scripts/free_camera.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

class PhysicsMap extends BaseGameScene {
  PhysicsMap() {
    _ball = GameObject.sphere(
      name: 'Ball',
      color: const ColorRgba(0.95, 0.3, 0.12),
      position: Vector3(0, 5, 0),
      roughness: 0.35,
      metallic: 0.1,
      physics: PhysicsBodyOptions.sphere(
        radius: 0.5,
        restitution: 0.55,
        friction: 0.45,
        allowSleeping: false,
      ),
    );
    scene.objects.addAll([
      GameObject.plane(
        name: 'Ground',
        scale: Vector3(20, 1, 20),
        color: const ColorRgba(0.16, 0.19, 0.24),
        physics: PhysicsBodyOptions.box(
          halfExtents: Vector3(0.5, 0.5, 0.5),
          positionOffset: Vector3(0, -0.5, 0),
          motionType: PhysicsMotionType.static,
        ),
      ),
      _ball,
    ]);
  }

  @override
  String get windowTitle => 'HTG - Jolt fizika sinovi';
  @override
  int get windowWidth => 900;
  @override
  int get windowHeight => 600;

  @override
  PerspectiveCamera get camera => PerspectiveCamera(
    position: Vector3(9, 7, 11),
    target: Vector3(0, 2, 0),
    far: 1000,
  );

  late final GameObject _ball;
  var _reportElapsed = 0.0;

  @override
  Future<void> onInit(PhysicsRunner physics) async {
    print('Jolt Physics ${JoltPhysicsBinding.version} ishga tushdi.');
  }

  @override
  bool onFixedStep(double clampedDt) => freeCameraController(scene, clampedDt);

  @override
  void onFrame(double deltaSeconds) {
    _reportElapsed += deltaSeconds;
    if (_reportElapsed >= 1) {
      print('Shar balandligi: ${_ball.position.y.toStringAsFixed(2)} m');
      _reportElapsed = 0;
    }
  }

  @override
  SceneRenderConfig renderConfig(double time) => SceneRenderConfig(
    background: const ColorRgba(0.04, 0.06, 0.1),
    ambientLight: const AmbientLight(
      color: ColorRgba(0.72, 0.78, 0.9),
      intensity: 0.3,
    ),
    directionalLight: DirectionalLight(
      color: const ColorRgba(1, 0.92, 0.78),
      intensity: 1.2,
    ),
    time: time,
  );
}
