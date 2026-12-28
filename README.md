# HTG Game Engine

Sof Dart'da yozilgan 3D o'yin dvijoki. Rendering uchun `htg_grahp` (wgpu ustida),
fizika uchun `just_jolt` (Jolt Physics 5.6.0 ustida) ishlatiladi.
Sahna boshqaruvi, GameObject tizimi, skriptlar va kamera — root loyihada.

---

## Talablar

| Vosita | Versiya |
|--------|---------|
| Dart SDK | `^3.13.5` |
| Rust toolchain | stable (wgpu uchun) |
| MSVC C++ Build Tools | VS 2022 yoki 2019 (Jolt uchun) |
| OS | Windows (win32 API ishlatiladi) |

---

## Loyiha tuzilishi

```
htg/
├── bin/
│   └── main.dart               # Kirish nuqtasi — xaritani ishga tushiradi
├── lib/
│   ├── core/
│   │   ├── game_object.dart    # GameObject, PhysicsBodyOptions, primitiv factory'lar
│   │   ├── game_scene.dart     # GameScene, skript runner funksiyalari
│   │   └── physics/
│   │       ├── physics_runner.dart        # Jolt world, fixed-step simulyatsiya
│   │       └── jolt_physics_binding.dart  # Jolt init va versiya
│   ├── maps/
│   │   ├── fps_test.dart       # FPS o'yinchi sinovi xaritasi
│   │   ├── defould_map.dart    # Standart demo xaritasi
│   │   ├── game_map.dart       # Grafik demo (model spawn bilan)
│   │   ├── physics_map.dart    # Fizika sinovi (sakraydigan shar)
│   │   └── game_map.dart
│   └── scripts/
│       ├── fps_controller.dart  # FPS kamera boshqaruvi (top-level funksiya)
│       └── free_camera.dart     # Erkin uchar kamera (top-level funksiya)
└── packages/
    ├── htg_grahp/              # GPU grafik kutubxonasi (wgpu)
    └── just_jolt/              # Jolt Physics Dart bog'lamalari
```

---

## Ishga tushirish

```powershell
dart run
```

Birinchi ishga tushirishda Rust (wgpu) va C++ (Jolt) manbalari kompilyatsiya
qilinadi. Kesh `.dart_tool` ichida saqlanadi — keyingi ishga tushirishlarda
faqat o'zgargan native manba qayta yig'iladi.

Hozirgi aktiv xarita `bin/main.dart` da tanlanadi:

```dart
map = locator<FpsTest>();   // FPS sinovi
// map = locator<GameMap>(); // grafik demo
// map = locator<DefouldMap>(); // standart demo
// map = locator<PhysicsMap>(); // fizika sinovi
```

### Tayyor executable yig'ish

```powershell
dart build cli --target=bin/main.dart --output=build\build
```

Fayl joylashuvi:

```
build\build\bundle\bin\main.exe
```

