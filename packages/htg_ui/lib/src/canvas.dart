import 'dart:typed_data';

import 'font.dart';

/// RGBA rangni 32-bit int ga aylantiradi (0xAABBGGRR tartibida — GPU uchun).
int uiColor(int r, int g, int b, [int a = 255]) =>
    (a << 24) | (b << 16) | (g << 8) | r;

/// CPU-side pixel buffer ustida chizish vositasi.
/// Widget.paint() ga beriladi.
class UiCanvas {
  UiCanvas(this.width, this.height) : _pixels = Uint32List(width * height);

  final int width;
  final int height;
  final Uint32List _pixels;

  /// Pixel bufferini qaytaradi (RGBA8, row-major).
  Uint32List get pixels => _pixels;

  // -------------------------------------------------------------------------
  // Primitiv chizish
  // -------------------------------------------------------------------------

  /// To'ldirilgan to'rtburchak.
  void fillRect(int x, int y, int w, int h, int color) {
    final x1 = x.clamp(0, width);
    final y1 = y.clamp(0, height);
    final x2 = (x + w).clamp(0, width);
    final y2 = (y + h).clamp(0, height);
    for (var py = y1; py < y2; py++) {
      final row = py * width;
      for (var px = x1; px < x2; px++) {
        _pixels[row + px] = color;
      }
    }
  }

  /// Chegarasi bo'lgan to'rtburchak.
  void strokeRect(int x, int y, int w, int h, int color, [int thickness = 1]) {
    fillRect(x, y, w, thickness, color);
    fillRect(x, y + h - thickness, w, thickness, color);
    fillRect(x, y, thickness, h, color);
    fillRect(x + w - thickness, y, thickness, h, color);
  }

  /// Yumaloq burchakli to'ldirilgan to'rtburchak.
  void fillRoundRect(int x, int y, int w, int h, int radius, int color) {
    if (radius <= 0) {
      fillRect(x, y, w, h, color);
      return;
    }
    final r = radius.clamp(0, (w < h ? w : h) ~/ 2);
    // Markaziy uchta rect
    fillRect(x + r, y, w - 2 * r, h, color);
    fillRect(x, y + r, r, h - 2 * r, color);
    fillRect(x + w - r, y + r, r, h - 2 * r, color);
    // To'rtta burchak
    _fillCircleQuarter(x + r, y + r, r, color, 0);
    _fillCircleQuarter(x + w - r, y + r, r, color, 1);
    _fillCircleQuarter(x + r, y + h - r, r, color, 2);
    _fillCircleQuarter(x + w - r, y + h - r, r, color, 3);
  }

  void _fillCircleQuarter(int cx, int cy, int r, int color, int quarter) {
    for (var dy = 0; dy <= r; dy++) {
      for (var ix = 0; ix <= r; ix++) {
        if (ix * ix + dy * dy <= r * r) {
          final px = switch (quarter) {
            0 => cx - ix,
            1 => cx + ix - 1,
            2 => cx - ix,
            _ => cx + ix - 1,
          };
          final py = switch (quarter) {
            0 => cy - dy,
            1 => cy - dy,
            2 => cy + dy - 1,
            _ => cy + dy - 1,
          };
          _setPixel(px, py, color);
        }
      }
    }
  }

  /// Gorizontal chiziq.
  void drawHLine(int x, int y, int w, int color) => fillRect(x, y, w, 1, color);

  /// Vertikal chiziq.
  void drawVLine(int x, int y, int h, int color) => fillRect(x, y, 1, h, color);

  /// Matn chizish. Har bir harf 8×8 piksel.
  void drawText(int x, int y, String text, int color) {
    paintText(_pixels as List<int>, width, x, y, text, color);
  }

  /// Matn o'lchamini hisoblaydi (piksel).
  ({int w, int h}) measureText(String text) =>
      (w: text.length * glyphWidth, h: glyphHeight);

  /// Bitta piksel.
  void _setPixel(int x, int y, int color) {
    if (x < 0 || y < 0 || x >= width || y >= height) return;
    _pixels[y * width + x] = color;
  }

  /// Alfa-blending bilan bitta piksel.
  void _blendPixel(int x, int y, int color) {
    if (x < 0 || y < 0 || x >= width || y >= height) return;
    final idx = y * width + x;
    final src = color;
    final dst = _pixels[idx];
    final sa = (src >> 24) & 0xFF;
    if (sa == 0) return;
    if (sa == 255) {
      _pixels[idx] = src;
      return;
    }
    final da = 255 - sa;
    final r = ((src & 0xFF) * sa + (dst & 0xFF) * da) ~/ 255;
    final g = (((src >> 8) & 0xFF) * sa + ((dst >> 8) & 0xFF) * da) ~/ 255;
    final b = (((src >> 16) & 0xFF) * sa + ((dst >> 16) & 0xFF) * da) ~/ 255;
    final a = sa + ((dst >> 24) & 0xFF) * da ~/ 255;
    _pixels[idx] = (a << 24) | (b << 16) | (g << 8) | r;
  }

  /// Alfa-blending bilan to'ldirilgan to'rtburchak.
  void fillRectBlend(int x, int y, int w, int h, int color) {
    final a = (color >> 24) & 0xFF;
    if (a == 255) {
      fillRect(x, y, w, h, color);
      return;
    }
    if (a == 0) return;
    final x1 = x.clamp(0, width);
    final y1 = y.clamp(0, height);
    final x2 = (x + w).clamp(0, width);
    final y2 = (y + h).clamp(0, height);
    for (var py = y1; py < y2; py++) {
      for (var px = x1; px < x2; px++) {
        _blendPixel(px, py, color);
      }
    }
  }

  /// Buferni tozalaydi.
  void clear() => _pixels.fillRange(0, _pixels.length, 0);

  /// Faqat bir hududni tozalaydi.
  void clearRect(int x, int y, int w, int h) =>
      fillRect(x, y, w, h, 0x00000000);
}
