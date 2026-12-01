import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Zoom state for the whole reader viewport: scale [s] and translation
/// ([tx], [ty]) so a point p on screen shows content point (p − t) / s.
///
/// Translation is always clamped so the content fills the viewport.
class ZoomController extends ChangeNotifier {
  static const minScale = 1.0;
  static const maxScale = 5.0;

  double _s = 1, _tx = 0, _ty = 0;
  double get scale => _s;
  double get tx => _tx;
  double get ty => _ty;
  bool get isZoomed => _s > 1.001;

  Size viewport = Size.zero;

  /// Set by [ZoomViewport] to animate programmatic changes.
  void Function(double s, double tx, double ty)? _animator;

  Matrix4 get matrix => Matrix4.identity()
    ..translateByDouble(_tx, _ty, 0, 1)
    ..scaleByDouble(_s, _s, 1, 1);

  /// Applies a state directly (used by gestures and by the animator).
  void setRaw(double s, double tx, double ty) {
    final ns = s.clamp(minScale, maxScale);
    final w = viewport.width, h = viewport.height;
    final ntx = w <= 0 ? 0.0 : tx.clamp(w * (1 - ns), 0.0);
    final nty = h <= 0 ? 0.0 : ty.clamp(h * (1 - ns), 0.0);
    if (ns == _s && ntx == _tx && nty == _ty) return;
    _s = ns;
    _tx = ntx;
    _ty = nty;
    notifyListeners();
  }

  /// Target state for scaling by [factor] while keeping [focal] (viewport
  /// coordinates) over the same content point.
  (double, double, double) _scaledAbout(Offset focal, double newScale) {
    final ns = newScale.clamp(minScale, maxScale);
    final k = ns / _s;
    return (ns, focal.dx - (focal.dx - _tx) * k, focal.dy - (focal.dy - _ty) * k);
  }

  void zoomAt(Offset focal, double factor) {
    final (s, x, y) = _scaledAbout(focal, _s * factor);
    setRaw(s, x, y);
  }

  void zoomTo(Offset focal, double scale) {
    final (s, x, y) = _scaledAbout(focal, scale);
    setRaw(s, x, y);
  }

  void panBy(Offset delta) => setRaw(_s, _tx + delta.dx, _ty + delta.dy);

  /// Keyboard-style zoom step around the viewport centre, animated.
  void step(double factor) {
    final (s, x, y) = _scaledAbout(viewport.center(Offset.zero), _s * factor);
    _animateOrSet(s, x, y);
  }

  void reset({bool animate = true}) =>
      animate ? _animateOrSet(1, 0, 0) : setRaw(1, 0, 0);

  void _animateOrSet(double s, double x, double y) {
    final a = _animator;
    a != null ? a(s, x, y) : setRaw(s, x, y);
  }
}

/// Wraps the reader view: scales/translates it by [controller] and turns
/// input into zoom and pan.
///
/// * Ctrl/⌘ + mouse wheel, web pinch ([PointerScaleEvent]) and native
///   trackpad pinch ([PointerPanZoomUpdateEvent.scale]) zoom about the
///   pointer, at any time.
/// * While zoomed: wheel and two-finger trackpad pan; Shift + wheel pans
///   sideways; mouse drag and touch pinch/pan via a scale gesture;
///   double-tap resets.
///
/// The page list beneath must not scroll while a modifier is held or while
/// zoomed — the reader switches its physics off in those cases.
class ZoomViewport extends StatefulWidget {
  const ZoomViewport({
    super.key,
    required this.controller,
    required this.zoomMode,
    required this.onExit,
    required this.child,
  });

  final ZoomController controller;

  /// Reader zoom mode: enables pan/pinch gestures and double-tap.
  final bool zoomMode;
  final VoidCallback onExit;
  final Widget child;

  static bool get modifierHeld =>
      HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.isMetaPressed;

  @override
  State<ZoomViewport> createState() => _ZoomViewportState();
}

class _ZoomViewportState extends State<ZoomViewport> with SingleTickerProviderStateMixin {
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
        ..addListener(_tick);
  (double, double, double)? _from, _to;

  double _gestureStartScale = 1;
  double _panZoomLastScale = 1;
  bool _pinching = false;

