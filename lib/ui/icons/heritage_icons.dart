import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The app's own icon set, drawn as paths on a 24-unit grid with a shared
/// 1.75 stroke and rounded joins. Accents borrow from Hausa/Arewa
/// ornament: the eight-point star (tambari), the interlaced knot (dagi) and
/// the adire zigzag. No packages, crisp at any size, tinted by IconTheme.
enum HIcons {
  search,
  pages,
  surahs,
  verses,
  juz,
  bookmark,
  bookmarkFilled,
  bookmarkAdd,
  bookmarkRemove,
  sun,
  moon,
  oled,
  system,
  palette,
  lamp,
  language,
  vertical,
  horizontal,
  scrollMode,
  swipeMode,
  dualPage,
  zoomIn,
  zoomOut,
  pageLayout,
  info,
  back,
  close,
  check,
  chevronUp,
  chevronDown,
  chevronLeft,
  chevronRight,
  searchOff,
  warning,
  star,
  knot,
  book,
  code,
  keyboard,
  plus,
  undo,
}

/// Draws an [HIcons] glyph. Colour and size default to the ambient
/// [IconTheme], like [Icon].
class HIcon extends StatelessWidget {
  const HIcon(this.icon, {super.key, this.size, this.color, this.semanticLabel});

  final HIcons icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final c = color ?? theme.color ?? const Color(0xFF000000);
    final mirror = icon == HIcons.back &&
        Directionality.maybeOf(context) == TextDirection.rtl;
    Widget w = CustomPaint(
      size: Size.square(s),
      painter: HIconPainter(icon, c),
    );
    if (mirror) {
      w = Transform.flip(flipX: true, child: w);
    }
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel == null,
      child: SizedBox.square(dimension: s, child: w),
    );
  }
}

class HIconPainter extends CustomPainter {
  HIconPainter(this.icon, this.color);
  final HIcons icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    _draw(icon, canvas, stroke, fill);
    canvas.restore();
  }

  @override
  bool shouldRepaint(HIconPainter old) => old.icon != icon || old.color != color;
}

// ── Shared motifs ────────────────────────────────────────────────────────────

/// Eight-point star: two squares, one rotated 45°.
// Icons repaint often (rail, lists, toggles); the paths are fixed, so build
// each one once. The star cache is small and bounded.
final _starCache = <(double, double, double), Path>{};

Path starPath(Offset c, double r) {
  final key = (c.dx, c.dy, r);
  final hit = _starCache[key];
  if (hit != null) return hit;
  if (_starCache.length > 64) _starCache.clear();
  return _starCache[key] = _buildStar(c, r);
}

