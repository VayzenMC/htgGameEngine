import 'canvas.dart';
import 'font.dart';
import 'widget.dart';

// ---------------------------------------------------------------------------
// Panel — fon to'rtburchagi
// ---------------------------------------------------------------------------

/// Oddiy to'ldirilgan panel. Boshqa widgetlar uchun fon sifatida ishlatiladi.
class Panel extends Widget {
  Panel({
    required super.x,
    required super.y,
    required super.width,
    required super.height,
    super.visible,
    super.name,
    this.color = 0xCC1A1A2E,
    this.borderColor,
    this.borderThickness = 1,
    this.radius = 0,
  });

  /// To'ldirish rangi (0xAABBGGRR).
  int color;

  /// Chegara rangi; `null` = chegara yo'q.
  int? borderColor;
  int borderThickness;

  /// Burchak yumaloqligi (piksel).
  int radius;

  @override
  void paint(UiCanvas canvas) {
    if (radius > 0) {
      canvas.fillRoundRect(x, y, width, height, radius, color);
    } else {
      canvas.fillRectBlend(x, y, width, height, color);
    }
    final bc = borderColor;
    if (bc != null) {
      canvas.strokeRect(x, y, width, height, bc, borderThickness);
    }
  }
}

// ---------------------------------------------------------------------------
// Label — matn
// ---------------------------------------------------------------------------

/// Bitta qatorli matn.
class Label extends Widget {
  Label({
    required super.x,
    required super.y,
    super.visible,
    super.name,
    required this.text,
    this.color = 0xFFFFFFFF,
    this.scale = 1,
  }) : super(width: text.length * 8 * scale, height: 8 * scale);

  String text;

  /// Matn rangi (0xAABBGGRR).
  int color;

  /// Butun son masshtabi (1, 2, 3 ...).
  int scale;

  @override
  void paint(UiCanvas canvas) {
    if (scale <= 1) {
      canvas.drawText(x, y, text, color);
    } else {
      _drawScaledText(canvas);
    }
    // width/height auto-update
    width = text.length * glyphWidth * scale;
    height = glyphHeight * scale;
  }

  void _drawScaledText(UiCanvas canvas) {
    var cx = x;
    for (final rune in text.runes) {
      final glyph = glyphFor(rune);
      for (var row = 0; row < glyphHeight; row++) {
        final byte = glyph[row];
        for (var col = 0; col < glyphWidth; col++) {
          if (byte & (0x01 << col) != 0) {
            canvas.fillRect(
              cx + col * scale,
              y + row * scale,
              scale,
              scale,
              color,
            );
          }
        }
      }
      cx += glyphWidth * scale;
    }
  }
}

// ---------------------------------------------------------------------------
// Button — bosiladigan tugma
// ---------------------------------------------------------------------------

/// Bosiladigan tugma. `onTap` callbacki orqali voqeani ushlaydi.
class Button extends Widget {
  Button({
    required super.x,
    required super.y,
    required super.width,
    required super.height,
    super.visible,
    super.name,
    required this.label,
    this.onPressed,
    this.color = 0xFF2D6A4F,
    this.hoverColor = 0xFF40916C,
    this.pressColor = 0xFF1B4332,
    this.textColor = 0xFFFFFFFF,
    this.borderColor = 0xFF52B788,
    this.radius = 4,
  });

  String label;
  void Function()? onPressed;

  int color;
  int hoverColor;
  int pressColor;
  int textColor;
  int borderColor;
  int radius;

  bool _hovered = false;
  bool _pressed = false;

  @override
  void paint(UiCanvas canvas) {
    final bg = _pressed ? pressColor : (_hovered ? hoverColor : color);
    canvas.fillRoundRect(x, y, width, height, radius, bg);
    canvas.strokeRect(x, y, width, height, borderColor);
    // Matnni markazlash
    final tw = label.length * glyphWidth;
    final tx = x + (width - tw) ~/ 2;
    final ty = y + (height - glyphHeight) ~/ 2;
    canvas.drawText(tx, ty, label, textColor);
  }