> **Muhim:** `assets/` papkasini `build\build\bundle\bin\` ichiga ko'chiring —
> modellar shu yo'ldan o'qiladi.

Bundle Jolt va wgpu DLL'larini o'z ichiga oladi; executable'ni ishga
tushirishda build hook qayta ishlamaydi.

---

## Xaritalar

### FpsTest — `lib/maps/fps_test.dart`

Birinchi shaxs o'yinchi sinovi. Jolt fizikasida harakat qiladigan kapsula
boshqariladi.

**Boshqaruv:**

| Tugma | Vazifa |
|-------|--------|
| `W A S D` | Harakat |
| `Shift` | Tez yugurish |
| `Space` | Sakrash |
| O'ng sichqoncha (ushlab) | Qarash |
| `Esc` | Chiqish |

### DefouldMap — `lib/maps/defould_map.dart`

Zamin, kub va erkin kamera. Sodda sahna namunasi.

### GameMap — `lib/maps/game_map.dart`

GLB modellar, spawn (F tugmasi), erkin kamera. Raycast asosida
bosing — model shu joyda paydo bo'ladi.

**Boshqaruv:**

| Tugma | Vazifa |
|-------|--------|
| `W A S D` | Harakat |
| `E / Space` | Yuqoriga |
| `Q / Ctrl` | Pastga |
| `Shift` | Tezlash |
| O'ng sichqoncha (ushlab) | Qarash |
| `F` | Model spawn |
| `P` | Kamera pozitsiyasini print |
| `Esc` | Chiqish |

### PhysicsMap — `lib/maps/physics_map.dart`

Zamin va sakraydigan shar. Jolt integratsiyasini tekshirish uchun.

---

## Skriptlar

Skriptlar `GameObject` ning `scriptFixedLoop` yoki `scriptLoop`
lambdalari ichida chaqiriladigan **top-level funksiyalar**. Class instance
yaratilmaydi; ichki holat (yaw, pitch va h.k.) `Map` da sahna–player juftligi
kaliti bilan saqlanadi.

### `fpsController` — `lib/scripts/fps_controller.dart`

Birinchi shaxs FPS kamera boshqaruvi. Jolt fizikasi bilan ishlaydi:
gorizontal tezlik `setLinearVelocity` orqali o'rnatiladi, vertikal tezlikni
fizika o'zi boshqaradi.

```dart
import 'package:htg/scripts/fps_controller.dart';

// Chiqish flagini xarita darajasida yaratamiz
final exitFlag = makeShouldExit();

final player = GameObject.capsule(
  name: 'Player',
  radius: 0.4,
  halfHeight: 0.5,
  position: Vector3(0, 2, 5),
  render: false,
  physics: PhysicsBodyOptions.capsule(
    radius: 0.4,
    halfHeight: 0.5,
    motionType: PhysicsMotionType.dynamic,
    lockRotation: const PhysicsAxisLock(x: true, y: false, z: true),
  ),
  scriptFixedLoop: (object, dt, getIt) {
    fpsController(
      object, dt, getIt,
      scene: scene,       // kerakli: GameScene
      physics: physics,   // ixtiyoriy: PhysicsRunner (null bo'lsa fizikasiz ishlaydi)
      shouldExitRef: exitFlag,
      moveSpeed: 6.0,
      sprintMultiplier: 2.5,
      jumpImpulse: 5.5,
      eyeHeight: 0.9,
    );
  },
);

// Loop ichida:
if (exitFlag.value) break;
```

**Parametrlar:**

| Parametr | Tur | Standart | Tavsif |
|----------|-----|----------|--------|
| `scene` | `GameScene` | — | Kamera va window manzili |
| `physics` | `PhysicsRunner?` | `null` | Jolt runner; null bo'lsa pozitsiya to'g'ridan-to'g'ri o'zgaradi |
| `shouldExitRef` | `ShouldExitRef?` | `null` | ESC bosilganda `.value = true` bo'ladi |
| `moveSpeed` | `double` | `5.0` | m/s |
| `sprintMultiplier` | `double` | `2.0` | Shift bilan ko'paytma |
| `lookSensitivity` | `double` | `0.0025` | radian/piksel |
| `jumpImpulse` | `double` | `5.0` | Sakrash vertikal tezligi (m/s) |
| `eyeHeight` | `double` | `0.9` | Player pastidan kamera balandligi (m) |

---

### `freeCameraController` — `lib/scripts/free_camera.dart`

Erkin uchar kamera. Sahna ichidan yoki `scriptFixedLoop` lambdasidan
chaqiriladi. ESC bosilsa `true` qaytaradi.

```dart
import 'package:htg/scripts/free_camera.dart';

// Bevosita loop ichida:
if (freeCameraController(scene, clampedDt)) break;

