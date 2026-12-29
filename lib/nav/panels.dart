import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../mushaf/render/atlas_store.dart';
import '../state/app_state.dart';
import '../state/shortcuts.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';

// What the bars' buttons open, but for the index and search.

// ── Appearance: theme, page colour, brightness ──────────────────────────────

void showAppearance(BuildContext context) => showPanel<void>(context,
    side: PanelSide.left,
    icon: HIcons.palette,
    title: AppLocalizations.of(context).appearance,
    child: const _Appearance());

class _Appearance extends StatelessWidget {
  const _Appearance();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), s = context.settings;
    final icon = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PanelLabel(l.theme),
      ValueListenableBuilder(
        valueListenable: s.theme,
        builder: (_, t, _) => Choice<AppTheme>(
          value: t,
          onChanged: (v) => s.theme.value = v,
          options: [
            (AppTheme.system, HIcons.system, l.themeSystem),
            (AppTheme.light, HIcons.sun, l.themeLight),
            (AppTheme.dark, HIcons.moon, l.themeDark),
            (AppTheme.oledBlack, HIcons.oled, l.themeOled),
          ],
        ),
      ),
      PanelLabel(l.pageColour, note: l.pageColourNote),
      const _PageColour(),
      PanelLabel(l.brightness),
      ValueListenableBuilder(
        valueListenable: s.screenDim,
        builder: (_, dim, _) => Row(children: [
          HIcon(HIcons.moon, size: 20, color: icon),
          Expanded(
            child: Slider(
              min: 1 - Settings.maxDim,
              semanticFormatterCallback: (v) => '${(v * 100).round()} %',
              value: (1 - dim).clamp(1 - Settings.maxDim, 1),
              onChanged: (v) => s.screenDim.value = 1 - v,
            ),
          ),
          HIcon(HIcons.sun, size: 22, color: icon),
        ]),
      ),
    ]);
  }
}

class _PageColour extends StatefulWidget {
  const _PageColour();
  @override
  State<_PageColour> createState() => _PageColourState();
}

class _PageColourState extends State<_PageColour> {
  late final Settings _s = context.settings;
  late HSLColor _hsl = HSLColor.fromColor(_s.pageColor.value);
  bool _own = false;

  static const _presets = [
    Color(0xFFFFFFFF),
    Color(0xFFF7EEC7),
    Color(0xFFF1E4CC),
    Color(0xFFE4D2B7),
    Color(0xFFDCE8D5),
    Color(0xFFD6E2F0),
    Color(0xFFF3DCD4),
    Color(0xFFE7DCEE),
    Color(0xFF23305E),
    Color(0xFF263238),
    Color(0xFF1A1A1A),
  ];

  void _set(HSLColor h) {
    setState(() => _hsl = h);
    _s.pageColor.value = h.toColor();
  }

  @override
  Widget build(BuildContext context) {
    final now = _hsl.toColor().toARGB32();
    Color at(double h, double s, double l) => HSLColor.fromAHSL(1, h, s, l).toColor();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final c in _presets)
          _Swatch(
            color: c,
            selected: now == c.toARGB32(),
            onTap: () => _set(HSLColor.fromColor(c)),
          ),
        SizedBox.square(
          dimension: 38,
          child: IconButton(
            padding: EdgeInsets.zero,
            isSelected: _own,
            icon: const HIcon(HIcons.palette, size: 22),
            onPressed: () => setState(() => _own = !_own),
          ),
        ),
      ]),
      if (_own) ...[
        const SizedBox(height: 12),
        _GradientSlider(
          value: _hsl.hue / 360,
          colors: [for (var i = 0; i <= 12; i++) at(i * 30.0, 0.6, 0.7)],
          onChanged: (v) => _set(_hsl.withHue(v * 360)),
        ),
        _GradientSlider(
          value: _hsl.saturation,
          colors: [at(_hsl.hue, 0, _hsl.lightness), at(_hsl.hue, 1, _hsl.lightness)],
          onChanged: (v) => _set(_hsl.withSaturation(v)),
        ),
        _GradientSlider(
          value: _hsl.lightness,
          colors: [Colors.black, at(_hsl.hue, _hsl.saturation, 0.5), Colors.white],
          onChanged: (v) => _set(_hsl.withLightness(v)),
        ),
      ],
    ]);
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color, required this.selected, required this.onTap});
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: motion(context, 200),
        width: 38,
        height: 38,
        decoration: ShapeDecoration(
          color: color,
          shape: StarBorder(
            points: 8,
            innerRadiusRatio: 0.82,
            pointRounding: 0.4,
            side: BorderSide(
              color: selected ? cs.tertiary : cs.outline.withValues(alpha: 0.5),
              width: selected ? 2.5 : 1,
            ),
          ),
        ),
      ),
    );
  }
}

