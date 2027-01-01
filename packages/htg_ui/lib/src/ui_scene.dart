import 'dart:typed_data';

import 'package:htg_grahp/htg_grahp.dart';

import 'canvas.dart';
import 'widget.dart';

/// UI sahna — `GameScene.uiScene` massivi sifatida ishlatiladi.
///
/// Barcha widgetlarni ushlab turadi, CPU-side render qiladi va
/// natijani `Texture2D` ga o'tkazadi.
class UiScene {
  UiScene();

  /// Sahnadagi barcha widgetlar.
  final List<Widget> widgets = [];

  // Ichki holat
  UiCanvas? _canvas;
  int _lastW = 0;
  int _lastH = 0;

  // Hover tracking
  Widget? _hoveredWidget;

  // -------------------------------------------------------------------------
  // Widget qo'shish / olib tashlash
  // -------------------------------------------------------------------------

  void add(Widget widget) => widgets.add(widget);
  void addAll(Iterable<Widget> ws) => widgets.addAll(ws);
  bool remove(Widget widget) => widgets.remove(widget);
  void clear() => widgets.clear();

  /// [name] ga mos birinchi widgetni qaytaradi; topilmasa `null`.
  Widget? find(String name) {
    for (final w in widgets) {
      if (w.name == name) return w;
    }
    return null;
  }

  /// [name] ga mos birinchi widgetning indeksini qaytaradi; topilmasa `-1`.
  int findIndex(String name) {
    for (var i = 0; i < widgets.length; i++) {
      if (widgets[i].name == name) return i;
    }
    return -1;
  }

  // -------------------------------------------------------------------------
  // Input dispatch
  // -------------------------------------------------------------------------

  /// Sichqoncha pozitsiyasini qayta ishlaydi; hover va tap eventlarini yuboradi.
  void dispatchMouseMove(int mx, int my) {
    Widget? hit;
    for (final w in widgets.reversed) {
      if (w.hitTest(mx, my)) {
        hit = w;
        break;
      }
    }
    if (hit != _hoveredWidget) {
      _hoveredWidget?.onHoverExit();
      _hoveredWidget = hit;
    }
    hit?.onHover(mx, my);
  }

  /// Sichqoncha chap tugmasi bosilganda chaqiriladi.
  void dispatchMouseClick(int mx, int my) {
    for (final w in widgets.reversed) {
      if (w.hitTest(mx, my)) {
        w.onTap(mx, my);
        return;
      }
    }
  }

  // -------------------------------------------------------------------------
  // Render
  // -------------------------------------------------------------------------

  /// Barcha widgetlarni CPU bufferiga chizadi va `Texture2D` qaytaradi.
  /// [width] × [height] — oyna o'lchamlari.
  /// Agar hech qanday widget ko'rinmasa `null` qaytaradi.
  Texture2D? render(int width, int height) {
    if (width <= 0 || height <= 0) return null;
    final visible = widgets.any((w) => w.visible);
    if (!visible) return null;

    // O'lchamlar o'zgarsa canvas qayta yaratiladi
    if (_canvas == null || _lastW != width || _lastH != height) {
      _canvas = UiCanvas(width, height);
      _lastW = width;
      _lastH = height;
    }
    final canvas = _canvas!;
    canvas.clear();

    for (final widget in widgets) {
      if (widget.visible) widget.paint(canvas);
    }

    // Uint32List → Uint8List (RGBA8), 0xAABBGGRR → [R, G, B, A] tartibida.
    final src = canvas.pixels;
    final bytes = Uint8List(width * height * 4);
    for (var row = 0; row < height; row++) {
      for (var col = 0; col < width; col++) {
        final idx = row * width + col;
        final px = src[idx];
        bytes[idx * 4] = px & 0xFF; // R
        bytes[idx * 4 + 1] = (px >> 8) & 0xFF; // G
        bytes[idx * 4 + 2] = (px >> 16) & 0xFF; // B
        bytes[idx * 4 + 3] = (px >> 24) & 0xFF; // A
      }
    }

    return Texture2D.rgba8(
      width: width,
      height: height,
      pixels: bytes,
      name: 'ui_overlay',
    );
  }
}
