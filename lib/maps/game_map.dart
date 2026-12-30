import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/input.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/maps/base_game_scene.dart';
import 'package:htg/scripts/free_camera.dart';
import 'package:htg/scripts/object_spawner.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

class GameMap extends BaseGameScene {
  GameMap() {
    scene.objects.addAll([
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
    ]);
  }

  @override
  String get windowTitle => 'HTG grafik kutubxonasi';
  @override
  int get windowWidth => 900;
  @override
  int get windowHeight => 600;

  @override
  PerspectiveCamera get camera => PerspectiveCamera(
    position: Vector3(0, 8, 11),
    target: Vector3.zero(),
    far: 100000,
  );

  var _shouldExit = false;
  var _fpsFrames = 0;
  var _fpsElapsed = Duration.zero;
  double _fps = 0;
  late GameObject _spawnModel;

  double get fps => _fps;

  @override
  Future<void> onInit(PhysicsRunner physics) async {
    _spawnModel = await GameObject.model(
      'assets/television_02.glb',
      scale: Vector3(5, 5, 5),
      physics: PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.dynamic),
    );
    final terrain = await GameObject.model(
      'assets/sant_jeroni.glb',
      physics: PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.static),
    );
    scene.add(terrain);
    scene.add(_spawnModel);
    physics.add(terrain);
    physics.add(_spawnModel);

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
          // P tugmasi — kamera pozitsiyasini print
          final input = getIt<Input>();
          if (input.keyPressed(Key.p)) {
            print(activeScene.camera!.position.toString());
          }
          // F tugmasi — spawn
          objectSpawner(getIt, spawnKey: Key.f, template: _spawnModel);
        },
      ),
    );
  }

  @override
  bool onFixedStep(double clampedDt) => _shouldExit;

  @override
  void onFrame(double deltaSeconds) {
    _fpsFrames++;
    _fpsElapsed += Duration(
      microseconds: (deltaSeconds * Duration.microsecondsPerSecond).round(),
    );
    if (_fpsElapsed >= const Duration(seconds: 1)) {
      _fps =
          _fpsFrames /
          (_fpsElapsed.inMicroseconds / Duration.microsecondsPerSecond);
      print('FPS: ${_fps.toStringAsFixed(1)}');
      _fpsFrames = 0;
      _fpsElapsed = Duration.zero;
    }
  }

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
