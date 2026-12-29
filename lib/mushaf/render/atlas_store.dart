import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'atlas_format.dart';
import 'atlas_quality.dart';

/// The mushaf's two page designs: [classic] has the page number at the foot;
/// [top] has the sūrah, page number and juz on one line above the text.
enum PageDesign { classic, top }

/// Owns the decoded sprite atlas and hands out per-page draw geometry.
///
/// Page data is split into 20-page chunks so web only downloads what is being
/// read. Geometry is built once per (page, layer mask) and kept in a small LRU.
class AtlasStore {
  AtlasStore._(this.design, this.sheet, this.image, this.quality, this._bundle);

  final PageDesign design;

  static String _dirOf(PageDesign d) => 'assets/mushaf/${d.name}';
  String get _dir => _dirOf(design);

  final SpriteSheet sheet;
  final ui.Image image;
  final AtlasQuality quality;
  final AssetBundle _bundle;

  int get _scale => quality == AtlasQuality.high ? 2 : 1;
  int get pageCount => sheet.pageCount;

  final _chunks = <int, PageChunk>{};
  final _pending = <int, Future<PageChunk>>{};
  final _cache = <int, PageGeometry>{}; // insertion-ordered → LRU
  static const _cacheSize = 14;

  /// Bumped whenever a chunk finishes loading so waiting pages can rebuild.
  final ValueNotifier<int> revision = ValueNotifier(0);

  void dispose() {
    image.dispose();
    revision.dispose();
    _gone = true;
  }

  bool _gone = false;

  static Future<AtlasStore> load({
    required PageDesign design,
    required AtlasQuality quality,
    AssetBundle? bundle,
    int initialPage = 0,
  }) async {
    final b = bundle ?? rootBundle;
    final size = quality == AtlasQuality.high ? 4096 : 2048;
    // Both requests run concurrently.
    final spritesF = b.load('${_dirOf(design)}/sprites.bin');
    final pngF = b.load('${_dirOf(design)}/atlas_$size.png');
    final png = await pngF;
    // The engine codec keeps the colours straight (not premultiplied), which
    // is what the atlas expects (same path as decodeImageFromList).
    final codec = await ui.instantiateImageCodec(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes));
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final store = AtlasStore._(design, SpriteSheet.parse(await spritesF), image, quality, b);
    await store._chunk(initialPage ~/ store.sheet.chunkSize);
    store.prefetch(initialPage);
    return store;
  }

  int _key(int page, LayerMask mask) => page * 32 + mask;

  /// Geometry if it can be built right now (its chunk is loaded).
  PageGeometry? pageSync(int page, LayerMask mask) {
    final key = _key(page, mask);
    final hit = _cache.remove(key);
    if (hit != null) return _cache[key] = hit;
    final chunk = _chunks[page ~/ sheet.chunkSize];
    if (chunk == null) {
      _chunk(page ~/ sheet.chunkSize);
      return null;
    }
    final g = chunk.build(page, sheet, mask, _scale);
    _cache[key] = g;
    while (_cache.length > _cacheSize) {
      _cache.remove(_cache.keys.first);
    }
    return g;
  }

  /// Loads the chunks around [page] in the background.
  void prefetch(int page) {
    final c = page ~/ sheet.chunkSize;
    for (final i in [c, c + 1, c - 1]) {
      if (i >= 0 && i < sheet.chunkCount) _chunk(i);
    }
  }

  Future<PageChunk> _chunk(int i) {
    final have = _chunks[i];
    if (have != null) return SynchronousFuture(have);
    return _pending[i] ??= _bundle
        .load('$_dir/pages_${i.toString().padLeft(2, '0')}.bin')
        .then((d) {
      final c = PageChunk.parse(d);
      _chunks[i] = c;
      _pending.remove(i);
      if (!_gone) revision.value++;
      return c;
    });
  }
}
