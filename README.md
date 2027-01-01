# HTG Game Engine

Sof Dart'da yozilgan 3D o'yin dvijoki. Rendering uchun `htg_grahp` (wgpu ustida),
fizika uchun `just_jolt` (Jolt Physics 5.6.0 ustida) ishlatiladi.

---

## Talablar

| Vosita | Versiya |
|--------|---------|
| Dart SDK | `^3.13.5` |
| Rust toolchain | stable (wgpu uchun) |
| MSVC C++ Build Tools | VS 2022 yoki 2019 (Jolt uchun) |
| OS | Windows |

---

## Loyiha tuzilishi

```
htg/
├── bin/
│   └── main.dart                    # Kirish nuqtasi
├── lib/
│   ├── htg.dart                     # Asosiy eksportlar
│   ├── core/
│   │   ├── game_object.dart         # GameObject, PhysicsBodyOptions
│   │   ├── game_scene.dart          # GameScene, skript runner funksiyalari
│   │   ├── input.dart               # Input, Key
│   │   └── physics/
│   │       ├── physics_runner.dart  # Jolt simulyatsiyasi
│   │       └── jolt_physics_binding.dart
│   ├── maps/
│   │   ├── base_game_scene.dart     # Barcha xaritalar uchun baza
│   │   ├── fps_test.dart            # FPS sinovi xaritasi
│   │   ├── defould_map.dart         # Standart demo
│   │   ├── game_map.dart            # Grafik demo
│   │   └── physics_map.dart         # Fizika sinovi
│   └── scripts/
│       ├── fps_controller.dart      # FPS kamera (top-level funksiya)
│       ├── free_camera.dart         # Erkin kamera (top-level funksiya)
│       └── object_spawner.dart      # Raycast asosida obyekt spawn qiluvchi
└── packages/
    ├── htg_grahp/                   # GPU grafik kutubxonasi
    └── just_jolt/                   # Jolt Physics Dart bog'lamalari
```

---

## Ishga tushirish

```powershell
dart run
```

Birinchi ishga tushirishda Rust (wgpu) va C++ (Jolt) manbalari kompilyatsiya
qilinadi. Kesh `.dart_tool` ichida saqlanadi.

### Tayyor executable yig'ish

```powershell
dart build cli --target=bin/main.dart --output=build\build
```

Fayl: `build\build\bundle\bin\main.exe`

> **Muhim:** `assets/` papkasini `build\build\bundle\bin\` ichiga ko'chiring.

---

## Arxitektura

### Xarita = `BaseGameScene` subclassi

Har bir xarita `BaseGameScene` ni `extends` qiladi. Sikl, fizika, GetIt
registratsiyasi — hammasi bazada. Xarita faqat o'ziga xos narsalarni yozadi.

```
main.dart
  └── map.run(window)
        └── BaseGameScene.run()   ← sikl shu yerda
              ├── onInit()        ← xarita override qiladi
              ├── onFixedStep()   ← xarita override qiladi
              ├── onFrame()       ← xarita override qiladi
              └── renderConfig()  ← xarita override qiladi
```

### `BaseGameScene` ichidagi sikl tartibi

```
run(window) chaqiriladi
  │
  ├── camera getter bir marta chaqiriladi
  ├── GetIt: window, camera, scene, physics, input ro'yxatdan o'tadi
  ├── scene.loadModels()
  ├── onInit(physics)          ← async: modellar, qo'shimcha obyektlar
  ├── barcha physics.add()
  ├── ScaneObjectRun()         ← scriptOnes bir marta
  │
  └── while (window.pumpEvents())
        ├── ScaneObjectFixedRun()   ← scriptFixedLoop
        ├── onFixedStep() → true bo'lsa break
        ├── onFrame()
        ├── ScaneObjectLoopedRun()  ← scriptLoop
        ├── physics.step()
        ├── input.update()
        └── window.render()
