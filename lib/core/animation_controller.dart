// Animatsiya kliplari va kontrolleri.
//
// String-state asosida ishlaydi. GLB modellar uchun [attach] chaqirilgandan
// so'ng [applyToMeshes] har kadrda syncTransforms() dan keyin chaqiriladi.
//
// Rigid node animatsiya: mesh.transform to'g'ridan yangilanadi.
// Skeletal (skinned) animatsiya: mesh.jointMatrices GPU'ga yuboriladi,
// vertex skinning shaderda bajariladi.

import 'package:htg_grahp/htg_grahp.dart';
import 'package:vector_math/vector_math_64.dart';

// ---------------------------------------------------------------------------
// AnimationClip
// ---------------------------------------------------------------------------

/// Bitta animatsiya klipi.
///
/// [name] — holat identifikatori. GLB modellar uchun bu nom GLB ichidagi
/// animatsiya nomi bilan **aynan** mos kelishi kerak (case-sensitive).
class AnimationClip {
  const AnimationClip({
    required this.name,
    required this.duration,
    this.loop = false,
  });

  final String name;
  final double duration;
  final bool loop;
}

// ---------------------------------------------------------------------------
// AnimationOptions
// ---------------------------------------------------------------------------

/// [GameObject]'ga beriluvchi animatsiya sozlamalari.
class AnimationOptions {
  AnimationOptions({required this.clips, this.defaultState = 'idle'})
    : assert(clips.isNotEmpty, 'AnimationOptions: clips must not be empty');

  /// [GltfAsset3D] dagi barcha animatsiyalarni [AnimationClip]'ga aylantiradi.
  ///
  /// [loopStates] — loop bo'lishi kerak bo'lgan animatsiya nomlari.
  factory AnimationOptions.fromAsset(
    GltfAsset3D asset, {
    String? defaultState,
    Set<String> loopStates = const {},
  }) {
    if (asset.animations.isEmpty) {
      throw ArgumentError('GltfAsset3D contains no animations.');
    }
    final clips = [
      for (final anim in asset.animations)
        AnimationClip(
          name: anim.name ?? '',
          duration: anim.duration,
          loop: loopStates.contains(anim.name ?? ''),
        ),
    ];
    return AnimationOptions(
      clips: clips,
      defaultState: defaultState ?? clips.first.name,
    );
  }

  final List<AnimationClip> clips;
  final String defaultState;
}

// ---------------------------------------------------------------------------
// AnimationController
// ---------------------------------------------------------------------------

/// String-state asosidagi animatsiya kontroleri.
///
/// Ishlash tartibi (har kadr):
/// 1. [ScaneObjectAnimationUpdate] → [update(dt)] — timer + state transition.
/// 2. [syncTransforms()] — fizika/pozitsiya mesh'larga yoziladi.
/// 3. [ScaneObjectAnimationUpdate] → [applyToMeshes()] — animatsiya qo'llanadi:
///    - Skeletal mesh'lar uchun: [MeshInstance.jointMatrices] to'ldiriladi
///      (GPU vertex skinning shader ishlatadi).
///    - Rigid node'lar uchun: mesh.transform to'g'ridan yangilanadi.
class AnimationController {
  AnimationController(AnimationOptions options)
    : _clips = {for (final c in options.clips) c.name: c} {
    final defaultClip = _clips[options.defaultState];
    if (defaultClip == null) {
      print(
        "AnimationController: defaultState '${options.defaultState}' not found "
        "in clips, using '${options.clips.first.name}'",
      );
      _currentClip = options.clips.first;
    } else {
      _currentClip = defaultClip;
    }
  }

  final Map<String, AnimationClip> _clips;
  late AnimationClip _currentClip;
  double _elapsed = 0;
  String? _nextState;

  // GLB ma'lumotlari — attach() orqali to'ldiriladi
  GltfAsset3D? _asset;
  Map<String, GltfAnimation3D>? _gltfAnimations;
  Map<int, List<MeshInstance>>? _nodeToMeshes;

  // meshIndex (GltfAsset3D ichidagi) → MeshInstance mapping — skinning uchun
  // (attach da quriladi, hozirda meshDocIndexToInstances orqali ishlatiladi)

  // GameObject transform getter'lari
  Vector3 Function()? _getPosition;
  Vector3 Function()? _getScale;
  Quaternion Function()? _getRotation;

  /// Joriy animatsiya holati.
  String get currentState => _currentClip.name;

  /// Joriy klipda o'tgan vaqt (soniya).
  double get elapsed => _elapsed;

