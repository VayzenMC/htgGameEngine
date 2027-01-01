import 'dart:io';

import 'package:htg_grahp/htg_grahp.dart';

void main() async {
  final bytes = await File('assets/character.glb').readAsBytes();
  final asset = GltfLoader.loadGlb(bytes);

  print('=== nodeToMeshes keys: ${asset.nodeToMeshes.keys.toList()} ===');

  for (final anim in asset.animations) {
    print('\n=== Animation: "${anim.name}" ===');
    // t=0 da handay nodelar sample qilish mumkin
    final testNodes = [...asset.nodeToMeshes.keys, 0, 1, 2, 3, 4, 5];
    for (final nodeIdx in testNodes) {
      final t = anim.sampleNode(nodeIdx, 0.0);
      if (t != null) {
        print(
          '  node $nodeIdx → pos=(${t.position.x.toStringAsFixed(3)}, ${t.position.y.toStringAsFixed(3)}, ${t.position.z.toStringAsFixed(3)})',
        );
      }
    }
    // Barcha mumkin bo'lgan node indekslarini sinab ko'ramiz
    print('  Searching animated nodes (0..100):');
    for (var i = 0; i <= 100; i++) {
      final t = anim.sampleNode(i, 0.0);
      if (t != null) {
        print(
          '    node $i → YES pos=(${t.position.x.toStringAsFixed(3)}, ${t.position.y.toStringAsFixed(3)}, ${t.position.z.toStringAsFixed(3)})',
        );
      }
    }
  }
}
