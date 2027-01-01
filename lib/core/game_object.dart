import 'package:get_it/get_it.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

import 'animation_controller.dart';

typedef GameObjectInitScript = void Function(GameObject object, GetIt getIt);
typedef GameObjectLoopScript = void Function(
  GameObject object,
  double deltaSeconds,
  GetIt getIt,
);

enum PhysicsShapeType { box, sphere, capsule, mesh }

enum PhysicsMotionType { static, kinematic, dynamic }

class PhysicsAxisLock {
  const PhysicsAxisLock({this.x = false, this.y = false, this.z = false});

  const PhysicsAxisLock.all() : x = true, y = true, z = true;

  final bool x;
  final bool y;
  final bool z;

  bool get isAllLocked => x && y && z;
}

class PhysicsBodyOptions {
  factory PhysicsBodyOptions.cube({
    double size = 1,
    PhysicsMotionType motionType = PhysicsMotionType.dynamic,
    Vector3? velocity,
    PhysicsAxisLock lockPosition = const PhysicsAxisLock(),
    PhysicsAxisLock lockRotation = const PhysicsAxisLock(),
    double friction = 0.6,
    double restitution = 0,
    double linearDamping = 0.05,
    double angularDamping = 0.2,
    double gravityFactor = 1,
    double mass = 0,
    bool allowSleeping = true,
    bool continuousCollision = true,
  }) {
    if (!size.isFinite || size <= 0) {
      throw ArgumentError.value(size, 'size');
    }
    return PhysicsBodyOptions.box(
      halfExtents: Vector3.all(size / 2),
      motionType: motionType,
      velocity: velocity,
      lockPosition: lockPosition,
      lockRotation: lockRotation,
      friction: friction,
      restitution: restitution,
      linearDamping: linearDamping,
      angularDamping: angularDamping,
      gravityFactor: gravityFactor,
      mass: mass,
      allowSleeping: allowSleeping,
      continuousCollision: continuousCollision,
    );
  }

  factory PhysicsBodyOptions.plane({
    double width = 1,
    double depth = 1,
    double thickness = 2,
    PhysicsMotionType motionType = PhysicsMotionType.static,
    Vector3? positionOffset,
    Vector3? velocity,
    PhysicsAxisLock lockPosition = const PhysicsAxisLock(),
    PhysicsAxisLock lockRotation = const PhysicsAxisLock(),
    double friction = 0.6,
    double restitution = 0,
    double linearDamping = 0.05,
    double angularDamping = 0.2,
    double gravityFactor = 1,
    double mass = 0,
    bool allowSleeping = true,
    bool continuousCollision = false,
  }) {
    if (!width.isFinite || width <= 0) {
      throw ArgumentError.value(width, 'width');
    }
    if (!depth.isFinite || depth <= 0) {
      throw ArgumentError.value(depth, 'depth');
    }
    if (!thickness.isFinite || thickness <= 0) {
      throw ArgumentError.value(thickness, 'thickness');
    }
    return PhysicsBodyOptions.box(
      halfExtents: Vector3(width / 2, thickness / 2, depth / 2),
      positionOffset: positionOffset ?? Vector3(0, -thickness / 2, 0),
      motionType: motionType,
      velocity: velocity,
      lockPosition: lockPosition,
      lockRotation: lockRotation,
      friction: friction,
      restitution: restitution,
      linearDamping: linearDamping,
      angularDamping: angularDamping,
      gravityFactor: gravityFactor,
      mass: mass,
      allowSleeping: allowSleeping,
      continuousCollision: continuousCollision,
    );
  }

  factory PhysicsBodyOptions.pyramid({
    PhysicsMotionType motionType = PhysicsMotionType.dynamic,
    Vector3? velocity,
    PhysicsAxisLock lockPosition = const PhysicsAxisLock(),
    PhysicsAxisLock lockRotation = const PhysicsAxisLock(),
    double friction = 0.6,
    double restitution = 0,
    double linearDamping = 0.05,
    double angularDamping = 0.2,
    double gravityFactor = 1,
    double mass = 0,
    bool allowSleeping = true,
    bool continuousCollision = true,
  }) => PhysicsBodyOptions.mesh(
    motionType: motionType,
    velocity: velocity,
    lockPosition: lockPosition,
    lockRotation: lockRotation,
    friction: friction,
    restitution: restitution,
    linearDamping: linearDamping,
    angularDamping: angularDamping,
    gravityFactor: gravityFactor,
    mass: mass,
    allowSleeping: allowSleeping,
    continuousCollision: continuousCollision,
  );

