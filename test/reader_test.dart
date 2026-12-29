import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nigerian_mushaf_app/l10n/app_localizations.dart';
import 'package:nigerian_mushaf_app/main.dart';
import 'package:nigerian_mushaf_app/mushaf/reader.dart';
import 'package:nigerian_mushaf_app/mushaf/render/atlas_store.dart';
import 'package:nigerian_mushaf_app/state/app_state.dart';
import 'package:nigerian_mushaf_app/ui/icons/heritage_icons.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Loaded once: the real mushaf.
final _data = MushafData();

Future<ReaderController> open(WidgetTester tester, Size size, Map<String, Object> prefs) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({'lastPage': 10, 'appTheme': 'light', ...prefs});
  late Settings settings;
  await tester.runAsync(() async {
    settings = await Settings.load();
    await _data.loadAtlas(settings.design.value, initialPage: 10);
    await _data.verses;
  });
  final reader = ReaderController(settings);
  await tester.pumpWidget(
      AppScope(settings: settings, reader: reader, data: _data, child: const MushafApp()));
  await settle(tester);
  expect(find.byType(MushafReader), findsOneWidget);
  return reader;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

double offsetOf(ReaderController r) =>
    (r.useList ? r.listController! : r.pageController!).position.pixels;

void main() {
  const phone = Size(400, 850), turned = Size(850, 400);

  group('every panel opens in', () {
    for (final lang in ['en', 'ar', 'fr', 'ha', 'yo', 'ig']) {
      for (final (name, size) in [('a phone', phone), ('a wide window', const Size(1200, 760))]) {
        testWidgets('$lang on $name', (tester) async {
          final reader = await open(tester, size, {'locale': lang});
          final l = lookupAppLocalizations(Locale(lang));
          reader.bars.value = true;
          await settle(tester);
          for (final (button, inside) in [
            (l.appearance, l.themeDark),
            (l.page, l.designTop),
            (l.reading, l.turningContinuous),
            (l.index, l.juzs),
            (l.more, l.about),
          ]) {
            reader.bars.value = true;
            await settle(tester);
            await tester.tap(find.text(button).first);
            await settle(tester);
            expect(tester.takeException(), isNull, reason: button);
            expect(find.text(inside), findsWidgets, reason: button);
            await tester.tap(find.byWidgetPredicate((w) => w is HIcon && w.icon == HIcons.close).last);
            await settle(tester);
          }
          await tester.tap(find.text(l.search).first);
          await settle(tester);
          await tester.enterText(find.byType(TextField), 'الرحمن الرحيم');
          await settle(tester);
          expect(tester.takeException(), isNull);
          expect(find.text(lang == 'ar' ? '٥ نتائج' : l.resultsN(5)), findsOneWidget);
        });
      }
    }
  });

  group('zoom', () {
    for (final (name, size, prefs) in [
      ('page by page, up and down', phone, <String, Object>{}),
      ('page by page, sideways', phone, <String, Object>{'scrollDirection': 'horizontal'}),
      ('continuous', phone, <String, Object>{'isScrollMode': true}),
      ('two pages', turned, <String, Object>{'isDualPageEnabled': true}),
      ('turned, sideways', turned, <String, Object>{'scrollDirection': 'horizontal'}),
      ('turned, page by page', turned, <String, Object>{}),
      ('turned, continuous', turned, <String, Object>{'isScrollMode': true}),
    ]) {
      testWidgets('a pinch begun mid-swipe moves no page: $name', (tester) async {
        final r = await open(tester, size, prefs);
        final before = offsetOf(r), page = r.currentPage, mid = size.center(Offset.zero);
        final sideways = prefs['scrollDirection'] == 'horizontal';

        final a = await tester.startGesture(mid, pointer: 1);
        for (var i = 0; i < 6; i++) {
          await a.moveBy(sideways ? const Offset(12, 0) : const Offset(0, -12));
          await tester.pump(const Duration(milliseconds: 16));
        }
        final swiped = offsetOf(r);
        final b = await tester.startGesture(mid + const Offset(60, 60), pointer: 2);
        var last = r.zoom.scale;
        for (var i = 0; i < 20; i++) {
          await a.moveBy(const Offset(-6, -6));
          await b.moveBy(const Offset(6, 6));
          await tester.pump(const Duration(milliseconds: 16));
          expect(r.zoom.scale, greaterThanOrEqualTo(last));
          last = r.zoom.scale;
        }
        expect(r.zoom.scale, greaterThan(1.5));
        await settle(tester);
        // It went back to its page (or, continuous, stayed where it was).
        expect(offsetOf(r), closeTo(prefs['isScrollMode'] == true ? swiped : before, 0.5));
        expect(r.currentPage, page);
        await a.up();
        await b.up();
        await settle(tester);
        expect(r.currentPage, page);

        // One finger moves the zoomed page, and turns none.
        final tx = r.zoom.tx;
        await tester.drag(find.byType(MushafReader), const Offset(40, 0));
        await settle(tester);
        expect(r.zoom.tx, isNot(tx));
        expect(r.currentPage, page);
        expect(r.bars.value, isFalse); // none of it was a tap

        // Pinched back: pages swipe again.
        final c = await tester.startGesture(mid - const Offset(150, 150), pointer: 3);
        final d = await tester.startGesture(mid + const Offset(150, 150), pointer: 4);
        for (var i = 0; i < 24; i++) {
          await c.moveBy(const Offset(6, 6));
          await d.moveBy(const Offset(-6, -6));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await c.up();
        await d.up();
        await settle(tester);
        expect(r.zoom.scale, 1);
        expect(r.currentPage, page);
        await tester.flingFrom(
            mid, sideways ? const Offset(250, 0) : const Offset(0, -250), 1500);
        await settle(tester);
        expect(offsetOf(r) != before || r.inner[page]?.offset != 0, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a zoomed page pushed past its edge turns, as close', (tester) async {
      final r = await open(tester, phone, {'scrollDirection': 'horizontal'});
      r.zoom.zoomAt(const Offset(200, 400), 2);
      await tester.pump();
      for (var i = 0; i < 3 && r.currentPage == 10; i++) {
        await tester.dragFrom(const Offset(60, 400), const Offset(300, 0));
        await settle(tester);
      }
      expect(r.currentPage, 11);
      expect(r.zoom.scale, 2);
      expect(r.zoom.tx, -400); // from the right, where it begins
    });

    testWidgets('Ctrl and the wheel zooms, turning nothing; Esc ends it', (tester) async {
      final r = await open(tester, const Size(1200, 760), {});
      final p = TestPointer(9, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(p.hover(const Offset(600, 380)));
      final before = offsetOf(r);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      for (var i = 0; i < 3; i++) {
        await tester.sendEventToBinding(p.scroll(const Offset(0, -60)));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester);
      expect(r.zoom.scale, greaterThan(1.5));
      expect(offsetOf(r), before);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(r.zoom.scale, 1);
    });
  });

  testWidgets('a trackpad swipe turns one page, never stopping on the way', (tester) async {
    final r = await open(tester, phone, {});
    final p = TestPointer(9, PointerDeviceKind.trackpad);
    await tester.sendEventToBinding(p.hover(const Offset(200, 400)));
    final at = <double>[];
    for (var i = 0; i < 70; i++) {
      if (i < 30) await tester.sendEventToBinding(p.scroll(const Offset(0, 12)));
      await tester.pump(const Duration(milliseconds: 16));
      at.add(r.pageController!.page!);
    }
    for (var i = 1; i < at.length; i++) {
      expect(at[i], greaterThanOrEqualTo(at[i - 1] - 1e-6));
      if (at[i - 1] < 10.99) expect(at[i], greaterThan(at[i - 1]), reason: 'stopped at $i');
    }
    expect(at.last, 11);
  });

  testWidgets('a tap shows the bars; the design changes under them', (tester) async {
    final r = await open(tester, phone, {});
    await tester.tapAt(const Offset(200, 400));
    await settle(tester);
    expect(r.bars.value, isTrue);
    r.settings.design.value = PageDesign.top;
    await tester.runAsync(() => _data.loadAtlas(PageDesign.top, initialPage: 10));
    await settle(tester);
    expect(_data.atlas.design, PageDesign.top);
    expect(r.currentPage, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('two pages at once, from an odd one, keeps the page', (tester) async {
    final r = await open(tester, turned, {'lastPage': 11});
    r.settings.dualPage.value = true;
    await settle(tester);
    expect(r.currentPage, 11);
  });
}
