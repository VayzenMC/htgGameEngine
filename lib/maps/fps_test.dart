import 'package:htg/core/game_object.dart';
import 'package:htg/core/input.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/maps/base_game_scene.dart';
import 'package:htg/scripts/fps_controller.dart';
import 'package:htg/scripts/object_spawner.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

class FpsTest extends BaseGameScene {
  FpsTest() {
    scene.objects.addAll([
      // GameObject.plane(
      //   name: 'Ground',
      //   scale: Vector3(100, 1, 100),
      //   color: const ColorRgba(0.13, 0.15, 0.18),
      //   physics: PhysicsBodyOptions.plane(thickness: 4),
      // ),
      // GameObject.fromMesh(
      //   GraphicsObject.grid(width: 20, depth: 20, divisions: 10),
      //   name: 'Grid',
      // ),
      GameObject.cube(
        name: 'Box1',
        position: Vector3(5, 0.5, 0),
        color: const ColorRgba(0.9, 1, 0.2),
        physics: PhysicsBodyOptions.cube(motionType: PhysicsMotionType.dynamic),
      ),
      GameObject.cube(
        name: 'Box2',
        position: Vector3(-4, 1, 3),
        color: const ColorRgba(0.3, 0.7, 0.4),
        physics: PhysicsBodyOptions.cube(motionType: PhysicsMotionType.dynamic),
      ),
      GameObject.sphere(
        name: 'Ball',
        position: Vector3(0, 3, -5),
        color: const ColorRgba(0.95, 0.3, 0.12),
        roughness: 0.35,
        metallic: 0.1,
        physics: PhysicsBodyOptions.sphere(radius: 0.5, restitution: 0.5),
      ),
    ]);
  }

  @override
  String get windowTitle => 'HTG - FPS Test';
  @override
  int get windowWidth => 1280;
  @override
  int get windowHeight => 720;

  @override
  PerspectiveCamera get camera => PerspectiveCamera(
    position: Vector3(0, 1.8, 5),
    target: Vector3(0, 1.8, 0),
    far: 1000,
  );

  final _exitFlag = makeShouldExit();

  @override
  Future<void> onInit(PhysicsRunner physics) async {
    final mapModel = await GameObject.model(
      'assets/de_dust_2_with_real_light.glb',
      scale: Vector3(1.5, 1.5, 1.5),
      physics: PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.static),
    );
    scene.add(mapModel);
    final player = GameObject.capsule(
      name: 'Player',
      radius: 0.4,
      halfHeight: 0.4,
      position: Vector3(5, 15, 10),
      color: const ColorRgba(0.4, 0.6, 1.0),
      render: false,
      physics: PhysicsBodyOptions.capsule(
        radius: 0.4,
        halfHeight: 0.4,
        motionType: PhysicsMotionType.dynamic,
        friction: 0.5,
        linearDamping: 0.1,
        angularDamping: 1.0,
        lockRotation: const PhysicsAxisLock(x: true, y: false, z: true),
        mass: 200,
      ),
      scriptFixedLoop: (object, dt, getIt) {
        fpsController(
          object,
          dt,
          getIt,
          scene: scene,
          physics: physics,
          shouldExitRef: _exitFlag,
          moveSpeed: 6.0,
          sprintMultiplier: 2.5,
          lookSensitivity: 0.0025,
          jumpImpulse: 5.5,
          eyeHeight: 0.3,
          stepHeight: 0.004,
        );
        final input = getIt<Input>();
        print(object.position.toString());

        objectSpawner(
          getIt,
          spawnKey: Key.f,
          ignoreNames: ['Player', 'Ground'],
          template: GameObject.cube(
            physics: PhysicsBodyOptions.cube(mass: 100),
          ),
        );
      },
    );
    scene.add(player);
  }

  @override
  bool onFixedStep(double clampedDt) => _exitFlag.value;

  @override
  SceneRenderConfig renderConfig(double time) => SceneRenderConfig(
    background: const ColorRgba(0.05, 0.07, 0.12),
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
