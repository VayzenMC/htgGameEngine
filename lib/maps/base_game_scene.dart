import 'package:get_it/get_it.dart';
import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/input.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg_grahp/htg_grahp.dart';

/// Barcha xaritalar uchun bazaviy abstract class.
///
/// ## Tuzilma
///
/// Bazada [scene] field mavjud â€” barcha [GameObject]lar shu yerda saqlanadi.
/// Xarita subclassi konstruktorda [scene.objects.addAll] orqali sinxron
/// obyektlarni qo'shadi. Async modellar [onInit] da qo'shiladi.
///
/// Xarita o'zi oyna ochadi va loopni boshqaradi â€” [start] ni chaqirish kifoya.
///
/// ## Minimal namuna
///
/// ```dart
/// class MyMap extends BaseGameScene {
///   MyMap() {
///     scene.objects.addAll([
///       GameObject.plane(name: 'Ground', physics: PhysicsBodyOptions.plane()),
///       GameObject.cube(name: 'Box', position: Vector3(0, 2, 0)),
///     ]);
///   }
///
///   @override String get windowTitle => 'Mening xaritam';
///   @override int    get windowWidth  => 1280;
///   @override int    get windowHeight => 720;
///
///   @override
///   PerspectiveCamera get camera => PerspectiveCamera(
///     position: Vector3(0, 5, 10),
///     target: Vector3.zero(),
///   );
/// }
///
/// // main.dart ichida:
/// await MyMap().start();
/// ```
abstract class BaseGameScene {
  /// Sahna â€” barcha [GameObject]lar shu yerda saqlanadi.
  ///
  /// Konstruktorda [scene.objects.add] / [scene.objects.addAll] bilan
  /// to'ldiring. Async modellar [onInit] ichida qo'shiladi.
  final scene = GameScene();

  // -------------------------------------------------------------------------
  // Subclass ta'minlaydigan sozlamalar
  // -------------------------------------------------------------------------

  /// Oyna sarlavhasi.
  String get windowTitle;

  /// Oyna eni (piksel).
  int get windowWidth;

  /// Oyna balandligi (piksel).
  int get windowHeight;

  /// Dastlabki kamera.
  ///
  /// [start] boshida bir marta chaqiriladi â€” butun loop shu instance bilan
  /// ishlaydi.
  PerspectiveCamera get camera;

  // -------------------------------------------------------------------------
  // Override qilish mumkin bo'lgan hook metodlar
  // -------------------------------------------------------------------------

  /// Async yuklanish: GLB modellar, teksturalar, qo'shimcha obyektlar.
  ///
  /// [start] boshida, fizika add'dan oldin chaqiriladi.
  /// [scene] allaqachon tayyor â€” bu yerda [scene.add] va [physics.add]
  /// chaqirish mumkin.
  Future<void> onInit(PhysicsRunner physics) async {}

  /// Har fixed-step da [ScaneObjectFixedRun] dan keyin chaqiriladi.
  ///
  /// `true` qaytarsa loop tugaydi.
  bool onFixedStep(double clampedDt) => false;

  /// Har kadrda [ScaneObjectLoopedRun] dan oldin chaqiriladi.
  void onFrame(double deltaSeconds) {}

  /// Render sozlamalarini qaytaradi. Har kadrda chaqiriladi.
  SceneRenderConfig renderConfig(double time) => const SceneRenderConfig();

  // -------------------------------------------------------------------------
  // Asosiy sikl â€” subclasslar override qilmaydi
  // -------------------------------------------------------------------------