// yoki scriptFixedLoop lambdasida:
scriptFixedLoop: (object, dt, getIt) {
  final activeScene = getIt<GameScene>();
  if (freeCameraController(activeScene, dt)) shouldExit = true;
},
```

**Parametrlar:**

| Parametr | Tur | Standart | Tavsif |
|----------|-----|----------|--------|
| `scene` | `GameScene` | — | Kamera va window manzili |
| `deltaSeconds` | `double` | — | Kadr vaqti |
| `moveSpeed` | `double` | `5.0` | m/s |
| `boostMultiplier` | `double` | `4.0` | Shift bilan ko'paytma |
| `lookSensitivity` | `double` | `0.0025` | radian/piksel |

---

## `GameObject`

Sahnadagi har bir ob'yekt. Bitta yoki ko'p `MeshInstance`ni nom, transform
va ixtiyoriy fizik tanasi bilan birlashtiradi.

### Primitiv factory'lar

```dart
GameObject.cube(name: 'Box', position: Vector3(0, 1, 0), color: ColorRgba.white);
GameObject.sphere(name: 'Ball', radius: 0.5);
GameObject.capsule(name: 'Player', radius: 0.4, halfHeight: 0.5);
GameObject.plane(name: 'Ground', scale: Vector3(50, 1, 50));
GameObject.pyramid(name: 'Pyr');
await GameObject.model('assets/my_model.glb');
```

### Skriptlar

Har bir `GameObject` uchta skript slotiga ega:

| Slot | Qachon chaqiriladi |
|------|--------------------|
| `scriptOnes` | Sahna boshida bir marta (`ScaneObjectRun`) |
| `scriptLoop` | Har kadrda (`ScaneObjectLoopedRun`) |
| `scriptFixedLoop` | Fixed-step siklida (`ScaneObjectFixedRun`) |

Imzo:
```dart
typedef GameObjectLoopScript =
    void Function(GameObject object, double deltaSeconds, GetIt getIt);
```

### `clone()`

Mavjud `GameObject` geometriyasini qayta ishlatib, transform va skriptlarni
alohida berib yangi nusxa yaratadi:

```dart
final obj = model.clone(
  position: spawnPosition,
  physics: PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.dynamic),
);
```

---

## `PhysicsBodyOptions`

Jolt fizik tanasining sozlamalari. `GameObject` yaratuvchisiga `physics:`
parametri sifatida beriladi.

### Tayyor konstruktorlar

```dart
// Statik yoki dinamik kub
PhysicsBodyOptions.cube(size: 1.0, motionType: PhysicsMotionType.dynamic)

// Sfera
PhysicsBodyOptions.sphere(radius: 0.5, restitution: 0.55)

// Kapsula (FPS o'yinchi uchun ideal)
PhysicsBodyOptions.capsule(
  radius: 0.4,
  halfHeight: 0.5,
  lockRotation: const PhysicsAxisLock(x: true, y: false, z: true),
)

// Tekislik (zamin)
PhysicsBodyOptions.plane(width: 50, depth: 50, thickness: 4)

// Quti (ixtiyoriy o'lcham)
PhysicsBodyOptions.box(halfExtents: Vector3(2, 0.5, 2))

// Mesh collider
// - static: uchburchak mesh (aniq)
// - dynamic/kinematic: convex hull
PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.static)
```

### Umumiy parametrlar

| Parametr | Standart | Tavsif |
|----------|----------|--------|
| `motionType` | shape'ga qarab | `static`, `kinematic`, `dynamic` |
| `friction` | `0.6` | Ishqalanish koeffitsiyenti |
| `restitution` | `0.0` | Sakrash elastikligi (0–1) |
| `linearDamping` | `0.05` | Chiziqli tezlik so'nishi |
| `angularDamping` | `0.2` | Burchak tezlik so'nishi |
| `gravityFactor` | `1.0` | Tortishish kuchi ko'paytmasi |
| `lockPosition` | `PhysicsAxisLock()` | X/Y/Z o'qlari bo'yicha pozitsiyani qulflash |
| `lockRotation` | `PhysicsAxisLock()` | X/Y/Z o'qlari bo'yicha aylanishni qulflash |
| `continuousCollision` | `true` | Tez harakat qiluvchi jismlar uchun CCD |
| `allowSleeping` | `true` | Harakatsiz jismni uyqu rejimiga o'tkazish |

---

## `PhysicsRunner`

Jolt fizika simulyatsiyasini boshqaradi.

```dart
final physics = PhysicsRunner(
  gravity: Vector3(0, -9.81, 0), // standart
  fixedTimeStep: 1 / 60,
  maxSubSteps: 5,
);

