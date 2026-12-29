import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'mushaf/reader.dart';
import 'state/app_state.dart';
import 'ui/heritage.dart';
import 'ui/icons/heritage_icons.dart';

/// Shows the animated star while the atlas and the current page's chunk load
/// (nothing else blocks), then cross-fades into the reader. Verse text loads
/// in the background afterwards.
class LoadingPage extends StatefulWidget {
  const LoadingPage({super.key});
  @override
  State<LoadingPage> createState() => _LoadingPageState();
}

class _LoadingPageState extends State<LoadingPage> {
  late Future<void> _load = _start();

  Future<void> _start() async {
    final app = context.app;
    await app.data.loadAtlas(app.settings.design.value, initialPage: app.settings.lastPage.value);
    // Search is ready by the time it's asked for.
    WidgetsBinding.instance.addPostFrameCallback((_) => app.data.verses.ignore());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _load,
      builder: (context, snap) {
        final Widget child;
        if (snap.hasError) {
          child = _ErrorView(
              error: '${snap.error}', retry: () => setState(() => _load = _start()));
        } else if (context.app.data.atlases.value != null) {
          child = const MushafReader();
        } else {
          child = const SplashView();
        }
        return AnimatedSwitcher(
          duration: motion(context, 450),
          switchInCurve: Curves.easeOut,
          child: KeyedSubtree(key: ValueKey(child.runtimeType), child: child),
        );
      },
    );
  }
}

class SplashView extends StatefulWidget {
  const SplashView({super.key});
  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      reduceMotion(context) ? _c.value = 1 : _c.repeat();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    return ColoredBox(
      color: cs.surface,
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, _) => CustomPaint(
              size: const Size.square(96),
              painter: _StarDrawPainter(_c.value, cs.primary, cs.tertiary),
            ),
          ),
          const SizedBox(height: 26),
          Text('المصحف النيجيري',
              textDirection: TextDirection.rtl,
              style: TextStyle(fontFamily: 'Ruwudu', fontSize: 30, fontWeight: FontWeight.w700, color: cs.primary)),
          const SizedBox(height: 6),
          if (l.localeName != 'ar')
            Text(l.appTitle, style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant)),
          const SizedBox(height: 18),
          const SizedBox(width: 160, child: ZigzagDivider(height: 8)),
        ]),
      ),
    );
  }
}

/// Traces the eight-point star, fills it, then fades — on a loop.
class _StarDrawPainter extends CustomPainter {
  _StarDrawPainter(this.t, this.line, this.accent);
  final double t;
  final Color line, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final star = starPath(c, r);
    final draw = (t / 0.6).clamp(0.0, 1.0);
    final fill = ((t - 0.45) / 0.3).clamp(0.0, 1.0) * (1 - ((t - 0.85) / 0.15).clamp(0.0, 1.0));

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(t * math.pi / 4);
    canvas.translate(-c.dx, -c.dy);
    if (fill > 0) {
      canvas.drawPath(star, Paint()..color = accent.withValues(alpha: 0.25 * fill));
    }
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    for (final ui.PathMetric m in star.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * draw), stroke);
    }
    final inner = starPath(c, r * 0.55);
    for (final ui.PathMetric m in inner.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * draw), stroke..strokeWidth = 1.4..color = accent);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StarDrawPainter old) => old.t != t || old.line != line;
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.retry});
  final String error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ColoredBox(
      color: cs.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            HIcon(HIcons.warning, size: 56, color: cs.error),
            const SizedBox(height: 16),
            Text(AppLocalizations.of(context).loadingFailed,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            FilledButton(onPressed: retry, child: Text(AppLocalizations.of(context).retry)),
          ]),
        ),
      ),
    );
  }
}
