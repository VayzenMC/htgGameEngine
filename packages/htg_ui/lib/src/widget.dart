import 'canvas.dart';

/// Barcha UI widgetlari uchun bazaviy abstract class.
///
/// Koordinatlar pikselda, oyna yuqori-chap burchagidan.
abstract class Widget {
  Widget({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.visible = true,
    this.name = '',
  });

  /// Oynada widget chiqadigan joy (piksel, yuqori-chap).
  int x;
  int y;

  /// Widget o'lchamlari (piksel).
  int width;
  int height;

  /// `false` bo'lsa widget render va input'dan chiqariladi.
  bool visible;

  /// Widget identifikatori. [UiScene.find] bilan qidirishda ishlatiladi.
  String name;

  // -------------------------------------------------------------------------
  // Chizish
  // -------------------------------------------------------------------------

  /// Widget o'zini [canvas]'ga chizadi.
  /// `BaseGameScene` render loop'idan avtomatik chaqiriladi.
  void paint(UiCanvas canvas);

  // -------------------------------------------------------------------------
  // Input
  // -------------------------------------------------------------------------

  /// Sichqoncha widget ustida tursa har kadrda chaqiriladi.
  void onHover(int mouseX, int mouseY) {}

  /// Sichqoncha widget ustida bosilsa chaqiriladi.
  void onTap(int mouseX, int mouseY) {}

  /// Sichqoncha chiqib ketsa chaqiriladi.
  void onHoverExit() {}

  // -------------------------------------------------------------------------
  // Hit testing
  // -------------------------------------------------------------------------

  bool hitTest(int px, int py) =>
      visible && px >= x && py >= y && px < x + width && py < y + height;
}