  /// GLB animatsiya ma'lumotlarini ulaydi.
  ///
  /// [getPosition], [getScale], [getRotation] — GameObject._position,
  /// _scale, _rotation getter'lari. [model()] ichidan avtomatik beriladi.
  void attach(
    GltfAsset3D asset, {
    required Vector3 Function() getPosition,
    required Vector3 Function() getScale,
    required Quaternion Function() getRotation,
  }) {
    _asset = asset;
    _gltfAnimations = {
      for (final anim in asset.animations)
        if (anim.name != null) anim.name!: anim,
    };
    _nodeToMeshes = asset.nodeToMeshes;
    _getPosition = getPosition;
    _getScale = getScale;
    _getRotation = getRotation;
  }

  /// Holatni almashtiradi.
  ///
  /// - Noma'lum holat → ogohlantirish, joriy holat saqlanadi.
  /// - Allaqachon shu loop holatdasiz → no-op.
  /// - Aks holda: klip almashadi, [elapsed] nolga tushadi.
  void changeAnimation(String state, {String? nextAnimation}) {
    final clip = _clips[state];
    if (clip == null) {
      print(
        "AnimationController: unknown state '$state', "
        "keeping '$currentState'",
      );
      return;
    }
    if (_currentClip.name == state && _currentClip.loop) return;
    _currentClip = clip;
    _elapsed = 0;
    _nextState = nextAnimation;
  }

  /// Timer va state transition — [ScaneObjectAnimationUpdate] chaqiradi.
  void update(double dt) {
    _elapsed += dt;
    if (!_currentClip.loop && _elapsed >= _currentClip.duration) {
      final targetState = _nextState ?? _clips.keys.first;
      final targetClip = _clips[targetState];
      if (targetClip == null) {
        _elapsed = _currentClip.duration;
        return;
      }
      _currentClip = targetClip;
      _elapsed = 0;
      _nextState = null;
    }
  }

  /// GLB animatsiya transform'larini qo'llaydi.
  ///
  /// Skeletal mesh'lar uchun: [MeshInstance.jointMatrices] ni to'ldiradi —
  /// GPU vertex skinning shader uni ishlatadi.
  ///
  /// Rigid node'lar uchun: mesh.transform ni to'g'ridan yangilaydi.
  ///
  /// [ScaneObjectAnimationUpdate] chaqiradi.
  void applyToMeshes() {
    final asset = _asset;
    final gltfAnims = _gltfAnimations;
    final nodeToMeshes = _nodeToMeshes;
    final getPos = _getPosition;
    final getScl = _getScale;
    final getRot = _getRotation;
    if (gltfAnims == null ||
        nodeToMeshes == null ||
        getPos == null ||
        getScl == null ||
        getRot == null) {
      return;
    }

    final gltfAnim = gltfAnims[_currentClip.name];
    if (gltfAnim == null) return;

    // Skeletal animatsiya: joint matrix'larni hisoblash
    if (asset != null && asset.meshSkins.isNotEmpty) {
      _applySkeletalAnimation(asset, gltfAnim);
      return;
    }

    // Rigid node animatsiya: mesh transform'larini yangilash
    _applyRigidAnimation(gltfAnim, getPos, getScl, getRot);
  }

  void _applySkeletalAnimation(GltfAsset3D asset, GltfAnimation3D gltfAnim) {
    // 1. Barcha node'lar uchun world transform'larni hisoblash
    final nodeWorldTransforms = asset.sampleNodeWorldTransforms(
      _currentClip.name,
      _elapsed,
      loop: _currentClip.loop,
    );

    // 2. Har bir skinned mesh uchun joint matrix'larni hisoblash va yozish
    for (final meshDocIndex in asset.meshSkins.keys) {
      final jm = asset.computeJointMatrices(meshDocIndex, nodeWorldTransforms);
      if (jm == null) continue;
      final instances = asset.meshDocIndexToInstances[meshDocIndex] ?? const [];
      for (final instance in instances) {
        instance.jointMatrices = jm;
      }
    }
  }

  void _applyRigidAnimation(
    GltfAnimation3D gltfAnim,
    Vector3 Function() getPos,
    Vector3 Function() getScl,
    Quaternion Function() getRot,
  ) {
    final nodeToMeshes = _nodeToMeshes!;
    final rootPos = getPos();
    final scale = getScl();
    final rootRot = getRot();
    final rotMatrix = rootRot.asRotationMatrix();

    for (final entry in nodeToMeshes.entries) {
      final localT = gltfAnim.sampleNode(
        entry.key,
        _elapsed,
        loop: _currentClip.loop,
      );
      if (localT == null) continue;

      for (final mesh in entry.value) {
        final scaledPos = Vector3(
          localT.position.x * scale.x,
          localT.position.y * scale.y,
          localT.position.z * scale.z,
        );
        mesh.transform.position
          ..setFrom(rootPos)
          ..add(rotMatrix.transform(scaledPos));
        mesh.transform.rotation.setFrom(rootRot * localT.rotation);
        mesh.transform.scale.setValues(
          localT.scale.x * scale.x,
          localT.scale.y * scale.y,
          localT.scale.z * scale.z,
        );
      }
    }
  }
}
