import 'dart:typed_data';
import 'dart:ui';

/// What a placement on a page belongs to. Written per placement by
/// `tool/build_mushaf_assets.dart` — keep the indices in sync.
enum MushafLayer { text, header, footer, frame, marginMark }

/// Bit mask of visible [MushafLayer]s.
typedef LayerMask = int;

const LayerMask kAllLayers = 0x1F;

LayerMask layerBit(MushafLayer l) => 1 << l.index;

/// The sprite table and layout bands from `sprites.bin`.
class SpriteSheet {
  SpriteSheet._({
    required this.pageCount,
    required this.chunkSize,
    required this.pageSize,
    required this.textBlock,
    required this.headerBand,
    required this.footerBand,
    required this.rects,
    required this.xf,
  });

  final int pageCount;
  final int chunkSize;

  /// Page size in page units (1540 × 2180).
  final Size pageSize;

  /// Union of the text on the regular pages, in page units.
  final Rect textBlock;
  final Rect headerBand;
  final Rect footerBand;

  /// Sprite rects in the 2048 atlas: x, y, w, h per sprite.
  final Uint16List rects;

  /// (scos, ssin) pairs, indexed by each placement's xf index.
  final Float32List xf;

  int get chunkCount => (pageCount + chunkSize - 1) ~/ chunkSize;

  static SpriteSheet parse(ByteData d) {
    if (String.fromCharCodes(d.buffer.asUint8List(d.offsetInBytes, 4)) != 'N16S') {
      throw const FormatException('sprites.bin: bad magic');
    }
    int u32(int o) => d.getUint32(o, Endian.little);
    double f32(int o) => d.getFloat32(o, Endian.little);
    Rect rect(int o) => Rect.fromLTRB(f32(o), f32(o + 4), f32(o + 8), f32(o + 12));

    final spriteCount = u32(8), xfCount = u32(12);
    final rects = Uint16List(spriteCount * 4);
    for (var i = 0; i < rects.length; i++) {
      rects[i] = d.getUint16(80 + i * 2, Endian.little);
    }
    final xfOff = 80 + spriteCount * 8;
    final xf = Float32List(xfCount * 2);
    for (var i = 0; i < xf.length; i++) {
      xf[i] = f32(xfOff + i * 4);
    }
    return SpriteSheet._(
      pageCount: u32(16),
      chunkSize: u32(20),
      pageSize: Size(f32(24), f32(28)),
      textBlock: rect(32),
      headerBand: rect(48),
      footerBand: rect(64),
      rects: rects,
      xf: xf,
    );
  }
}

/// One `pages_NN.bin`: the raw placements for up to `chunkSize` pages.
class PageChunk {
  PageChunk._(this._d, this.firstPage, this.count, this._total);

  final ByteData _d;
  final int firstPage;
  final int count;
  final int _total;

  static PageChunk parse(ByteData d) {
    if (String.fromCharCodes(d.buffer.asUint8List(d.offsetInBytes, 4)) != 'N16P') {
      throw const FormatException('pages chunk: bad magic');
    }
    final count = d.getUint32(12, Endian.little);
    final total = d.getUint32(16 + count * 4, Endian.little);
    return PageChunk._(d, d.getUint32(8, Endian.little), count, total);
  }

  int get _txyOff => 16 + (count + 1) * 4;
  int get _idsOff => _txyOff + _total * 8;
  int get _xiOff => _idsOff + _total * 2;
  int get _layerOff => _xiOff + _total * 2;

  /// Builds the drawRawAtlas arrays for [page] (absolute, 0-based), keeping
  /// only placements whose layer is in [mask]. [atlasScale] is 1 for the
  /// 2048 atlas and 2 for the 4096 one.
  PageGeometry build(int page, SpriteSheet sheet, LayerMask mask, int atlasScale) {
    final d = _d;
    final k = page - firstPage;
    final start = d.getUint32(16 + k * 4, Endian.little);
    final end = d.getUint32(16 + (k + 1) * 4, Endian.little);

    var n = 0;
    for (var j = start; j < end; j++) {
      if (mask & (1 << d.getUint8(_layerOff + j)) != 0) n++;
    }
    final rst = Float32List(n * 4);
    final rects = Float32List(n * 4);
    final inv = 1.0 / atlasScale;
    final s = atlasScale.toDouble();
    var o = 0;
    for (var j = start; j < end; j++) {
      if (mask & (1 << d.getUint8(_layerOff + j)) == 0) continue;
      final id = d.getUint16(_idsOff + j * 2, Endian.little);
      final xi = d.getUint16(_xiOff + j * 2, Endian.little);
      rst[o] = sheet.xf[xi * 2] * inv;
      rst[o + 1] = sheet.xf[xi * 2 + 1] * inv;
      rst[o + 2] = d.getFloat32(_txyOff + j * 8, Endian.little);
      rst[o + 3] = d.getFloat32(_txyOff + j * 8 + 4, Endian.little);
      final x = sheet.rects[id * 4] * s, y = sheet.rects[id * 4 + 1] * s;
      rects[o] = x;
      rects[o + 1] = y;
      rects[o + 2] = x + sheet.rects[id * 4 + 2] * s;
      rects[o + 3] = y + sheet.rects[id * 4 + 3] * s;
      o += 4;
    }
    return PageGeometry(rst, rects);
  }
}

/// Ready-to-draw arrays for one page (one drawRawAtlas call).
class PageGeometry {
  const PageGeometry(this.rst, this.rects);
  final Float32List rst;
  final Float32List rects;
  int get length => rst.length ~/ 4;
}