```

---

## `BaseGameScene`

`lib/maps/base_game_scene.dart`

### Majburiy memberlar

| Member | Tur | Tavsif |
|--------|-----|--------|
| `scene` | `GameScene` | Sahna — barcha `GameObject`lar shu yerda |
| `windowTitle` | `String get` | Oyna sarlavhasi |
| `windowWidth` | `int get` | Oyna eni (piksel) |
| `windowHeight` | `int get` | Oyna balandligi (piksel) |
| `camera` | `PerspectiveCamera get` | Dastlabki kamera |

### Override qilinadigan hook metodlar

| Metod | Standart | Tavsif |
|-------|----------|--------|
| `onInit(physics)` | bo'sh | Async yuklanish: modellar, skriptlar |
| `onFixedStep(dt)` | `false` | Fixed-step da; `true` → loop tugaydi |
| `onFrame(dt)` | bo'sh | Har kadrda render oldidan |
| `renderConfig(time)` | standart | Fon, yorug'lik sozlamalari |

### Avtomatik GetIt registratsiyalari

`run()` boshida quyidagilar ro'yxatdan o'tadi, tugaganda tozalanadi:

| Tur | Tavsif |
|-----|--------|
| `GraphicsWindow` | Aktiv oyna |
| `PerspectiveCamera` | Aktiv kamera |
| `GameScene` | Aktiv sahna |
| `PhysicsRunner` | Fizika runner |
| `Input` | Klaviatura/sichqoncha input |

Skriptlar ichida: `getIt<GameScene>()`, `getIt<PhysicsRunner>()`, `getIt<Input>()` va h.k.

---

## Yangi xarita yaratish

**1.** `lib/maps/` ichida yangi fayl yarating.

**2.** `BaseGameScene` ni `extends` qiling, konstruktorda `scene.objects` ga
obyektlarni qo'shing:

```dart
import 'package:htg/core/game_object.dart';
import 'package:htg/core/physics/physics_runner.dart';
import 'package:htg/maps/base_game_scene.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

class MyMap extends BaseGameScene {
  MyMap() {
    scene.objects.addAll([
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
    ]);
  }

  @override
  String get windowTitle => 'Mening xaritam';
  @override
  int get windowWidth => 1280;
  @override
  int get windowHeight => 720;

  @override
  PerspectiveCamera get camera => PerspectiveCamera(
    position: Vector3(0, 5, 10),
    target: Vector3.zero(),
  );

  // Async modellar va qo'shimcha obyektlar
  @override
  Future<void> onInit(PhysicsRunner physics) async {
    final model = await GameObject.model('assets/my_model.glb');
    scene.add(model);
    physics.add(model);
  }

  // true qaytarsa loop tugaydi
  @override
  bool onFixedStep(double dt) => false;

  @override
  SceneRenderConfig renderConfig(double time) => SceneRenderConfig(
    background: const ColorRgba(0.05, 0.07, 0.12),
    ambientLight: const AmbientLight(intensity: 0.3),
    directionalLight: DirectionalLight(intensity: 1.1),
    time: time,
  );
}
```

**3.** `bin/main.dart` da ishga tushiring:

```dart
await MyMap().run(window);
```

---

## FPS o'yinchi qo'shish

```dart
import 'package:htg/scripts/fps_controller.dart';

class MyMap extends BaseGameScene {
  MyMap() {
    scene.objects.addAll([
      GameObject.plane(name: 'Ground', physics: PhysicsBodyOptions.plane()),
    ]);
  }

  @override String get windowTitle => 'FPS Map';
  @override int get windowWidth  => 1280;
  @override int get windowHeight => 720;

  @override
  PerspectiveCamera get camera => PerspectiveCamera(
    position: Vector3(0, 1.8, 5),
    target: Vector3(0, 1.8, 0),
  );

  final _exit = makeShouldExit();

