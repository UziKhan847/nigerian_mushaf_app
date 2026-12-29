// Converts the N16 mushaf packages into the compact assets the app and the
// website read, for both page designs, and copies their atlases.
//
//   dart run tool/build_mushaf_assets.dart <unzipped nigerian_updated dir> [out]
//
// The directory holds N16_atlas/ (classic: page number at the foot) and
// N16_top_atlas/ (sūrah, page number and juz on one line at the top).
// `out` defaults to assets/mushaf. Pure Dart, no packages.
//
// Output per design, little-endian (see lib/mushaf/render/atlas_format.dart):
//   sprites.bin      header + layout rects + sprite rects + (scos, ssin) table
//   pages_NN.bin     20 pages per chunk: offsets, tx/ty, ids, xf index, layer
//   atlas_2048.png / atlas_4096.png
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const chunkSize = 20;
const irregular = {1, 2, 151, 305, 453};

// Keep in sync with MushafLayer in lib/mushaf/render/atlas_format.dart.
const layerText = 0, layerHeader = 1, layerFooter = 2, layerFrame = 3, layerMargin = 4;
const layerNames = ['text', 'header', 'footer', 'frame', 'marginMark'];

class Box {
  double l = double.infinity, t = double.infinity;
  double r = -double.infinity, b = -double.infinity;
  void add(double l2, double t2, double r2, double b2) {
    l = math.min(l, l2); t = math.min(t, t2);
    r = math.max(r, r2); b = math.max(b, b2);
  }
  List<double> get list => [l, t, r, b];
  @override
  String toString() => '[${l.toStringAsFixed(1)}, ${t.toStringAsFixed(1)}, '
      '${r.toStringAsFixed(1)}, ${b.toStringAsFixed(1)}]';
}

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/build_mushaf_assets.dart <src-dir> [out-dir]');
    exit(64);
  }
  final out = args.length > 1 ? args[1] : 'assets/mushaf';
  build('${args[0]}/N16_atlas/N16', '$out/classic', top: false);
  build('${args[0]}/N16_top_atlas/N16_top', '$out/top', top: true);
}

/// One page of the source manifest.
typedef Page = ({Uint16List ids, Float32List xf});

/// Reads `N16M` (the format is in the package's README).
(Uint16List rects, List<int> kinds, List<Page> pages, double w, double h) readManifest(
    String path) {
  final bytes = File(path).readAsBytesSync();
  final d = ByteData.sublistView(bytes);
  int u16(int o) => d.getUint16(o, Endian.little);
  int u32(int o) => d.getUint32(o, Endian.little);
  if (String.fromCharCodes(bytes, 0, 4) != 'N16M' || u16(4) != 1) {
    throw FormatException('$path: not an N16M v1 manifest');
  }
  final spriteCount = u32(8), table = u32(20), index = u32(24);
  final rects = Uint16List(spriteCount * 4), kinds = <int>[];
  for (var i = 0; i < spriteCount; i++) {
    for (var k = 0; k < 4; k++) { rects[i * 4 + k] = u16(table + i * 12 + k * 2); }
    kinds.add(d.getUint8(table + i * 12 + 8));
  }
  final pages = <Page>[];
  for (var p = 0; p < u16(6); p++) {
    final off = u32(index + p * 8), n = u32(index + p * 8 + 4);
    final xfOff = off + (2 * n + 3) ~/ 4 * 4;
    pages.add((
      ids: Uint16List.fromList([for (var i = 0; i < n; i++) u16(off + i * 2)]),
      xf: Float32List.fromList(
          [for (var i = 0; i < n * 4; i++) d.getFloat32(xfOff + i * 4, Endian.little)]),
    ));
  }
  return (rects, kinds, pages, d.getFloat32(12, Endian.little), d.getFloat32(16, Endian.little));
}

const kindGlyph = 0, kindGlyphHalo = 1, kindDigit = 4; // 2, 3: ornament, its halo

