import 'package:get_it/get_it.dart';
import 'package:htg/maps/base_game_scene.dart';
import 'package:htg/maps/defould_map.dart';
import 'package:htg/maps/fps_test.dart';
import 'package:htg/maps/game_map.dart';
import 'package:htg/maps/physics_map.dart';
import 'package:htg_grahp/htg_grahp.dart';

/// Aktiv xarita. Skriptlar bu qiymatni almashtirib [inGameClosed] ni
/// `false` qilib o'rnatsa, loop yangi xarita bilan davom etadi.
BaseGameScene map = FpsTest();

/// `true` — xaritadan chiqqanda dastur yopiladi.
/// `false` — joriy [map] bilan qayta ishga tushadi.
bool inGameClosed = false;

Future<void> main() async {
  final locator = GetIt.instance;
  locator.registerLazySingleton<FpsTest>(FpsTest.new);
  locator.registerLazySingleton<DefouldMap>(DefouldMap.new);
  locator.registerLazySingleton<GameMap>(GameMap.new);
  locator.registerLazySingleton<PhysicsMap>(PhysicsMap.new);

  // Aktiv xaritani o'zgartirish uchun quyidagi qatorni tahrir qiling:
  map = locator<FpsTest>();
  // map = locator<DefouldMap>();
  // map = locator<GameMap>();
  // map = locator<PhysicsMap>();

  final window = await openGraphicsWindow(
    title: map.windowTitle,
    width: map.windowWidth,
    height: map.windowHeight,
  );
  try {
    do {
      inGameClosed = true;
      await map.run(window);
    } while (!inGameClosed && window.isOpen);
  } finally {
    await window.close();
  }
}
