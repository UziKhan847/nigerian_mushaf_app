import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nigerian_mushaf_app/l10n/app_localizations.dart';
import 'package:nigerian_mushaf_app/l10n/names.dart';
import 'package:nigerian_mushaf_app/loading_page.dart';
import 'package:nigerian_mushaf_app/mushaf/render/atlas_format.dart';
import 'package:nigerian_mushaf_app/mushaf/render/atlas_quality.dart';
import 'package:nigerian_mushaf_app/mushaf/render/atlas_store.dart';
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
  for (final design in PageDesign.values) {
    group('${design.name} data', () {
      final dir = 'assets/mushaf/${design.name}';
      final sheet = SpriteSheet.parse(_read('$dir/sprites.bin'));
      PageChunk chunkOf(int page) =>
          PageChunk.parse(_read('$dir/pages_${'${(page - 1) ~/ 20}'.padLeft(2, '0')}.bin'));

      test('sprite sheet', () {
        expect(sheet.pageCount, 604);
        expect(sheet.pageSize, const Size(1540, 2180));
        expect(sheet.textBlock.contains(const Offset(770, 1000)), isTrue);
        expect(sheet.footerBand.top > sheet.textBlock.bottom, design == PageDesign.classic);
      });

      test('the name and the number can each be left out, on every page', () {
        for (var page = 1; page <= 604; page++) {
          final chunk = chunkOf(page);
          int count(LayerMask m) => chunk.build(page - 1, sheet, m, 1).length;
          final all = count(kAllLayers);
          final noName = count(kAllLayers & ~layerBit(MushafLayer.header));
          final noNumber = count(kAllLayers & ~layerBit(MushafLayer.footer));
          if (design == PageDesign.top) {
            expect((all - noName, all - noNumber), (2, 1), reason: 'page $page');
          } else {
            expect(all - noNumber, '$page'.length, reason: 'page $page');
          }
        }
      });

      test('the large atlas is the small one doubled', () {
        final small = chunkOf(3).build(2, sheet, kAllLayers, 1);
        final big = chunkOf(3).build(2, sheet, kAllLayers, 2);
        expect(big.rects[2], small.rects[2] * 2);
        expect(big.rst[0], closeTo(small.rst[0] / 2, 1e-6));
        expect(big.rst[2], small.rst[2]);
      });

      test('without margins, the box holds what is shown', () {
        Rect box({bool h = true, bool f = true}) =>
            PageVisibility(margins: false, header: h, footer: f).viewBox(sheet);
        expect(const PageVisibility().viewBox(sheet), const Rect.fromLTWH(0, 0, 1540, 2180));
        expect(box().width, lessThan(1540));
        expect(box(h: false, f: false).height, lessThan(box().height));
        expect(box().contains(sheet.headerBand.center), isTrue);
        expect(box().contains(sheet.footerBand.center), isTrue);
      });
    });
  }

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
      localizationsDelegates: FallbackDelegate.all,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SplashView(),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Nigerian Mushaf'), findsOneWidget);
  });
}
