import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/mushaf_index_data.dart';
import '../l10n/app_localizations.dart';
import '../nav/nav_rail.dart';
import '../nav/sheets.dart';
import '../pages/shortcuts_page.dart';
import '../search/search_delegate.dart';
import '../state/app_state.dart';
import '../state/shortcuts.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';
import 'mushaf_page.dart';
import 'render/page_view_box.dart';
import 'zoom.dart';

// Layouts:
//   page → PageView (portrait, landscape-horizontal, dual). Scroll mode turns
//          snapping off; Swipe snaps.
//   list → landscape + vertical + Scroll: tall 90 %-width items, continuous.
//   edge → landscape + vertical + Swipe: the tall page scrolls inside itself
//          and over-scrolling moves to the next/previous page.
enum _Layout { page, list, edge }

class MushafReader extends StatefulWidget {
  const MushafReader({super.key});
  @override
  State<MushafReader> createState() => _MushafReaderState();
}

class _MushafReaderState extends State<MushafReader> {
  late final Settings _s = context.settings;
  late final ReaderController _reader = context.app.reader;

  PageController? _pc;
  ScrollController? _lc;
  String? _sig;
  double _itemExtent = 0;
  final _focus = FocusNode(debugLabel: 'reader');

  OverlayEntry? _overlay;
  final _railKey = GlobalKey<NavRailState>();

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_trackModifiers);
  }

  @override
  void dispose() {
    _wheelQuiet?.cancel();
    HardwareKeyboard.instance.removeHandler(_trackModifiers);
    _pc?.dispose();
    _lc?.dispose();
    _focus.dispose();
    _overlay?.remove();
    super.dispose();
  }

  /// While Ctrl/⌘ is held, paging is locked so Ctrl+wheel only zooms.
  bool _trackModifiers(KeyEvent _) {
    _reader.modifierHeld.value = ZoomViewport.modifierHeld;
    return false;
  }

  // ── Scroll position → current page ────────────────────────────────────────
  void _syncPage() {
    final pc = _pc;
    if (pc == null || !pc.hasClients || pc.page == null) return;
    final item = pc.page!.round();
    // Only write when the visible item no longer holds the current page, so
    // turning on dual mode on an odd page doesn't rewrite it to the even one.
    if (_reader.itemFor(_s.lastPage.value) != item) {
      _s.lastPage.value = _reader.isDual ? item * 2 : item;
    }
    context.app.data.atlas.prefetch(_s.lastPage.value);
  }

  void _syncList() {
    final lc = _lc;
    if (lc == null || !lc.hasClients || _itemExtent <= 0) return;
    _s.lastPage.value = (lc.offset / _itemExtent).round().clamp(0, kTotalPages - 1);
    context.app.data.atlas.prefetch(_s.lastPage.value);
  }

  void _ensureControllers(_Layout layout, bool dual, Axis axis, double extent) {
    _itemExtent = extent;
    final sig = '$layout|$dual|$axis|${layout == _Layout.list ? extent.round() : 0}';
    if (sig != _sig) {
      final page = _s.lastPage.value;
      final oldPc = _pc, oldLc = _lc;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        oldPc?.dispose();
        oldLc?.dispose();
      });
      _pc = null;
      _lc = null;
      if (layout == _Layout.list) {
        _lc = ScrollController(initialScrollOffset: page * extent)..addListener(_syncList);
      } else {
        _pc = PageController(initialPage: dual ? page ~/ 2 : page)
          ..addListener(_syncPage);
      }
      _sig = sig;
    }
    _reader
      ..pageController = _pc
      ..listController = _lc
      ..isDual = dual
      ..useList = layout == _Layout.list
      ..itemExtent = extent;
  }

  // ── Nav rail overlay ──────────────────────────────────────────────────────
  void _toggleRail() {
    if (_overlay != null) return _closeRail();
    final entry = OverlayEntry(
      builder: (_) => NavRail(key: _railKey, onClose: _closeRail, onAction: _run),
    );
    _overlay = entry;
    Overlay.of(context).insert(entry);
  }

  /// [instant] skips the exit animation — used when the rail hands over to a
  /// sheet or page, so only one animation plays.
  void _closeRail({bool instant = false}) {
    final entry = _overlay;
    if (entry == null) return;
    void remove() {
      if (entry.mounted) entry.remove();
      entry.dispose();
      if (identical(_overlay, entry)) _overlay = null;
    }

    final st = _railKey.currentState;
    (st == null || instant) ? remove() : st.animateOut(remove);
  }

  void _step(int delta) {
    final pc = _pc;
    if (pc != null && pc.hasClients) {
      final d = motion(context, 340);
      if (d == Duration.zero) {
        pc.jumpToPage((pc.page ?? 0).round() + delta);
      } else {
        delta < 0
            ? pc.previousPage(duration: d, curve: Curves.easeOutCubic)
            : pc.nextPage(duration: d, curve: Curves.easeOutCubic);
      }
    } else {
      _reader.step(delta);
    }
  }

  // ── Wheel / trackpad paging (swipe mode) ──────────────────────────────────
  //
  // A PageView treats every wheel/trackpad event as "move a bit, then snap
  // to the nearest page", so the next event fights the snap and trackpad
  // swipes jitter. Instead:
  //  * while a swipe is under way the snap is off (_WheelAwarePagePhysics)
  //    and the page follows the fingers;
  //  * as soon as it has moved far enough (or on a mouse-wheel notch) the
  //    page turn is committed and animated straight away, and the rest of
  //    that gesture — including trackpad momentum — is ignored;
  //  * a swipe too small to commit springs back once the events stop.

  static const _commitFraction = 0.12; // of a page
  final _wheel = _WheelGesture();
  int _itemCount = 0;
  double? _wheelStart;
  Timer? _wheelQuiet;

  void _onWheel(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    if (_reader.zoomed.value || _reader.modifierHeld.value) return;
    final pc = _pc;
    if (pc == null || !pc.hasClients || pc.page == null) return;

    // The gesture ends when its events (momentum included) stop.
    _wheelQuiet?.cancel();
    _wheelQuiet = Timer(
        Duration(milliseconds: _wheel.committed ? 160 : 120), _endWheel);
    if (_wheel.committed) return; // the page is already turning

    // This listener sits above the PageView, so it runs before the
    // PageView applies the event: just in time to switch the snap off.
    _wheel.active = true;
    final before = pc.page!;
    _wheelStart ??= before;
    final mouse = e.kind == PointerDeviceKind.mouse;

    // Runs after the PageView has applied this event.
    scheduleMicrotask(() {
      final start = _wheelStart;
      if (!mounted || !pc.hasClients || _wheel.committed || start == null) return;
      var d = (pc.page ?? before) - start;
      // e.g. a vertical wheel over the horizontal mushaf moves nothing.
      if (mouse && d.abs() < 1e-6) d = e.scrollDelta.dy.sign * 1.0;
      if (mouse ? d != 0 : d.abs() >= _commitFraction) {
        _wheel.committed = true; // also blocks further wheel scrolling
        _wheel.active = false;
        _animateToItem((start.round() + d.sign.toInt()).clamp(0, _itemCount - 1));
      }
    });
  }

  void _endWheel() {
    final committed = _wheel.committed;
    _wheel.committed = false;
    _wheel.active = false;
    final start = _wheelStart;
    _wheelStart = null;
    final pc = _pc;
    if (committed || !mounted || pc == null || !pc.hasClients || start == null) return;
    // Too small to turn the page: spring back.
    final home = start.round();
    if (((pc.page ?? start) - home).abs() > 0.001) _animateToItem(home);
  }

  void _animateToItem(int item) {
    final pc = _pc;
    if (pc == null || !pc.hasClients) return;
    final d = motion(context, 280);
    d == Duration.zero
        ? pc.jumpToPage(item)
        : pc.animateToPage(item, duration: d, curve: Curves.easeOutCubic);
  }

  // ── Keyboard actions ──────────────────────────────────────────────────────

  /// Start page (0-based) of the next / previous section boundary in
  /// [starts] (1-based start pages), relative to the current page.
  int? _boundary(Iterable<int> starts, int dir) {
    final cur = _s.lastPage.value + 1;
    int? best;
    for (final p in starts) {
      if (dir > 0 && p > cur && (best == null || p < best)) best = p;
      if (dir < 0 && p < cur && (best == null || p > best)) best = p;
    }
    return best == null ? null : best - 1;
  }

  void _jumpTo(int? page) {
    if (page != null) _reader.jumpToPage(page);
  }

  void _setVisibility(PageVisibility Function(PageVisibility v) f) =>
      _s.visibility.value = f(_s.visibility.value);

  static const _keepsRail = {
    ReaderAction.dualPage,
    ReaderAction.direction,
    ReaderAction.scrollMode,
    ReaderAction.toggleBookmark,
    ReaderAction.cycleTheme,
    ReaderAction.toggleBorders,
    ReaderAction.toggleMargins,
    ReaderAction.toggleHeader,
    ReaderAction.toggleFooter,
  };

  void _run(ReaderAction a) {
    // Anything that opens UI hands over from the rail without a double
    // animation; quick toggles keep the rail open so the change is visible.
    if (a != ReaderAction.menu && !_keepsRail.contains(a)) _closeRail(instant: true);
    final surahStarts = surahList.map((s) => s.page);
    final juzStarts = juzList.map((j) => j.page);
    switch (a) {
      case ReaderAction.nextPage:
        _step(1);
      case ReaderAction.prevPage:
        _step(-1);
      case ReaderAction.firstPage:
        _reader.jumpToPage(0);
      case ReaderAction.lastPage:
        _reader.jumpToPage(kTotalPages - 1);
      case ReaderAction.nextSurah:
        _jumpTo(_boundary(surahStarts, 1));
      case ReaderAction.prevSurah:
        _jumpTo(_boundary(surahStarts, -1));
      case ReaderAction.nextJuz:
        _jumpTo(_boundary(juzStarts, 1));
      case ReaderAction.prevJuz:
        _jumpTo(_boundary(juzStarts, -1));
      case ReaderAction.goToPage:
        showGoToPageDialog(context);
      case ReaderAction.zoomIn:
        _reader.zoom.step(1.25);
      case ReaderAction.zoomOut:
        _reader.zoom.step(0.8);
      case ReaderAction.zoomReset:
        _reader.zoom.reset();
      case ReaderAction.toggleZoom:
        _reader.setZoomMode(!_reader.zoomed.value);
      case ReaderAction.search:
        openSearch(context);
      case ReaderAction.surahIndex:
        Navigator.of(context).pushNamed('/surah_index_page');
      case ReaderAction.juzIndex:
        Navigator.of(context).pushNamed('/juz_index_page');
      case ReaderAction.pageIndex:
        Navigator.of(context).pushNamed('/page_index_page');
      case ReaderAction.verseIndex:
        Navigator.of(context).pushNamed('/verse_index_page');
      case ReaderAction.toggleBookmark:
        _s.toggleBookmark(_s.lastPage.value);
      case ReaderAction.bookmarks:
        showBookmarksSheet(context);
      case ReaderAction.pageLayout:
        showPageLayoutSheet(context);
      case ReaderAction.cycleTheme:
        const order = AppTheme.values;
        _s.theme.value = order[(order.indexOf(_s.theme.value) + 1) % order.length];
      case ReaderAction.menu:
        _toggleRail();
      case ReaderAction.help:
        showShortcutsHelp(context);
      case ReaderAction.dualPage:
        _s.dualPage.value = !_s.dualPage.value;
      case ReaderAction.direction:
        _s.scrollDirection.value =
            _s.scrollDirection.value == Axis.vertical ? Axis.horizontal : Axis.vertical;
      case ReaderAction.scrollMode:
        _s.scrollMode.value = !_s.scrollMode.value;
      case ReaderAction.toggleBorders:
        _setVisibility((v) => v.copyWith(borders: !v.borders));
      case ReaderAction.toggleMargins:
        _setVisibility((v) => v.copyWith(margins: !v.margins));
      case ReaderAction.toggleHeader:
        _setVisibility((v) => v.copyWith(header: !v.header));
      case ReaderAction.toggleFooter:
        _setVisibility((v) => v.copyWith(footer: !v.footer));
    }
  }

  /// Esc: close the rail, else leave zoom mode.
  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (_overlay != null) {
      _closeRail();
      return KeyEventResult.handled;
    }
    if (_reader.zoomed.value) {
      _reader.setZoomMode(false);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s.keyBindings,
      builder: (context, child) => Shortcuts(
        shortcuts: _s.keyBindings.shortcuts(ReaderIntent.new),
        child: child!,
      ),
      child: Actions(
        actions: {
          ReaderIntent: CallbackAction<ReaderIntent>(onInvoke: (i) {
            _run(i.action);
            return null;
          }),
        },
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: PageStyleScope(
            child: ListenableBuilder(
              listenable: Listenable.merge([
                _s.scrollDirection,
                _s.scrollMode,
                _s.dualPage,
                _reader.zoomed,
                _reader.modifierHeld,
              ]),
              builder: (context, _) => _buildView(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildView(BuildContext context) {
    final style = PageStyle.of(context);
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height;
    final dual = _s.dualPage.value;
    final axis = _s.scrollDirection.value;
    final scrollMode = _s.scrollMode.value;
    final zoom = _reader.zoomed.value;
    // Paging is locked while zoomed and while Ctrl/⌘ is held (so Ctrl+wheel
    // zooms instead of turning pages).
    final locked = zoom || _reader.modifierHeld.value;

    final landscapeVert = landscape && axis == Axis.vertical && !dual;
    final layout = landscapeVert
        ? (scrollMode ? _Layout.list : _Layout.edge)
        : _Layout.page;
    final extent = layout == _Layout.list ? size.width * 0.9 / style.aspect : 0.0;
    _ensureControllers(layout, dual, axis, extent);

    final wide = landscape && !dual && axis == Axis.horizontal;
    final count = dual ? (kTotalPages / 2).ceil() : kTotalPages;

    Widget item(int i) {
      if (dual) return _Spread(i);
      if (wide) return WidePage(index: i);
      return FittedPage(index: i);
    }

    Widget view;
    switch (layout) {
      case _Layout.list:
        view = ListView.builder(
          controller: _lc,
          itemExtent: extent,
          itemCount: count,
          physics: locked ? const NeverScrollableScrollPhysics() : const ClampingScrollPhysics(),
          itemBuilder: (_, i) => Center(
            child: SizedBox(
              width: size.width * 0.9,
              height: extent,
              child: PageCanvas(index: i),
            ),
          ),
        );
      case _Layout.edge:
        view = PageView.builder(
          controller: _pc,
          scrollDirection: Axis.vertical,
          physics: const NeverScrollableScrollPhysics(),
          allowImplicitScrolling: true,
          itemCount: count,
          itemBuilder: (_, i) =>
              WidePage(index: i, onPrev: () => _step(-1), onNext: () => _step(1)),
        );
      case _Layout.page:
        view = PageView.builder(
          controller: _pc,
          scrollDirection: axis,
          // Snapping comes from _WheelAwarePagePhysics in swipe mode; the
          // built-in flag would wrap it in a plain PageScrollPhysics and
          // bring the wheel jitter back.
          pageSnapping: false,
          allowImplicitScrolling: true,
          physics: locked
              ? const NeverScrollableScrollPhysics()
              : (scrollMode ? const ClampingScrollPhysics() : _WheelAwarePagePhysics(_wheel)),
          itemCount: count,
          itemBuilder: (_, i) => item(i),
        );
        _itemCount = count;
        if (!scrollMode) {
          view = Listener(onPointerSignal: _onWheel, child: view);
        }
        if (axis == Axis.horizontal) {
          view = Directionality(textDirection: TextDirection.rtl, child: view);
        }
    }

    view = ScrollConfiguration(
      // Let mouse and trackpad drag pages too (web / desktop).
      behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      }),
      child: view,
    );

    return ColoredBox(
      color: style.palette.surround,
      child: Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleRail,
            child: ZoomViewport(
              controller: _reader.zoom,
              zoomMode: zoom,
              onExit: () => _reader.setZoomMode(false),
              child: _JumpFade(tick: _reader.jumpTick, child: view),
            ),
          ),
        ),
        const Positioned.fill(child: IgnorePointer(child: _DimOverlay())),
        Positioned(
          left: 0,
          right: 0,
          bottom: 18,
          child: Center(child: _PageIndicator(dark: style.palette.isDark)),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 18,
          child: Center(child: _ZoomIndicator(dark: style.palette.isDark)),
        ),
        _ZoomControls(
          visible: zoom,
          axis: axis,
          onPrev: () => _step(-1),
          onNext: () => _step(1),
          onExit: () => _reader.setZoomMode(false),
        ),
      ]),
    );
  }
}

