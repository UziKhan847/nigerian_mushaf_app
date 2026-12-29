import 'dart:math' as math;
import 'dart:ui';

import 'atlas_format.dart';

/// The four page-layout toggles.
class PageVisibility {
  const PageVisibility({
    this.borders = true,
    this.margins = true,
    this.header = true,
    this.footer = true,
  });

  final bool borders;
  final bool margins;
  final bool header;
  final bool footer;

  PageVisibility copyWith({bool? borders, bool? margins, bool? header, bool? footer}) =>
      PageVisibility(
        borders: borders ?? this.borders,
        margins: margins ?? this.margins,
        header: header ?? this.header,
        footer: footer ?? this.footer,
      );

  /// Layers to draw. Margin markers need both borders and margins on.
  LayerMask get mask {
    var m = layerBit(MushafLayer.text);
    if (header) m |= layerBit(MushafLayer.header);
    if (footer) m |= layerBit(MushafLayer.footer);
    if (borders) m |= layerBit(MushafLayer.frame);
    if (borders && margins) m |= layerBit(MushafLayer.marginMark);
    return m;
  }

  /// The part of the page (in page units) shown on screen. With margins off
  /// it is the text block — plus the header/footer bands when they are on —
  /// and it is the same for every page so the text size never jumps.
  Rect viewBox(SpriteSheet sheet) {
    if (margins) return Offset.zero & sheet.pageSize;
    const pad = 22.0;
    final box = sheet.textBlock;
    double top = box.top, bottom = box.bottom;
    for (final band in [if (header) sheet.headerBand, if (footer) sheet.footerBand]) {
      top = math.min(top, band.top);
      bottom = math.max(bottom, band.bottom);
    }
    return Rect.fromLTRB(box.left - pad, top - pad, box.right + pad, bottom + pad);
  }

  @override
  bool operator ==(Object other) =>
      other is PageVisibility &&
      other.borders == borders &&
      other.margins == margins &&
      other.header == header &&
      other.footer == footer;

  @override
  int get hashCode => Object.hash(borders, margins, header, footer);
}
