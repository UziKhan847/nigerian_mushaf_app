import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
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

// ── Panels ──────────────────────────────────────────────────────────────────

/// Which bar a panel was opened from. (The same sides in every language.)
enum PanelSide { left, right }

bool panelsAreCards(BuildContext context) => MediaQuery.sizeOf(context).width >= 700;

/// Opens a panel: a card beside its bar on a wide screen, else a sheet from
/// the bottom. The page stays in sight, so changes are seen as they're made.
/// [tall]: a list, given all the height there is.
Future<T?> showPanel<T>(
  BuildContext context, {
  required PanelSide side,
  required HIcons icon,
  required String title,
  required Widget child,
  bool tall = false,
}) {
  final close = AppLocalizations.of(context).close;
  final panel = _Panel(icon: icon, title: title, tall: tall, child: child);
  if (!panelsAreCards(context)) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierLabel: close,
      barrierColor: Colors.black.withValues(alpha: tall ? 0.4 : 0.12),
      builder: (_) => panel,
    );
  }
  final left = side == PanelSide.left;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: close,
    barrierColor: Colors.black.withValues(alpha: 0.08),
    transitionDuration: motion(context, 180),
    transitionBuilder: (_, a, _, child) {
      final t = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: t,
        child: SlideTransition(
          position: Tween(begin: Offset(left ? -0.03 : 0.03, 0), end: Offset.zero).animate(t),
          child: child,
        ),
      );
    },
    pageBuilder: (context, _, _) => SafeArea(
      child: Align(
        alignment: left ? Alignment.centerLeft : Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.fromLTRB(left ? 92 : 16, 16, left ? 16 : 92, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: tall ? 420 : 380),
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(22),
              elevation: 10,
              shadowColor: Colors.black54,
              clipBehavior: Clip.antiAlias,
              child: panel,
            ),
          ),
        ),
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.icon,
    required this.title,
    required this.tall,
    required this.child,
  });
  final HIcons icon;
  final String title;
  final bool tall;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sheet = !panelsAreCards(context);
    return Padding(
      // (Above the keyboard, where there's a field to type in.)
      padding: EdgeInsets.only(bottom: sheet ? MediaQuery.viewInsetsOf(context).bottom : 0),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: tall ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 8, 0),
              child: Row(children: [
                HIcon(icon, size: 22, color: cs.tertiary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).close,
                  icon: HIcon(HIcons.close, size: 18, color: cs.onSurfaceVariant),
                  onPressed: () => Navigator.pop(context),
                ),
              ]),
            ),
            const ZigzagDivider(height: 8, indent: 20),
            if (tall)
              Expanded(child: child)
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  child: child,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A small heading in a panel.
class PanelLabel extends StatelessWidget {
  const PanelLabel(this.text, {super.key, this.note});
  final String text;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      child: Wrap(spacing: 8, children: [
        Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
        if (note != null) Text(note!, style: TextStyle(fontSize: 13, color: color)),
      ]),
    );
  }
}

/// One of a few, side by side.
class Choice<T> extends StatelessWidget {
  const Choice({super.key, required this.value, required this.options, required this.onChanged});
  final T value;
  final List<(T, HIcons?, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (v, icon, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == value,
                child: Material(
                  color: v == value ? cs.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () => onChanged(v),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          if (icon != null) ...[
                            HIcon(icon,
                                size: 20, color: v == value ? cs.onPrimary : cs.onSurfaceVariant),
                            const SizedBox(height: 4),
                          ],
                          Text(label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.2,
                                fontWeight: v == value ? FontWeight.w600 : FontWeight.w400,
                                color: v == value ? cs.onPrimary : cs.onSurface,
                              )),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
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
          tooltip: AppLocalizations.of(context).back,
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
