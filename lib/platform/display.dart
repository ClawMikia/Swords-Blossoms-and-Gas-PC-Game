import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../app.dart';

// Windows window control through user32 (no extra packages): fullscreen / windowed with a chosen size, and keeping the
// mouse inside the game window on multi-monitor setups. Everything is a harmless no-op on other platforms.

typedef _I_I = Int32 Function(IntPtr);
typedef _I_I_D = int Function(int);
typedef _I_IP = Int32 Function(IntPtr, Pointer<Int32>);
typedef _I_IP_D = int Function(int, Pointer<Int32>);
typedef _I_P = Int32 Function(Pointer<Int32>);
typedef _I_P_D = int Function(Pointer<Int32>);

class _Win {
  static final DynamicLibrary _u = DynamicLibrary.open('user32.dll');
  static final DynamicLibrary _k = DynamicLibrary.open('kernel32.dll');
  static final int Function() getActiveWindow = _u.lookupFunction<IntPtr Function(), int Function()>('GetActiveWindow');
  static final int Function() getForegroundWindow = _u.lookupFunction<IntPtr Function(), int Function()>('GetForegroundWindow');
  static final _I_IP_D getWindowRect = _u.lookupFunction<_I_IP, _I_IP_D>('GetWindowRect');
  static final _I_IP_D getClientRect = _u.lookupFunction<_I_IP, _I_IP_D>('GetClientRect');
  static final _I_IP_D clientToScreen = _u.lookupFunction<_I_IP, _I_IP_D>('ClientToScreen');
  static final _I_P_D clipCursor = _u.lookupFunction<_I_P, _I_P_D>('ClipCursor');
  static final _I_P_D getCursorPos = _u.lookupFunction<_I_P, _I_P_D>('GetCursorPos');
  static final _I_I_D getSystemMetrics = _u.lookupFunction<_I_I, _I_I_D>('GetSystemMetrics');
  static final _I_I_D isIconic = _u.lookupFunction<_I_I, _I_I_D>('IsIconic');
  static final _I_I_D isZoomed = _u.lookupFunction<_I_I, _I_I_D>('IsZoomed');
  static final int Function(int, int) showWindow = _u.lookupFunction<Int32 Function(IntPtr, Int32), int Function(int, int)>('ShowWindow');
  static final int Function(int, int) monitorFromWindow = _u.lookupFunction<IntPtr Function(IntPtr, Uint32), int Function(int, int)>('MonitorFromWindow');
  static final _I_IP_D getMonitorInfo = _u.lookupFunction<_I_IP, _I_IP_D>('GetMonitorInfoW');
  static final int Function(int, int) getWindowLongPtr = _u.lookupFunction<IntPtr Function(IntPtr, Int32), int Function(int, int)>('GetWindowLongPtrW');
  static final int Function(int, int, int) setWindowLongPtr = _u.lookupFunction<IntPtr Function(IntPtr, Int32, IntPtr), int Function(int, int, int)>('SetWindowLongPtrW');
  static final int Function(int, int, int, int, int, int, int) setWindowPos =
      _u.lookupFunction<Int32 Function(IntPtr, IntPtr, Int32, Int32, Int32, Int32, Uint32), int Function(int, int, int, int, int, int, int)>('SetWindowPos');
  static final int Function(Pointer<Int32>, int, int, int) adjustWindowRectEx =
      _u.lookupFunction<Int32 Function(Pointer<Int32>, Uint32, Int32, Uint32), int Function(Pointer<Int32>, int, int, int)>('AdjustWindowRectEx');
  static final Pointer<Int32> Function(int, int) localAlloc = _k.lookupFunction<Pointer<Int32> Function(Uint32, IntPtr), Pointer<Int32> Function(int, int)>('LocalAlloc');

  static Pointer<Int32>? _buf;
  static Int32List get v {
    _buf ??= localAlloc(0x40, 128); // LPTR: zero-initialised, never freed (lives as long as the process)
    return _buf!.asTypedList(32);
  }

  static Pointer<Int32> get ptr => (_buf ??= localAlloc(0x40, 128));

  static int hwnd() {
    final a = getActiveWindow();
    return a != 0 ? a : 0;
  }
}

class Display {
  static const List<(int, int)> resolutions = [(1280, 720), (1366, 768), (1600, 900), (1920, 1080), (2560, 1440), (3840, 2160)];
  static bool get supported => Platform.isWindows;

  static bool _fs = false;
  static int _savedStyle = 0;
  static Timer? _lockTimer;
  static bool _released = true;

  static bool get fullscreen => _fs;

  // GetWindowLongPtr / SetWindowPos constants
  static const int _gwlStyle = -16, _wsOverlapped = 0x00CF0000, _swFrame = 0x0020, _swNoZ = 0x0004, _swShow = 0x0040, _swRestore = 9;

  /// Applies the saved window state once the window exists, installs F11 and starts the mouse lock.
  static Future<void> init() async {
    if (!supported) return;
    HardwareKeyboard.instance.addHandler((e) {
      if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.f11) {
        toggleFullscreen();
        return true;
      }
      return false;
    });
    try {
      for (var i = 0; i < 24; i++) {
        if (_Win.hwnd() != 0) break;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      final s = App.save;
      if (s.fullscreen) {
        setFullscreen(true);
      } else if (s.resW > 0) {
        setWindowed(s.resW, s.resH);
      }
    } catch (_) {}
    _lockTimer ??= Timer.periodic(const Duration(milliseconds: 150), (_) => _lockTick());
  }

