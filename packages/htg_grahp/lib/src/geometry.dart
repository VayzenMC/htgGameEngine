import 'dart:math' as math;
import 'dart:typed_data';

import 'package:vector_math/vector_math_64.dart';

class MeshVertex {
  MeshVertex({
    required this.position,
    required this.normal,
    Vector2? uv,
    List<int>? joints,
    List<double>? weights,
  }) : uv = uv ?? Vector2.zero(),
       joints = joints ?? const [0, 0, 0, 0],
       weights = weights ?? const [1.0, 0.0, 0.0, 0.0];

  final Vector3 position;
  final Vector3 normal;
  final Vector2 uv;

  /// Four joint indices for skeletal animation. Defaults to [0,0,0,0].
  final List<int> joints;

  /// Four blend weights for skeletal animation. Defaults to [1,0,0,0].
  final List<double> weights;
}

class MeshGeometry {
  MeshGeometry({
    required List<MeshVertex> vertices,
    required List<int> indices,
    this.name = '',
  }) : vertices = List.unmodifiable(vertices),
       indices = List.unmodifiable(indices) {
    if (vertices.isEmpty) {
      throw ArgumentError.value(vertices, 'vertices', 'Must not be empty.');
    }
    if (indices.isEmpty || indices.length % 3 != 0) {
      throw ArgumentError.value(
        indices,
        'indices',
        'Must contain one or more complete triangles.',
      );
    }
    if (indices.any((index) => index < 0 || index >= vertices.length)) {
      throw ArgumentError.value(indices, 'indices', 'Index out of range.');
    }
  }

  final List<MeshVertex> vertices;
  final List<int> indices;
  final String name;

  /// True when any vertex carries non-default joint/weight data,
  /// indicating that GPU vertex skinning is required.
  bool get hasSkinning => vertices.any(
    (v) =>
        v.joints[0] != 0 ||
        v.joints[1] != 0 ||
        v.joints[2] != 0 ||
        v.joints[3] != 0 ||
        v.weights[1] != 0.0 ||
        v.weights[2] != 0.0 ||
        v.weights[3] != 0.0,
  );

  /// Interleaved per-vertex data for upload to the GPU.
  ///
  /// Non-skinned meshes: 8 floats/vertex (stride 32 bytes)
  ///   pos(3) + normal(3) + uv(2)
  ///
  /// Skinned meshes: 16 floats/vertex (stride 64 bytes)
  ///   pos(3) + normal(3) + uv(2) + joints(4 as f32) + weights(4)
  Float32List get interleavedVertexData {
    if (hasSkinning) {
      final data = Float32List(vertices.length * 16);
      for (var i = 0; i < vertices.length; i++) {
        final vertex = vertices[i];
        final offset = i * 16;
        data[offset] = vertex.position.x;
        data[offset + 1] = vertex.position.y;
        data[offset + 2] = vertex.position.z;
        data[offset + 3] = vertex.normal.x;
        data[offset + 4] = vertex.normal.y;
        data[offset + 5] = vertex.normal.z;
        data[offset + 6] = vertex.uv.x;
        data[offset + 7] = vertex.uv.y;
        data[offset + 8] = vertex.joints[0].toDouble();
        data[offset + 9] = vertex.joints[1].toDouble();
        data[offset + 10] = vertex.joints[2].toDouble();
        data[offset + 11] = vertex.joints[3].toDouble();
        data[offset + 12] = vertex.weights[0];
        data[offset + 13] = vertex.weights[1];
        data[offset + 14] = vertex.weights[2];
        data[offset + 15] = vertex.weights[3];
      }
      return data;
    }
    final data = Float32List(vertices.length * 8);
    for (var i = 0; i < vertices.length; i++) {
      final vertex = vertices[i];
      final offset = i * 8;
      data[offset] = vertex.position.x;
      data[offset + 1] = vertex.position.y;
      data[offset + 2] = vertex.position.z;
      data[offset + 3] = vertex.normal.x;
      data[offset + 4] = vertex.normal.y;
      data[offset + 5] = vertex.normal.z;
      data[offset + 6] = vertex.uv.x;
      data[offset + 7] = vertex.uv.y;
    }
    return data;
  }

