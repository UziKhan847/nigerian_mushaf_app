import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../state/app_state.dart';
import '../state/shortcuts.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';
import 'sheets.dart';

/// The reader's side panel.
///
/// Performance notes (it used to stutter):
/// * the panel is one [RepaintBoundary]: recorded once, then only moved by
///   the slide — icons, labels and the blurred shadow aren't redrawn per frame;
/// * no per-item fade/slide (those were ~18 opacity layers per frame);
/// * the scrim animates its colour instead of using an opacity layer;
/// * opening a sheet or page removes the rail instantly, so two animations
///   never run at once.
class NavRail extends StatefulWidget {
  const NavRail({super.key, required this.onClose, required this.onAction});

  final void Function({bool instant}) onClose;

  /// Runs a reader action (same path as the keyboard shortcuts).
  final void Function(ReaderAction) onAction;

  @override
  State<NavRail> createState() => NavRailState();
}

class NavRailState extends State<NavRail> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final CurvedAnimation _curve =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
  late final Animation<Offset> _slide =
      Tween(begin: const Offset(1, 0), end: Offset.zero).animate(_curve);
  bool _out = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      reduceMotion(context) ? _c.value = 1 : _c.forward();
    });
  }

  void animateOut(VoidCallback done) {
    if (_out) return;
    _out = true;
    if (reduceMotion(context)) return done();
    _c.animateBack(0, duration: const Duration(milliseconds: 180)).whenComplete(done);
  }

  @override
  void dispose() {
    _curve.dispose();
    _c.dispose();
    super.dispose();
  }

  void _sheet(void Function(BuildContext) open) {
    final ctx = context;
    widget.onClose(instant: true);
    open(ctx);
  }

  void _route(String name) {
    final nav = Navigator.of(context);
    widget.onClose(instant: true);
    nav.pushNamed(name);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = context.app;
    final s = app.settings;
    final reader = app.reader;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final desktop = isDesktopLike;

    final panel = dark ? cs.surfaceContainerHigh : Heritage.indigo;
    final fg = dark ? cs.onSurfaceVariant : const Color(0xFFD9DDF0);
    final active = dark ? cs.primary : Heritage.ochreBright;

    String? tip(String label, ReaderAction? a) {
      if (!desktop) return null;
      final k = a == null ? null : s.keyBindings.primaryLabel(a);
      final name = label.replaceAll('\n', ' ');
      return k == null ? name : '$name  ($k)';
    }

    _RailItem act(HIcons icon, String label, ReaderAction a, {bool on = false}) =>
        _RailItem(icon, label, () => widget.onAction(a), active: on, tooltip: tip(label, a));

    final groups = <List<Widget>>[
      [
        act(HIcons.search, l.navSearch, ReaderAction.search),
        act(HIcons.surahs, l.navSurahIndex, ReaderAction.surahIndex),
        act(HIcons.juz, l.navJuzIndex, ReaderAction.juzIndex),
        act(HIcons.pages, l.navPageIndex, ReaderAction.pageIndex),
        act(HIcons.verses, l.navVerseIndex, ReaderAction.verseIndex),
        ValueListenableBuilder(
          valueListenable: s.bookmarks,
          builder: (_, marks, _) {
            final on = marks.contains(s.lastPage.value);
            return act(on ? HIcons.bookmarkFilled : HIcons.bookmark, l.navBookmarks,
                ReaderAction.bookmarks, on: on);
          },
        ),
      ],
      [
        ValueListenableBuilder(
          valueListenable: s.theme,
          builder: (_, t, _) => _RailItem(themeIcon(t), l.navTheme,
              () => _sheet(showThemeSheet), tooltip: tip(l.navTheme, ReaderAction.cycleTheme)),
        ),
        _RailItem(HIcons.palette, l.navPageColour, () => _sheet(showPageColourSheet),
            tooltip: tip(l.navPageColour, null)),
        act(HIcons.pageLayout, l.navPageLayout, ReaderAction.pageLayout),
        ValueListenableBuilder(
          valueListenable: s.screenDim,
          builder: (_, d, _) => _RailItem(HIcons.lamp, l.navBrightness,
              () => _sheet(showBrightnessSheet),
              active: d > 0.01, tooltip: tip(l.navBrightness, null)),
        ),
        _RailItem(HIcons.language, l.navLanguage, () => _sheet(showLanguageSheet),
            tooltip: tip(l.navLanguage, null)),
      ],
      [
        ValueListenableBuilder(
          valueListenable: s.scrollDirection,
          builder: (_, a, _) => act(
            a == Axis.vertical ? HIcons.vertical : HIcons.horizontal,
            a == Axis.vertical ? l.navVertical : l.navHorizontal,
            ReaderAction.direction,
          ),
        ),
        ValueListenableBuilder(
          valueListenable: s.scrollMode,
          builder: (_, m, _) => act(
            m ? HIcons.scrollMode : HIcons.swipeMode,
            m ? l.navScrollMode : l.navSwipeMode,
            ReaderAction.scrollMode,
          ),
        ),
        ValueListenableBuilder(
          valueListenable: s.dualPage,
          builder: (_, d, _) =>
              act(HIcons.dualPage, l.navDualPage, ReaderAction.dualPage, on: d),
        ),
        ValueListenableBuilder(
          valueListenable: reader.zoomed,
          builder: (_, z, _) => act(z ? HIcons.zoomOut : HIcons.zoomIn,
              z ? l.navExitZoom : l.navZoomPage, ReaderAction.toggleZoom, on: z),
        ),
      ],
      [
        if (desktop)
          _RailItem(HIcons.keyboard, l.navShortcuts, () => _route('/shortcuts_page'),
              tooltip: tip(l.navShortcuts, ReaderAction.help)),
        _RailItem(HIcons.info, l.navAbout, () => _route('/about_page'),
            tooltip: tip(l.navAbout, null)),
      ],
    ];

    final items = <Widget>[];
    for (var gi = 0; gi < groups.length; gi++) {
      if (gi > 0) {
        items.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
          child: ZigzagDivider(color: active.withValues(alpha: 0.5), height: 7),
        ));
      }
      items.addAll(groups[gi]);
    }

    return Stack(children: [
      // Scrim: animated colour, no opacity layer.
      Positioned.fill(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onClose,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) =>
                ColoredBox(color: Color.fromRGBO(0, 0, 0, 0.4 * _c.value)),
          ),
        ),
      ),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: SlideTransition(
          position: _slide,
          textDirection: Directionality.of(context),
          child: RepaintBoundary(
            child: Container(
              decoration: BoxDecoration(
                color: panel,
                borderRadius: const BorderRadiusDirectional.horizontal(start: Radius.circular(26))
                    .resolve(Directionality.of(context)),
                boxShadow: const [
                  BoxShadow(color: Color(0x38000000), blurRadius: 14, offset: Offset(-3, 0)),
                ],
              ),
              child: SafeArea(
                left: false,
                child: IconTheme(
                  data: IconThemeData(color: fg, size: 24),
                  child: _RailColors(
                    fg: fg,
                    active: active,
                    child: SizedBox(
                      width: 88,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                        child: Column(children: [
                          HIcon(HIcons.knot, size: 26, color: active),
                          const SizedBox(height: 8),
                          ...items,
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

HIcons themeIcon(AppTheme t) => switch (t) {
      AppTheme.system => HIcons.system,
      AppTheme.light => HIcons.sun,
      AppTheme.dark => HIcons.moon,
      AppTheme.oledBlack => HIcons.oled,
    };

class _RailColors extends InheritedWidget {
  const _RailColors({required this.fg, required this.active, required super.child});
  final Color fg, active;
  static _RailColors of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<_RailColors>()!;
  @override
  bool updateShouldNotify(_RailColors old) => old.fg != fg || old.active != active;
}

class _RailItem extends StatelessWidget {
  const _RailItem(this.icon, this.label, this.onTap, {this.active = false, this.tooltip});
  final HIcons icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final c = _RailColors.of(context);
    final color = active ? c.active : c.fg;
    Widget item = Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: motion(context, 200),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: active ? c.active.withValues(alpha: 0.14) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(children: [
              AnimatedSwitcher(
                duration: motion(context, 200),
                transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                child: HIcon(icon, key: ValueKey(icon), color: color),
              ),
              const SizedBox(height: 4),
              Text(
                label.replaceAll('\n', ' '),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.15,
                  color: color,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
    final t = tooltip;
    if (t != null) {
      item = Tooltip(
        message: t,
        preferBelow: false,
        waitDuration: const Duration(milliseconds: 500),
        child: item,
      );
    }
    return item;
  }
}
