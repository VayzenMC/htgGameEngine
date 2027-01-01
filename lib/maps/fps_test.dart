import 'package:htg/core/game_object.dart';
import 'package:htg/core/input.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/maps/base_game_scene.dart';
import 'package:htg/scripts/fps_controller.dart';
import 'package:htg/scripts/object_spawner.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:htg/core/animation_controller.dart';
import 'package:htg_ui/htg_ui.dart';
import 'package:vector_math/vector_math_64.dart';

class FpsTest extends BaseGameScene {
  FpsTest() {
    scene.objects.addAll([
      GameObject.cube(
        name: 'Box1',
        position: Vector3(5, 0.5, 0),
        color: const ColorRgba(0.9, 1, 0.2),
      ),

      GameObject.sphere(
        name: 'Ball',
        position: Vector3(0, 3, -5),
        color: const ColorRgba(0.95, 0.3, 0.12),
        roughness: 0.35,
        metallic: 0.1,
        physics: PhysicsBodyOptions.sphere(
          mass: 30,
          radius: 0.5,
          restitution: 0.5,
        ),
      ),
    ]);

    scene.uiScene.add(
      Label(
        name: 'coords',
        x: 20,
        y: 20,
        text: 'X:0.00  Y:0.00  Z:0.00',
        color: uiColor(80, 220, 120),
      ),
    );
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
    final tvModel = await GameObject.model(
      'assets/television_02.glb',
      scale: Vector3(1.5, 1.5, 1.5),
      physics: PhysicsBodyOptions.mesh(
        motionType: PhysicsMotionType.dynamic,
        mass: 20,
      ),
    );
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
      position: Vector3(5, 1, 17),
      color: const ColorRgba(0.4, 0.6, 1.0),
      render: false,
      physics: PhysicsBodyOptions.capsule(
        radius: 0.4,
        halfHeight: 0.4,
        motionType: PhysicsMotionType.dynamic,
        friction: 0.5,
        linearDamping: 1,
        angularDamping: 30,
        lockRotation: const PhysicsAxisLock(x: true, y: false, z: true),
        mass: 20,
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
          jumpImpulse: 5,
          eyeHeight: 0.3,
          stepHeight: 0.4,
        );

        // Koordinatani UI labelga yozamiz
        final p = object.position;
        final label = scene.uiScene.find('coords');
        if (label is Label) {
          label.text =
              'X:${p.x.toStringAsFixed(2)}'
              '  Y:${p.y.toStringAsFixed(2)}'
              '  Z:${p.z.toStringAsFixed(2)}'
              'iDk';
        }

        objectSpawner(
          getIt,
          spawnKey: Key.f,
          ignoreNames: ['Player', 'Ground'],
          template: tvModel,
        );
      },
    );
    scene.add(player);

    final charAsset = await ModelLoader.loadAsset('assets/character.glb');
    final character = await GameObject.model(
      'assets/character.glb',
      position: Vector3(5, 2, 10),
      scale: Vector3(50, 50, 50),
      rotation: Quaternion(0.675591, 0, 0, -0.737277),
      animation: AnimationOptions.fromAsset(charAsset, loopStates: {'Idle'}),
      physics: PhysicsBodyOptions.mesh(
        motionType: PhysicsMotionType.dynamic,
        friction: 0.5,
        linearDamping: 0.1,
        angularDamping: 1.0,
        lockRotation: const PhysicsAxisLock(x: true, y: true, z: true),
        mass: 20,
      ),
      scriptFixedLoop: (object, deltaSeconds, getIt) {
        print("${object.position.x},${object.position.y},${object.position.z}");
        // final box1 = scene.objects.firstWhere(
        //   (o) => o.name == 'Box1',
        //   orElse: () => object,
        // );
        // box1.position = object.position;
      },
    );
    scene.add(character);
    physics.add(character);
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