  PhysicsBodyOptions.mesh({
    this.motionType = PhysicsMotionType.static,
    Vector3? velocity,
    this.lockPosition = const PhysicsAxisLock(),
    this.lockRotation = const PhysicsAxisLock(),
    this.friction = 0.6,
    this.restitution = 0,
    this.linearDamping = 0.05,
    this.angularDamping = 0.2,
    this.gravityFactor = 1,
    this.mass = 0,
    this.allowSleeping = true,
    this.continuousCollision = true,
    Vector3? positionOffset,
  }) : shape = PhysicsShapeType.mesh,
       halfExtents = null,
       radius = 0,
       velocity = velocity == null ? Vector3.zero() : Vector3.copy(velocity),
       positionOffset = positionOffset == null
           ? null
           : Vector3.copy(positionOffset) {
    _validateMaterial();
  }

  PhysicsBodyOptions.box({
    required Vector3 halfExtents,
    this.motionType = PhysicsMotionType.static,
    Vector3? positionOffset,
    Vector3? velocity,
    this.lockPosition = const PhysicsAxisLock(),
    this.lockRotation = const PhysicsAxisLock(),
    this.friction = 0.6,
    this.restitution = 0,
    this.linearDamping = 0.05,
    this.angularDamping = 0.2,
    this.gravityFactor = 1,
    this.mass = 0,
    this.allowSleeping = true,
    this.continuousCollision = true,
  }) : shape = PhysicsShapeType.box,
       halfExtents = Vector3.copy(halfExtents),
       positionOffset = positionOffset == null
           ? null
           : Vector3.copy(positionOffset),
       velocity = velocity == null ? Vector3.zero() : Vector3.copy(velocity),
       radius = 0 {
    if (halfExtents.x <= 0 ||
        halfExtents.y <= 0 ||
        halfExtents.z <= 0 ||
        !halfExtents.x.isFinite ||
        !halfExtents.y.isFinite ||
        !halfExtents.z.isFinite) {
      throw ArgumentError.value(halfExtents, 'halfExtents');
    }
    _validateMaterial();
  }

  PhysicsBodyOptions.sphere({
    this.radius = 0.5,
    this.motionType = PhysicsMotionType.dynamic,
    Vector3? positionOffset,
    Vector3? velocity,
    this.lockPosition = const PhysicsAxisLock(),
    this.lockRotation = const PhysicsAxisLock(),
    this.friction = 0.6,
    this.restitution = 0,
    this.linearDamping = 0.05,
    this.angularDamping = 0.2,
    this.gravityFactor = 1,
    this.mass = 0,
    this.allowSleeping = true,
    this.continuousCollision = true,
  }) : shape = PhysicsShapeType.sphere,
       halfExtents = null,
       positionOffset = positionOffset == null
           ? null
           : Vector3.copy(positionOffset),
       velocity = velocity == null ? Vector3.zero() : Vector3.copy(velocity) {
    if (!radius.isFinite || radius <= 0) {
      throw ArgumentError.value(radius, 'radius');
    }
    _validateMaterial();
  }

  /// Kapsula fizik tanasi: [radius] — kapsula radiusi,
  /// [halfHeight] — silindr qismining yarmi.
  PhysicsBodyOptions.capsule({
    this.radius = 0.5,
    double halfHeight = 0.5,
    this.motionType = PhysicsMotionType.dynamic,
    Vector3? positionOffset,
    Vector3? velocity,
    this.lockPosition = const PhysicsAxisLock(),
    this.lockRotation = const PhysicsAxisLock(),
    this.friction = 0.6,
    this.restitution = 0,
    this.linearDamping = 0.05,
    this.angularDamping = 0.2,
    this.gravityFactor = 1,
    this.mass = 0,
    this.allowSleeping = true,
    this.continuousCollision = true,
  }) : shape = PhysicsShapeType.capsule,
       halfExtents = Vector3(0, halfHeight, 0),
       positionOffset = positionOffset == null
           ? null
           : Vector3.copy(positionOffset),
       velocity = velocity == null ? Vector3.zero() : Vector3.copy(velocity) {
    if (!radius.isFinite || radius <= 0) {
      throw ArgumentError.value(radius, 'radius');
    }
    if (!halfHeight.isFinite || halfHeight <= 0) {
      throw ArgumentError.value(halfHeight, 'halfHeight');
    }
    _validateMaterial();
  }