  TypedData get indexData => vertices.length > 65536
      ? Uint32List.fromList(indices)
      : Uint16List.fromList(indices);

  static MeshGeometry cube({double size = 1}) {
    _checkPositive(size, 'size');
    final h = size / 2;
    final vertices = <MeshVertex>[];
    final indices = <int>[];
    final faces = <(Vector3, List<Vector3>)>[
      (
        Vector3(0, 0, 1),
        [
          Vector3(-h, -h, h),
          Vector3(h, -h, h),
          Vector3(h, h, h),
          Vector3(-h, h, h),
        ],
      ),
      (
        Vector3(0, 0, -1),
        [
          Vector3(h, -h, -h),
          Vector3(-h, -h, -h),
          Vector3(-h, h, -h),
          Vector3(h, h, -h),
        ],
      ),
      (
        Vector3(1, 0, 0),
        [
          Vector3(h, -h, h),
          Vector3(h, -h, -h),
          Vector3(h, h, -h),
          Vector3(h, h, h),
        ],
      ),
      (
        Vector3(-1, 0, 0),
        [
          Vector3(-h, -h, -h),
          Vector3(-h, -h, h),
          Vector3(-h, h, h),
          Vector3(-h, h, -h),
        ],
      ),
      (
        Vector3(0, 1, 0),
        [
          Vector3(-h, h, h),
          Vector3(h, h, h),
          Vector3(h, h, -h),
          Vector3(-h, h, -h),
        ],
      ),
      (
        Vector3(0, -1, 0),
        [
          Vector3(-h, -h, -h),
          Vector3(h, -h, -h),
          Vector3(h, -h, h),
          Vector3(-h, -h, h),
        ],
      ),
    ];

    for (final (normal, corners) in faces) {
      final base = vertices.length;
      vertices.addAll([
        MeshVertex(position: corners[0], normal: normal, uv: Vector2(0, 0)),
        MeshVertex(position: corners[1], normal: normal, uv: Vector2(1, 0)),
        MeshVertex(position: corners[2], normal: normal, uv: Vector2(1, 1)),
        MeshVertex(position: corners[3], normal: normal, uv: Vector2(0, 1)),
      ]);
      indices.addAll([base, base + 1, base + 2, base, base + 2, base + 3]);
    }
    return MeshGeometry(vertices: vertices, indices: indices, name: 'Cube');
  }

  static MeshGeometry plane({double width = 1, double depth = 1}) {
    _checkPositive(width, 'width');
    _checkPositive(depth, 'depth');
    final halfWidth = width / 2;
    final halfDepth = depth / 2;
    return MeshGeometry(
      vertices: [
        MeshVertex(
          position: Vector3(-halfWidth, 0, -halfDepth),
          normal: Vector3(0, 1, 0),
          uv: Vector2(0, 0),
        ),
        MeshVertex(
          position: Vector3(-halfWidth, 0, halfDepth),
          normal: Vector3(0, 1, 0),
          uv: Vector2(0, 1),
        ),
        MeshVertex(
          position: Vector3(halfWidth, 0, halfDepth),
          normal: Vector3(0, 1, 0),
          uv: Vector2(1, 1),
        ),
        MeshVertex(
          position: Vector3(halfWidth, 0, -halfDepth),
          normal: Vector3(0, 1, 0),
          uv: Vector2(1, 0),
        ),
      ],
      indices: [0, 1, 2, 0, 2, 3],
      name: 'Plane',
    );
  }