void build(String src, String outDir, {required bool top}) {
  final out = Directory(outDir)..createSync(recursive: true);
  final (rects, kinds, pages, pageW, pageH) = readManifest('${src}_manifest.bin');

  // ── (scos, ssin) table ───────────────────────────────────────────────────
  final xfIndex = <String, int>{};
  final xfTable = <double>[];
  int xfIdx(double c, double s) => xfIndex.putIfAbsent('$c|$s', () {
        xfTable..add(c)..add(s);
        return xfIndex.length;
      });

  // ── Classify + layout bands ──────────────────────────────────────────────
  final textBox = Box(), headerBox = Box(), footerBox = Box();
  final layerCounts = List<int>.filled(5, 0);
  var headerPages = 0;
  final pageLayers = <Uint8List>[];

  for (var p = 0; p < pages.length; p++) {
    final (:ids, :xf) = pages[p];
    final layers = Uint8List(ids.length);
    var hasHeader = false;
    final line = top ? topLine(pages[p], rects, kinds, pageW, p + 1) : -1;
    for (var i = 0; i < ids.length; i++) {
      final sid = ids[i];
      final sc = xf[4 * i].toDouble(), ss = xf[4 * i + 1].toDouble();
      final tx = xf[4 * i + 2].toDouble(), ty = xf[4 * i + 3].toDouble();
      final w = rects[sid * 4 + 2].toDouble(), h = rects[sid * 4 + 3].toDouble();
      // Bounding box of the transformed sprite.
      final xs = [tx, tx + sc * w, tx - ss * h, tx + sc * w - ss * h];
      final ys = [ty, ty + ss * w, ty + sc * h, ty + ss * w + sc * h];
      final l = xs.reduce(math.min), r = xs.reduce(math.max);
      final t = ys.reduce(math.min), b = ys.reduce(math.max);
      final cx = (l + r) / 2;

      int layer;
      switch (kinds[sid]) {
        case kindDigit:
          layer = layerFooter;
        case kindGlyph || kindGlyphHalo:
          layer = layerText;
        default: // ornament or its halo
          if (line >= 0 && i >= line && i < line + 3) {
            layer = i == line + 1 ? layerFooter : layerHeader;
          } else if (p < 2) {
            layer = layerFrame; // the illuminated opening pages
          } else if (!top && b < 175 && t >= 95 && (cx - pageW / 2).abs() < 160) {
            layer = layerHeader;
          } else if (r < 260 || l > pageW - 260) {
            layer = layerMargin;
          } else {
            layer = layerFrame;
          }
      }
      layers[i] = layer;
      layerCounts[layer]++;
      if (layer == layerHeader) hasHeader = true;
      // Layout bands come from the regular pages only; 1-2 and the three
      // specially framed pages (151, 305, 453) are taller than the rest.
      if (!irregular.contains(p + 1)) {
        if (layer == layerHeader) headerBox.add(l, t, r, b);
        if (layer == layerFooter) footerBox.add(l, t, r, b);
        if (layer == layerText && kinds[sid] == kindGlyph) textBox.add(l, t, r, b);
      }
    }
    if (hasHeader) headerPages++;
    pageLayers.add(layers);
  }

  // ── sprites.bin ──────────────────────────────────────────────────────────
  // Header is 80 bytes; the xf count is patched in after the pages are
  // written (the table is filled while encoding them).
  final hdr = ByteData(4 * 8 + 4 * 12);
  var o = 0;
  void u32(int v) { hdr.setUint32(o, v, Endian.little); o += 4; }
  void f32(double v) { hdr.setFloat32(o, v, Endian.little); o += 4; }
  for (final c in 'N16S'.codeUnits) { hdr.setUint8(o++, c); }
  u32(1); // version
  u32(kinds.length);
  u32(xfIndex.length);
  u32(pages.length);
  u32(chunkSize);
  f32(pageW); f32(pageH);
  for (final v in [...textBox.list, ...headerBox.list, ...footerBox.list]) { f32(v); }

  // ── pages_NN.bin ─────────────────────────────────────────────────────────
  var totalPlacements = 0;
  for (var c = 0; c * chunkSize < pages.length; c++) {
    final first = c * chunkSize;
    final count = math.min(chunkSize, pages.length - first);
    final offsets = Uint32List(count + 1);
    final txy = <double>[], ids = <int>[], xi = <int>[], lay = <int>[];
    for (var k = 0; k < count; k++) {
      final pg = pages[first + k];
      final pids = pg.ids, xf = pg.xf;
      for (var i = 0; i < pids.length; i++) {
        txy..add(xf[4 * i + 2].toDouble())..add(xf[4 * i + 3].toDouble());
        ids.add(pids[i]);
        xi.add(xfIdx(xf[4 * i].toDouble(), xf[4 * i + 1].toDouble()));
        lay.add(pageLayers[first + k][i]);
      }
      offsets[k + 1] = ids.length;
    }
    totalPlacements += ids.length;
    final bb = BytesBuilder();
    final h = ByteData(16);
    for (var i = 0; i < 4; i++) { h.setUint8(i, 'N16P'.codeUnitAt(i)); }
    h.setUint32(4, 1, Endian.little);
    h.setUint32(8, first, Endian.little);
    h.setUint32(12, count, Endian.little);
    bb.add(h.buffer.asUint8List());
    bb.add(_le32u(offsets));
    bb.add(_le32f(Float32List.fromList(txy)));
    bb.add(_le16(Uint16List.fromList(ids)));
    bb.add(_le16(Uint16List.fromList(xi)));
    bb.add(Uint8List.fromList(lay));
    File('${out.path}/pages_${c.toString().padLeft(2, '0')}.bin')
        .writeAsBytesSync(bb.toBytes());
  }
  final sb2 = BytesBuilder()
    ..add(hdr.buffer.asUint8List())
    ..add(_le16(rects))
    ..add(_le32f(Float32List.fromList(xfTable)));
  final hb = ByteData.sublistView(sb2.toBytes());
  hb.setUint32(12, xfIndex.length, Endian.little);
  File('${out.path}/sprites.bin').writeAsBytesSync(hb.buffer.asUint8List());

  for (final n in ['2048', '4096']) {
    File('${src}_atlas_$n.png').copySync('${out.path}/atlas_$n.png');
  }

  // ── Self-check: re-read binary and compare with JSON ─────────────────────
  _verify(out.path, src, rects);

  stdout
    ..writeln('sprites: ${kinds.length}, xf table: ${xfIndex.length}, '
        'pages: ${pages.length}, placements: $totalPlacements')
    ..writeln('layers: ${[for (var i = 0; i < 5; i++) '${layerNames[i]}=${layerCounts[i]}'].join(', ')}')
    ..writeln('pages with header: $headerPages')
    ..writeln('text block: $textBox  header: $headerBox  footer: $footerBox')
    ..writeln('OK -> ${out.path}');
}