  static List<int> _monitor(int h, {required bool work}) {
    final mon = _Win.monitorFromWindow(h, 2);
    final v = _Win.v;
    v[0] = 40;
    _Win.getMonitorInfo(mon, _Win.ptr);
    return work ? [v[5], v[6], v[7], v[8]] : [v[1], v[2], v[3], v[4]];
  }

  /// Window sizes that fit the current monitor.
  static List<(int, int)> availableResolutions() {
    if (!supported) return const [];
    try {
      final h = _Win.hwnd();
      if (h == 0) return resolutions;
      final w = _monitor(h, work: true);
      final aw = w[2] - w[0], ah = w[3] - w[1];
      return [for (final r in resolutions) if (r.$1 <= aw && r.$2 <= ah - 40) r];
    } catch (_) {
      return resolutions;
    }
  }

  static void toggleFullscreen() {
    final s = App.save;
    setFullscreen(!_fs);
    s.fullscreen = _fs;
    if (!_fs && s.resW > 0) setWindowed(s.resW, s.resH);
    App.persist();
  }

  static void setFullscreen(bool on) {
    if (!supported) return;
    try {
      final h = _Win.hwnd();
      if (h == 0) return;
      if (on) {
        if (!_fs) _savedStyle = _Win.getWindowLongPtr(h, _gwlStyle);
        if (_Win.isZoomed(h) != 0) _Win.showWindow(h, _swRestore);
        final style = (_fs ? _Win.getWindowLongPtr(h, _gwlStyle) : _savedStyle) & ~_wsOverlapped;
        _Win.setWindowLongPtr(h, _gwlStyle, style);
        final m = _monitor(h, work: false);
        _Win.setWindowPos(h, 0, m[0], m[1], m[2] - m[0], m[3] - m[1], _swFrame | _swNoZ | _swShow);
        _fs = true;
      } else if (_fs) {
        final style = _savedStyle != 0 ? _savedStyle : (_Win.getWindowLongPtr(h, _gwlStyle) | _wsOverlapped);
        _Win.setWindowLongPtr(h, _gwlStyle, style | _wsOverlapped);
        _fs = false;
        _Win.setWindowPos(h, 0, 0, 0, 0, 0, 0x0001 | _swNoZ | _swFrame | _swShow); // SWP_NOSIZE only: styles back, size set next
      }
    } catch (_) {}
  }

  /// Windowed mode with a client area of w x h pixels, centred on the monitor.
  static void setWindowed(int cw, int ch) {
    if (!supported) return;
    try {
      final h = _Win.hwnd();
      if (h == 0) return;
      if (_fs) setFullscreen(false);
      if (_Win.isZoomed(h) != 0) _Win.showWindow(h, _swRestore);
      final style = _Win.getWindowLongPtr(h, _gwlStyle) | _wsOverlapped;
      _Win.setWindowLongPtr(h, _gwlStyle, style);
      final v = _Win.v;
      v[0] = 0;
      v[1] = 0;
      v[2] = cw;
      v[3] = ch;
      _Win.adjustWindowRectEx(_Win.ptr, style, 0, _Win.getWindowLongPtr(h, -20));
      var ow = v[2] - v[0], oh = v[3] - v[1];
      final wa = _monitor(h, work: true);
      final aw = wa[2] - wa[0], ah = wa[3] - wa[1];
      if (ow > aw) ow = aw;
      if (oh > ah) oh = ah;
      _Win.setWindowPos(h, 0, wa[0] + (aw - ow) ~/ 2, wa[1] + (ah - oh) ~/ 2, ow, oh, _swFrame | _swNoZ | _swShow);
    } catch (_) {}
  }

  static void chooseResolution(int w, int h) {
    final s = App.save;
    s.resW = w;
    s.resH = h;
    s.fullscreen = false;
    setWindowed(w, h);
    App.persist();
  }

  // ───────────── mouse stays inside the window (only with 2+ monitors) ─────────────
  static void _release() {
    if (_released) return;
    _released = true;
    try {
      _Win.clipCursor(nullptr);
    } catch (_) {}
  }

  static void _lockTick() {
    try {
      if (!App.save.lockCursor || _Win.getSystemMetrics(80) < 2) {
        _release();
        return;
      }
      final h = _Win.getActiveWindow();
      if (h == 0 || h != _Win.getForegroundWindow() || _Win.isIconic(h) != 0) {
        _release();
        return;
      }
      final v = _Win.v;
      _Win.getCursorPos(_Win.ptr);
      final cx = v[0], cy = v[1];
      // the title bar and borders stay reachable so the window can be moved, resized and closed
      _Win.getClientRect(h, _Win.ptr);
      final cw = v[2], chh = v[3];
      v[0] = 0;
      v[1] = 0;
      _Win.clientToScreen(h, _Win.ptr);
      final left = v[0], top = v[1];
      final inClient = cx >= left && cx < left + cw && cy >= top && cy < top + chh;
      _Win.getWindowRect(h, _Win.ptr);
      final wl = v[0], wt = v[1], wr = v[2], wb = v[3];
      final inWindow = cx >= wl && cx < wr && cy >= wt && cy < wb;
      if (inWindow && !inClient) {
        _release();
        return;
      }
      v[0] = wl;
      v[1] = wt;
      v[2] = wr;
      v[3] = wb;
      _Win.clipCursor(_Win.ptr);
      _released = false;
    } catch (_) {}
  }
}