  @override
  Future<void> onInit(PhysicsRunner physics) async {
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
          scene: scene,
          physics: physics,
          shouldExitRef: _exit,
          moveSpeed: 6.0,
          jumpImpulse: 5.5,
          stepHeight: 0.4,
        );
      },
    );
    scene.add(player);
    physics.add(player);
  }

  @override
  bool onFixedStep(double dt) => _exit.value;
}
```

---

## Skriptlar

Skriptlar `scriptFixedLoop` yoki `scriptLoop` lambdalari ichida chaqiriladigan
**top-level funksiyalar**. Class instance yo'q — ichki holat `Map` da
sahna–player juftligi kaliti bilan avtomatik saqlanadi.

---

### `fpsController` — `lib/scripts/fps_controller.dart`

Birinchi shaxs FPS kamera. Jolt fizikasi bilan ishlaydi.

```dart
scriptFixedLoop: (object, dt, getIt) {
  fpsController(
    object, dt, getIt,
    scene: scene,           // kerakli
    physics: physics,       // ixtiyoriy (null = fizikasiz)
    shouldExitRef: exitFlag,
    moveSpeed: 6.0,
    sprintMultiplier: 2.5,
    lookSensitivity: 0.0025,
    jumpImpulse: 5.5,
    eyeHeight: 0.9,
    stepHeight: 0.4,
  );
},
```

**Boshqaruv:** `WASD` harakat, `Shift` sprint, `Space` sakrash,
o'ng sichqoncha qarash, `Esc` chiqish.

**`ShouldExitRef`** — chiqish flagi:
```dart
final exitFlag = makeShouldExit(); // ShouldExitRef(false)
// yoki onFixedStep da:
bool onFixedStep(double dt) => exitFlag.value;
```

| Parametr | Standart | Tavsif |
|----------|----------|--------|
| `scene` | — | `GameScene` (majburiy) |
| `physics` | `null` | `PhysicsRunner`; `null` = pozitsiya to'g'ridan-to'g'ri |
| `shouldExitRef` | `null` | ESC bosilganda `.value = true` |
| `moveSpeed` | `5.0` | m/s |
| `sprintMultiplier` | `2.0` | Shift ko'paytmasi |
| `lookSensitivity` | `0.0025` | radian/piksel |
| `jumpImpulse` | `5.0` | Sakrash tezligi m/s |
| `eyeHeight` | `0.9` | Kamera balandligi m |
| `stepHeight` | `0.0` | Qadam balandligi m; `0` = o'chirilgan. Raycast asosida ishlaydi: faqat oldinda haqiqiy to'siq bo'lganda ko'taradi. `0.3`–`0.5` tavsiya etiladi |

---

### `freeCameraController` — `lib/scripts/free_camera.dart`

Erkin uchar kamera. ESC bosilsa `true` qaytaradi.

```dart
// onFixedStep ichida:
@override
bool onFixedStep(double dt) => freeCameraController(scene, dt);

// yoki scriptFixedLoop ichida:
scriptFixedLoop: (object, dt, getIt) {
  if (freeCameraController(getIt<GameScene>(), dt)) shouldExit = true;
},
```

| Parametr | Standart | Tavsif |
|----------|----------|--------|
| `moveSpeed` | `5.0` | Bazaviy tezlik m/s. Maqsadga masofa oshganda avtomatik kengayadi (`speed = max(moveSpeed, distance × 0.02)`) |
| `boostMultiplier` | `4.0` | Shift ko'paytmasi |
| `lookSensitivity` | `0.0025` | radian/piksel |

**Boshqaruv:** `WASD` harakat, `E/Space` yuqori, `Q/Ctrl` past,
`Shift` tezlash, o'ng sichqoncha qarash, `Esc` chiqish.

---

### `objectSpawner` — `lib/scripts/object_spawner.dart`

Kamera yo'nalishi bo'yicha raycast otib, hit nuqtasiga `template` ni clone
qilib spawn qiladi.

```dart
import 'package:htg/scripts/object_spawner.dart';

