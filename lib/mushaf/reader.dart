import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mushaf_index_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/names.dart';
import '../nav/bars.dart';
import '../nav/index_panel.dart';
import '../nav/panels.dart';
import '../search/search_page.dart';
import '../state/app_state.dart';
import '../state/shortcuts.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';
import 'mushaf_page.dart';
import 'render/atlas_store.dart';
import 'render/page_view_box.dart';
import 'zoom.dart';

// Layouts:
//   page → PageView (portrait, sideways in landscape, two pages). It comes to
//          rest page by page, or not (continuous).
//   list → landscape, up and down, continuous: pages 90 % as wide as the
//          screen, one under another.
//   edge → landscape, up and down, page by page: the tall page scrolls inside
//          itself, and going on past its end turns the page.
enum _Layout { page, list, edge }

class MushafReader extends StatefulWidget {
  const MushafReader({super.key});
  @override
  State<MushafReader> createState() => _MushafReaderState();
}

class _MushafReaderState extends State<MushafReader> {
  late final Settings _s = context.settings;
  late final MushafData _data = context.app.data;
  late final ReaderController _reader = context.app.reader;
  ZoomController get _zoom => _reader.zoom;
  late final _gate = ReaderGate(_zoom);
  late final _physics = ReaderPhysics(_gate, parent: const ClampingScrollPhysics());