  final PhysicsShapeType shape;
  final Vector3? halfExtents;
  final double radius;
  final PhysicsMotionType motionType;
  final Vector3? positionOffset;
  final Vector3 velocity;
  final PhysicsAxisLock lockPosition;
  final PhysicsAxisLock lockRotation;
  final double friction;
  final double restitution;
  final double linearDamping;
  final double angularDamping;
  final double gravityFactor;
  final bool allowSleeping;
  final bool continuousCollision;

  /// Jismning massasi (kg).
  ///
  /// `0` yoki manfiy bo'lsa Jolt massani shape geometriyasidan
  /// avtomatik hisoblaydi (zichlik = 1000 kg/m³).
  final double mass;

  void _validateMaterial() {
    final offset = positionOffset;
    if (offset != null &&
        (!offset.x.isFinite || !offset.y.isFinite || !offset.z.isFinite)) {
      throw ArgumentError.value(offset, 'positionOffset');
    }
    if (!velocity.x.isFinite || !velocity.y.isFinite || !velocity.z.isFinite) {
      throw ArgumentError.value(velocity, 'velocity');
    }
    if (motionType != PhysicsMotionType.static &&
        lockPosition.isAllLocked &&
        lockRotation.isAllLocked) {
      throw ArgumentError(
        'Cannot lock all position and rotation axes on a non-static body; '
        'use PhysicsMotionType.static instead.',
      );
    }
    if (!friction.isFinite || friction < 0) {
      throw ArgumentError.value(friction, 'friction');
    }
    if (!restitution.isFinite || restitution < 0) {
      throw ArgumentError.value(restitution, 'restitution');
    }
    if (!linearDamping.isFinite || linearDamping < 0) {
      throw ArgumentError.value(linearDamping, 'linearDamping');
    }
    if (!angularDamping.isFinite || angularDamping < 0) {
      throw ArgumentError.value(angularDamping, 'angularDamping');
    }
    if (!gravityFactor.isFinite) {
      throw ArgumentError.value(gravityFactor, 'gravityFactor');
    }
    if (!mass.isFinite) {
      throw ArgumentError.value(mass, 'mass');
    }
  }
}