  ZoomController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c._animator = _animateTo;
  }

  @override
  void didUpdateWidget(ZoomViewport old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller._animator = null;
      _c._animator = _animateTo;
    }
  }

  @override
  void dispose() {
    if (_c._animator == _animateTo) _c._animator = null;
    _anim.dispose();
    super.dispose();
  }

  void _animateTo(double s, double x, double y) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _c.setRaw(s, x, y);
      return;
    }
    _from = (_c.scale, _c.tx, _c.ty);
    _to = (s, x, y);
    _anim.forward(from: 0);
  }

  void _tick() {
    final f = _from, t = _to;
    if (f == null || t == null) return;
    final v = Curves.easeOutCubic.transform(_anim.value);
    double lerp(double a, double b) => a + (b - a) * v;
    _c.setRaw(lerp(f.$1, t.$1), lerp(f.$2, t.$2), lerp(f.$3, t.$3));
  }

  void _stopAnim() {
    if (_anim.isAnimating) _anim.stop();
  }

  // ── Pointer signals (mouse wheel, web pinch) ───────────────────────────────
  void _onSignal(PointerSignalEvent e) {
    final resolver = GestureBinding.instance.pointerSignalResolver;
    if (e is PointerScaleEvent) {
      resolver.register(e, (_) {
        _stopAnim();
        _c.zoomAt(e.localPosition, e.scale);
      });
    } else if (e is PointerScrollEvent) {
      if (ZoomViewport.modifierHeld) {
        if (e.scrollDelta.dy == 0) return;
        resolver.register(e, (_) {
          _stopAnim();
          _c.zoomAt(e.localPosition, math.exp(-e.scrollDelta.dy / 200));
        });
      } else if (_c.isZoomed) {
        resolver.register(e, (_) {
          _stopAnim();
          var d = e.scrollDelta;
          final shift = HardwareKeyboard.instance.isShiftPressed;
          if (shift && e.kind == PointerDeviceKind.mouse) d = Offset(d.dy, d.dx);
          _c.panBy(-d);
        });
      }
    }
  }

  // ── Native trackpad pinch / two-finger pan ─────────────────────────────────
  void _onPanZoomStart(PointerPanZoomStartEvent e) {
    _panZoomLastScale = 1;
    _pinching = false;
  }

  void _onPanZoomUpdate(PointerPanZoomUpdateEvent e) {
    if (!_pinching && (e.scale - 1).abs() > 0.02) _pinching = true;
    if (_pinching) {
      _stopAnim();
      _c.zoomAt(e.localPosition, e.scale / _panZoomLastScale);
      _panZoomLastScale = e.scale;
    } else if (_c.isZoomed) {
      _c.panBy(e.localPanDelta);
    }
  }

  // ── Touch pinch / mouse drag (zoom mode only) ─────────────────────────────
  void _onScaleStart(ScaleStartDetails d) {
    _stopAnim();
    _gestureStartScale = _c.scale;
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount >= 2) {
      _c.zoomTo(d.localFocalPoint, _gestureStartScale * d.scale);
    }
    _c.panBy(d.focalPointDelta);
  }

  @override
  Widget build(BuildContext context) {
    final transformed = ClipRect(
      child: ListenableBuilder(
        listenable: _c,
        // No filterQuality: the pages are re-drawn at the new scale from the
        // atlas, so zoomed text stays sharp instead of scaling a bitmap.
        builder: (_, child) => Transform(transform: _c.matrix, child: child),
        child: widget.child,
      ),
    );

    return LayoutBuilder(builder: (context, constraints) {
      _c.viewport = constraints.biggest;
      return Listener(
        onPointerSignal: _onSignal,
        onPointerPanZoomStart: _onPanZoomStart,
        onPointerPanZoomUpdate: _onPanZoomUpdate,
        child: widget.zoomMode
            ? GestureDetector(
                // Trackpads are handled by the raw listener above.
                supportedDevices: const {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.stylus,
                  PointerDeviceKind.invertedStylus,
                },
                onScaleStart: _onScaleStart,
                onScaleUpdate: _onScaleUpdate,
                onDoubleTap: widget.onExit,
                child: transformed,
              )
            : transformed,
      );
    });
  }
}
