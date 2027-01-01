import 'package:get_it/get_it.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:htg_ui/htg_ui.dart';

import 'game_object.dart';

class GameScene {
  GameScene({
    Iterable<GameObject> objects = const [],
    Iterable<Future<GameObject>> models = const [],
    this.camera,
    this.window,
    UiScene? uiScene,
  }) : objects = List.of(objects),
       _pendingModels = List.of(models),
       uiScene = uiScene ?? UiScene();

  static GameScene get current => GetIt.instance<GameScene>();

  final List<GameObject> objects;
  final List<Future<GameObject>> _pendingModels;

  /// UI widgetlari sahna — 3D render'dan keyin ustiga chiziladi.
  final UiScene uiScene;

  PerspectiveCamera? camera;
  GraphicsWindow? window;

  /// Awaits any [models] declared on this scene and appends them to [objects].
  Future<void> loadModels() async {
    if (_pendingModels.isEmpty) return;
    final loaded = await Future.wait(_pendingModels);
    _pendingModels.clear();
    objects.addAll(loaded);
  }

  List<MeshInstance> get meshes => [
    for (final object in objects)
      if (object.active) ...object.meshes,
  ];

  void add(GameObject object) => objects.add(object);

  void addAll(Iterable<GameObject> newObjects) => objects.addAll(newObjects);

  bool remove(GameObject object) => objects.remove(object);

  RenderScene renderScene({
    ColorRgba background = ColorRgba.black,
    AmbientLight ambientLight = const AmbientLight(),
    DirectionalLight? directionalLight,
    IrradianceEnvironment? environment,
    double time = 0,
    double shadowDistance = 100,
  }) {
    return RenderScene(
      meshes: [
        for (final object in objects)
          if (object.active && object.render) ...object.meshes,
      ],
      background: background,
      ambientLight: ambientLight,
      directionalLight: directionalLight,
      environment: environment,
      time: time,
      shadowDistance: shadowDistance,
    );
  }
}

void _bindCurrentScene(GameScene scene) {
  final locator = GetIt.instance;
  if (locator.isRegistered<GameScene>()) {
    if (identical(locator<GameScene>(), scene)) return;
    locator.unregister<GameScene>();
  }
  locator.registerSingleton<GameScene>(scene);
}

/// Runs each object's one-time [GameObject.scriptOnes] in [scene].
// ignore: non_constant_identifier_names
void ScaneObjectRun(GameScene scene) {
  _bindCurrentScene(scene);
  for (final object in List<GameObject>.of(scene.objects)) {
    object.runScriptOnes(getIt: GetIt.instance);
  }
}

/// Runs each object's per-frame [GameObject.scriptLoop] in [scene].
// ignore: non_constant_identifier_names
void ScaneObjectLoopedRun(GameScene scene, [double deltaSeconds = 0]) {
  _bindCurrentScene(scene);
  for (final object in List<GameObject>.of(scene.objects)) {
    object.runScriptLoop(deltaSeconds, getIt: GetIt.instance);
  }
}

/// Runs each object's fixed-step [GameObject.scriptFixedLoop] in [scene].
// ignore: non_constant_identifier_names
void ScaneObjectFixedRun(GameScene scene, [double deltaSeconds = 0]) {
  _bindCurrentScene(scene);
  for (final object in List<GameObject>.of(scene.objects)) {
    object.runScriptFixedLoop(deltaSeconds, getIt: GetIt.instance);
  }
}

/// Har aktiv [GameObject]'ning animatsiya kontrollерini yangilaydi va
/// mesh transform'larini qo'llaydi.
///
/// Mantiq yangilanishlaridan so'ng, renderdan oldin chaqiriladi.
/// [BaseGameScene] buni avtomatik chaqiradi.
// ignore: non_constant_identifier_names
void ScaneObjectAnimationUpdate(GameScene scene, [double deltaSeconds = 0]) {
  for (final object in List<GameObject>.of(scene.objects)) {
    if (!object.active) continue;
    final ctrl = object.animationController;
    if (ctrl == null) continue;
    ctrl.update(deltaSeconds);
    ctrl.applyToMeshes();
  }
}
