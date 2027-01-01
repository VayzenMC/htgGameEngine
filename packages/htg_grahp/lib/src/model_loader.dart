import 'dart:io';
import 'dart:math' as math;

import 'package:vector_math/vector_math_64.dart';

import 'camera.dart';
import 'fbx_loader.dart';
import 'gltf_loader.dart';
import 'scene.dart';

class ModelLoader {
  const ModelLoader._();

  static Future<List<MeshInstance>> load(
    String filePath, {
    ShaderPreset shaderPreset = ShaderPreset.standard,
    ShaderParameters shaderParameters = const ShaderParameters(),
  }) async {
    final asset = await loadAsset(
      filePath,
      shaderPreset: shaderPreset,
      shaderParameters: shaderParameters,
    );
    return asset.meshes.toList();
  }

  static Future<GltfAsset3D> loadAsset(
    String filePath, {
    ShaderPreset shaderPreset = ShaderPreset.standard,
    ShaderParameters shaderParameters = const ShaderParameters(),
  }) async {
    final extension = _extensionOf(filePath);
    if (extension != '.glb' && extension != '.fbx') {
      throw FormatException(
        'Unsupported model format "$extension". '
        'Supported formats: .glb and ASCII .fbx.',
      );
    }
    final bytes = await File(filePath).readAsBytes();
    if (extension == '.glb') {
      return GltfLoader.loadGlb(
        bytes,
        shaderPreset: shaderPreset,
        shaderParameters: shaderParameters,
      );
    }
    // FBX animatsiyalarni qo'llab-quvvatlamaydi — bo'sh asset qaytariladi
    final fbxMeshes = FbxLoader.load(
      bytes,
      shaderPreset: shaderPreset,
      shaderParameters: shaderParameters,
    );
    return GltfAsset3D(meshes: fbxMeshes, animations: [], nodeToMeshes: {});
  }

  static ({Vector3 minimum, Vector3 maximum, Vector3 center, double radius})
  _boundsOf(Iterable<MeshInstance> meshes) {
    final minimum = Vector3.all(double.infinity);
    final maximum = Vector3.all(double.negativeInfinity);
    var hasVertex = false;

    for (final mesh in meshes) {
      if (!mesh.visible) continue;
      final transform = mesh.transform.matrix;
      for (final vertex in mesh.geometry.vertices) {
        final position = transform.transform3(Vector3.copy(vertex.position));
        minimum
          ..x = math.min(minimum.x, position.x).toDouble()
          ..y = math.min(minimum.y, position.y).toDouble()
          ..z = math.min(minimum.z, position.z).toDouble();
        maximum
          ..x = math.max(maximum.x, position.x).toDouble()
          ..y = math.max(maximum.y, position.y).toDouble()
          ..z = math.max(maximum.z, position.z).toDouble();
        hasVertex = true;
      }
    }

    if (!hasVertex) {
      throw const FormatException(
        'The model contains no visible mesh vertices.',
      );
    }

    final center = (minimum + maximum) * 0.5;
    final radius = (maximum - minimum).length * 0.5;
    return (minimum: minimum, maximum: maximum, center: center, radius: radius);
  }

  static void _applyFrameCamera(
    PerspectiveCamera camera,
    ({Vector3 minimum, Vector3 maximum, Vector3 center, double radius}) bounds,
    double aspectRatio,
  ) {
    final verticalHalfFov = camera.verticalFieldOfView * math.pi / 360;
    final horizontalHalfFov = math.atan(
      math.tan(verticalHalfFov) * aspectRatio,
    );
    final limitingHalfFov = math.min(verticalHalfFov, horizontalHalfFov);
    final distance =
        math.max(bounds.radius, 0.1) / math.sin(limitingHalfFov) * 1.2;

    camera.target.setFrom(bounds.center);
    camera.position.setValues(
      bounds.center.x,
      bounds.center.y,
      bounds.center.z + distance,
    );
  }

  static void frameCamera(
    PerspectiveCamera camera,
    Iterable<MeshInstance> meshes, {
    required double aspectRatio,
  }) {
    if (!aspectRatio.isFinite || aspectRatio <= 0) {
      throw ArgumentError.value(aspectRatio, 'aspectRatio');
    }

    _applyFrameCamera(camera, _boundsOf(meshes), aspectRatio);
  }

  /// Automatically calls [frameCamera] only when [meshes] are not already
  /// comfortably visible from [camera] (for example, when the camera sits
  /// inside a huge model, outside the frustum, or far too close/far).
  ///
  /// Returns `true` if the camera was repositioned, or `false` if left as is.
  static bool autoFrameCamera(
    PerspectiveCamera camera,
    Iterable<MeshInstance> meshes, {
    required double aspectRatio,
    double minCoverage = 0.05,
    double maxCoverage = 2.0,
  }) {
    if (!aspectRatio.isFinite || aspectRatio <= 0) {
      throw ArgumentError.value(aspectRatio, 'aspectRatio');
    }

    final bounds = _boundsOf(meshes);
    final pos = camera.position;
    final insideBounds =
        pos.x >= bounds.minimum.x &&
        pos.x <= bounds.maximum.x &&
        pos.y >= bounds.minimum.y &&
        pos.y <= bounds.maximum.y &&
        pos.z >= bounds.minimum.z &&
        pos.z <= bounds.maximum.z;

    if (!insideBounds) {
      final distance = (pos - bounds.center).length;
      final viewProjection =
          camera.projectionMatrix(aspectRatio) * camera.viewMatrix();
      final clip = viewProjection.transform(
        Vector4(bounds.center.x, bounds.center.y, bounds.center.z, 1),
      );

      if (clip.w > 0) {
        final ndcX = clip.x / clip.w;
        final ndcY = clip.y / clip.w;
        final ndcZ = clip.z / clip.w;
        final inView =
            ndcX >= -1 &&
            ndcX <= 1 &&
            ndcY >= -1 &&
            ndcY <= 1 &&
            ndcZ >= 0 &&
            ndcZ <= 1;

        final verticalHalfFov = camera.verticalFieldOfView * math.pi / 360;
        final horizontalHalfFov = math.atan(
          math.tan(verticalHalfFov) * aspectRatio,
        );
        final limitingHalfFov = math.min(verticalHalfFov, horizontalHalfFov);
        final coverage =
            math.max(bounds.radius, 0.1) /
            (distance * math.sin(limitingHalfFov));

        if (inView && coverage >= minCoverage && coverage <= maxCoverage) {
          return false;
        }
      }
    }

    _applyFrameCamera(camera, bounds, aspectRatio);
    return true;
  }

  static String _extensionOf(String filePath) {
    final separator = math.max(
      filePath.lastIndexOf('/'),
      filePath.lastIndexOf(r'\'),
    );
    final dot = filePath.lastIndexOf('.');
    return dot > separator ? filePath.substring(dot).toLowerCase() : '';
  }
}
