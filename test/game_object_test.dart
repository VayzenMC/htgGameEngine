import 'package:get_it/get_it.dart';
import 'package:htg/core/animation_controller.dart';
import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:test/test.dart';
import 'package:vector_math/vector_math_64.dart';

void main() {
  test('primitive collider presets match their primitive dimensions', () {
    final cube = PhysicsBodyOptions.cube(size: 2);
    final plane = PhysicsBodyOptions.plane(width: 4, depth: 6, thickness: 2);
    final sphere = PhysicsBodyOptions.sphere(radius: 0.75);
    final pyramid = PhysicsBodyOptions.pyramid();
    final mesh = PhysicsBodyOptions.mesh();

    expect(cube.shape, PhysicsShapeType.box);
    expect(cube.halfExtents, Vector3.all(1));
    expect(plane.shape, PhysicsShapeType.box);
    expect(plane.halfExtents, Vector3(2, 1, 3));
    expect(plane.positionOffset, Vector3(0, -1, 0));
    expect(plane.motionType, PhysicsMotionType.static);
    expect(sphere.shape, PhysicsShapeType.sphere);
    expect(sphere.radius, 0.75);
    expect(pyramid.shape, PhysicsShapeType.mesh);
    expect(pyramid.motionType, PhysicsMotionType.dynamic);
    expect(mesh.shape, PhysicsShapeType.mesh);
    expect(mesh.motionType, PhysicsMotionType.static);
  });

  test('GameObject factories create primitives with name, position, rotation, scale', () {
    final physics = PhysicsBodyOptions.sphere(radius: 0.5);
    final rotation = Quaternion.axisAngle(Vector3(0, 1, 0), 0.5);
    final ball = GameObject.sphere(
      name: 'PlayerBall',
      position: Vector3(1, 2, 3),
      rotation: rotation,
      scale: Vector3(1.5, 1.5, 1.5),
      physics: physics,
    );

    expect(ball.name, 'PlayerBall');
    expect(ball.meshes, hasLength(1));
    expect(ball.position, Vector3(1, 2, 3));
    expect(ball.rotation.x, closeTo(rotation.x, 1e-6));
    expect(ball.rotation.y, closeTo(rotation.y, 1e-6));
    expect(ball.rotation.z, closeTo(rotation.z, 1e-6));
    expect(ball.rotation.w, closeTo(rotation.w, 1e-6));
    expect(ball.scale, Vector3(1.5, 1.5, 1.5));
    expect(ball.meshes.single.transform.position, Vector3(1, 2, 3));
    expect(ball.meshes.single.transform.scale, Vector3(1.5, 1.5, 1.5));
    expect(ball.physics, same(physics));

    final plane = GameObject.plane(name: 'Floor', scale: Vector3(10, 1, 20));
    expect(plane.name, 'Floor');
    expect(plane.scale, Vector3(10, 1, 20));
    expect(plane.meshes.single.transform.scale, Vector3(10, 1, 20));
  });

  test('GameObject transform updates apply to multi-mesh children', () {
    final root = GraphicsObject.cube(position: Vector3.zero());
    final child = GraphicsObject.cube(position: Vector3(1, 0, 0));
    final object = GameObject(
      meshes: [root, child],
      name: 'Rig',
      position: Vector3(5, 0, 0),
      scale: Vector3(2, 3, 4),
    );

    expect(root.transform.position, Vector3(5, 0, 0));
    expect(child.transform.position, Vector3(7, 0, 0));
    expect(child.transform.scale, Vector3(2, 3, 4));

    object.position.y += 2;
    object.scale = Vector3(3, 1, 1);
    expect(object.meshes[1].transform.position, Vector3(8, 2, 0));
    expect(object.meshes[1].transform.scale, Vector3(3, 1, 1));
  });

  test('GameScene flattens objects into a render scene', () {
    final cube = GameObject.cube();
    final sphere = GameObject.sphere();
    final scene = GameScene(objects: [cube]);
    scene.add(sphere);

    final renderScene = scene.renderScene(time: 2, shadowDistance: 30);

    expect(renderScene.meshes, [cube.meshes.single, sphere.meshes.single]);
    expect(renderScene.time, 2);
    expect(renderScene.shadowDistance, 30);
  });

  test('physics pose sync preserves child offsets while rotating', () {
    final root = GraphicsObject.cube(position: Vector3.zero());
    final child = GraphicsObject.cube(position: Vector3(1, 0, 0));
    final object = GameObject(meshes: [root, child]);
    final rotation = Quaternion.axisAngle(Vector3(0, 0, 1), 1.57079632679);

    object.syncPhysicsPose(Vector3(2, 0, 0), rotation);

    expect(root.transform.position.x, closeTo(2, 1e-6));
    expect(root.transform.position.y, closeTo(0, 1e-6));
    expect(child.transform.position.x, closeTo(2, 1e-6));
    expect(child.transform.position.y, closeTo(1, 1e-6));
  });

  test('GameObject materializes a one-shot mesh iterable only once', () {
    var iteratorCount = 0;
    final object = GameObject(
      meshes: Iterable<MeshInstance>.generate(1, (_) {
        iteratorCount++;
        if (iteratorCount > 1) {
          throw StateError('Iterable was consumed more than once.');
        }
        return GraphicsObject.cube();
      }),
    );

    expect(object.meshes, hasLength(1));
    expect(iteratorCount, 1);
  });

  test('ScaneObjectRun executes scriptOnes once per object in scene', () {
    var firstCount = 0;
    var secondCount = 0;
    final first = GameObject.cube(
      name: 'First',
      scriptOnes: (object, _) {
        firstCount++;
        object.position.x += 3;
      },
    );
    final scene = GameScene(objects: [first]);

    ScaneObjectRun(scene);
    ScaneObjectRun(scene);

    expect(firstCount, 1);
    expect(first.hasRunScriptOnes, isTrue);
    expect(first.position.x, 3);
    expect(first.meshes.single.transform.position.x, 3);

    final second = GameObject.sphere(
      name: 'Second',
      scriptOnes: (object, _) {
        secondCount++;
        object.scale = Vector3(2, 2, 2);
      },
    );
    scene.add(second);
    ScaneObjectRun(scene);

    expect(firstCount, 1);
    expect(secondCount, 1);
    expect(second.scale, Vector3(2, 2, 2));
  });

  test(
    'ScaneObjectLoopedRun executes scriptLoop every frame for all objects',
    () {
      final mover = GameObject.cube(
        name: 'Mover',
        scriptLoop: (object, deltaSeconds, _) {
          object.position.x += 2 * deltaSeconds;
        },
      );
      var zeroDtCalls = 0;
      final counter = GameObject.cube(
        name: 'Counter',
        scriptLoop: (object, deltaSeconds, _) {
          zeroDtCalls++;
        },
      );
      final scene = GameScene(objects: [mover, counter]);

      ScaneObjectLoopedRun(scene, 0.5);
      ScaneObjectLoopedRun(scene, 0.25);
      ScaneObjectLoopedRun(scene);

      expect(mover.position.x, closeTo(1.5, 1e-9));
      expect(mover.meshes.single.transform.position.x, closeTo(1.5, 1e-9));
      expect(zeroDtCalls, 3);
    },
  );

  test(
    'GameObject.clone shares geometry while keeping transforms independent',
    () {
      final original = GameObject.cube(position: Vector3(1, 2, 3));
      final copy = original.clone(position: Vector3(4, 5, 6));

      expect(
        copy.meshes.single.geometry,
        same(original.meshes.single.geometry),
      );
      expect(
        copy.meshes.single.material,
        same(original.meshes.single.material),
      );
      expect(copy.position, Vector3(4, 5, 6));
      expect(original.position, Vector3(1, 2, 3));

      copy.position.y += 10;
      expect(original.position.y, 2);
      expect(copy.meshes.single.transform.position.y, 15);
    },
  );

  test(
    'PhysicsBodyOptions stores a defensive copy of velocity and validates it',
    () {
      final input = Vector3(1, 2, 3);
      final options = PhysicsBodyOptions.cube(velocity: input);
      input.x = 99;

      expect(options.velocity, Vector3(1, 2, 3));
      expect(PhysicsBodyOptions.sphere().velocity, Vector3.zero());
      expect(
        () => PhysicsBodyOptions.box(
          halfExtents: Vector3.all(1),
          velocity: Vector3(double.nan, 0, 0),
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'GameObject active and render flags control scripts, meshes, and rendering',
    () {
      var initCalls = 0;
      var loopCalls = 0;
      final hidden = GameObject.cube(
        name: 'Hidden',
        render: false,
        scriptOnes: (_, _) => initCalls++,
        scriptLoop: (_, _, _) => loopCalls++,
      );
      final inactive = GameObject.sphere(
        name: 'Inactive',
        active: false,
        scriptOnes: (_, _) => initCalls++,
        scriptLoop: (_, _, _) => loopCalls++,
      );
      final visible = GameObject.pyramid(name: 'Visible');
      final scene = GameScene(objects: [hidden, inactive, visible]);

      expect(hidden.active, isTrue);
      expect(hidden.render, isFalse);
      expect(inactive.active, isFalse);
      expect(inactive.render, isTrue);
      expect(visible.active, isTrue);
      expect(visible.render, isTrue);

      ScaneObjectRun(scene);
      ScaneObjectLoopedRun(scene, 0.1);
      expect(initCalls, 1);
      expect(loopCalls, 1);
      expect(scene.meshes, [hidden.meshes.single, visible.meshes.single]);
      expect(scene.renderScene().meshes, [visible.meshes.single]);

      final cloned = hidden.clone(active: false);
      expect(cloned.active, isFalse);
      expect(cloned.render, isFalse);
    },
  );

  test('ScaneObjectRun and loops expose current scene via GetIt and run fixed loop', () {
    final scene = GameScene();
    final spawner = GameObject.cube(
      name: 'Spawner',
      scriptOnes: (_, getIt) {
        getIt<GameScene>().add(GameObject.sphere(name: 'Spawned'));
      },
      scriptFixedLoop: (object, dt, getIt) {
        getIt<GameScene>().objects
                .firstWhere((o) => o.name == 'Spawned')
                .position
                .y +=
            dt * 10;
      },
    );
    scene.add(spawner);

    ScaneObjectRun(scene);
    expect(GetIt.instance<GameScene>(), same(scene));
    expect(scene.objects.map((o) => o.name), ['Spawner', 'Spawned']);

    ScaneObjectFixedRun(scene, 0.25);
    expect(scene.objects[1].position.y, closeTo(2.5, 1e-9));
  });

  test('PhysicsBodyOptions rejects locking all position and rotation axes on dynamic body', () {
    expect(
      () => PhysicsBodyOptions.cube(
        lockPosition: const PhysicsAxisLock.all(),
        lockRotation: const PhysicsAxisLock.all(),
      ),
      throwsArgumentError,
    );
    expect(
      PhysicsBodyOptions.cube(
        motionType: PhysicsMotionType.static,
        lockPosition: const PhysicsAxisLock.all(),
        lockRotation: const PhysicsAxisLock.all(),
      ).lockPosition.isAllLocked,
      isTrue,
    );
  });

  // ---------------------------------------------------------------------------
  // Animatsiya testlari
  // ---------------------------------------------------------------------------

  test('AnimationController transitions states and falls back to idle', () {
    final options = AnimationOptions(
      clips: [
        const AnimationClip(name: 'idle', duration: 0, loop: true),
        const AnimationClip(name: 'walk', duration: 1.0),
        const AnimationClip(name: 'attack', duration: 0.5),
      ],
      defaultState: 'idle',
    );
    final ctrl = AnimationController(options);

    // Boshlang'ich holat
    expect(ctrl.currentState, 'idle');

    // walk'ga o'tish
    ctrl.changeAnimation('walk');
    expect(ctrl.currentState, 'walk');
    expect(ctrl.elapsed, 0);

    // walk ustida idle'ga o'tish — loop'siz walk, o'tish amalga oshishi kerak
    ctrl.changeAnimation('idle');
    expect(ctrl.currentState, 'idle');

    // Yana walk'ga qaytib, update sinovi
    ctrl.changeAnimation('walk');
    ctrl.update(0.5);
    expect(ctrl.currentState, 'walk'); // hali tugamagan

    ctrl.update(0.6); // jami 1.1 s >= 1.0 s — idle'ga o'tish
    expect(ctrl.currentState, 'idle');

    // nextAnimation bilan: attack tugagandan keyin walk'ga o'tish
    ctrl.changeAnimation('attack', nextAnimation: 'walk');
    expect(ctrl.currentState, 'attack');
    ctrl.update(0.6); // 0.6 s >= 0.5 s — walk'ga o'tish
    expect(ctrl.currentState, 'walk');
  });

  test('AnimationController no-ops when changing to already-looping state', () {
    final options = AnimationOptions(
      clips: [const AnimationClip(name: 'idle', duration: 2.0, loop: true)],
      defaultState: 'idle',
    );
    final ctrl = AnimationController(options);

    // Bir oz vaqt o'tkazib elapsed'ni oshiramiz
    ctrl.update(0.5);
    final elapsedBefore = ctrl.elapsed;

    // Allaqachon loop idle'daymiz — no-op bo'lishi kerak
    ctrl.changeAnimation('idle');
    expect(ctrl.currentState, 'idle');
    expect(ctrl.elapsed, elapsedBefore); // elapsed o'zgarmasin
  });

  test('AnimationController warns and keeps state on unknown state', () {
    final options = AnimationOptions(
      clips: [const AnimationClip(name: 'idle', duration: 0, loop: true)],
      defaultState: 'idle',
    );
    final ctrl = AnimationController(options);

    // Noma'lum holat — crash bo'lmasin, joriy holat qolsin
    ctrl.changeAnimation('nonexistent');
    expect(ctrl.currentState, 'idle');
  });

  test(
    'GameObject carries AnimationController built from AnimationOptions',
    () {
      final animOptions = AnimationOptions(
        clips: [
          const AnimationClip(name: 'idle', duration: 0, loop: true),
          const AnimationClip(name: 'run', duration: 0.8),
        ],
        defaultState: 'idle',
      );

      final obj = GameObject.cube(animation: animOptions);
      expect(obj.animationController, isNotNull);
      expect(obj.animationController!.currentState, 'idle');

      // clone() alohida kontroller instansini qaytarishi kerak
      final cloned = obj.clone(animation: animOptions);
      expect(cloned.animationController, isNotNull);
      expect(
        identical(obj.animationController, cloned.animationController),
        isFalse,
      );

      // Animatsiyasiz obyekt — null
      final plain = GameObject.cube();
      expect(plain.animationController, isNull);
    },
  );

  test(
    'ScaneObjectAnimationUpdate advances controllers for active objects only',
    () {
      final animOptions = AnimationOptions(
        clips: [
          const AnimationClip(name: 'idle', duration: 0, loop: true),
          const AnimationClip(name: 'walk', duration: 5.0),
        ],
        defaultState: 'idle',
      );

      final active = GameObject.cube(name: 'Active', animation: animOptions);
      final inactive = GameObject.cube(
        name: 'Inactive',
        active: false,
        animation: animOptions,
      );

      // Ikkalasini ham walk'ga o'tkaz
      active.animationController!.changeAnimation('walk');
      inactive.animationController!.changeAnimation('walk');

      final scene = GameScene(objects: [active, inactive]);
      ScaneObjectAnimationUpdate(scene, 0.3);

      // Aktiv objektning elapsed oshgan bo'lishi kerak
      expect(active.animationController!.elapsed, closeTo(0.3, 1e-9));
      // Inaktiv objektning elapsed o'zgarmasligi kerak
      expect(inactive.animationController!.elapsed, 0.0);
    },
  );
}
