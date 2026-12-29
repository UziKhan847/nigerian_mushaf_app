import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';
import 'render/atlas_format.dart';
import 'render/atlas_store.dart';
import 'render/page_painter.dart';
import 'render/page_palette.dart';
import 'zoom.dart';

/// Page look shared by every visible page: animated palette and view box,
/// plus the layer mask. Provided once by [PageStyleScope] so theme or toggle
/// changes animate in one place.
class PageStyle extends InheritedWidget {
  const PageStyle({
    super.key,
    required this.atlas,
    required this.palette,
    required this.viewBox,
    required this.aspect,
    required this.mask,
    required super.child,
  });

  final AtlasStore atlas;
  final PagePalette palette;

  /// Animated view box in page units.
  final Rect viewBox;

  /// Width / height of the *target* view box — layouts use this so they
  /// settle immediately while the painter animates.
  final double aspect;
  final LayerMask mask;

  static PageStyle of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageStyle>()!;

  @override
  bool updateShouldNotify(PageStyle old) =>
      old.atlas != atlas ||
      old.palette != palette ||
      old.viewBox != viewBox ||
      old.aspect != aspect ||
      old.mask != mask;
}

class _PaletteTween extends Tween<PagePalette> {
  _PaletteTween({super.end});
  @override
  PagePalette lerp(double t) => PagePalette.lerp(begin!, end!, t);
}

/// Listens to theme, page colour and layout toggles and provides an
/// animated [PageStyle] below it.
class PageStyleScope extends StatelessWidget {
  const PageStyleScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final s = app.settings;
    final platform = MediaQuery.platformBrightnessOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge([s.theme, s.pageColor, s.visibility, app.data.atlases]),
      builder: (context, _) {
        final resolved = AppThemes.resolve(s.theme.value, platform);
        final palette = AppThemes.pagePalette(resolved, s.pageColor.value);
        final vis = s.visibility.value;
        final atlas = app.data.atlas;
        final box = vis.viewBox(atlas.sheet);
        final d = motion(context, 320);
        return TweenAnimationBuilder<PagePalette>(
          tween: _PaletteTween(end: palette),
          duration: d,
          curve: Curves.easeInOut,
          builder: (context, pal, _) => TweenAnimationBuilder<Rect?>(
            tween: RectTween(end: box),
            duration: d,
            curve: Curves.easeInOutCubic,
            builder: (context, vb, _) => PageStyle(
              atlas: atlas,
              palette: pal,
              viewBox: vb ?? box,
              aspect: box.width / box.height,
              mask: vis.mask,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// One page, painted with drawRawAtlas. Sizes itself to its parent; give it
/// the [PageStyle.aspect] (see [FittedPage]).
class PageCanvas extends StatefulWidget {
  const PageCanvas({super.key, required this.index});
  final int index;

  @override
  State<PageCanvas> createState() => _PageCanvasState();
}

class _PageCanvasState extends State<PageCanvas> {
  bool _waited = false;

  @override
  void initState() {
    super.initState();
    context.app.data.atlas.prefetch(widget.index);
  }

  @override
  Widget build(BuildContext context) {
    final style = PageStyle.of(context);
    final atlas = style.atlas;

    final page = ValueListenableBuilder<int>(
      valueListenable: atlas.revision,
      builder: (context, _, _) {
        final g = atlas.pageSync(widget.index, style.mask);
        if (g == null) _waited = true;
        Widget paint(double opacity) => CustomPaint(
              size: Size.infinite,
              isComplex: true,
              willChange: false,
              painter: PagePainter(
                atlas: atlas.image,
                geometry: g,
                palette: style.palette,
                viewBox: style.viewBox,
                opacity: opacity,
              ),
            );
        if (g != null && _waited) {
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: motion(context, 180),
            builder: (_, o, _) => paint(o),
          );
        }
        return paint(1);
      },
    );

    return RepaintBoundary(
      child: Stack(fit: StackFit.expand, children: [
        page,
        _BookmarkRibbon(index: widget.index),
      ]),
    );
  }
}

class _BookmarkRibbon extends StatelessWidget {
  const _BookmarkRibbon({required this.index});
  final int index;

  @override
  Widget build(BuildContext context) {
    final s = context.settings;
    return LayoutBuilder(builder: (context, c) {
      final size = (c.maxWidth * 0.055).clamp(14.0, 30.0);
      return ValueListenableBuilder<List<int>>(
        valueListenable: s.bookmarks,
        builder: (context, marks, _) {
          final on = marks.contains(index);
          final d = motion(context, 320);
          return Align(
            alignment: const Alignment(0.86, -1),
            child: IgnorePointer(
              child: AnimatedSlide(
                duration: d,
                curve: on ? Curves.easeOutBack : Curves.easeIn,
                offset: on ? Offset.zero : const Offset(0, -1.1),
                child: AnimatedOpacity(
                  duration: d,
                  opacity: on ? 1 : 0,
                  child: HIcon(HIcons.bookmarkFilled,
                      size: size * 1.4, color: Heritage.ochre),
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

/// Fits a page of aspect [PageStyle.aspect] inside the available space.
class FittedPage extends StatelessWidget {
  const FittedPage({
    super.key,
    required this.index,
    this.alignment = Alignment.center,
  });
  final int index;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final style = PageStyle.of(context);
    return Align(
      alignment: alignment,
      child: AspectRatio(
        aspectRatio: style.aspect,
        child: PageCanvas(index: index),
      ),
    );
  }
}

/// A page at 90 % of the width, taller than the screen, scrolling inside
/// itself. When [onTurn] is given, scrolling on past an end goes to the
/// neighbouring page.
class WidePage extends StatefulWidget {
  const WidePage({super.key, required this.index, required this.gate, this.onTurn});
  final int index;
  final ReaderGate gate;
  final void Function(int by)? onTurn;

  @override
  State<WidePage> createState() => _WidePageState();
}

class _WidePageState extends State<WidePage> {
  final _scroll = ScrollController();
  late final ReaderController _reader = context.app.reader;
  late final _physics =
      ReaderPhysics(widget.gate, pages: false, parent: const BouncingScrollPhysics());
  bool _turned = false;

  @override
  void initState() {
    super.initState();
    _reader.inner[widget.index] = _scroll;
  }

  @override
  void dispose() {
    if (_reader.inner[widget.index] == _scroll) _reader.inner.remove(widget.index);
    _scroll.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollUpdateNotification n) {
    if (_turned || widget.onTurn == null || widget.gate.closed) return false;
    final by = n.metrics.pixels < -55 ? -1 : n.metrics.pixels > n.metrics.maxScrollExtent + 55 ? 1 : 0;
    if (by == 0) return false;
    _turned = true;
    widget.onTurn!(by);
    Future.delayed(const Duration(milliseconds: 600), () => _turned = false);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final style = PageStyle.of(context);
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth * 0.9;
      return NotificationListener<ScrollUpdateNotification>(
        onNotification: _onScroll,
        child: SingleChildScrollView(
          controller: _scroll,
          physics: _physics,
          child: Center(
            child: SizedBox(
              width: w,
              height: w / style.aspect,
              child: PageCanvas(index: widget.index),
            ),
          ),
        ),
      );
    });
  }
}