// ── Pieces ──────────────────────────────────────────────────────────────────

class _WheelGesture {
  /// A swipe is in progress: don't snap after each event.
  bool active = false;

  /// The page turn has started: ignore the rest of the gesture.
  bool committed = false;
}

/// Page snapping, except while a wheel/trackpad gesture is in progress:
/// then the "settle" after each event is skipped so events don't fight a
/// snap animation. The reader snaps once the gesture ends.
class _WheelAwarePagePhysics extends PageScrollPhysics {
  const _WheelAwarePagePhysics(this.wheel, {super.parent});
  final _WheelGesture wheel;

  @override
  _WheelAwarePagePhysics applyTo(ScrollPhysics? ancestor) =>
      _WheelAwarePagePhysics(wheel, parent: buildParent(ancestor));

  /// Scrollable checks this for every wheel event: refusing it while a page
  /// turn is committed keeps trackpad momentum from interrupting it. (Drag
  /// enablement is only evaluated on layout, so touch/mouse drags are
  /// unaffected.)
  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      !wheel.committed && super.shouldAcceptUserOffset(position);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (wheel.active && velocity == 0 && !position.outOfRange) return null;
    return super.createBallisticSimulation(position, velocity);
  }
}

class _Spread extends StatelessWidget {
  const _Spread(this.spread);
  final int spread;
  @override
  Widget build(BuildContext context) {
    final right = spread * 2, left = spread * 2 + 1;
    return Row(textDirection: TextDirection.ltr, children: [
      Expanded(
        child: left < kTotalPages
            ? FittedPage(index: left, alignment: Alignment.centerRight)
            : const SizedBox.shrink(),
      ),
      Expanded(child: FittedPage(index: right, alignment: Alignment.centerLeft)),
    ]);
  }
}