// scriptFixedLoop ichida:
scriptFixedLoop: (object, dt, getIt) {
  objectSpawner(
    getIt,
    spawnKey: Key.f,
    template: myModel,
    spawnPhysics: PhysicsBodyOptions.mesh(
      motionType: PhysicsMotionType.dynamic,
    ),
    spawnOffsetY: 2.0,
    minSpawnY: 1.0,
    ignoreNames: ['Player', 'Ground'],
  );
},
```

| Parametr | Standart | Tavsif |
|----------|----------|--------|
| `spawnKey` | — | Qaysi tugma bosilganda spawn bo'lishi (majburiy) |
| `template` | — | Clone qilinadigan `GameObject` (majburiy) |
| `spawnPhysics` | `.mesh(dynamic)` | Spawn bo'lgan obyektning fizikasi; `null` = `PhysicsBodyOptions.mesh(dynamic)` |
| `spawnOffsetY` | `2.0` | Hit nuqtasidan qancha yuqorida paydo bo'lishi (m) |
| `minSpawnY` | `1.0` | Spawn nuqtasining minimal Y qiymati (m) |
| `ignoreNames` | `[]` | Raycastdan chiqariladigan obyekt nomlari. Shu nomdagi barcha sahna obyektlari o'tkazib yuboriladi |

`spawnKey` faqat shu kadrda bosilsa (`keyPressed`) ishlaydi — bosilib
turganda qayta-qayta spawn bo'lmaydi.

---

## `GameObject`

### Primitiv factory'lar

```dart
GameObject.cube(name: 'Box', position: Vector3(0, 1, 0));
GameObject.sphere(name: 'Ball', radius: 0.5);
GameObject.capsule(name: 'Player', radius: 0.4, halfHeight: 0.5);
GameObject.plane(name: 'Ground', scale: Vector3(50, 1, 50));
GameObject.pyramid(name: 'Pyr');
await GameObject.model('assets/my.glb');
```

### Skript slotlari

| Slot | Qachon chaqiriladi |
|------|--------------------|
| `scriptOnes` | `ScaneObjectRun` — bir marta |
| `scriptLoop` | `ScaneObjectLoopedRun` — har kadr |
| `scriptFixedLoop` | `ScaneObjectFixedRun` — fixed-step |

Imzo:
```dart
(GameObject object, double deltaSeconds, GetIt getIt) { ... }
```

### `clone()`

```dart
final obj = model.clone(
  position: spawnPos,
  physics: PhysicsBodyOptions.mesh(motionType: PhysicsMotionType.dynamic),
);
scene.add(obj);
physics.add(obj);
```

---

## `PhysicsBodyOptions`

| Konstruktor | Tavsif |
|-------------|--------|
| `.cube(size)` | Kub collider |
| `.sphere(radius)` | Sfera collider |
| `.capsule(radius, halfHeight)` | Kapsula collider (FPS uchun ideal) |
| `.plane(width, depth, thickness)` | Yupqa zamin |
| `.box(halfExtents)` | Ixtiyoriy o'lchamli quti |
| `.mesh()` | Static: triangle mesh; dynamic: convex hull |

| Parametr | Standart | Tavsif |
|----------|----------|--------|
| `motionType` | shape'ga qarab | `static` / `kinematic` / `dynamic` |
| `friction` | `0.6` | Ishqalanish |
| `restitution` | `0.0` | Sakrash elastikligi |
| `linearDamping` | `0.05` | Chiziqli so'nish |
| `angularDamping` | `0.2` | Burchak so'nish |
| `gravityFactor` | `1.0` | Tortishish kuchi ko'paytmasi |
| `mass` | `0` | Massa (kg); `0` → Jolt geometriyadan avtohisoblaydi |
| `velocity` | `Vector3.zero()` | Boshlang'ich chiziqli tezlik |
| `lockPosition` | `PhysicsAxisLock()` | O'q bo'yicha pozitsiya qulfi |
| `lockRotation` | `PhysicsAxisLock()` | O'q bo'yicha aylanish qulfi |
| `allowSleeping` | `true` | Jism to'xtab qolsa uxlatish |
| `continuousCollision` | shape'ga qarab | Tez jismlar uchun CCD |

---

## `PhysicsRunner`

```dart
final physics = PhysicsRunner();  // BaseGameScene ichida avtomatik yaratiladi

// Obyekt qo'shish va olib tashlash:
physics.add(myObject);
physics.addAll([obj1, obj2]);
physics.remove(myObject);         // true qaytarsa topib o'chirdi
physics.contains(myObject);       // bool

// Tezlik:
final vel = physics.getLinearVelocity(player); // Vector3?
physics.setLinearVelocity(player, Vector3(vx, vy, vz));

// Pozitsiya (teleport, jismni uyg'otadi):
physics.setPosition(player, Vector3(x, y, z));

// Raycast:
final hit = physics.raycast(
  origin,          // Vector3 — boshlang'ich nuqta
  direction,       // Vector3 — yo'nalish (normalize qilinmasa ham bo'ladi)
  maxLength,       // double — maksimal masofa
  ignore: player,  // ixtiyoriy: o'tkazib yuborish kerak bo'lgan jism
);
// hit == null → hech narsa tegmadi
// hit.distance  → teggan jism masofasi (0.0 – maxLength)
// hit.normal    → sirt normali, rayga qaragan tomon (Vector3)
```

> `BaseGameScene` `physics.dispose()` ni avtomatik chaqiradi.

---

## `GameScene`

```dart
// BaseGameScene.scene orqali kirish:
scene.objects.addAll([...]);  // konstruktorda
scene.add(obj);               // onInit ichida
scene.addAll([obj1, obj2]);
scene.remove(obj);            // bool