  static MeshGeometry grid({
    double width = 10,
    double depth = 10,
    int divisions = 10,
    double lineWidth = 0.02,
  }) {
    _checkPositive(width, 'width');
    _checkPositive(depth, 'depth');
    _checkPositive(lineWidth, 'lineWidth');
    if (divisions < 1) {
      throw ArgumentError.value(divisions, 'divisions', 'Must be at least 1.');
    }

    const heightOffset = 0.001;
    final halfWidth = width / 2;
    final halfDepth = depth / 2;
    final halfLineWidth = lineWidth / 2;
    final vertices = <MeshVertex>[];
    final indices = <int>[];

    void addLineQuad(List<Vector3> corners) {
      final base = vertices.length;
      vertices.addAll([
        MeshVertex(
          position: corners[0],
          normal: Vector3(0, 1, 0),
          uv: Vector2(0, 0),
        ),
        MeshVertex(
          position: corners[1],
          normal: Vector3(0, 1, 0),
          uv: Vector2(0, 1),
        ),
        MeshVertex(
          position: corners[2],
          normal: Vector3(0, 1, 0),
          uv: Vector2(1, 1),
        ),
        MeshVertex(
          position: corners[3],
          normal: Vector3(0, 1, 0),
          uv: Vector2(1, 0),
        ),
      ]);
      indices.addAll([base, base + 1, base + 2, base, base + 2, base + 3]);
    }

    for (var i = 0; i <= divisions; i++) {
      final x = -halfWidth + width * i / divisions;
      final z = -halfDepth + depth * i / divisions;
      addLineQuad([
        Vector3(x - halfLineWidth, heightOffset, -halfDepth),
        Vector3(x - halfLineWidth, heightOffset, halfDepth),
        Vector3(x + halfLineWidth, heightOffset, halfDepth),
        Vector3(x + halfLineWidth, heightOffset, -halfDepth),
      ]);
      addLineQuad([
        Vector3(-halfWidth, heightOffset, z - halfLineWidth),
        Vector3(-halfWidth, heightOffset, z + halfLineWidth),
        Vector3(halfWidth, heightOffset, z + halfLineWidth),
        Vector3(halfWidth, heightOffset, z - halfLineWidth),
      ]);
    }

    return MeshGeometry(vertices: vertices, indices: indices, name: 'Grid');
  }

  static MeshGeometry pyramid({double size = 1, double height = 1}) {
    _checkPositive(size, 'size');
    _checkPositive(height, 'height');
    final h = size / 2;
    final base = [
      Vector3(-h, 0, -h),
      Vector3(-h, 0, h),
      Vector3(h, 0, h),
      Vector3(h, 0, -h),
    ];
    final apex = Vector3(0, height, 0);
    final vertices = <MeshVertex>[];
    final indices = <int>[];
    void addFace(Vector3 a, Vector3 b, Vector3 c) {
      final normal = (b - a).cross(c - a)..normalize();
      final start = vertices.length;
      vertices.addAll([
        MeshVertex(position: a, normal: normal),
        MeshVertex(position: b, normal: normal),
        MeshVertex(position: c, normal: normal),
      ]);
      indices.addAll([start, start + 1, start + 2]);
    }

    addFace(base[0], base[2], base[1]);
    addFace(base[0], base[3], base[2]);
    for (var i = 0; i < base.length; i++) {
      addFace(base[i], base[(i + 1) % base.length], apex);
    }
    return MeshGeometry(vertices: vertices, indices: indices, name: 'Pyramid');
  }

  static MeshGeometry sphere({
    double radius = 0.5,
    int latitudeSegments = 16,
    int longitudeSegments = 24,
  }) {
    _checkPositive(radius, 'radius');
    if (latitudeSegments < 3 || longitudeSegments < 3) {
      throw ArgumentError('Sphere segment counts must be at least 3.');
    }

    final vertices = <MeshVertex>[];
    final indices = <int>[];
    for (var latitude = 0; latitude <= latitudeSegments; latitude++) {
      final v = latitude / latitudeSegments;
      final theta = v * math.pi;
      for (var longitude = 0; longitude <= longitudeSegments; longitude++) {
        final u = longitude / longitudeSegments;
        final phi = u * math.pi * 2;
        final normal = Vector3(
          -math.cos(phi) * math.sin(theta),
          math.cos(theta),
          math.sin(phi) * math.sin(theta),
        );
        vertices.add(
          MeshVertex(
            position: normal * radius,
            normal: normal,
            uv: Vector2(u, v),
          ),
        );
      }
    }

    final row = longitudeSegments + 1;
    for (var latitude = 0; latitude < latitudeSegments; latitude++) {
      for (var longitude = 0; longitude < longitudeSegments; longitude++) {
        final a = latitude * row + longitude;
        final b = a + row;
        if (latitude > 0) {
          indices.addAll([a, b, a + 1]);
        }
        if (latitude < latitudeSegments - 1) {
          indices.addAll([b, b + 1, a + 1]);
        }
      }
    }
    return MeshGeometry(vertices: vertices, indices: indices, name: 'Sphere');
  }

