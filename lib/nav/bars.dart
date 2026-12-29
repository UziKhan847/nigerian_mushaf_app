import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/app_state.dart';
import '../state/shortcuts.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';

/// The two bars over the page: on the left how it looks, on the right where to
/// go. Each is drawn once and only slid, so they cost nothing to show.
class ReaderBars extends StatelessWidget {
  const ReaderBars({super.key, required this.run});
  final void Function(ReaderAction) run;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = context.settings;
    return SafeArea(
      child: Stack(children: [
        _Bar(side: PanelSide.left, children: [
          _Item(HIcons.palette, l.appearance, ReaderAction.appearance, run),
          _Item(HIcons.pageLayout, l.page, ReaderAction.pageLayout, run),
          _Item(HIcons.dualPage, l.reading, ReaderAction.reading, run),
        ]),
        _Bar(side: PanelSide.right, children: [
          _Item(HIcons.search, l.search, ReaderAction.search, run),
          _Item(HIcons.surahs, l.index, ReaderAction.surahIndex, run),
          ListenableBuilder(
            listenable: Listenable.merge([s.bookmarks, s.lastPage]),
            builder: (_, _) {
              final on = s.isBookmarked(s.lastPage.value);
              return _Item(on ? HIcons.bookmarkFilled : HIcons.bookmark, null,
                  ReaderAction.toggleBookmark, run,
                  on: on, tip: on ? l.bookmarkRemove : l.bookmarkAdd);
            },
          ),
          _Item(HIcons.info, l.more, ReaderAction.more, run),
        ]),
      ]),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.side, required this.children});
  final PanelSide side;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = cs.brightness == Brightness.dark;
    final left = side == PanelSide.left;
    final bar = RepaintBoundary(
      child: Container(
        width: 68,
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: dark ? cs.surfaceContainerHigh : Heritage.indigo,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: dark ? cs.outlineVariant : const Color(0x33FFFFFF)),
          boxShadow: const [BoxShadow(color: Color(0x38000000), blurRadius: 12)],
        ),
        // (A window can be lower than any phone.)
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
    );
    return Align(
      alignment: left ? Alignment.centerLeft : Alignment.centerRight,
      child: ValueListenableBuilder(
        valueListenable: context.app.reader.bars,
        builder: (context, shown, child) => IgnorePointer(
          ignoring: !shown,
          child: ExcludeFocus(
            excluding: !shown,
            child: ExcludeSemantics(
              excluding: !shown,
              child: AnimatedSlide(
                duration: motion(context, 220),
                curve: Curves.easeOutCubic,
                offset: shown ? Offset.zero : Offset(left ? -1.1 : 1.1, 0),
                child: child,
              ),
            ),
          ),
        ),
        child: bar,
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.label, this.action, this.run, {this.on = false, this.tip});
  final HIcons icon;
  final String? label;
  final ReaderAction action;
  final void Function(ReaderAction) run;
  final bool on;
  final String? tip;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = cs.brightness == Brightness.dark;
    final color = on
        ? Heritage.ochreBright
        : dark
            ? cs.onSurface
            : const Color(0xFFE6E9F6);
    final name = tip ?? label!;
    final key = isDesktopLike ? context.settings.keyBindings.primaryLabel(action) : null;
    return Semantics(
      button: true,
      label: name,
      excludeSemantics: true,
      onTap: () => run(action),
      child: Tooltip(
        message: key == null ? name : '$name  ($key)',
        waitDuration: const Duration(milliseconds: 500),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            canRequestFocus: false, // (the keys stay the page's)
            borderRadius: BorderRadius.circular(16),
            onTap: () => run(action),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54, minWidth: 68),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  HIcon(icon, size: 24, color: color),
                  if (label != null) ...[
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label!,
                          maxLines: 1,
                          style: TextStyle(fontSize: 11, height: 1.2, color: color)),
                    ),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
