import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The reader viewport's scale and translation: a point p on the screen shows
/// the content's (p − t) / s. The content always fills the viewport.
class ZoomController extends ChangeNotifier {
  static const maxScale = 5.0;

  double _s = 1, _tx = 0, _ty = 0;
  double get scale => _s;
  double get tx => _tx;
  double get ty => _ty;
  bool get isZoomed => _s > 1.001;

  /// [isZoomed], heard only when it changes.
  final ValueNotifier<bool> zoomed = ValueNotifier(false);

  /// Two fingers are down (or one is left of them): nothing else may move.
  bool pinching = false;

  Size viewport = Size.zero;

  /// Set by [ZoomViewport], to animate.
  void Function(double s, double tx, double ty)? _animator;

  Matrix4 get matrix => Matrix4.identity()
    ..translateByDouble(_tx, _ty, 0, 1)
    ..scaleByDouble(_s, _s, 1, 1);

  void setRaw(double s, double tx, double ty) {
    final ns = s.clamp(1.0, maxScale);
    final x = tx.clamp(viewport.width * (1 - ns), 0.0);
    final y = ty.clamp(viewport.height * (1 - ns), 0.0);
    if (ns == _s && x == _tx && y == _ty) return;
    _s = ns;
    _tx = x;
    _ty = y;
    zoomed.value = isZoomed;
    notifyListeners();
  }

  /// Zoomed by [factor], what's under [focal] staying there.
  void zoomAt(Offset focal, double factor) {
    final (s, x, y) = _about(focal, factor);
    setRaw(s, x, y);
  }

  (double, double, double) _about(Offset focal, double factor) {
    final s = (_s * factor).clamp(1.0, maxScale), k = s / _s;
    return (s, focal.dx - (focal.dx - _tx) * k, focal.dy - (focal.dy - _ty) * k);
  }

  /// Moves the page; returns what it couldn't, being at its edge.
  Offset panBy(Offset by) {
    final x = _tx, y = _ty;
    setRaw(_s, x + by.dx, y + by.dy);
    return by - Offset(_tx - x, _ty - y);
  }

  /// A step from the keyboard, about the middle.
  void step(double factor) {
    final (s, x, y) = _about(viewport.center(Offset.zero), factor);
    _go(s < 1.05 ? 1 : s, x, y);
  }

  void reset({bool animate = true}) => animate ? _go(1, 0, 0) : setRaw(1, 0, 0);

  void _go(double s, double x, double y) => (_animator ?? setRaw)(s, x, y);
}

/// Whether Ctrl (⌘) is held: the wheel zooms then.
bool get zoomKeyHeld =>
    HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;

/// Shows [child] through [controller], and turns fingers, wheel and trackpad
/// into zoom:
///
/// * two fingers pinch, from the moment the second is down, whatever the first
///   was doing ([onPinch] stops a swipe under way);
/// * a trackpad's pinch, or Ctrl (⌘) and the wheel, zooms about the pointer;
/// * zoomed, one finger, a mouse drag, the wheel or two trackpad fingers move
///   the page. What it can't move goes to [onBeyond], and a push past the edge
///   to [onPush].
///
/// It listens to raw pointers, so it never waits on another gesture. The lists
/// beneath keep still by themselves: see `ReaderPhysics`.
class ZoomViewport extends StatefulWidget {
  const ZoomViewport({
    super.key,
    required this.controller,
    required this.onPinch,
    required this.onBeyond,
    required this.onPush,
    required this.onTap,
    required this.child,
  });

  final ZoomController controller;
  final VoidCallback onPinch;

  /// The page is at its edge and was moved [by] further; returns what's left.
  final Offset Function(Offset by) onBeyond;

  /// Let go after pushing this far past the edge.
  final void Function(Offset by) onPush;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<ZoomViewport> createState() => _ZoomViewportState();
}