Uint8List _le16(Uint16List v) {
  final b = ByteData(v.length * 2);
  for (var i = 0; i < v.length; i++) { b.setUint16(i * 2, v[i], Endian.little); }
  return b.buffer.asUint8List();
}

Uint8List _le32u(Uint32List v) {
  final b = ByteData(v.length * 4);
  for (var i = 0; i < v.length; i++) { b.setUint32(i * 4, v[i], Endian.little); }
  return b.buffer.asUint8List();
}

Uint8List _le32f(Float32List v) {
  final b = ByteData(v.length * 4);
  for (var i = 0; i < v.length; i++) { b.setFloat32(i * 4, v[i], Endian.little); }
  return b.buffer.asUint8List();
}

/// Where the top line's three sprites (sūrah, page number, juz) begin.
int topLine(Page pg, Uint16List rects, List<int> kinds, double pageW, int page) {
  (double, double, double) box(int i) {
    final w = rects[pg.ids[i] * 4 + 2] * pg.xf[i * 4], h = rects[pg.ids[i] * 4 + 3] * pg.xf[i * 4];
    final x = pg.xf[i * 4 + 2], y = pg.xf[i * 4 + 3];
    return (math.min(x, x + w), math.max(x, x + w), y + h / 2);
  }

  final found = <int>[];
  for (var i = 0; i + 2 < pg.ids.length; i++) {
    if ([0, 1, 2].any((k) => kinds[pg.ids[i + k]] != 2)) continue;
    final (l0, r0, y0) = box(i);
    final (l1, r1, y1) = box(i + 1);
    final (l2, r2, y2) = box(i + 2);
    if (y1 < 200 && (y0 - y1).abs() < 16 && (y2 - y1).abs() < 16 &&
        l0 > 235 && l0 < 265 && r0 - l0 > 40 &&
        ((l1 + r1) / 2 - pageW / 2).abs() < 40 && r2 > 1280 && r2 < 1305 && r2 - l2 > 35) {
      found.add(i);
    }
  }
  if (found.length != 1) throw StateError('page $page: ${found.length} top lines');
  return found.single;
}

