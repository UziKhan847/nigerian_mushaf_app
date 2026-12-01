import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nigerian_mushaf_app/l10n/app_localizations.dart';
import 'package:nigerian_mushaf_app/loading_page.dart';
import 'package:nigerian_mushaf_app/mushaf/render/atlas_format.dart';
import 'package:nigerian_mushaf_app/mushaf/render/atlas_quality.dart';
import 'package:nigerian_mushaf_app/mushaf/render/device_memory.dart';
import 'package:nigerian_mushaf_app/mushaf/render/page_view_box.dart';
import 'package:nigerian_mushaf_app/state/app_state.dart';
import 'package:nigerian_mushaf_app/ui/icons/heritage_icons.dart';
import 'package:nigerian_mushaf_app/ui/theme.dart';

ByteData _read(String path) => ByteData.sublistView(File(path).readAsBytesSync());

/// Applies a 4x5 colour matrix (0..255 offsets) to an opaque colour.
List<double> _apply(List<double> m, Color c) {
  final v = [c.r, c.g, c.b, 1.0];
  return [
    for (var row = 0; row < 3; row++)
      (m[row * 5] * v[0] + m[row * 5 + 1] * v[1] + m[row * 5 + 2] * v[2] + m[row * 5 + 4] / 255)
          .clamp(0.0, 1.0),
  ];
}

void main() {
  final haveAssets = File('assets/mushaf/sprites.bin').existsSync();

  group('binary atlas format', () {
    test('sprite sheet header', () {
      final sheet = SpriteSheet.parse(_read('assets/mushaf/sprites.bin'));
      expect(sheet.pageCount, 604);
      expect(sheet.rects.length, 2902 * 4);
      expect(sheet.pageSize, const Size(1540, 2180));
      expect(sheet.textBlock.contains(const Offset(770, 1000)), isTrue);
      expect(sheet.headerBand.bottom, lessThan(sheet.footerBand.top));
    }, skip: !haveAssets);

    test('page geometry and layer filtering', () {
      final sheet = SpriteSheet.parse(_read('assets/mushaf/sprites.bin'));
      final chunk = PageChunk.parse(_read('assets/mushaf/pages_00.bin'));
      final all = chunk.build(0, sheet, kAllLayers, 1);
      expect(all.length, 4568); // page 1 in the manifest

      final p3 = chunk.build(2, sheet, kAllLayers, 1);
      final noHeader = chunk.build(
          2, sheet, kAllLayers & ~layerBit(MushafLayer.header), 1);
      final noFooter = chunk.build(
          2, sheet, kAllLayers & ~layerBit(MushafLayer.footer), 1);
      expect(p3.length - noHeader.length, 1); // one cartouche
      expect(p3.length - noFooter.length, 1); // page number "٣"

      // 4096 atlas: rects doubled, scale halved, translation unchanged.
      final big = chunk.build(2, sheet, kAllLayers, 2);
      expect(big.rects[2], p3.rects[2] * 2);
      expect(big.rst[0], closeTo(p3.rst[0] / 2, 1e-6));
      expect(big.rst[2], p3.rst[2]);
    }, skip: !haveAssets);
  });

  group('page palette', () {
    test('default light page is drawn unfiltered', () {
      final p = AppThemes.pagePalette(AppTheme.light, Colors.white);
      expect(p.isIdentity, isTrue);
      expect(p.filter, isNull);
    });

    test('dark: white → paper, black → ink, red keeps its hue', () {
      final p = AppThemes.pagePalette(AppTheme.dark, Colors.white);
      final m = p.matrix;
      final w = _apply(m, Colors.white), k = _apply(m, Colors.black);
      expect(w[0], closeTo(p.paper.r, 0.01));
      expect(w[2], closeTo(p.paper.b, 0.01));
      expect(k[0], closeTo(p.ink.r, 0.01));
      expect(k[1], closeTo(p.ink.g, 0.01));
      final red = _apply(m, const Color(0xFFD02020));
      expect(red[0], greaterThan(red[1] + 0.2)); // still red, not cyan
    });
  });

  group('page visibility', () {
    test('mask', () {
      expect(const PageVisibility().mask, kAllLayers);
      final m = const PageVisibility(borders: false).mask;
      expect(m & layerBit(MushafLayer.frame), 0);
      expect(m & layerBit(MushafLayer.marginMark), 0);
      final noMargins = const PageVisibility(margins: false).mask;
      expect(noMargins & layerBit(MushafLayer.marginMark), 0);
      expect(noMargins & layerBit(MushafLayer.frame), isNot(0));
    });

    test('view box crops to the text block', () {
      final sheet = SpriteSheet.parse(_read('assets/mushaf/sprites.bin'));
      final full = const PageVisibility().viewBox(sheet);
      final crop = const PageVisibility(margins: false).viewBox(sheet);
      final bare = const PageVisibility(margins: false, header: false, footer: false)
          .viewBox(sheet);
      expect(full, const Rect.fromLTWH(0, 0, 1540, 2180));
      expect(crop.width, lessThan(full.width));
      expect(bare.height, lessThan(crop.height));
    }, skip: !haveAssets);
  });

  test('atlas quality', () {
    AtlasQuality q(double w, double h, int? ram, {bool mobile = true, bool low = false}) =>
        chooseAtlasQuality(
          displayPhysical: Size(w, h),
          memory: DeviceMemory(totalMb: ram, lowRam: low),
          isMobileOs: mobile,
        );
    expect(q(1080, 2400, 8192), AtlasQuality.standard); // phone
    expect(q(1600, 2560, 6144), AtlasQuality.high); // tablet
    expect(q(1600, 2560, 3072), AtlasQuality.standard); // tablet, little RAM
    expect(q(1600, 2560, 8192, low: true), AtlasQuality.standard);
    expect(q(2560, 1600, null), AtlasQuality.standard); // mobile, unknown RAM
    expect(q(3840, 2160, null, mobile: false), AtlasQuality.high); // desktop
  });

  test('Pref persists only real changes', () {
    final saved = <int>[];
    final p = Pref<int>(1, saved.add);
    p.value = 1;
    p.value = 2;
    p.value = 2;
    expect(saved, [2]);
  });

  test('every icon paints', () {
    for (final icon in HIcons.values) {
      final rec = PictureRecorder();
      HIconPainter(icon, Colors.black).paint(Canvas(rec), const Size.square(24));
      rec.endRecording().dispose();
    }
  });

  testWidgets('splash renders', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppThemes.light,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SplashView(),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Nigerian Mushaf'), findsOneWidget);
  });
}
