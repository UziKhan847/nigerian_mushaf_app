import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'atlas_format.dart';
import 'page_palette.dart';

/// Paints one mushaf page with a single drawRawAtlas call.
///
/// [viewBox] (page units) is fitted inside the canvas ("contain"), so an
/// animating view box never distorts the page.
class PagePainter extends CustomPainter {
  PagePainter({
    required this.atlas,
    required this.geometry,
    required this.palette,
    required this.viewBox,
    this.opacity = 1.0,
  });

  final ui.Image atlas;
  final PageGeometry? geometry;
  final PagePalette palette;
  final Rect viewBox;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final s = (size.width / viewBox.width) < (size.height / viewBox.height)
        ? size.width / viewBox.width
        : size.height / viewBox.height;
    final w = viewBox.width * s, h = viewBox.height * s;
    final dx = (size.width - w) / 2, dy = (size.height - h) / 2;
    final page = Rect.fromLTWH(dx, dy, w, h);

    canvas.drawRect(page, Paint()..color = palette.paper);
    final g = geometry;
    if (g == null || g.length == 0 || opacity <= 0) return;

    canvas.save();
    canvas.clipRect(page);
    canvas.translate(dx, dy);
    canvas.scale(s);
    canvas.translate(-viewBox.left, -viewBox.top);
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = true
      ..colorFilter = palette.filter;
    if (opacity < 1) paint.color = Color.fromRGBO(0, 0, 0, opacity);
    canvas.drawRawAtlas(atlas, g.rst, g.rects, null, null, null, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PagePainter old) =>
      !identical(old.geometry, geometry) ||
      old.atlas != atlas ||
      old.palette != palette ||
      old.viewBox != viewBox ||
      old.opacity != opacity;
}