// UI widgetlari:
scene.uiScene.add(myLabel);
scene.uiScene.addAll([panel, button]);
scene.uiScene.remove(widget);
scene.uiScene.clear();

// Skriptlardan GetIt orqali:
final scene = getIt<GameScene>();
final cam   = scene.camera;
final win   = scene.window;
final ui    = scene.uiScene;
```

---

## `Input`

`BaseGameScene` tomonidan avtomatik yaratiladi va GetIt'ga ro'yxatdan o'tadi.
Skriptlar `getIt<Input>()` orqali oladi; `fpsController` va `objectSpawner`
buni ichida hal qiladi.

```dart
final input = getIt<Input>();

input.keyDown(Key.w);       // bosilib turgan — har kadr true
input.keyPressed(Key.f);    // faqat shu kadrda bosilgan (bir marta)

// Sichqoncha oyna koordinatida (fokusda bo'lmasa null)
final pos = input.mousePosition(); // ({int x, int y})?
if (pos != null) print('${pos.x}, ${pos.y}');
```

`input.update()` har kadr oxirida `BaseGameScene` tomonidan chaqiriladi —
qo'lda chaqirishga hojat yo'q.

### `Key` enumining asosiy qiymatlari

| Guruh | Qiymatlar |
|-------|-----------|
| Harflar | `a`–`z` |
| Raqamlar | `n0`–`n9` |
| Maxsus | `space`, `shift`, `ctrl`, `alt`, `escape`, `tab`, `enter`, `backspace`, `delete` |
| Strelkalar | `arrowUp`, `arrowDown`, `arrowLeft`, `arrowRight` |
| Funksional | `f1`–`f12` |
| Sichqoncha | `mouseLeft`, `mouseRight`, `mouseMiddle` |

---

## `SceneRenderConfig`

`renderConfig(double time)` dan qaytariladi:

```dart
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
  environment: myIrradianceEnv,  // ixtiyoriy — IBL uchun
  shadowDistance: 100,
  time: time,         // null bo'lsa loop vaqti ishlatiladi
);
```

| Parametr | Standart | Tavsif |
|----------|----------|--------|
| `background` | `ColorRgba(0.05, 0.07, 0.12)` | Fon rangi |
| `ambientLight` | `AmbientLight(color: (0.72,0.78,0.9), intensity: 0.25)` | Muhtasham yoritish |
| `directionalLight` | `null` | Yo'naltirilgan yorug'lik |
| `environment` | `null` | `IrradianceEnvironment` — image-based lighting |
| `shadowDistance` | `100` | Soya ko'rinadigan masofa (m) |
| `time` | `null` | Shader animatsiya vaqti; `null` = loop vaqti |

---

## `htg_grahp` grafik kutubxonasi

| Tur | Tavsif |
|-----|--------|
| `GraphicsWindow` | Oyna va render loop |
| `PerspectiveCamera` | Ko'rish matritsasi |
| `MeshInstance` | Bitta render mesh |
| `GraphicsObject` | Primitiv factory'lar |
| `MeshGeometry` | Vertex/index ma'lumotlari |
| `ColorRgba` | Rang |
| `Texture2D` | GPU tekstura |
| `AmbientLight` | Muhtasham yoritish |
| `DirectionalLight` | Yo'naltirilgan yorug'lik |
| `IrradianceEnvironment` | Image-based lighting (IBL) |
| `ShaderPreset` | `standard`, `unlit`, ... |

Primitiv meshlar: `cube`, `sphere`, `capsule`, `plane`, `pyramid`, `grid`.

GLB/FBX yuklash: `await GameObject.model('assets/file.glb')`.

`window.render()` imzosi:
```dart
await window.render(
  scene: renderScene,
  camera: camera,
  uiOverlay: texture2d, // ixtiyoriy — UiScene.render() natijasi
);
```
`uiOverlay` berilsa 3D render tugagandan keyin alpha blend bilan ustiga chiziladi.
`BaseGameScene` buni avtomatik qiladi — qo'lda chaqirishga hojat yo'q.

---

## UI Engine — `htg_ui`

`packages/htg_ui/` — alohida paket. 3D render tugagandan **keyin**, GPU'da alpha blending bilan oyna ustiga chiziladi. CPU-side pixel buffer'ga widgetlar chiziladi, so'ngra `Texture2D` sifatida GPU'ga yuboriladi.

`GameScene.uiScene` — sahnadagi UI widgetlar massivi. `BaseGameScene` uni har kadrda avtomatik render qiladi.

### Foydalanish

```dart
import 'package:htg_ui/htg_ui.dart';

