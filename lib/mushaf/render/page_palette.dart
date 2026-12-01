import 'dart:ui';

/// Colours used to paint a mushaf page.
///
/// The atlas is black ink (plus red/green/yellow marks and coloured
/// ornaments) designed for [defaultPaper]. Every other look is produced by a
/// single colour matrix on the drawRawAtlas paint — no saveLayer — that maps
/// white → [paper] and black → [ink] while keeping each colour's hue:
///
///   out = ink + (paper − ink)·Y + chroma·(c − Y)      (Y = BT.709 luminance)
///
/// So red marks stay red in dark mode instead of turning cyan, and the
/// paper-coloured halos under the text follow the paper automatically.
class PagePalette {
  const PagePalette({
    required this.paper,
    required this.ink,
    required this.surround,
    this.chroma = 1.0,
  });

  static const defaultPaper = Color(0xFFFFFDF6);

  final Color paper;
  final Color ink;

  /// Colour around the page (letterbox / gaps between pages).
  final Color surround;

  /// How much of each colour's saturation survives (1 = all).
  final double chroma;

  bool get isIdentity =>
      paper == defaultPaper && ink == const Color(0xFF000000) && chroma == 1.0;

  /// Ink colour for chrome drawn over the page (e.g. the page indicator).
  bool get isDark => paper.computeLuminance() < 0.4;

  ColorFilter? get filter => isIdentity ? null : ColorFilter.matrix(matrix);

  List<double> get matrix {
    const w = [0.2126, 0.7152, 0.0722];
    final p = [paper.r, paper.g, paper.b];
    final i = [ink.r, ink.g, ink.b];
    final m = <double>[];
    for (var ch = 0; ch < 3; ch++) {
      final k = p[ch] - i[ch] - chroma;
      for (var j = 0; j < 3; j++) {
        m.add(k * w[j] + (j == ch ? chroma : 0));
      }
      m..add(0)..add(i[ch] * 255);
    }
    m.addAll([0, 0, 0, 1, 0]);
    return m;
  }

  static PagePalette lerp(PagePalette a, PagePalette b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    return PagePalette(
      paper: Color.lerp(a.paper, b.paper, t)!,
      ink: Color.lerp(a.ink, b.ink, t)!,
      surround: Color.lerp(a.surround, b.surround, t)!,
      chroma: lerpDouble(a.chroma, b.chroma, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PagePalette &&
      other.paper == paper &&
      other.ink == ink &&
      other.surround == surround &&
      other.chroma == chroma;

  @override
  int get hashCode => Object.hash(paper, ink, surround, chroma);
}