/// "150 %" pill shown briefly while the zoom changes.
class _ZoomIndicator extends StatefulWidget {
  const _ZoomIndicator({required this.dark});
  final bool dark;
  @override
  State<_ZoomIndicator> createState() => _ZoomIndicatorState();
}

class _ZoomIndicatorState extends State<_ZoomIndicator> {
  late final ZoomController _zoom = context.app.reader.zoom;
  double _last = 1;
  bool _visible = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_changed);
  }

  void _changed() {
    if ((_zoom.scale - _last).abs() < 0.005) return; // pan only
    _last = _zoom.scale;
    setState(() => _visible = true);
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _zoom.removeListener(_changed);
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.dark ? const Color(0xE61E2336) : const Color(0xE623305E);
    return IgnorePointer(
      child: AnimatedOpacity(
        duration: motion(context, 200),
        opacity: _visible ? 1 : 0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const HIcon(HIcons.zoomIn, size: 14, color: Color(0xFFE39B4C)),
            const SizedBox(width: 6),
            Text('${(_zoom.scale * 100).round()} %',
                style: const TextStyle(color: Colors.white, fontSize: 13)),
          ]),
        ),
      ),
    );
  }
}

class _DimOverlay extends StatelessWidget {
  const _DimOverlay();
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: context.settings.screenDim,
      builder: (_, dim, _) => dim < 0.01
          ? const SizedBox.shrink()
          : ColoredBox(color: Colors.black.withValues(alpha: dim)),
    );
  }
}