  @override
  void onHover(int mouseX, int mouseY) => _hovered = true;

  @override
  void onHoverExit() {
    _hovered = false;
    _pressed = false;
  }

  @override
  void onTap(int mouseX, int mouseY) {
    _pressed = true;
    onPressed?.call();
  }
}

// ---------------------------------------------------------------------------
// ProgressBar — progress ko'rsatkichi
// ---------------------------------------------------------------------------

/// Gorizontal progress bar.
class ProgressBar extends Widget {
  ProgressBar({
    required super.x,
    required super.y,
    required super.width,
    required super.height,
    super.visible,
    super.name,
    this.value = 0.5,
    this.trackColor = 0xFF1A1A2E,
    this.fillColor = 0xFF4CC9F0,
    this.borderColor = 0xFF4CC9F0,
    this.showText = false,
    this.textColor = 0xFFFFFFFF,
    this.radius = 3,
  });

  /// 0.0 – 1.0 orasida.
  double value;

  int trackColor;
  int fillColor;
  int borderColor;
  int textColor;
  bool showText;
  int radius;

  @override
  void paint(UiCanvas canvas) {
    // Fon
    canvas.fillRoundRect(x, y, width, height, radius, trackColor);
    // To'ldirilgan qism
    final filled = (width * value.clamp(0.0, 1.0)).round();
    if (filled > 0) {
      canvas.fillRoundRect(x, y, filled, height, radius, fillColor);
    }
    // Chegara
    canvas.strokeRect(x, y, width, height, borderColor);
    // Foiz matni
    if (showText) {
      final pct = '${(value * 100).round()}%';
      final tw = pct.length * glyphWidth;
      canvas.drawText(
        x + (width - tw) ~/ 2,
        y + (height - glyphHeight) ~/ 2,
        pct,
        textColor,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// Image — Texture2D ni UI'ga chizish
// ---------------------------------------------------------------------------

/// CPU-side piksel ma'lumotlarini UI'ga chizadi.
/// [pixels] — RGBA8 row-major Uint8List (width × height × 4 bayt).
class UiImage extends Widget {
  UiImage({
    required super.x,
    required super.y,
    required super.width,
    required super.height,
    super.visible,
    super.name,
    required this.pixels,
    required this.sourceWidth,
    required this.sourceHeight,
    this.tint = 0xFFFFFFFF,
  });

  /// RGBA8 piksel ma'lumotlari.
  List<int> pixels;
  int sourceWidth;
  int sourceHeight;

  /// Rang filtri (0xFFFFFFFF = o'zgarmaydi).
  int tint;

  @override
  void paint(UiCanvas canvas) {
    for (var dy = 0; dy < height; dy++) {
      final sy = (dy * sourceHeight / height).floor().clamp(
        0,
        sourceHeight - 1,
      );
      for (var dx = 0; dx < width; dx++) {
        final sx = (dx * sourceWidth / width).floor().clamp(0, sourceWidth - 1);
        final si = (sy * sourceWidth + sx) * 4;
        if (si + 3 >= pixels.length) continue;
        final r2 = pixels[si];
        final g2 = pixels[si + 1];
        final b2 = pixels[si + 2];
        final a2 = pixels[si + 3];
        // tint qo'llash
        final tr = (tint & 0xFF);
        final tg = (tint >> 8) & 0xFF;
        final tb = (tint >> 16) & 0xFF;
        final ta = (tint >> 24) & 0xFF;
        final fr = (r2 * tr) ~/ 255;
        final fg = (g2 * tg) ~/ 255;
        final fb = (b2 * tb) ~/ 255;
        final fa = (a2 * ta) ~/ 255;
        canvas.fillRectBlend(
          x + dx,
          y + dy,
          1,
          1,
          (fa << 24) | (fb << 16) | (fg << 8) | fr,
        );
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Stack — widgetlarni ustma-ust joylashtirish
// ---------------------------------------------------------------------------

/// Ichki widgetlarni ustma-ust chizadi.
/// O'z koordinatiga ega; ichki widgetlar uning ichida nisbiy.
class Stack extends Widget {
  Stack({
    required super.x,
    required super.y,
    required super.width,
    required super.height,
    super.visible,
    super.name,
    List<Widget>? children,
  }) : children = children ?? [];

  final List<Widget> children;

  @override
  void paint(UiCanvas canvas) {
    for (final child in children) {
      if (!child.visible) continue;
      child.paint(canvas);
    }
  }

  @override
  void onHover(int mouseX, int mouseY) {
    for (final child in children.reversed) {
      if (child.hitTest(mouseX, mouseY)) {
        child.onHover(mouseX, mouseY);
        return;
      }
    }
  }

  @override
  void onTap(int mouseX, int mouseY) {
    for (final child in children.reversed) {
      if (child.hitTest(mouseX, mouseY)) {
        child.onTap(mouseX, mouseY);
        return;
      }
    }
  }

  @override
  void onHoverExit() {
    for (final child in children) {
      child.onHoverExit();
    }
  }
}

// ---------------------------------------------------------------------------
// Row — gorizontal tartib
// ---------------------------------------------------------------------------

/// Ichki widgetlarni gorizontal tartibda joylashtiradi.
class Row extends Widget {
  Row({
    required super.x,
    required super.y,
    super.visible,
    super.name,
    List<Widget>? children,
    this.gap = 4,
  }) : children = children ?? [],
       super(width: 0, height: 0) {
    _layout();
  }

  final List<Widget> children;
  int gap;

  void _layout() {
    var cx = x;
    var maxH = 0;
    for (final child in children) {
      child.x = cx;
      child.y = y;
      cx += child.width + gap;
      if (child.height > maxH) maxH = child.height;
    }
    width = cx - x - gap;
    height = maxH;
  }

  @override
  void paint(UiCanvas canvas) {
    _layout();
    for (final child in children) {
      if (child.visible) child.paint(canvas);
    }
  }

  @override
  void onTap(int mouseX, int mouseY) {
    for (final child in children.reversed) {
      if (child.hitTest(mouseX, mouseY)) {
        child.onTap(mouseX, mouseY);
        return;
      }
    }
  }

  @override
  void onHover(int mouseX, int mouseY) {
    for (final child in children.reversed) {
      if (child.hitTest(mouseX, mouseY)) {
        child.onHover(mouseX, mouseY);
        return;
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Column — vertikal tartib
// ---------------------------------------------------------------------------

/// Ichki widgetlarni vertikal tartibda joylashtiradi.
class Column extends Widget {
  Column({
    required super.x,
    required super.y,
    super.visible,
    super.name,
    List<Widget>? children,
    this.gap = 4,
  }) : children = children ?? [],
       super(width: 0, height: 0) {
    _layout();
  }

  final List<Widget> children;
  int gap;

  void _layout() {
    var cy = y;
    var maxW = 0;
    for (final child in children) {
      child.x = x;
      child.y = cy;
      cy += child.height + gap;
      if (child.width > maxW) maxW = child.width;
    }
    width = maxW;
    height = cy - y - gap;
  }

  @override
  void paint(UiCanvas canvas) {
    _layout();
    for (final child in children) {
      if (child.visible) child.paint(canvas);
    }
  }

  @override
  void onTap(int mouseX, int mouseY) {
    for (final child in children.reversed) {
      if (child.hitTest(mouseX, mouseY)) {
        child.onTap(mouseX, mouseY);
        return;
      }
    }
  }

  @override
  void onHover(int mouseX, int mouseY) {
    for (final child in children.reversed) {
      if (child.hitTest(mouseX, mouseY)) {
        child.onHover(mouseX, mouseY);
        return;
      }
    }
  }
}