physics.add(groundObject);
physics.add(ballObject);

// Game loop ichida:
physics.step(deltaSeconds);

// Tugagach:
physics.dispose();
```

### Tezlik metodlari

FPS controller kabi skriptlarda Jolt tanasining tezligini to'g'ridan-to'g'ri
o'qish va yozish mumkin:

```dart
// Joriy chiziqli tezlikni olish
final vel = physics.getLinearVelocity(player); // Vector3?

// Yangi tezlik o'rnatish
physics.setLinearVelocity(player, Vector3(vx, vy, vz));
```

---

## `GameScene`

Sahnani ifodalaydi: `GameObject`lar ro'yxati, aktiv `PerspectiveCamera`
va `GraphicsWindow` manzili.

```dart
final scene = GameScene(
  objects: [ground, cube, player],
  camera: camera,
  window: window,
);

// Keyin qo'shish
scene.add(newObject);
scene.remove(oldObject);
```

### Skript runner funksiyalari

```dart
ScaneObjectRun(scene);                   // scriptOnes — bir marta
ScaneObjectLoopedRun(scene, dt);         // scriptLoop — har kadr
ScaneObjectFixedRun(scene, clampedDt);   // scriptFixedLoop — fixed-step
```

`ScaneObjectRun` chaqirilganda sahna `GetIt.instance` ga ham bog'lanadi —
skriptlar `getIt<GameScene>()` orqali aktiv sahnaga kirishi mumkin.

---

## `htg_grahp` grafik kutubxonasi

`packages/htg_grahp` wgpu ustida qurilgan Dart GPU renderer. Asosiy
eksportlar:

| Tur | Tavsif |
|-----|--------|
| `GraphicsWindow` | Oyna ochish va render loop |
| `PerspectiveCamera` | Ko'rish matritsasi |
| `MeshInstance` | Render uchun bitta mesh (geometriya + material + transform) |
| `GraphicsObject` | Primitiv `MeshInstance` factory'lar |
| `MeshGeometry` | Vertex va index ma'lumotlari |
| `RenderScene` | Renderer uchun tayyor sahna snapshooti |
| `ColorRgba` | Rang |
| `Texture2D` | GPU tekstura |
| `AmbientLight` | Muhtasham yoritish |
| `DirectionalLight` | Yo'naltirilgan yorug'lik |
| `ShaderPreset` | `standard`, `unlit`, ... |

### Primitiv meshlar

```dart
GraphicsObject.cube()
GraphicsObject.sphere()
GraphicsObject.capsule(radius: 0.4, halfHeight: 0.5)
GraphicsObject.plane()
GraphicsObject.pyramid()
GraphicsObject.grid(width: 20, depth: 20, divisions: 10)
```

### Model yuklash

```dart
final meshes = await ModelLoader.load('assets/my_model.glb');
// yoki GameObject.model() orqali:
final obj = await GameObject.model('assets/my_model.glb');
```

GLB va FBX formatlar qo'llab-quvvatlanadi.

---

## `just_jolt` fizika kutubxonasi

`packages/just_jolt` — Jolt Physics 5.6.0 ning Dart FFI bog'lamalari.
Build hook Jolt'ni C++ manbasidan yig'adi (bir marta, kesh bor bo'lsa
o'tkazib yuboriladi).

Build hook `pubspec.yaml` da yoqiladi:

```yaml
hooks:
  user_defines:
    just_jolt:
      build: true