/// Briefly dips the reader when a far jump happens, so the page change reads
/// as intentional instead of a hard cut.
class _JumpFade extends StatefulWidget {
  const _JumpFade({required this.tick, required this.child});
  final ValueNotifier<int> tick;
  final Widget child;
  @override
  State<_JumpFade> createState() => _JumpFadeState();
}

class _JumpFadeState extends State<_JumpFade> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360), value: 1);

  @override
  void initState() {
    super.initState();
    widget.tick.addListener(_play);
  }

  void _play() {
    if (reduceMotion(context)) return;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    widget.tick.removeListener(_play);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) => _c.value >= 1
          ? child!
          : Opacity(opacity: Curves.easeOut.transform(_c.value) * 0.75 + 0.25, child: child),
    );
  }
}

/// "Page 42 · Al-Baqarah · Juzʾ 3" pill shown while the page changes.
class _PageIndicator extends StatefulWidget {
  const _PageIndicator({required this.dark});
  final bool dark;
  @override
  State<_PageIndicator> createState() => _PageIndicatorState();
}

class _PageIndicatorState extends State<_PageIndicator> {
  late final Pref<int> _page = context.settings.lastPage;
  bool _visible = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _page.addListener(_show);
  }

  void _show() {
    setState(() => _visible = true);
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 1300), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _page.removeListener(_show);
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = _page.value + 1;
    final bg = widget.dark ? const Color(0xE61E2336) : const Color(0xE623305E);
    return IgnorePointer(
      child: AnimatedSlide(
        duration: motion(context, 260),
        curve: Curves.easeOutCubic,
        offset: _visible ? Offset.zero : const Offset(0, 0.6),
        child: AnimatedOpacity(
          duration: motion(context, 260),
          opacity: _visible ? 1 : 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 10)],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const HIcon(HIcons.star, size: 12, color: Color(0xFFE39B4C)),
              const SizedBox(width: 8),
              Text(
                '${l.bookmarkPage(p)}  ·  ${surahNameForPage(p)}  ·  ${l.juzListTitle(juzForPage(p))}',
                style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.2),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({
    required this.visible,
    required this.axis,
    required this.onPrev,
    required this.onNext,
    required this.onExit,
  });
  final bool visible;
  final Axis axis;
  final VoidCallback onPrev, onNext, onExit;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final v = axis == Axis.vertical;
    final children = <Widget>[
      IconButton(
          icon: HIcon(v ? HIcons.chevronDown : HIcons.chevronLeft), onPressed: onNext),
      IconButton(icon: const HIcon(HIcons.zoomOut), onPressed: onExit),
      IconButton(
          icon: HIcon(v ? HIcons.chevronUp : HIcons.chevronRight), onPressed: onPrev),
    ];
    final bar = Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: cs.outlineVariant),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 12)],
      ),
      padding: const EdgeInsets.all(4),
      child: IconTheme(
        data: IconThemeData(color: cs.primary),
        child: v
            ? Column(mainAxisSize: MainAxisSize.min, children: children)
            : Row(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
    final d = motion(context, 260);
    return Positioned(
      right: v ? 16 : 0,
      left: v ? null : 0,
      bottom: v ? 40 : 64,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          duration: d,
          curve: Curves.easeOutCubic,
          offset: visible ? Offset.zero : (v ? const Offset(1.4, 0) : const Offset(0, 1.4)),
          child: AnimatedOpacity(
            duration: d,
            opacity: visible ? 1 : 0,
            child: v ? bar : Center(child: bar),
          ),
        ),
      ),
    );
  }
}