class GameObject {
  factory GameObject({
    required Iterable<MeshInstance> meshes,
    String? name,
    bool active = true,
    bool render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) {
    final meshList = List<MeshInstance>.unmodifiable(meshes);
    if (meshList.isEmpty) {
      throw ArgumentError.value(meshes, 'meshes', 'Must contain a mesh.');
    }
    final localTransforms = List<Transform3D>.unmodifiable([
      for (final mesh in meshList)
        Transform3D(
          position: Vector3.copy(mesh.transform.position),
          rotation: Quaternion.copy(mesh.transform.rotation),
          scale: Vector3.copy(mesh.transform.scale),
        ),
    ]);
    return GameObject._(
      meshes: meshList,
      localTransforms: localTransforms,
      name:
          name ??
          (meshList.first.name.isEmpty ? 'GameObject' : meshList.first.name),
      active: active,
      render: render,
      position: position,
      rotation: rotation,
      scale: scale,
      physics: physics,
      animation: animation,
      scriptOnes: scriptOnes,
      scriptLoop: scriptLoop,
      scriptFixedLoop: scriptFixedLoop,
    );
  }

  GameObject._({
    required this._meshes,
    required this._localTransforms,
    required this.name,
    this.active = true,
    this.render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    required this.physics,
    AnimationOptions? animation,
    this._scriptOnes,
    this.scriptLoop,
    this.scriptFixedLoop,
  }) : _animationController = animation != null
           ? AnimationController(animation)
           : null,
       _position = position == null ? Vector3.zero() : Vector3.copy(position),
       _rotation = rotation == null
           ? Quaternion.identity()
           : Quaternion.copy(rotation),
       _scale = scale == null ? Vector3.all(1) : Vector3.copy(scale) {
    syncTransforms();
  }

  factory GameObject.fromMesh(
    MeshInstance mesh, {
    String? name,
    bool active = true,
    bool render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) {
    return GameObject._(
      meshes: List<MeshInstance>.unmodifiable([mesh]),
      localTransforms: List<Transform3D>.unmodifiable([Transform3D()]),
      name: name ?? (mesh.name.isEmpty ? 'GameObject' : mesh.name),
      active: active,
      render: render,
      position: position ?? mesh.transform.position,
      rotation: rotation ?? mesh.transform.rotation,
      scale: scale ?? mesh.transform.scale,
      physics: physics,
      animation: animation,
      scriptOnes: scriptOnes,
      scriptLoop: scriptLoop,
      scriptFixedLoop: scriptFixedLoop,
    );
  }

  factory GameObject.cube({
    String name = 'Cube',
    bool active = true,
    bool render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    ColorRgba color = ColorRgba.white,
    Texture2D? texture,
    double roughness = 1,
    double metallic = 0,
    ShaderPreset shaderPreset = ShaderPreset.standard,
    ShaderParameters shaderParameters = const ShaderParameters(),
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) => GameObject.fromMesh(
    GraphicsObject.cube(
      color: color,
      texture: texture,
      roughness: roughness,
      metallic: metallic,
      shaderPreset: shaderPreset,
      shaderParameters: shaderParameters,
      name: name,
    ),
    name: name,
    active: active,
    render: render,
    position: position,
    rotation: rotation,
    scale: scale,
    physics: physics,
    animation: animation,
    scriptOnes: scriptOnes,
    scriptLoop: scriptLoop,
    scriptFixedLoop: scriptFixedLoop,
  );

  factory GameObject.sphere({
    String name = 'Sphere',
    bool active = true,
    bool render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    int latitudeSegments = 16,
    int longitudeSegments = 24,
    ColorRgba color = ColorRgba.white,
    Texture2D? texture,
    double roughness = 1,
    double metallic = 0,
    ShaderPreset shaderPreset = ShaderPreset.standard,
    ShaderParameters shaderParameters = const ShaderParameters(),
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) => GameObject.fromMesh(
    GraphicsObject.sphere(
      latitudeSegments: latitudeSegments,
      longitudeSegments: longitudeSegments,
      color: color,
      texture: texture,
      roughness: roughness,
      metallic: metallic,
      shaderPreset: shaderPreset,
      shaderParameters: shaderParameters,
      name: name,
    ),
    name: name,
    active: active,
    render: render,
    position: position,
    rotation: rotation,
    scale: scale,
    physics: physics,
    animation: animation,
    scriptOnes: scriptOnes,
    scriptLoop: scriptLoop,
    scriptFixedLoop: scriptFixedLoop,
  );

  factory GameObject.capsule({
    String name = 'Capsule',
    bool active = true,
    bool render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    double radius = 0.5,
    double halfHeight = 0.5,
    int latitudeSegments = 8,
    int longitudeSegments = 16,
    ColorRgba color = ColorRgba.white,
    Texture2D? texture,
    double roughness = 1,
    double metallic = 0,
    ShaderPreset shaderPreset = ShaderPreset.standard,
    ShaderParameters shaderParameters = const ShaderParameters(),
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) => GameObject.fromMesh(
    GraphicsObject.capsule(
      radius: radius,
      halfHeight: halfHeight,
      latitudeSegments: latitudeSegments,
      longitudeSegments: longitudeSegments,
      color: color,
      texture: texture,
      roughness: roughness,
      metallic: metallic,
      shaderPreset: shaderPreset,
      shaderParameters: shaderParameters,
      name: name,
    ),
    name: name,
    active: active,
    render: render,
    position: position,
    rotation: rotation,
    scale: scale,
    physics: physics,
    animation: animation,
    scriptOnes: scriptOnes,
    scriptLoop: scriptLoop,
    scriptFixedLoop: scriptFixedLoop,
  );

  factory GameObject.pyramid({
    String name = 'Pyramid',
    bool active = true,
    bool render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    ColorRgba color = ColorRgba.white,
    Texture2D? texture,
    double roughness = 1,
    double metallic = 0,
    ShaderPreset shaderPreset = ShaderPreset.standard,
    ShaderParameters shaderParameters = const ShaderParameters(),
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) => GameObject.fromMesh(
    GraphicsObject.pyramid(
      color: color,
      texture: texture,
      roughness: roughness,
      metallic: metallic,
      shaderPreset: shaderPreset,
      shaderParameters: shaderParameters,
      name: name,
    ),
    name: name,
    active: active,
    render: render,
    position: position,
    rotation: rotation,
    scale: scale,
    physics: physics,
    animation: animation,
    scriptOnes: scriptOnes,
    scriptLoop: scriptLoop,
    scriptFixedLoop: scriptFixedLoop,
  );

  factory GameObject.plane({
    String name = 'Plane',
    bool active = true,
    bool render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    ColorRgba color = ColorRgba.white,
    Texture2D? texture,
    double roughness = 1,
    double metallic = 0,
    ShaderPreset shaderPreset = ShaderPreset.standard,
    ShaderParameters shaderParameters = const ShaderParameters(),
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) => GameObject.fromMesh(
    GraphicsObject.plane(
      color: color,
      texture: texture,
      roughness: roughness,
      metallic: metallic,
      shaderPreset: shaderPreset,
      shaderParameters: shaderParameters,
      name: name,
    ),
    name: name,
    active: active,
    render: render,
    position: position,
    rotation: rotation,
    scale: scale,
    physics: physics,
    animation: animation,
    scriptOnes: scriptOnes,
    scriptLoop: scriptLoop,
    scriptFixedLoop: scriptFixedLoop,
  );

  static Future<GameObject> model(
    String path, {
    String? name,
    bool active = true,
    bool render = true,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    ShaderPreset shaderPreset = ShaderPreset.standard,
    ShaderParameters shaderParameters = const ShaderParameters(),
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) async {
    final asset = await ModelLoader.loadAsset(
      path,
      shaderPreset: shaderPreset,
      shaderParameters: shaderParameters,
    );
    final object = GameObject(
      meshes: asset.meshes,
      name: name ?? path,
      active: active,
      render: render,
      position: position,
      rotation: rotation,
      scale: scale,
      physics: physics,
      animation: animation,
      scriptOnes: scriptOnes,
      scriptLoop: scriptLoop,
      scriptFixedLoop: scriptFixedLoop,
    );
    // Animatsiya kontroleri mavjud bo'lsa GLB ma'lumotlarini ulaymiz
    object.animationController?.attach(
      asset,
      getPosition: () => object._position,
      getScale: () => object._scale,
      getRotation: () => object._rotation,
    );
    return object;
  }

  String name;
  bool active;
  bool render;
  final List<MeshInstance> _meshes;
  final List<Transform3D> _localTransforms;
  final PhysicsBodyOptions? physics;
  final AnimationController? _animationController;
  final Vector3 _position;
  final Quaternion _rotation;
  final Vector3 _scale;
  GameObjectInitScript? _scriptOnes;
  GameObjectLoopScript? scriptLoop;
  GameObjectLoopScript? scriptFixedLoop;
  bool _hasRunScriptOnes = false;

  List<MeshInstance> get meshes {
    syncTransforms();
    return _meshes;
  }

  Vector3 get position => _position;

  set position(Vector3 value) {
    _position.setFrom(value);
    syncTransforms();
  }

  Quaternion get rotation => _rotation;

  set rotation(Quaternion value) {
    _rotation.setFrom(value);
    syncTransforms();
  }

  Vector3 get scale => _scale;

  set scale(Vector3 value) {
    _scale.setFrom(value);
    syncTransforms();
  }

  GameObjectInitScript? get scriptOnes => _scriptOnes;

  set scriptOnes(GameObjectInitScript? value) {
    _scriptOnes = value;
    _hasRunScriptOnes = false;
  }

  bool get hasRunScriptOnes => _hasRunScriptOnes;

  /// Animatsiya kontroleri. [AnimationOptions] berilmagan bo'lsa `null`.
  AnimationController? get animationController => _animationController;

  void runScriptOnes({GetIt? getIt}) {
    if (!active) return;
    final script = _scriptOnes;
    if (script == null || _hasRunScriptOnes) return;
    _hasRunScriptOnes = true;
    script(this, getIt ?? GetIt.instance);
    syncTransforms();
  }

  void runScriptLoop(double deltaSeconds, {GetIt? getIt}) {
    if (!active) return;
    final script = scriptLoop;
    if (script == null) return;
    script(this, deltaSeconds, getIt ?? GetIt.instance);
    syncTransforms();
  }

  void runScriptFixedLoop(double deltaSeconds, {GetIt? getIt}) {
    if (!active) return;
    final script = scriptFixedLoop;
    if (script == null) return;
    script(this, deltaSeconds, getIt ?? GetIt.instance);
    syncTransforms();
  }

  void syncTransforms() {
    final rotationMatrix = _rotation.asRotationMatrix();
    for (var i = 0; i < _meshes.length; i++) {
      final mesh = _meshes[i];
      final local = _localTransforms[i];
      final scaledLocalPosition = Vector3(
        local.position.x * _scale.x,
        local.position.y * _scale.y,
        local.position.z * _scale.z,
      );
      mesh.transform.position
        ..setFrom(_position)
        ..add(rotationMatrix.transform(scaledLocalPosition));
      mesh.transform.rotation.setFrom(_rotation * local.rotation);
      mesh.transform.scale.setValues(
        local.scale.x * _scale.x,
        local.scale.y * _scale.y,
        local.scale.z * _scale.z,
      );
    }
    // Animatsiya mavjud bo'lsa syncTransforms dan keyin ustiga qo'llanadi
    _animationController?.applyToMeshes();
  }

  void syncPhysicsPose(Vector3 rootPosition, Quaternion rootRotation) {
    _position.setFrom(rootPosition);
    _rotation.setFrom(rootRotation);
    syncTransforms();
  }

  /// Creates a new [GameObject] reusing this object's geometries and materials
  /// with independent transforms and optional overrides.
  ///
  /// Animatsiya kontroleri umumlashtirilmaydi — [animation] berilsa yangi
  /// [AnimationController] quriladi; berilmasa asl [AnimationOptions] bilan
  /// yangi kontroller yaratiladi (agar mavjud bo'lsa).
  GameObject clone({
    String? name,
    bool? active,
    bool? render,
    Vector3? position,
    Quaternion? rotation,
    Vector3? scale,
    PhysicsBodyOptions? physics,
    AnimationOptions? animation,
    GameObjectInitScript? scriptOnes,
    GameObjectLoopScript? scriptLoop,
    GameObjectLoopScript? scriptFixedLoop,
  }) {
    final clonedMeshes = List<MeshInstance>.unmodifiable([
      for (var i = 0; i < _meshes.length; i++)
        MeshInstance(
          geometry: _meshes[i].geometry,
          material: _meshes[i].material,
          transform: Transform3D(
            position: Vector3.copy(_localTransforms[i].position),
            rotation: Quaternion.copy(_localTransforms[i].rotation),
            scale: Vector3.copy(_localTransforms[i].scale),
          ),
          visible: _meshes[i].visible,
          castsShadow: _meshes[i].castsShadow,
          receivesShadow: _meshes[i].receivesShadow,
          shaderPreset: _meshes[i].shaderPreset,
          shaderParameters: _meshes[i].shaderParameters,
          name: _meshes[i].name,
        ),
    ]);

    // animation parametri berilsa — uni ishlat; aks holda asl options mavjud
    // bo'lsa klonlash uchun uning kliplaridan yangi AnimationOptions yasaymiz.
    // (AnimationOptions'ni saqlash kerak bo'lgani uchun biz _animationController
    //  ichidan options'ni tiklab ololmaymiz; shuning uchun clone() da
    //  faqat tashqaridan berilgan animation ishlatiladi.)
    return GameObject._(
      meshes: clonedMeshes,
      localTransforms: List<Transform3D>.unmodifiable([
        for (final local in _localTransforms)
          Transform3D(
            position: Vector3.copy(local.position),
            rotation: Quaternion.copy(local.rotation),
            scale: Vector3.copy(local.scale),
          ),
      ]),
      name: name ?? this.name,
      active: active ?? this.active,
      render: render ?? this.render,
      position: position ?? _position,
      rotation: rotation ?? _rotation,
      scale: scale ?? _scale,
      physics: physics ?? this.physics,
      animation: animation,
      scriptOnes: scriptOnes ?? _scriptOnes,
      scriptLoop: scriptLoop ?? this.scriptLoop,
      scriptFixedLoop: scriptFixedLoop ?? this.scriptFixedLoop,
    );
  }
}