/// Reads the output back and compares it with the package's own JSON.
void _verify(String dir, String src, Uint16List rects) {
  final manifest =
      jsonDecode(File('${src}_manifest.json').readAsStringSync()) as Map<String, dynamic>;
  final pages = (manifest['pages'] as List).cast<Map<String, dynamic>>();
  final sprites = manifest['sprites'] as List;
  final spriteCount = sprites.length;
  for (var i = 0; i < spriteCount; i++) {
    final r = (sprites[i]['rect2048'] as List).cast<num>();
    final big = (sprites[i]['rect4096'] as List).cast<num>();
    for (var k = 0; k < 4; k++) {
      if (r[k] != rects[i * 4 + k] || big[k] != r[k] * 2) throw StateError('sprite $i: rect');
    }
  }
  final s = ByteData.sublistView(File('$dir/sprites.bin').readAsBytesSync());
  final xfCount = s.getUint32(12, Endian.little);
  final xfOff = 80 + spriteCount * 8;
  for (var c = 0; c * chunkSize < pages.length; c++) {
    final d = ByteData.sublistView(
        File('$dir/pages_${c.toString().padLeft(2, '0')}.bin').readAsBytesSync());
    final first = d.getUint32(8, Endian.little), count = d.getUint32(12, Endian.little);
    final total = d.getUint32(16 + count * 4, Endian.little);
    final txyOff = 16 + (count + 1) * 4;
    final idsOff = txyOff + total * 8;
    final xiOff = idsOff + total * 2;
    for (var k = 0; k < count; k++) {
      final start = d.getUint32(16 + k * 4, Endian.little);
      final end = d.getUint32(16 + (k + 1) * 4, Endian.little);
      final pg = pages[first + k];
      final ids = (pg['ids'] as List).cast<int>();
      final xf = (pg['xf'] as List).cast<num>();
      if (end - start != ids.length) throw StateError('page ${first + k}: count');
      for (var i = 0; i < ids.length; i++) {
        final j = start + i;
        if (d.getUint16(idsOff + j * 2, Endian.little) != ids[i]) {
          throw StateError('page ${first + k}: id $i');
        }
        final x = d.getUint16(xiOff + j * 2, Endian.little);
        if (x >= xfCount) throw StateError('xf index out of range');
        final sc = s.getFloat32(xfOff + x * 8, Endian.little);
        final tx = d.getFloat32(txyOff + j * 8, Endian.little);
        final ty = d.getFloat32(txyOff + j * 8 + 4, Endian.little);
        if ((sc - xf[4 * i]).abs() > 1e-4 ||
            (tx - xf[4 * i + 2]).abs() > 1e-3 ||
            (ty - xf[4 * i + 3]).abs() > 1e-3) {
          throw StateError('page ${first + k}: xf $i mismatch');
        }
      }
    }
  }
}
