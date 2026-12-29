import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nigerian_mushaf_app/mushaf/zoom.dart';
import 'package:nigerian_mushaf_app/state/shortcuts.dart';

void main() {
  group('KeyCombo', () {
    test('encode / decode round-trip', () {
      const combos = [
        KeyCombo(LogicalKeyboardKey.keyF, ctrl: true),
        KeyCombo(LogicalKeyboardKey.pageDown, shift: true),
        KeyCombo(LogicalKeyboardKey.equal, meta: true, alt: true),
        KeyCombo.char('?'),
      ];
      for (final c in combos) {
        expect(KeyCombo.decode(c.encode()), c);
      }
      expect(KeyCombo.decode('garbage'), isNull);
    });

    test('primary modifier is ⌘ on macOS, Ctrl elsewhere', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      final mac = KeyCombo.primary(LogicalKeyboardKey.keyF);
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      final linux = KeyCombo.primary(LogicalKeyboardKey.keyF);
      debugDefaultTargetPlatformOverride = null;
      expect(mac.meta && !mac.ctrl, isTrue);
      expect(linux.ctrl && !linux.meta, isTrue);
      expect(linux.label(), 'Ctrl+F');
    });
  });

  group('KeyBindings', () {
    test('assign takes a key away from its previous owner and persists', () {
      String? saved;
      final kb = KeyBindings(save: (s) => saved = s);
      const s = KeyCombo(LogicalKeyboardKey.keyS);
      expect(kb.ownerOf(s), ReaderAction.surahIndex);

      kb.assign(ReaderAction.search, s);
      expect(kb.ownerOf(s), ReaderAction.search);
      expect(kb.of(ReaderAction.surahIndex), isEmpty);
      expect(kb.isCustom(ReaderAction.search), isTrue);

      // Reloading from what was saved gives the same bindings.
      final again = KeyBindings(saved: saved, save: (_) {});
      expect(again.of(ReaderAction.search), kb.of(ReaderAction.search));
      expect(again.of(ReaderAction.surahIndex), isEmpty);

      kb.resetAll();
      expect(kb.ownerOf(s), ReaderAction.surahIndex);
      expect(saved, '{}');
    });

    test('every default key belongs to exactly one action', () {
      final kb = KeyBindings(save: (_) {});
      final seen = <KeyCombo, ReaderAction>{};
      for (final a in ReaderAction.values) {
        for (final c in kb.of(a)) {
          expect(seen.containsKey(c), isFalse, reason: '${c.label()} on ${seen[c]} and $a');
          seen[c] = a;
        }
      }
    });
  });

  group('ZoomController', () {
    test('moving past an edge gives back what was left', () {
      final z = ZoomController()..viewport = const Size(400, 800);
      z.zoomAt(Offset.zero, 2);
      expect(z.panBy(const Offset(-500, 30)), const Offset(-100, 30));
    });

    test('zoom keeps the point under the cursor fixed and clamps', () {
      final z = ZoomController()..viewport = const Size(400, 800);
      const focal = Offset(100, 200);
      z.zoomAt(focal, 2);
      expect(z.scale, 2);
      // Content point under the cursor before (100,200) is still there.
      expect((focal.dx - z.tx) / z.scale, closeTo(100, 1e-9));
      expect((focal.dy - z.ty) / z.scale, closeTo(200, 1e-9));

      z.zoomAt(focal, 100);
      expect(z.scale, ZoomController.maxScale);
      z.panBy(const Offset(10000, 10000));
      expect(z.tx, 0); // can't pan past the left/top edge
      z.panBy(const Offset(-1e6, -1e6));
      expect(z.tx, closeTo(400 * (1 - 5), 1e-9));
      z.reset(animate: false);
      expect(z.isZoomed, isFalse);
    });
  });

  testWidgets('Ctrl + wheel zooms, a plain wheel does not', (tester) async {
    final z = ZoomController();
    await tester.pumpWidget(MaterialApp(
      home: ZoomViewport(
        controller: z,
        onPinch: () {},
        onBeyond: (by) => by,
        onPush: (_) {},
        onTap: () {},
        child: const ColoredBox(color: Colors.white),
      ),
    ));
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    final at = tester.getCenter(find.byType(ColoredBox).last);

    await tester.sendEventToBinding(pointer.hover(at));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -120)));
    expect(z.scale, 1);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -120)));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(z.scale, greaterThan(1));
  });
}