class _ZoomViewportState extends State<ZoomViewport> with TickerProviderStateMixin {
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220))
        ..addListener(_animate);
  late final Ticker _glide = createTicker(_gliding);
  late (double, double, double) _from, _to;

  final _fingers = <int, Offset>{};
  VelocityTracker? _speed;
  Offset _down = Offset.zero, _push = Offset.zero, _velocity = Offset.zero;
  Duration _last = Duration.zero;
  bool _moving = false, _wasPinch = false;

  /// This touch did something: lifting it isn't a tap.
  bool _used = false;

  ZoomController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c._animator = _animateTo;
  }

  @override
  void dispose() {
    _c._animator = null;
    _anim.dispose();
    _glide.dispose();
    super.dispose();
  }

  void _animateTo(double s, double x, double y) {
    _stop();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return _c.setRaw(s, x, y);
    _from = (_c.scale, _c.tx, _c.ty);
    _to = (s, x, y);
    _anim.forward(from: 0);
  }

  void _animate() {
    final t = Curves.easeOutCubic.transform(_anim.value);
    double at(double a, double b) => a + (b - a) * t;
    _c.setRaw(at(_from.$1, _to.$1), at(_from.$2, _to.$2), at(_from.$3, _to.$3));
  }

  void _stop() {
    _anim.stop();
    _glide.stop();
  }

  // ── fingers, and a mouse on a zoomed page ──────────────────────────────────

  void _onDown(PointerDownEvent e) {
    final mouse = e.kind == PointerDeviceKind.mouse;
    if (_fingers.isEmpty) {
      _used = _glide.isActive;
      _moving = _wasPinch = false;
      _push = Offset.zero;
      _down = e.localPosition;
    }
    if (mouse && (e.buttons != kPrimaryButton || !_c.isZoomed)) return;
    _stop();
    _fingers[e.pointer] = e.localPosition;
    _speed = VelocityTracker.withKind(e.kind);
    if (_fingers.length == 2) {
      _used = _wasPinch = _c.pinching = true;
      widget.onPinch();
    }
  }

  (Offset, double) _spread() {
    final [a, b, ...] = _fingers.values.toList();
    return ((a + b) / 2, math.max((a - b).distance, 20));
  }

  void _onMove(PointerMoveEvent e) {
    final was = _fingers[e.pointer];
    if (was == null) return;
    if (_fingers.length >= 2) {
      final (m0, d0) = _spread();
      _fingers[e.pointer] = e.localPosition;
      final (m1, d1) = _spread();
      _c.zoomAt(m0, d1 / d0);
      _c.panBy(m1 - m0);
      return;
    }
    _fingers[e.pointer] = e.localPosition;
    if (!_c.isZoomed) return;
    if (!_moving) {
      if ((e.localPosition - _down).distance < 6 && !_wasPinch) return;
      _moving = _used = true;
    }
    _speed?.addPosition(e.timeStamp, e.localPosition);
    _move(e.localPosition - was);
  }

  void _move(Offset by) {
    var left = _c.panBy(by);
    if (left != Offset.zero) left = widget.onBeyond(left);
    // (Turning back takes back the push.)
    if (left.dx * _push.dx < 0) _push = Offset(0, _push.dy);
    if (left.dy * _push.dy < 0) _push = Offset(_push.dx, 0);
    _push += left;
  }

  void _onUp(PointerEvent e) {
    if (_fingers.remove(e.pointer) == null || _fingers.isNotEmpty) {
      if (_fingers.isNotEmpty) _speed = VelocityTracker.withKind(e.kind);
      return;
    }
    _c.pinching = false;
    // As good as its own size is its own size.
    if (_c.scale < 1.06) {
      if (_c.isZoomed) _c.reset();
      return;
    }
    if (!_moving || e is PointerCancelEvent) return;
    if (_push.distance > 56) return widget.onPush(_push);
    _velocity = _speed?.getVelocity().pixelsPerSecond ?? Offset.zero;
    if (_velocity.distance > 120) {
      _last = Duration.zero;
      _glide.start();
    }
  }

  /// Let go of while moving, the page slows to a stop.
  void _gliding(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    final by = _velocity * dt;
    var left = _c.panBy(by);
    if (left != Offset.zero) left = widget.onBeyond(left);
    _velocity = Offset(left.dx != 0 ? 0 : _velocity.dx, left.dy != 0 ? 0 : _velocity.dy) *
        math.exp(-dt / 0.26);
    if (_velocity.distance < 20) _glide.stop();
  }

  // ── the wheel, and a trackpad ──────────────────────────────────────────────

  Duration _wheelAt = Duration.zero;

  void _onSignal(PointerSignalEvent e) {
    final zooms = e is PointerScaleEvent || e is PointerScrollEvent && zoomKeyHeld;
    if (!zooms && !(e is PointerScrollEvent && _c.isZoomed)) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (_) {
      _stop();
      if (e is PointerScaleEvent) return _c.zoomAt(e.localPosition, e.scale);
      var d = (e as PointerScrollEvent).scrollDelta;
      if (zoomKeyHeld) {
        _c.zoomAt(e.localPosition, math.exp(-d.dy.clamp(-60, 60) / 160));
        if (_c.scale < 1.03) _c.setRaw(1, 0, 0);
        return;
      }
      if (HardwareKeyboard.instance.isShiftPressed && d.dx == 0) d = Offset(d.dy, 0);
      if (e.timeStamp - _wheelAt > const Duration(milliseconds: 250)) _push = Offset.zero;
      _wheelAt = e.timeStamp;
      final before = _push.distance;
      _move(-d);
      if (before < 240 && _push.distance >= 240) widget.onPush(_push);
    });
  }

  double _padScale = 1;
  bool _padPinch = false;

  void _padStart(PointerPanZoomStartEvent e) {
    _stop();
    _padScale = 1;
    _padPinch = false;
    _push = Offset.zero;
    _speed = VelocityTracker.withKind(PointerDeviceKind.trackpad);
  }

  void _padUpdate(PointerPanZoomUpdateEvent e) {
    if (zoomKeyHeld) return _c.zoomAt(e.localPosition, math.exp(e.localPanDelta.dy / 150));
    if (!_padPinch && (e.scale - 1).abs() > 0.03) {
      _padPinch = _c.pinching = true;
      widget.onPinch();
    }
    if (_padPinch) {
      _c.zoomAt(e.localPosition, e.scale / _padScale);
      _padScale = e.scale;
    }
    if (_c.isZoomed) {
      _speed?.addPosition(e.timeStamp, e.localPan);
      _move(e.localPanDelta);
    }
  }

  void _padEnd(PointerPanZoomEndEvent e) {
    _c.pinching = false;
    if (!_c.isZoomed) return;
    if (_c.scale < 1.06) return _c.reset();
    if (_padPinch) return;
    if (_push.distance > 90) return widget.onPush(_push);
    _velocity = _speed?.getVelocity().pixelsPerSecond ?? Offset.zero;
    if (_velocity.distance > 120) {
      _last = Duration.zero;
      _glide.start();
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        if (_c.viewport != box.biggest) {
          _c.viewport = box.biggest;
          if (_c.isZoomed) {
            // (Turned, or resized: kept to the new edges.)
            SchedulerBinding.instance.addPostFrameCallback((_) => _c.panBy(Offset.zero));
          }
        }
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: _onUp,
          onPointerCancel: _onUp,
          onPointerSignal: _onSignal,
          onPointerPanZoomStart: _padStart,
          onPointerPanZoomUpdate: _padUpdate,
          onPointerPanZoomEnd: _padEnd,
          child: ValueListenableBuilder(
            valueListenable: _c.zoomed,
            builder: (context, zoomed, child) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _used ? null : widget.onTap(),
              // (Only then: a tap would have to wait for a second one.)
              onDoubleTap: zoomed ? () => _c.reset() : null,
              child: child,
            ),
            child: ClipRect(
              child: ListenableBuilder(
                listenable: _c,
                // The pages are drawn again at each size, so they stay sharp.
                builder: (_, child) => Transform(transform: _c.matrix, child: child),
                child: widget.child,
              ),
            ),
          ),
        );
      });
}