class MyMap extends BaseGameScene {
  MyMap() {
    // Panel + Label + Button
    scene.uiScene.addAll([
      Panel(x: 10, y: 10, width: 220, height: 70, radius: 8),
      Label(x: 20, y: 20, text: 'Score: 0', color: uiColor(80, 220, 100)),
      ProgressBar(x: 20, y: 40, width: 180, height: 14,
                  value: 0.75, showText: true),
      Button(
        x: 10, y: 90, width: 130, height: 32,
        label: 'Restart',
        onPressed: () { /* ... */ },
      ),
    ]);
  }
  // ...
}
```

### Widgetlar

| Widget | Tavsif |
|--------|--------|
| `Panel` | To'ldirilgan fon to'rtburchagi; yumaloq burchak, chegara |
| `Label` | Bitmap matn (8×8 font, butun son `scale`) |
| `Button` | Bosiladigan tugma; hover/press holati, `onPressed` callback |
| `ProgressBar` | Gorizontal progress; ixtiyoriy foiz matni |
| `UiImage` | RGBA8 piksel massivini chizadi; tint filtri |
| `Stack` | Widgetlarni ustma-ust joylashtiradi |
| `Row` | Widgetlarni gorizontal tartibda joylashtiradi |
| `Column` | Widgetlarni vertikal tartibda joylashtiradi |

### `Widget` base class

Barcha widgetlar `Widget`'dan `extends` oladi:

```dart
class MyWidget extends Widget {
  MyWidget({required super.x, required super.y})
      : super(width: 100, height: 40);

  @override
  void paint(UiCanvas canvas) {
    canvas.fillRoundRect(x, y, width, height, 6, uiColor(30, 60, 120));
    canvas.drawText(x + 8, y + 16, 'Hello', uiColor(255, 255, 255));
  }