  /// Xaritani ishga tushiradi. [main.dart] tomonidan chaqiriladi.
  Future<void> run(GraphicsWindow window) async {
    final locator = GetIt.instance;

    // camera getter bir marta chaqiriladi
    final cam = camera;

    // GetIt registratsiyalari
    _reg<GraphicsWindow>(locator, window);
    _reg<PerspectiveCamera>(locator, cam);

    scene
      ..camera = cam
      ..window = window;
    _reg<GameScene>(locator, scene);

    final physics = PhysicsRunner();
    _reg<PhysicsRunner>(locator, physics);

    final input = Input(window);
    _reg<Input>(locator, input);

    try {
      // Async yuklanish
      await scene.loadModels();
      await onInit(physics);

      // Barcha physicsli obyektlarni qo'shamiz (onInit ichida
      // physics.add qilinganlar contains() orqali o'tkazib yuboriladi)
      for (final obj in scene.objects) {
        if (obj.active && obj.physics != null && !physics.contains(obj)) {
          physics.add(obj);
        }
      }
      ScaneObjectRun(scene);

      final timer = Stopwatch()..start();
      var previousFrame = timer.elapsed;

      while (window.pumpEvents()) {
        final now = timer.elapsed;
        final dt =
            (now - previousFrame).inMicroseconds /
            Duration.microsecondsPerSecond;
        previousFrame = now;
        final clampedDt = dt.clamp(0.0, 0.1).toDouble();

        ScaneObjectFixedRun(scene, clampedDt);
        if (onFixedStep(clampedDt)) break;

        onFrame(dt);
        ScaneObjectLoopedRun(scene, dt);
        ScaneObjectAnimationUpdate(scene, clampedDt);
        physics.step(dt);

        input.update();

        // UI input dispatch
        final mousePos = input.mousePosition();
        if (mousePos != null) {
          scene.uiScene.dispatchMouseMove(mousePos.x, mousePos.y);
          if (input.keyPressed(Key.mouseLeft)) {
            scene.uiScene.dispatchMouseClick(mousePos.x, mousePos.y);
          }
        }

        final cfg = renderConfig(
          now.inMicroseconds / Duration.microsecondsPerSecond,
        );
        // UI widgetlarini CPU'da render qilamiz
        final uiTexture = scene.uiScene.render(window.width, window.height);
        await window.render(
          scene: scene.renderScene(
            background: cfg.background,
            ambientLight: cfg.ambientLight,
            directionalLight: cfg.directionalLight,
            environment: cfg.environment,
            shadowDistance: cfg.shadowDistance,
            time:
                cfg.time ?? now.inMicroseconds / Duration.microsecondsPerSecond,
          ),
          camera: cam,
          uiOverlay: uiTexture,
        );

        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      physics.dispose();
      _unreg<Input>(locator);
      _unreg<PhysicsRunner>(locator);
      _unreg<GameScene>(locator);
      _unreg<PerspectiveCamera>(locator);
      _unreg<GraphicsWindow>(locator);
    }
  }

  // -------------------------------------------------------------------------
  // GetIt yordamchi metodlari
  // -------------------------------------------------------------------------

  static void _reg<T extends Object>(GetIt loc, T val) {
    if (loc.isRegistered<T>()) loc.unregister<T>();
    loc.registerSingleton<T>(val);
  }

  static void _unreg<T extends Object>(GetIt loc) {
    if (loc.isRegistered<T>()) loc.unregister<T>();
  }
}

// ---------------------------------------------------------------------------
// Render konfiguratsiya
// ---------------------------------------------------------------------------

/// [BaseGameScene.renderConfig] dan qaytariladigan render sozlamalari.
class SceneRenderConfig {
  const SceneRenderConfig({
    this.background = const ColorRgba(0.05, 0.07, 0.12),
    this.ambientLight = const AmbientLight(
      color: ColorRgba(0.72, 0.78, 0.9),
      intensity: 0.25,
    ),
    this.directionalLight,
    this.environment,
    this.shadowDistance = 100,
    this.time,
  });

  final ColorRgba background;
  final AmbientLight ambientLight;
  final DirectionalLight? directionalLight;
  final IrradianceEnvironment? environment;
  final double shadowDistance;

  /// `null` bo'lsa loop ichidagi joriy vaqt ishlatiladi.
  final double? time;
}