  PageController? _pc;
  ScrollController? _lc;
  String? _made;
  double _extent = 0;
  int _count = kTotalPages;
  final _focus = FocusNode(debugLabel: 'reader');

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onAnyKey);
    _zoom.zoomed.addListener(_reopen);
    _s.design.addListener(_onDesign);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onAnyKey);
    _zoom.zoomed.removeListener(_reopen);
    _s.design.removeListener(_onDesign);
    _wheelEnd?.cancel();
    _pc?.dispose();
    _lc?.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onDesign() => _data.loadAtlas(_s.design.value, initialPage: _s.lastPage.value);

  bool _onAnyKey(KeyEvent e) {
    if (e is KeyUpEvent) _reopen();
    return false;
  }

  /// A list laid out while the gate was closed can't be dragged until it's
  /// told that it can.
  void _reopen() {
    if (_gate.closed) return;
    for (final c in [_pc, _lc, ..._reader.inner.values]) {
      for (final p in c?.positions ?? const <ScrollPosition>[]) {
        p.context.setCanDrag(true);
      }
    }
  }

  // ── where we are ──────────────────────────────────────────────────────────

  void _syncPage() {
    final page = _pc?.positions.length == 1 ? _pc!.page : null;
    if (page == null) return;
    // (Only if the item shown no longer holds the current page: two pages at
    // once, on an odd one, doesn't change it to the even one.)
    if (_reader.itemFor(_s.lastPage.value) != page.round()) {
      _s.lastPage.value = page.round() * (_reader.isDual ? 2 : 1);
    }
    _data.atlas.prefetch(_s.lastPage.value);
  }

  void _syncList() {
    if (_lc?.positions.length != 1 || _extent <= 0) return;
    _s.lastPage.value = (_lc!.offset / _extent).round().clamp(0, kTotalPages - 1);
    _data.atlas.prefetch(_s.lastPage.value);
  }

  void _makeControllers(_Layout layout, bool dual, Axis axis, double extent) {
    final made = '$layout|$dual|$axis|${extent.round()}';
    if (made != _made) {
      final old = [_pc, _lc], page = _s.lastPage.value;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final c in old) {
          c?.dispose();
        }
        _zoom.reset(animate: false);
      });
      _pc = null;
      _lc = null;
      if (layout == _Layout.list) {
        _lc = ScrollController(initialScrollOffset: page * extent)..addListener(_syncList);
      } else {
        _pc = PageController(initialPage: dual ? page ~/ 2 : page)..addListener(_syncPage);
      }
      _made = made;
    }
    _extent = extent;
    _reader
      ..pageController = _pc
      ..listController = _lc
      ..isDual = dual
      ..useList = layout == _Layout.list
      ..itemExtent = extent;
  }

  // ── turning ───────────────────────────────────────────────────────────────

  void _turn(int by) {
    if (_zoom.isZoomed) return _turnZoomed(by);
    final pc = _pc;
    if (pc == null || !pc.hasClients) return _reader.step(by);
    _rest(((pc.page ?? 0).round() + by).clamp(0, _count - 1));
  }

  void _rest(int item) {
    final pc = _pc;
    if (pc == null || !pc.hasClients) return;
    final d = motion(context, 300);
    d == Duration.zero
        ? pc.jumpToPage(item)
        : pc.animateToPage(item, duration: d, curve: Curves.easeOutCubic);
  }

  /// The next page as close, from where it begins.
  void _turnZoomed(int by) {
    final from = _s.lastPage.value, z = _zoom;
    _reader.jumpToPage(
        _reader.isDual ? (_reader.itemFor(from) + by) * 2 : from + by, animate: false);
    if (_s.lastPage.value == from) return;
    final sideways = _s.scrollDirection.value == Axis.horizontal;
    z.setRaw(z.scale, sideways ? (by > 0 ? -1e9 : 0) : z.tx, !sideways && by < 0 ? -1e9 : 0);
    _reader.jumpTick.value++;
  }

  /// A second finger is down: a swipe under way goes back to its page.
  void _onPinch() {
    final pc = _pc;
    if (_gate.snap && pc != null && pc.hasClients) {
      final page = pc.page ?? 0;
      if ((page - page.round()).abs() > 1e-4) return _rest(page.round());
    }
    // (And one that scrolls stops where it is.)
    for (final c in [pc, _lc]) {
      if (c != null && c.hasClients) c.jumpTo(c.offset);
    }
  }

  /// A zoomed page is at its edge: what scrolls beneath goes on.
  Offset _onBeyond(Offset by) {
    double scroll(ScrollController? c, double d) {
      if (c == null || !c.hasClients) return d;
      final p = c.position, was = p.pixels;
      final to = (was - d / _zoom.scale).clamp(p.minScrollExtent, p.maxScrollExtent);
      if (to != was) p.jumpTo(to);
      return d + (to - was) * _zoom.scale;
    }

    final dy = scroll(_lc ?? _reader.inner[_s.lastPage.value], by.dy);
    if (_gate.snap || _pc == null) return Offset(by.dx, dy);
    // (Right to left: sideways, the pages come from the left.)
    return _s.scrollDirection.value == Axis.vertical
        ? Offset(by.dx, scroll(_pc, dy))
        : Offset(-scroll(_pc, -by.dx), dy);
  }

  void _onPush(Offset by) {
    if (!_gate.snap || _pc == null) return;
    if (_s.scrollDirection.value == Axis.horizontal) {
      if (by.dx.abs() > by.dy.abs()) _turnZoomed(by.dx > 0 ? 1 : -1);
    } else if (by.dy.abs() > by.dx.abs()) {
      _turnZoomed(by.dy < 0 ? 1 : -1);
    }
  }

  // ── wheel and trackpad, page by page ──────────────────────────────────────
  //
  // A page view takes each step of a wheel as "move a bit, then snap", so the
  // next step fights the snap. Here the page follows the fingers unsnapped;
  // once it has gone far enough (or at a wheel's notch) it turns, and the rest
  // of that scroll, momentum too, is ignored.

  static const _enough = 0.12; // of a page
  double? _wheelFrom;
  bool _innerMoved = false;
  Timer? _wheelEnd;

  void _onWheel(PointerSignalEvent e) {
    final pc = _pc;
    if (e is! PointerScrollEvent || _gate.closed || !_gate.snap) return;
    if (pc == null || !pc.hasClients || pc.page == null) return;
    _wheelEnd?.cancel();
    _wheelEnd = Timer(Duration(milliseconds: _gate.turned ? 160 : 120), _endWheel);
    if (_gate.turned) return;
    final inner = _reader.inner[_s.lastPage.value], dy = e.scrollDelta.dy;
    if (inner != null && inner.hasClients && dy.abs() > e.scrollDelta.dx.abs()) {
      // A tall page: it scrolls first. A scroll begun at its end turns.
      final p = inner.position;
      final atEnd = dy > 0 ? p.pixels >= p.maxScrollExtent - 1 : p.pixels <= p.minScrollExtent + 1;
      if (!atEnd) _innerMoved = true;
      if (!atEnd || _innerMoved && e.kind != PointerDeviceKind.mouse) return;
      _gate.turned = true;
      return _turn(dy > 0 ? 1 : -1);
    }
    _gate.wheeling = true;
    final before = pc.page!;
    _wheelFrom ??= before;
    // (Once the page view has moved by this step.)
    scheduleMicrotask(() {
      final from = _wheelFrom;
      if (!mounted || !pc.hasClients || _gate.turned || from == null) return;
      final mouse = e.kind == PointerDeviceKind.mouse;
      var d = (pc.page ?? before) - from;
      // (An upright wheel over pages that go sideways moves nothing.)
      if (mouse && d.abs() < 1e-6) d = e.scrollDelta.dy.sign;
      if (mouse ? d == 0 : d.abs() < _enough) return;
      _gate
        ..turned = true
        ..wheeling = false;
      _rest((from.round() + d.sign.toInt()).clamp(0, _count - 1));
    });
  }

  void _endWheel() {
    final turned = _gate.turned, from = _wheelFrom;
    _gate.turned = _gate.wheeling = _innerMoved = false;
    _wheelFrom = null;
    if (!mounted || turned || from == null || _gate.closed) return;
    if (((_pc?.page ?? from) - from.round()).abs() > 0.001) _rest(from.round());
  }

  // ── actions ───────────────────────────────────────────────────────────────

  /// The start of the next (or previous) of [starts], 1-based pages.
  void _toStart(Iterable<int> starts, int by) {
    final now = _s.lastPage.value + 1;
    final there = starts.where((p) => by > 0 ? p > now : p < now);
    if (there.isNotEmpty) _reader.jumpToPage((by > 0 ? there.first : there.last) - 1);
  }

  void _show(PageVisibility Function(PageVisibility) f) =>
      _s.visibility.value = f(_s.visibility.value);

  void _run(ReaderAction a) {
    final surahs = surahList.map((s) => s.page), juzs = juzList.map((j) => j.page);
    switch (a) {
      case ReaderAction.nextPage:
        _turn(1);
      case ReaderAction.prevPage:
        _turn(-1);
      case ReaderAction.firstPage:
        _reader.jumpToPage(0);
      case ReaderAction.lastPage:
        _reader.jumpToPage(kTotalPages - 1);
      case ReaderAction.nextSurah:
        _toStart(surahs, 1);
      case ReaderAction.prevSurah:
        _toStart(surahs, -1);
      case ReaderAction.nextJuz:
        _toStart(juzs, 1);
      case ReaderAction.prevJuz:
        _toStart(juzs, -1);
      case ReaderAction.zoomIn:
        _zoom.step(1.25);
      case ReaderAction.zoomOut:
        _zoom.step(0.8);
      case ReaderAction.zoomReset:
        _zoom.reset();
      case ReaderAction.search:
        openSearch(context);
      case ReaderAction.surahIndex:
        showIndex(context, IndexTab.surahs);
      case ReaderAction.juzIndex:
        showIndex(context, IndexTab.juzs);
      case ReaderAction.pageIndex:
        showIndex(context, IndexTab.pages);
      case ReaderAction.bookmarks:
        showIndex(context, IndexTab.bookmarks);
      case ReaderAction.toggleBookmark:
        _s.toggleBookmark(_s.lastPage.value);
      case ReaderAction.appearance:
        showAppearance(context);
      case ReaderAction.pageLayout:
        showPageOptions(context);
      case ReaderAction.reading:
        showReading(context);
      case ReaderAction.more:
        showMore(context);
      case ReaderAction.cycleTheme:
        _s.theme.value =
            AppTheme.values[(_s.theme.value.index + 1) % AppTheme.values.length];
      case ReaderAction.menu:
        _reader.bars.value = !_reader.bars.value;
      case ReaderAction.help:
        Navigator.of(context).pushNamed('/shortcuts_page');
      case ReaderAction.dualPage:
        _s.dualPage.value = !_s.dualPage.value;
      case ReaderAction.direction:
        _s.scrollDirection.value = flipAxis(_s.scrollDirection.value);
      case ReaderAction.scrollMode:
        _s.scrollMode.value = !_s.scrollMode.value;
      case ReaderAction.toggleDesign:
        _s.design.value =
            _s.design.value == PageDesign.top ? PageDesign.classic : PageDesign.top;
      case ReaderAction.toggleBorders:
        _show((v) => v.copyWith(borders: !v.borders));
      case ReaderAction.toggleMargins:
        _show((v) => v.copyWith(margins: !v.margins));
      case ReaderAction.toggleHeader:
        _show((v) => v.copyWith(header: !v.header));
      case ReaderAction.toggleFooter:
        _show((v) => v.copyWith(footer: !v.footer));
    }
  }

  /// Esc: the bars away, else back to the page's own size.
  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    if (_reader.bars.value) {
      _reader.bars.value = false;
    } else if (_zoom.isZoomed) {
      _zoom.reset();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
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
          ReaderIntent: CallbackAction<ReaderIntent>(onInvoke: (i) => _run(i.action)),
        },
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: PageStyleScope(
            child: ListenableBuilder(
              listenable: Listenable.merge([_s.scrollDirection, _s.scrollMode, _s.dualPage]),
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
    final tall = landscape && !dual; // pages as wide as the screen, that scroll
    final layout = !tall || axis == Axis.horizontal
        ? _Layout.page
        : _s.scrollMode.value
            ? _Layout.list
            : _Layout.edge;
    final extent = layout == _Layout.list ? size.width * 0.9 / style.aspect : 0.0;
    _gate.snap = !_s.scrollMode.value;
    _count = dual ? kTotalPages ~/ 2 : kTotalPages;
    _makeControllers(layout, dual, axis, extent);

    Widget view = layout == _Layout.list
        ? ListView.builder(
            key: ValueKey(_made),
            controller: _lc,
            itemExtent: extent,
            itemCount: _count,
            physics: _physics,
            itemBuilder: (_, i) => Center(
              child: SizedBox(
                width: size.width * 0.9,
                height: extent,
                child: PageCanvas(index: i),
              ),
            ),
          )
        : Listener(
            onPointerSignal: _onWheel,
            child: PageView.builder(
              key: ValueKey(_made),
              controller: _pc,
              scrollDirection: axis,
              // (ReaderPhysics snaps; the page view's own would be put over it.)
              pageSnapping: false,
              allowImplicitScrolling: true,
              physics: _physics,
              itemCount: _count,
              itemBuilder: (_, i) => dual
                  ? _Spread(i)
                  : tall
                      ? WidePage(
                          index: i, gate: _gate, onTurn: layout == _Layout.edge ? _turn : null)
                      : FittedPage(index: i),
            ),
          );
    view = Directionality(
      // The next page is on the left, whatever the app's language.
      textDirection: axis == Axis.horizontal ? TextDirection.rtl : TextDirection.ltr,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context)
            .copyWith(scrollbars: false, dragDevices: PointerDeviceKind.values.toSet()),
        child: view,
      ),
    );

    return ColoredBox(
      color: style.palette.surround,
      child: Stack(children: [
        Positioned.fill(
          child: ZoomViewport(
            controller: _zoom,
            onPinch: _onPinch,
            onBeyond: _onBeyond,
            onPush: _onPush,
            onTap: () => _reader.bars.value = !_reader.bars.value,
            child: _JumpFade(tick: _reader.jumpTick, child: view),
          ),
        ),
        const Positioned.fill(child: IgnorePointer(child: _DimOverlay())),
        Positioned(
          left: 0,
          right: 0,
          bottom: 18,
          child: SafeArea(
            minimum: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: FittedBox(
                  fit: BoxFit.scaleDown, child: _PageIndicator(dark: style.palette.isDark)),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 18,
          child: SafeArea(child: Center(child: _ZoomIndicator(dark: style.palette.isDark))),
        ),
        Positioned.fill(child: ReaderBars(run: _run)),
      ]),
    );
  }
}

// ── Pieces ──────────────────────────────────────────────────────────────────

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

/// "Al-Baqarah · Page 42 · Juz 3", shown while the page changes and with the
/// bars.
class _PageIndicator extends StatefulWidget {
  const _PageIndicator({required this.dark});
  final bool dark;
  @override
  State<_PageIndicator> createState() => _PageIndicatorState();
}

class _PageIndicatorState extends State<_PageIndicator> {
  late final Pref<int> _page = context.settings.lastPage;
  late final ValueNotifier<bool> _bars = context.app.reader.bars;
  bool _visible = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _page.addListener(_show);
    _bars.addListener(_show);
  }

  void _show() {
    setState(() => _visible = true);
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 1300), () {
      if (mounted && !_bars.value) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _page.removeListener(_show);
    _bars.removeListener(_show);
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
                '${surahForPage(p).nameIn(context)}  ·  ${l.pageN(numeral(context, p))}  ·  ${l.juzN(numeral(context, juzForPage(p)))}',
                style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.2),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