Path _buildStar(Offset c, double r) {
  final p = Path();
  for (var k = 0; k < 16; k++) {
    final a = -math.pi / 2 + k * math.pi / 8;
    final rr = k.isEven ? r : r * 0.76;
    final o = c + Offset(math.cos(a), math.sin(a)) * rr;
    k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

Path _diamond(Offset c, double r) => Path()
  ..moveTo(c.dx, c.dy - r)
  ..lineTo(c.dx + r, c.dy)
  ..lineTo(c.dx, c.dy + r)
  ..lineTo(c.dx - r, c.dy)
  ..close();

void _lines(Canvas c, Paint p, List<double> pts) {
  for (var i = 0; i + 3 < pts.length; i += 4) {
    c.drawLine(Offset(pts[i], pts[i + 1]), Offset(pts[i + 2], pts[i + 3]), p);
  }
}

void _poly(Canvas c, Paint p, List<double> pts, {bool close = false}) {
  final path = Path()..moveTo(pts[0], pts[1]);
  for (var i = 2; i + 1 < pts.length; i += 2) {
    path.lineTo(pts[i], pts[i + 1]);
  }
  if (close) path.close();
  c.drawPath(path, p);
}

Path _ribbon() => _ribbonPath;
final Path _ribbonPath = Path()
  ..moveTo(7, 3.5)
  ..lineTo(17, 3.5)
  ..lineTo(17, 20.5)
  ..lineTo(12, 16.5)
  ..lineTo(7, 20.5)
  ..close();

void _lens(Canvas c, Paint s) {
  c.drawCircle(const Offset(10.5, 10.5), 6.25, s);
  c.drawLine(const Offset(15.2, 15.2), const Offset(20.5, 20.5), s);
}

void _draw(HIcons icon, Canvas c, Paint s, Paint f) {
  switch (icon) {
    case HIcons.search:
      _lens(c, s);
      c.drawPath(_diamond(const Offset(10.5, 10.5), 1.8), f);

    case HIcons.searchOff:
      _lens(c, s);
      c.drawLine(const Offset(3.5, 3.5), const Offset(20.5, 20.5), s);

    case HIcons.zoomIn:
      _lens(c, s);
      _lines(c, s, [10.5, 7.8, 10.5, 13.2, 7.8, 10.5, 13.2, 10.5]);

    case HIcons.zoomOut:
      _lens(c, s);
      _lines(c, s, [7.8, 10.5, 13.2, 10.5]);

    case HIcons.pages:
      c.drawRRect(
          RRect.fromLTRBR(6, 3, 18.5, 20, const Radius.circular(2)), s);
      _poly(c, s, [4, 6, 4, 22, 15, 22]);
      _lines(c, s, [9, 8, 15.5, 8, 9, 11.5, 15.5, 11.5]);
      c.drawPath(_diamond(const Offset(12.25, 16), 1.5), f);

    case HIcons.surahs:
      // A surah cartouche with a small star at its heart.
      _poly(c, s, [2.5, 12, 6, 7.5, 18, 7.5, 21.5, 12, 18, 16.5, 6, 16.5],
          close: true);
      c.drawPath(starPath(const Offset(12, 12), 2.6), f);
      _lines(c, s, [5.5, 12, 7.5, 12, 16.5, 12, 18.5, 12]);

    case HIcons.verses:
      // Ayah marker: eight-point star around a ring.
      c.drawPath(starPath(const Offset(12, 12), 9.5), s);
      c.drawPath(starPath(const Offset(12, 12), 3.6), f);

    case HIcons.juz:
      c.drawCircle(const Offset(12, 12), 8.5, s);
      final wedge = Path()
        ..moveTo(12, 12)
        ..arcTo(Rect.fromCircle(center: const Offset(12, 12), radius: 8.5),
            -math.pi / 2, math.pi / 3, false)
        ..close();
      c.drawPath(wedge, f);
      c.drawCircle(const Offset(12, 12), 1.4, f);

    case HIcons.bookmark:
      c.drawPath(_ribbon(), s);
      c.drawPath(_diamond(const Offset(12, 9), 1.8), f);

    case HIcons.bookmarkFilled:
      c.drawPath(_ribbon(), f);
      c.drawPath(_ribbon(), s);

    case HIcons.bookmarkAdd:
      c.drawPath(_ribbon(), s);
      _lines(c, s, [12, 6.8, 12, 12.2, 9.3, 9.5, 14.7, 9.5]);

    case HIcons.bookmarkRemove:
      c.drawPath(_ribbon(), s);
      _lines(c, s, [9.3, 9.5, 14.7, 9.5]);

    case HIcons.sun:
      c.drawCircle(const Offset(12, 12), 4, s);
      for (var k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        final d = Offset(math.cos(a), math.sin(a));
        c.drawLine(const Offset(12, 12) + d * 6.6,
            const Offset(12, 12) + d * (k.isEven ? 9.6 : 8.4), s);
      }

    case HIcons.moon:
      c.drawPath(_moonPath, s);
      c.drawPath(starPath(const Offset(18.2, 15.6), 2.2), f);

    case HIcons.oled:
      c.drawCircle(const Offset(12, 12), 9.2, s);
      c.drawCircle(const Offset(12, 12), 6, f);

    case HIcons.system:
      c.drawCircle(const Offset(12, 12), 8.5, s);
      final half = Path()
        ..moveTo(12, 3.5)
        ..arcTo(Rect.fromCircle(center: const Offset(12, 12), radius: 8.5),
            -math.pi / 2, -math.pi, false)
        ..close();
      c.drawPath(half, f);

    case HIcons.palette:
      // An ink drop over a little page corner.
      final drop = Path()
        ..moveTo(12, 3)
        ..cubicTo(12, 3, 5.5, 10, 5.5, 14.5)
        ..arcToPoint(const Offset(18.5, 14.5),
            radius: const Radius.circular(6.5), clockwise: false)
        ..cubicTo(18.5, 10, 12, 3, 12, 3)
        ..close();
      c.drawPath(drop, s);
      c.drawPath(_diamond(const Offset(12, 15), 2), f);

    case HIcons.lamp:
      // Fitila oil lamp — for brightness / night reading.
      final flame = Path()
        ..moveTo(12, 2.8)
        ..cubicTo(14.4, 5.6, 14.6, 8, 12, 9.8)
        ..cubicTo(9.4, 8, 9.6, 5.6, 12, 2.8)
        ..close();
      c.drawPath(flame, f);
      final body = Path()
        ..moveTo(4.5, 13)
        ..lineTo(19.5, 13)
        ..cubicTo(19.5, 16.8, 16.2, 18.8, 12, 18.8)
        ..cubicTo(7.8, 18.8, 4.5, 16.8, 4.5, 13)
        ..close();
      c.drawPath(body, s);
      _lines(c, s, [12, 10.8, 12, 13, 8.5, 21.2, 15.5, 21.2]);

    case HIcons.language:
      c.drawCircle(const Offset(12, 12), 9, s);
      c.drawOval(Rect.fromCenter(center: const Offset(12, 12), width: 8, height: 18), s);
      // Adire zigzag for the equator.
      _poly(c, s, [3, 12, 5.25, 10.5, 7.5, 12, 9.75, 10.5, 12, 12, 14.25, 10.5,
          16.5, 12, 18.75, 10.5, 21, 12]);

    case HIcons.vertical:
      _lines(c, s, [12, 3.5, 12, 20.5]);
      _poly(c, s, [8, 7.5, 12, 3.5, 16, 7.5]);
      _poly(c, s, [8, 16.5, 12, 20.5, 16, 16.5]);
      c.drawPath(_diamond(const Offset(12, 12), 2), f);

    case HIcons.horizontal:
      _lines(c, s, [3.5, 12, 20.5, 12]);
      _poly(c, s, [7.5, 8, 3.5, 12, 7.5, 16]);
      _poly(c, s, [16.5, 8, 20.5, 12, 16.5, 16]);
      c.drawPath(_diamond(const Offset(12, 12), 2), f);

    case HIcons.scrollMode:
      c.drawRRect(RRect.fromLTRBR(6, 2, 18, 10.5, const Radius.circular(2)), s);
      c.drawRRect(RRect.fromLTRBR(6, 13.5, 18, 22, const Radius.circular(2)), s);
      _lines(c, s, [9, 6.25, 15, 6.25, 9, 17.75, 15, 17.75]);

    case HIcons.swipeMode:
      _poly(c, s, [6, 3, 14, 3, 18.5, 7.5, 18.5, 21, 6, 21], close: true);
      _poly(c, s, [14, 3, 14, 7.5, 18.5, 7.5]);
      _poly(c, s, [13.5, 12, 10, 14.75, 13.5, 17.5]);

    case HIcons.dualPage:
      _openBook(c, s);

    case HIcons.book:
      _openBook(c, s);
      c.drawPath(starPath(const Offset(12, 3.2), 2.2), f);

    case HIcons.pageLayout:
      c.drawRRect(RRect.fromLTRBR(5, 2.5, 19, 21.5, const Radius.circular(2.2)), s);
      c.drawRRect(RRect.fromLTRBR(9.5, 5, 14.5, 7, const Radius.circular(1)), f);
      final dash = Paint()
        ..color = s.color
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      for (final y in [10.0, 12.6, 15.2]) {
        c.drawLine(Offset(8.5, y), Offset(15.5, y), dash);
      }
      c.drawPath(_diamond(const Offset(12, 18.6), 1.3), f);

    case HIcons.info:
      c.drawPath(starPath(const Offset(12, 12), 9.5), s);
      c.drawCircle(const Offset(12, 8.3), 1.1, f);
      _lines(c, s, [12, 11.2, 12, 16]);

    case HIcons.warning:
      c.drawPath(starPath(const Offset(12, 12), 9.5), s);
      c.drawCircle(const Offset(12, 15.8), 1.1, f);
      _lines(c, s, [12, 7.5, 12, 12.6]);

    case HIcons.back:
      _poly(c, s, [10, 5, 3.5, 12, 10, 19]);
      _lines(c, s, [3.5, 12, 20.5, 12]);

    case HIcons.close:
      _lines(c, s, [6, 6, 18, 18, 18, 6, 6, 18]);

    case HIcons.check:
      _poly(c, s, [4.5, 12.5, 9.5, 17.5, 19.5, 6.5]);

    case HIcons.chevronUp:
      _poly(c, s, [6, 15, 12, 9, 18, 15]);
    case HIcons.chevronDown:
      _poly(c, s, [6, 9, 12, 15, 18, 9]);
    case HIcons.chevronLeft:
      _poly(c, s, [15, 6, 9, 12, 15, 18]);
    case HIcons.chevronRight:
      _poly(c, s, [9, 6, 15, 12, 9, 18]);

    case HIcons.star:
      c.drawPath(starPath(const Offset(12, 12), 10), f);

    case HIcons.knot:
      drawKnot(c, const Offset(12, 12), 9, s);

    case HIcons.keyboard:
      c.drawRRect(RRect.fromLTRBR(2.5, 6, 21.5, 18, const Radius.circular(2.5)), s);
      for (final (x, y) in [(6.5, 10.0), (10.2, 10.0), (13.8, 10.0), (17.5, 10.0)]) {
        c.drawPath(_diamond(Offset(x, y), 1.1), f);
      }
      _lines(c, s, [8, 14.2, 16, 14.2]);

    case HIcons.plus:
      _lines(c, s, [12, 5, 12, 19, 5, 12, 19, 12]);

    case HIcons.undo:
      _poly(c, s, [8.5, 4.5, 4.5, 8.5, 8.5, 12.5]);
      c.drawPath(
          Path()
            ..moveTo(4.5, 8.5)
            ..lineTo(14, 8.5)
            ..arcToPoint(const Offset(14, 19), radius: const Radius.circular(5.25))
            ..lineTo(8, 19),
          s);

    case HIcons.code:
      _poly(c, s, [8, 6.5, 2.75, 12, 8, 17.5]);
      _poly(c, s, [16, 6.5, 21.25, 12, 16, 17.5]);
      c.drawPath(_diamond(const Offset(12, 12), 2.2), f);
  }
}

final Path _moonPath = Path.combine(
  PathOperation.difference,
  Path()..addOval(Rect.fromCircle(center: const Offset(11.5, 12.5), radius: 8)),
  Path()..addOval(Rect.fromCircle(center: const Offset(16, 8.5), radius: 6.5)),
);

void _openBook(Canvas c, Paint s) {
  final p = Path()
    ..moveTo(12, 6.5)
    ..cubicTo(9.5, 5, 6, 4.6, 2.75, 5.2)
    ..lineTo(2.75, 19.2)
    ..cubicTo(6, 18.6, 9.5, 19, 12, 20.5)
    ..cubicTo(14.5, 19, 18, 18.6, 21.25, 19.2)
    ..lineTo(21.25, 5.2)
    ..cubicTo(18, 4.6, 14.5, 5, 12, 6.5)
    ..close();
  c.drawPath(p, s);
  c.drawLine(const Offset(12, 6.5), const Offset(12, 20.5), s);
}

/// Dagi-style knot: four interlaced loops around a centre diamond.
void drawKnot(Canvas c, Offset center, double r, Paint stroke) {
  final lr = r * 0.42;
  final d = r - lr;
  for (var k = 0; k < 4; k++) {
    final a = k * math.pi / 2 + math.pi / 4;
    c.drawCircle(center + Offset(math.cos(a), math.sin(a)) * d * 0.82, lr, stroke);
  }
  final sq = r * 0.62;
  c.drawPath(_diamond(center, sq), stroke);
}