class _GradientSlider extends StatelessWidget {
  const _GradientSlider({
    required this.value,
    required this.colors,
    required this.onChanged,
  });
  final double value;
  final List<Color> colors;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
          height: 26,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: LinearGradient(colors: colors),
          ),
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 26,
              activeTrackColor: Colors.transparent,
              inactiveTrackColor: Colors.transparent,
              thumbColor: Colors.white,
              overlayColor: Colors.white24,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10, elevation: 3),
              trackShape: const RectangularSliderTrackShape(),
            ),
            child: Slider(value: value.clamp(0, 1), onChanged: onChanged),
          ),
        ),
    );
  }
}

// ── Page: its design, and what's on it ──────────────────────────────────────

void showPageOptions(BuildContext context) => showPanel<void>(context,
    side: PanelSide.left,
    icon: HIcons.pageLayout,
    title: AppLocalizations.of(context).page,
    child: const _PageOptions());

class _PageOptions extends StatelessWidget {
  const _PageOptions();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), s = context.settings;
    return ListenableBuilder(
      listenable: Listenable.merge([s.visibility, s.design]),
      builder: (context, _) {
        final v = s.visibility.value;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PanelLabel(l.design),
          Choice<PageDesign>(
            value: s.design.value,
            onChanged: (d) => s.design.value = d,
            options: [
              (PageDesign.classic, null, l.designClassic),
              (PageDesign.top, null, l.designTop),
            ],
          ),
          const SizedBox(height: 10),
          HeritageToggleTile(
            icon: HIcons.knot,
            label: l.borders,
            value: v.borders,
            onChanged: (x) => s.visibility.value = v.copyWith(borders: x),
          ),
          HeritageToggleTile(
            icon: HIcons.pages,
            label: l.margins,
            value: v.margins,
            onChanged: (x) => s.visibility.value = v.copyWith(margins: x),
          ),
          HeritageToggleTile(
            icon: HIcons.surahs,
            label: l.header,
            value: v.header,
            onChanged: (x) => s.visibility.value = v.copyWith(header: x),
          ),
          HeritageToggleTile(
            icon: HIcons.verses,
            label: l.pageNumber,
            value: v.footer,
            onChanged: (x) => s.visibility.value = v.copyWith(footer: x),
          ),
        ]);
      },
    );
  }
}

// ── Reading: how pages move ─────────────────────────────────────────────────

void showReading(BuildContext context) => showPanel<void>(context,
    side: PanelSide.left,
    icon: HIcons.dualPage,
    title: AppLocalizations.of(context).reading,
    child: const _Reading());

class _Reading extends StatelessWidget {
  const _Reading();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), s = context.settings;
    return ListenableBuilder(
      listenable: Listenable.merge([s.scrollDirection, s.scrollMode, s.dualPage]),
      builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PanelLabel(l.direction),
        Choice<Axis>(
          value: s.scrollDirection.value,
          onChanged: (v) => s.scrollDirection.value = v,
          options: [
            (Axis.horizontal, HIcons.horizontal, l.directionSideways),
            (Axis.vertical, HIcons.vertical, l.directionUpDown),
          ],
        ),
        PanelLabel(l.turning),
        Choice<bool>(
          value: s.scrollMode.value,
          onChanged: (v) => s.scrollMode.value = v,
          options: [
            (false, HIcons.swipeMode, l.turningPage),
            (true, HIcons.scrollMode, l.turningContinuous),
          ],
        ),
        PanelLabel(l.pagesShown),
        Choice<bool>(
          value: s.dualPage.value,
          onChanged: (v) => s.dualPage.value = v,
          options: [(false, HIcons.pages, l.one), (true, HIcons.dualPage, l.two)],
        ),
      ]),
    );
  }
}

// ── More: language, shortcuts, about ────────────────────────────────────────

const appLanguages = [
  ('en', 'English'),
  ('ar', 'العربية'),
  ('fr', 'Français'),
  ('ha', 'Hausa'),
  ('ig', 'Igbo'),
  ('yo', 'Yorùbá'),
];

void showMore(BuildContext context) => showPanel<void>(context,
    side: PanelSide.right,
    icon: HIcons.info,
    title: AppLocalizations.of(context).more,
    child: const _More());

class _More extends StatelessWidget {
  const _More();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), s = context.settings;
    final cs = Theme.of(context).colorScheme;
    void go(String route) {
      final nav = Navigator.of(context);
      nav.pop();
      nav.pushNamed(route);
    }

    Widget link(HIcons icon, String label, String route) => ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          leading: HIcon(icon, size: 22, color: cs.tertiary),
          title: Text(label),
          onTap: () => go(route),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PanelLabel(l.language),
      ValueListenableBuilder(
        valueListenable: s.locale,
        builder: (_, now, _) => Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (code, name) in [(null, l.themeSystem), ...appLanguages])
            ChoiceChip(
              label: Text(name),
              showCheckmark: false,
              selected: now?.languageCode == code,
              selectedColor: cs.primary,
              labelStyle: TextStyle(
                  color: now?.languageCode == code ? cs.onPrimary : cs.onSurface),
              onSelected: (_) => s.locale.value = code == null ? null : Locale(code),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      if (isDesktopLike) link(HIcons.keyboard, l.shortcuts, '/shortcuts_page'),
      link(HIcons.book, l.about, '/about_page'),
    ]);
  }
}
