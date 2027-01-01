import 'dart:io';
import 'package:htg_grahp/htg_grahp.dart';

void main() async {
  final bytes = await File('assets/character.glb').readAsBytes();
  final asset = GltfLoader.loadGlb(bytes);
  print('Animations (${asset.animations.length}):');
  for (final a in asset.animations) {
    print('  name="${a.name}" duration=${a.duration.toStringAsFixed(3)}s');
  }
  print('Meshes: ${asset.meshes.length}');
  print('NodeToMeshes keys: ${asset.nodeToMeshes.keys.toList()}');
}