  /// Capsule: ikki hemisfera va bir silindrik qism.
  /// [radius] — kapsula radiusi, [halfHeight] — silindr qismining yarmi.
  /// Jami balandlik = 2 * (radius + halfHeight).
  static MeshGeometry capsule({
    double radius = 0.5,
    double halfHeight = 0.5,
    int latitudeSegments = 8,
    int longitudeSegments = 16,
  }) {
    _checkPositive(radius, 'radius');
    _checkPositive(halfHeight, 'halfHeight');
    if (latitudeSegments < 2 || longitudeSegments < 3) {
      throw ArgumentError('Capsule segment counts must be at least 2/3.');
    }

    final vertices = <MeshVertex>[];
    final indices = <int>[];

    void addCap({required double yOffset, required bool isTop}) {
      final sign = isTop ? 1.0 : -1.0;
      // latitudeSegments rows from pole to equator
      for (var lat = 0; lat <= latitudeSegments; lat++) {
        final v = lat / latitudeSegments;
        // theta goes from 0 (pole) to pi/2 (equator)
        final theta = v * math.pi / 2;
        for (var lon = 0; lon <= longitudeSegments; lon++) {
          final u = lon / longitudeSegments;
          final phi = u * math.pi * 2;
          final sinTheta = math.sin(theta);
          final cosTheta = math.cos(theta);
          final sinPhi = math.sin(phi);
          final cosPhi = math.cos(phi);
          final nx = -cosPhi * sinTheta;
          final ny = sign * cosTheta;
          final nz = sinPhi * sinTheta;
          final px = nx * radius;
          final py = sign * (halfHeight + cosTheta * radius);
          final pz = nz * radius;
          vertices.add(
            MeshVertex(
              position: Vector3(px, py, pz),
              normal: Vector3(nx, ny, nz),
              uv: Vector2(u, v),
            ),
          );
        }
      }
    }

    final topStart = vertices.length;
    addCap(yOffset: halfHeight, isTop: true);
    final bottomStart = vertices.length;
    addCap(yOffset: -halfHeight, isTop: false);

    final row = longitudeSegments + 1;

    void addCapIndices(int base) {
      for (var lat = 0; lat < latitudeSegments; lat++) {
        for (var lon = 0; lon < longitudeSegments; lon++) {
          final a = base + lat * row + lon;
          final b = a + row;
          indices.addAll([a, b, a + 1]);
          indices.addAll([b, b + 1, a + 1]);
        }
      }
    }

    addCapIndices(topStart);
    addCapIndices(bottomStart);

    // Silindr qismi: ikki hemisphere'ning ekvatorlari orasida
    final cylSegments = longitudeSegments;
    final cylStart = vertices.length;
    for (var i = 0; i <= cylSegments; i++) {
      final u = i / cylSegments;
      final phi = u * math.pi * 2;
      final nx = -math.cos(phi);
      final nz = math.sin(phi);
      // top ring
      vertices.add(
        MeshVertex(
          position: Vector3(nx * radius, halfHeight, nz * radius),
          normal: Vector3(nx, 0, nz),
          uv: Vector2(u, 0),
        ),
      );
      // bottom ring
      vertices.add(
        MeshVertex(
          position: Vector3(nx * radius, -halfHeight, nz * radius),
          normal: Vector3(nx, 0, nz),
          uv: Vector2(u, 1),
        ),
      );
    }
    for (var i = 0; i < cylSegments; i++) {
      final a = cylStart + i * 2;
      final b = a + 1;
      final c = a + 2;
      final d = a + 3;
      indices.addAll([a, b, c]);
      indices.addAll([b, d, c]);
    }

    return MeshGeometry(vertices: vertices, indices: indices, name: 'Capsule');
  }
}

void _checkPositive(double value, String name) {
  if (!value.isFinite || value <= 0) {
    throw ArgumentError.value(value, name, 'Must be a finite positive value.');
  }
}
