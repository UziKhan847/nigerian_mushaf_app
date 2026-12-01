import 'package:flutter/material.dart';

import 'icons/heritage_icons.dart';

/// Shared building blocks for the Nigerian-heritage look.

bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

Duration motion(BuildContext context, int ms) =>
    reduceMotion(context) ? Duration.zero : Duration(milliseconds: ms);

// ── Eight-point star medallion (surah / juz / page numbers) ─────────────────

class StarMedallion extends StatelessWidget {
  const StarMedallion({
    super.key,
    required this.child,
    this.size = 44,
    this.color,
    this.ringColor,
  });

  final Widget child;
  final double size;
  final Color? color;
  final Color? ringColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _MedallionPainter(
          color ?? cs.primaryContainer,
          ringColor ?? cs.primary.withValues(alpha: 0.55),
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _MedallionPainter extends CustomPainter {
  _MedallionPainter(this.fill, this.ring);
  final Color fill, ring;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawPath(starPath(c, r), Paint()..color = fill);
    canvas.drawPath(
      starPath(c, r * 0.86),
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_MedallionPainter old) => old.fill != fill || old.ring != ring;
}

// ── Adire zigzag divider ─────────────────────────────────────────────────────

class ZigzagDivider extends StatelessWidget {
  const ZigzagDivider({super.key, this.color, this.height = 10, this.indent = 0});
  final Color? color;
  final double height;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.55);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: indent),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _ZigzagPainter(c)),
      ),
    );
  }
}

class _ZigzagPainter extends CustomPainter {
  _ZigzagPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2;
    final h = size.height;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round;
    const step = 6.0;
    final gap = h * 1.4;
    for (final dir in [-1.0, 1.0]) {
      final path = Path()..moveTo(mid + dir * gap, h / 2);
      var x = gap;
      var up = true;
      while (x + step < mid) {
        x += step;
        path.lineTo(mid + dir * x, up ? h * 0.2 : h * 0.8);
        up = !up;
      }
      canvas.drawPath(path, p);
    }
    canvas.drawPath(
      Path()
        ..moveTo(mid, 0)
        ..lineTo(mid + h / 2, h / 2)
        ..lineTo(mid, h)
        ..lineTo(mid - h / 2, h / 2)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ZigzagPainter old) => old.color != color;
}

// ── Bottom sheets ───────────────────────────────────────────────────────────

Future<T?> showHeritageSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  HIcons? icon,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (ctx) => HeritageSheet(title: title, icon: icon, child: builder(ctx)),
  );
}

class HeritageSheet extends StatelessWidget {
  const HeritageSheet({super.key, required this.title, required this.child, this.icon});
  final String title;
  final HIcons? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                if (icon != null) ...[
                  HIcon(icon!, size: 22, color: cs.tertiary),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 10),
              const ZigzagDivider(),
              const SizedBox(height: 12),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Switch ──────────────────────────────────────────────────────────────────

/// Pill switch with a diamond thumb.
class HeritageSwitch extends StatelessWidget {
  const HeritageSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = motion(context, 220);
    return Semantics(
      toggled: value,
      button: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: d,
          curve: Curves.easeOutCubic,
          width: 50,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? cs.primary : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: value ? cs.primary : cs.outlineVariant),
          ),
          child: AnimatedAlign(
            duration: d,
            curve: Curves.easeOutBack,
            alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
            child: AnimatedRotation(
              duration: d,
              turns: value ? 0.125 : 0,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: value ? cs.onPrimary : cs.onSurfaceVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HeritageToggleTile extends StatelessWidget {
  const HeritageToggleTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final HIcons icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        child: Row(children: [
          HIcon(icon, size: 22, color: value ? cs.primary : cs.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 15.5))),
          HeritageSwitch(value: value, onChanged: onChanged),
        ]),
      ),
    );
  }
}

// ── Page scaffold for pushed routes ─────────────────────────────────────────

class HeritageScaffold extends StatelessWidget {
  const HeritageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.bottom,
  });
  final String title;
  final Widget body;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const HIcon(HIcons.back),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(title),
        bottom: bottom ??
            const PreferredSize(
              preferredSize: Size.fromHeight(12),
              child: Padding(
                padding: EdgeInsets.only(bottom: 4),
                child: ZigzagDivider(height: 8, indent: 24),
              ),
            ),
      ),
      body: body,
    );
  }
}