  @override
  void onTap(int mx, int my) => print('tapped!');
}
```

### `UiCanvas` metodlari

| Metod | Tavsif |
|-------|--------|
| `fillRect(x, y, w, h, color)` | To'ldirilgan to'rtburchak |
| `fillRoundRect(x, y, w, h, r, color)` | Yumaloq burchakli to'rtburchak |
| `fillRectBlend(x, y, w, h, color)` | Alfa-blending bilan to'rtburchak |
| `strokeRect(x, y, w, h, color, [t])` | Faqat chegara |
| `drawHLine / drawVLine` | Gorizontal/vertikal chiziq |
| `drawText(x, y, text, color)` | 8×8 bitmap matn |
| `measureText(text)` | `({w, h})` piksel o'lcham |
| `clear()` | Butun bufferni tozalash |
| `clearRect(x, y, w, h)` | Bir hududni tozalash |

### `uiColor(r, g, b, [a])` yordamchi funksiya

```dart
final red   = uiColor(255, 60, 60);
final semi  = uiColor(0, 0, 0, 128);  // yarim shaffof qora
```

### Input (hover / tap)

`BaseGameScene` sichqoncha input'ini avtomatik `uiScene`'ga yuboradi — qo'shimcha kod shart emas. `Button.onPressed`, `Widget.onTap`, `Widget.onHover` callbacklari ishlaydi.

---

## Animation

`lib/core/animation_controller.dart` — string-state asosidagi animatsiya tizimi.
GLB modellar uchun model ichidagi animatsiyalar to'g'ridan `MeshInstance`
transform'lariga qo'llanadi — alohida skeletal shader kerak emas.

### Asosiy turlar

| Tur | Tavsif |
|-----|--------|
| `AnimationClip` | Bir holat: nom, davomiylik (soniya), loop bayrog'i |
| `AnimationOptions` | Kliplar ro'yxati va boshlang'ich holat — `GameObject`'ga beriladi |
| `AnimationController` | Holat mashinasi; `changeAnimation` + `update` orqali boshqariladi |

`AnimationClip` parametrlari:

| Parametr | Standart | Tavsif |
|----------|----------|--------|
| `name` | — | Holat identifikatori; GLB modellarda **animatsiya nomi bilan mos kelishi shart** (majburiy) |
| `duration` | — | Davomiylik (soniya); GLB dan yuklanganda avtomatik to'ldiriladi (majburiy) |
| `loop` | `false` | `true` bo'lsa cheksiz takrorlanadi |

### GLB modelda animatsiya

GLB ichidagi animatsiya nomlari (Blender'da berilgan nomlar) `AnimationClip.name`
bilan mos kelishi kerak. `AnimationOptions.fromAsset` barcha kliplarni avtomatik
yuklab oladi:

```dart
@override
Future<void> onInit(PhysicsRunner physics) async {
  final asset = await ModelLoader.loadAsset('assets/character.glb');

  final character = await GameObject.model(
    'assets/character.glb',
    animation: AnimationOptions.fromAsset(
      asset,
      defaultState: 'Idle',          // GLB dagi animatsiya nomi
      loopStates: {'Idle', 'Walk'},   // shu nomlar loop bo'ladi
    ),
  );
  scene.add(character);
}
```

`GameObject.model()` ichida `AnimationController.attach(asset)` avtomatik
chaqiriladi — `MeshInstance` transform'lari har kadrda yangilanadi.

### Qo'lda klip yozish (primitiv obyektlar uchun)

GLB bo'lmagan obyektlar uchun kliplarni o'zingiz belgilaysiz. Bu holda
`AnimationController` faqat timer va state mashinkasi bo'lib ishlaydi —
transform'larni `scriptLoop` ichida o'zingiz qo'llaysiz:

```dart
GameObject.cube(
  name: 'Door',
  animation: AnimationOptions(
    clips: [
      const AnimationClip(name: 'idle',  duration: 0,   loop: true),
      const AnimationClip(name: 'open',  duration: 0.6),
      const AnimationClip(name: 'close', duration: 0.6),
    ],
    defaultState: 'idle',
  ),
  scriptLoop: (object, dt, getIt) {
    final ctrl = object.animationController!;
    // Elapsed'ni o'qib transform qo'llash
    if (ctrl.currentState == 'open') {
      final t = (ctrl.elapsed / 0.6).clamp(0.0, 1.0);
      object.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), t * 1.5708);
    }
  },
)
```

### `changeAnimation` qoidalari

- Noma'lum holat berilsa — ogohlantirish chiqariladi, joriy holat saqlanadi (exception yo'q).
- Allaqachon shu loop holatdasiz — hech narsa bo'lmaydi (elapsed qayta tiklanmaydi).
- Boshqa holat berilsa — klip almashadi, `elapsed` nolga tushadi, `nextAnimation` saqlanadi.
- Loop bo'lmagan klip tugagandan keyin `nextAnimation` berilmagan bo'lsa — `'idle'`ga o'tiladi.

```dart
ctrl.changeAnimation('attack');                    // tugagandan keyin 'idle'
ctrl.changeAnimation('attack', nextAnimation: 'walk'); // tugagandan keyin 'walk'
```

### `ScaneObjectAnimationUpdate`

`BaseGameScene` har kadrda `ScaneObjectLoopedRun` dan **keyin**, `physics.step` dan **oldin**
`ScaneObjectAnimationUpdate(scene, clampedDt)` ni avtomatik chaqiradi. Barcha aktiv
`animationController`'lar yangilanadi — qo'lda chaqirishga hojat yo'q.

Agar siz `BaseGameScene` ishlatmasangiz, loop ichida o'zingiz chaqirishingiz mumkin:

```dart
ScaneObjectAnimationUpdate(scene, dt);
```

### `AnimationController` API

```dart
final ctrl = object.animationController!;

ctrl.currentState;          // joriy holat nomi: 'idle', 'walk', ...
ctrl.elapsed;               // joriy klipda o'tgan vaqt (soniya)

ctrl.changeAnimation('walk');
ctrl.changeAnimation('attack', nextAnimation: 'idle');
```


---

## Testlar

```powershell
dart test test/jolt_physics_test.dart
dart test test/game_object_test.dart
dart analyze
```
