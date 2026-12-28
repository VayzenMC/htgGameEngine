import 'package:get_it/get_it.dart';
import 'package:htg/maps/defould_map.dart';
import 'package:htg/maps/fps_test.dart';
import 'package:htg/maps/game_map.dart';
import 'package:htg/maps/physics_map.dart';
import 'package:htg_grahp/htg_grahp.dart';

/// Current active map/scene. Scripts can replace this and set
/// [inGameClosed] to `false` to switch maps.
dynamic map;

/// Controls whether exiting `map.run(window)` closes the application (`true`)
/// or restarts the loop with the current [map] (`false`).
bool inGameClosed = false;

Future<void> main() async {
  final locator = GetIt.instance;

  locator.registerLazySingleton<GameMap>(GameMap.new);
  locator.registerLazySingleton<PhysicsMap>(PhysicsMap.new);
  locator.registerLazySingleton<DefouldMap>(DefouldMap.new);
  locator.registerLazySingleton<FpsTest>(FpsTest.new);

  map = locator<FpsTest>();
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