/// What the lists beneath a [ZoomViewport] ask before they move. One object for
/// the reader's whole life: a list whose physics is exchanged jumps.
class ReaderGate {
  ReaderGate(this.zoom);
  final ZoomController zoom;

  /// Pages come to rest one at a time.
  bool snap = true;

  /// A wheel's or trackpad's scroll is under way: no snapping between its steps.
  bool wheeling = false;

  /// It has turned the page: the rest of it is ignored.
  bool turned = false;

  bool get closed => zoom.isZoomed || zoom.pinching || zoomKeyHeld;
}

/// Scrolls and snaps as a page view does, and keeps still while [gate] is
/// closed.
class ReaderPhysics extends ScrollPhysics {
  const ReaderPhysics(this.gate, {this.pages = true, super.parent});
  final ReaderGate gate;

  /// Of the pages; or of a tall page's own scroll.
  final bool pages;

  @override
  ReaderPhysics applyTo(ScrollPhysics? ancestor) =>
      ReaderPhysics(gate, pages: pages, parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      !gate.closed && !(pages && gate.turned) && super.shouldAcceptUserOffset(position);

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      gate.closed ? 0 : super.applyPhysicsToUserOffset(position, offset);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final v = gate.closed ? 0.0 : velocity;
    if (pages && gate.snap) {
      if (gate.wheeling && v == 0 && !position.outOfRange) return null;
      return PageScrollPhysics(parent: parent).createBallisticSimulation(position, v);
    }
    return super.createBallisticSimulation(position, v);
  }
}
