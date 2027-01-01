import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:htg_grahp/htg_grahp.dart';
import 'package:win32/win32.dart' as win32;

/// Klaviatura va sichqoncha tugmalari.
///
/// Win32 virtual key kodlarini yashiradi — skriptlar va xaritalar
/// `win32` paketini import qilmasdan ishlatadi.
enum Key {
  // Harflar
  a,
  b,
  c,
  d,
  e,
  f,
  g,
  h,
  i,
  j,
  k,
  l,
  m,
  n,
  o,
  p,
  q,
  r,
  s,
  t,
  u,
  v,
  w,
  x,
  y,
  z,

  // Raqamlar
  n0,
  n1,
  n2,
  n3,
  n4,
  n5,
  n6,
  n7,
  n8,
  n9,

  // Maxsus
  space,
  shift,
  ctrl,
  alt,
  escape,
  tab,
  enter,
  backspace,
  delete,

  // Strelkalar
  arrowUp,
  arrowDown,
  arrowLeft,
  arrowRight,

  // Funksional
  f1,
  f2,
  f3,
  f4,
  f5,
  f6,
  f7,
  f8,
  f9,
  f10,
  f11,
  f12,

  // Sichqoncha
  mouseLeft,
  mouseRight,
  mouseMiddle,
}

/// Oyna bilan bog'liq keyboard/mouse input tizimi.
///
/// ```dart
/// final input = Input(window);
///
/// if (input.keyDown(Key.w)) { ... }         // bosib turilgan
/// if (input.keyPressed(Key.f)) { ... }      // faqat shu kadrda bosilgan
/// input.update();                            // har kadr oxirida
/// ```
class Input {
  Input(this._window);

  final GraphicsWindow _window;

  final _prevDown = <Key, bool>{};

  /// [key] hozir bosilgan turganmi.
  bool keyDown(Key key) {
    if (!_window.isFocused) return false;
    return _window.isKeyDown(_vk(key));
  }

  /// [key] aynan shu kadrda bosilganmi (oldingi kadrda emas edi).
  bool keyPressed(Key key) {
    if (!_window.isFocused) return false;
    final now = _window.isKeyDown(_vk(key));
    final prev = _prevDown[key] ?? false;
    return now && !prev;
  }

  /// Oldingi kadr holatini yangilaydi. Har kadr oxirida bir marta chaqiring.
  void update() {
    for (final key in Key.values) {
      _prevDown[key] = _window.isFocused && _window.isKeyDown(_vk(key));
    }
  }

  /// Sichqoncha pozitsiyasini oyna koordinatida qaytaradi.
  /// Oyna fokusda bo'lmasa `null` qaytaradi.
  ({int x, int y})? mousePosition() {
    if (!_window.isFocused) return null;
    final point = calloc<win32.POINT>();
    try {
      win32.GetCursorPos(point);
      final hwnd = win32.GetForegroundWindow();
      win32.ScreenToClient(hwnd, point);
      return (x: point.ref.x, y: point.ref.y);
    } finally {
      calloc.free(point);
    }
  }

  /// Win32 virtual key kodi.
  static int _vk(Key key) => switch (key) {
    Key.a => win32.VK_A,
    Key.b => win32.VK_B,
    Key.c => win32.VK_C,
    Key.d => win32.VK_D,
    Key.e => win32.VK_E,
    Key.f => win32.VK_F,
    Key.g => win32.VK_G,
    Key.h => win32.VK_H,
    Key.i => win32.VK_I,
    Key.j => win32.VK_J,
    Key.k => win32.VK_K,
    Key.l => win32.VK_L,
    Key.m => win32.VK_M,
    Key.n => win32.VK_N,
    Key.o => win32.VK_O,
    Key.p => win32.VK_P,
    Key.q => win32.VK_Q,
    Key.r => win32.VK_R,
    Key.s => win32.VK_S,
    Key.t => win32.VK_T,
    Key.u => win32.VK_U,
    Key.v => win32.VK_V,
    Key.w => win32.VK_W,
    Key.x => win32.VK_X,
    Key.y => win32.VK_Y,
    Key.z => win32.VK_Z,
    Key.n0 => win32.VK_0,
    Key.n1 => win32.VK_1,
    Key.n2 => win32.VK_2,
    Key.n3 => win32.VK_3,
    Key.n4 => win32.VK_4,
    Key.n5 => win32.VK_5,
    Key.n6 => win32.VK_6,
    Key.n7 => win32.VK_7,
    Key.n8 => win32.VK_8,
    Key.n9 => win32.VK_9,
    Key.space => win32.VK_SPACE,
    Key.shift => win32.VK_SHIFT,
    Key.ctrl => win32.VK_CONTROL,
    Key.alt => win32.VK_MENU,
    Key.escape => win32.VK_ESCAPE,
    Key.tab => win32.VK_TAB,
    Key.enter => win32.VK_RETURN,
    Key.backspace => win32.VK_BACK,
    Key.delete => win32.VK_DELETE,
    Key.arrowUp => win32.VK_UP,
    Key.arrowDown => win32.VK_DOWN,
    Key.arrowLeft => win32.VK_LEFT,
    Key.arrowRight => win32.VK_RIGHT,
    Key.f1 => win32.VK_F1,
    Key.f2 => win32.VK_F2,
    Key.f3 => win32.VK_F3,
    Key.f4 => win32.VK_F4,
    Key.f5 => win32.VK_F5,
    Key.f6 => win32.VK_F6,
    Key.f7 => win32.VK_F7,
    Key.f8 => win32.VK_F8,
    Key.f9 => win32.VK_F9,
    Key.f10 => win32.VK_F10,
    Key.f11 => win32.VK_F11,
    Key.f12 => win32.VK_F12,
    Key.mouseLeft => win32.VK_LBUTTON,
    Key.mouseRight => win32.VK_RBUTTON,
    Key.mouseMiddle => win32.VK_MBUTTON,
  };
}