```

Dart kodi `just_jolt/ffi.dart` orqali Jolt C API'siga (`JPH_*`) va
`just_jolt` yordamchi funksiyalariga (`jj_*`) kiradi.

---

## Testlar

```powershell
# Jolt fizika testlari
dart test test/jolt_physics_test.dart

# GameObject testlari
dart test test/game_object_test.dart

# Faqat Dart kodni tahlil qilish
dart analyze
```

---

## Yangi xarita yaratish

1. `lib/maps/` ichida yangi fayl yarating, masalan `my_map.dart`.
2. `windowTitle`, `windowWidth`, `windowHeight` va `run(GraphicsWindow)` metodini bering.
3. `bin/main.dart` da ro'yxatdan o'tkazing:

```dart
locator.registerLazySingleton<MyMap>(MyMap.new);
map = locator<MyMap>();
```

**Minimal xarita namunasi:**

```dart
import 'package:htg/core/game_object.dart';
import 'package:htg/core/game_scene.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/scripts/free_camera.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

class MyMap {
  final windowTitle = 'Mening xaritam';
  final windowWidth = 1280;
  final windowHeight = 720;

  Future<void> run(GraphicsWindow window) async {
    final scene = GameScene(
      objects: [
        GameObject.plane(
          name: 'Ground',
          scale: Vector3(50, 1, 50),
          physics: PhysicsBodyOptions.plane(thickness: 4),
        ),
        GameObject.cube(
          name: 'Box',
          position: Vector3(0, 2, 0),
          color: const ColorRgba(0.3, 0.6, 1.0),
          physics: PhysicsBodyOptions.cube(),
        ),
      ],
    );

    final camera = PerspectiveCamera(
      position: Vector3(0, 5, 10),
      target: Vector3.zero(),
    );
    scene
      ..camera = camera
      ..window = window;

    final physics = PhysicsRunner();
    final timer = Stopwatch()..start();
    var prev = timer.elapsed;

    try {
      for (final obj in scene.objects) {
        if (obj.physics != null) physics.add(obj);
      }
      ScaneObjectRun(scene);

      while (window.pumpEvents()) {
        final now = timer.elapsed;
        final dt = (now - prev).inMicroseconds / Duration.microsecondsPerSecond;
        prev = now;
        final clamped = dt.clamp(0.0, 0.1).toDouble();

        if (freeCameraController(scene, clamped)) break;

        physics.step(dt);

        await window.render(
          scene: scene.renderScene(
            background: const ColorRgba(0.05, 0.07, 0.12),
            ambientLight: const AmbientLight(intensity: 0.3),
            directionalLight: DirectionalLight(intensity: 1.1),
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
```

---

## FPS o'yinchi qo'shish (yangi xaritada)

```dart
import 'package:htg/scripts/fps_controller.dart';

final exitFlag = makeShouldExit();
final physics = PhysicsRunner();

final player = GameObject.capsule(
  name: 'Player',
  radius: 0.4,
  halfHeight: 0.5,
  position: Vector3(0, 2, 5),
  render: false,                          // 1-shaxs — kamera ichida
  physics: PhysicsBodyOptions.capsule(
    radius: 0.4,
    halfHeight: 0.5,
    motionType: PhysicsMotionType.dynamic,
    lockRotation: const PhysicsAxisLock(x: true, y: false, z: true),
  ),
  scriptFixedLoop: (object, dt, getIt) {
    fpsController(
      object, dt, getIt,
      scene: scene,
      physics: physics,
      shouldExitRef: exitFlag,
      moveSpeed: 6.0,
      jumpImpulse: 5.5,
    );
  },
);

scene.add(player);

// Loop ichida:
ScaneObjectFixedRun(scene, clampedDt);
if (exitFlag.value) break;
```
