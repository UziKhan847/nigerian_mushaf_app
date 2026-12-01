// Converts the N16 sprite manifest (JSON, ~28 MB) into the compact binary
// assets the app reads at runtime, and copies the two atlases.
//
//   dart run tool/build_mushaf_assets.dart <dir-with-N16_manifest.json> [out]
//
// `out` defaults to assets/mushaf. Pure Dart, no packages.
//
// Output (all little-endian) — see lib/mushaf/render/atlas_format.dart:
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
  final src = Directory(args[0]);
  final out = Directory(args.length > 1 ? args[1] : 'assets/mushaf')
    ..createSync(recursive: true);

  final manifest = jsonDecode(
      File('${src.path}/N16_manifest.json').readAsStringSync()) as Map<String, dynamic>;
  final sprites = (manifest['sprites'] as List).cast<Map<String, dynamic>>();
  final pages = (manifest['pages'] as List).cast<Map<String, dynamic>>();
  final pageSize = (manifest['meta']['pageSize'] as List).cast<num>();
  final pageW = pageSize[0].toDouble(), pageH = pageSize[1].toDouble();

  // ── Sprite rects (2048 coords; 4096 is exactly 2x — verified) ────────────
  final rects = Uint16List(sprites.length * 4);
  final kinds = <String>[];
  for (var i = 0; i < sprites.length; i++) {
    final r = (sprites[i]['rect2048'] as List).cast<num>();
    final r4 = (sprites[i]['rect4096'] as List).cast<num>();
    for (var k = 0; k < 4; k++) {
      rects[i * 4 + k] = r[k].toInt();
      if (r4[k] != r[k] * 2) throw StateError('sprite $i: rect4096 != 2*rect2048');
    }
    kinds.add(sprites[i]['kind'] as String);
  }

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
    final ids = (pages[p]['ids'] as List).cast<int>();
    final xf = (pages[p]['xf'] as List).cast<num>();
    final layers = Uint8List(ids.length);
    var hasHeader = false;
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
        case 'digit':
          layer = layerFooter;
        case 'glyph':
        case 'glyphHalo':
          layer = layerText;
        default: // ornament, ornamentHalo
          if (p < 2) {
            layer = layerFrame; // the illuminated opening pages
          } else if (b < 175 && t >= 95 && (cx - pageW / 2).abs() < 160) {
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
        if (layer == layerText && kinds[sid] == 'glyph') textBox.add(l, t, r, b);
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
  u32(sprites.length);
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
      final pids = (pg['ids'] as List).cast<int>();
      final xf = (pg['xf'] as List).cast<num>();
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
    File('${src.path}/N16_atlas_$n.png').copySync('${out.path}/atlas_$n.png');
  }

  // ── Self-check: re-read binary and compare with JSON ─────────────────────
  _verify(out.path, pages, sprites.length);

  stdout
    ..writeln('sprites: ${sprites.length}, xf table: ${xfIndex.length}, '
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

void _verify(String dir, List<Map<String, dynamic>> pages, int spriteCount) {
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
