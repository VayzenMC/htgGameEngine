/// HTG UI Engine — 3D sahnadan keyin render bo'ladigan overlay UI tizimi.
///
/// Foydalanish:
/// ```dart
/// import 'package:htg_ui/htg_ui.dart';
///
/// class MyMap extends BaseGameScene {
///   @override
///   final uiScene = UiScene();
///
///   MyMap() {
///     uiScene.addAll([
///       Panel(x: 10, y: 10, width: 200, height: 60, radius: 8),
///       Label(x: 20, y: 24, text: 'HP: 100', color: uiColor(80, 220, 100)),
///       Button(
///         x: 10, y: 80, width: 120, height: 32,
///         label: 'Restart',
///         onPressed: () => print('restart'),
///       ),
///     ]);
///   }
/// }
/// ```
library;

export 'src/canvas.dart' show UiCanvas, uiColor;
export 'src/ui_scene.dart';
export 'src/widget.dart';
export 'src/widgets.dart';
