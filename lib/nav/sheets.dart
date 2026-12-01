import 'package:flutter/material.dart';

import '../data/mushaf_index_data.dart';
import '../l10n/app_localizations.dart';
import '../mushaf/mushaf_page.dart';
import '../mushaf/render/page_view_box.dart';
import '../state/app_state.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';
import 'nav_rail.dart' show themeIcon;

// ── Theme ───────────────────────────────────────────────────────────────────

void showThemeSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  final s = context.settings;
  showHeritageSheet<void>(
    context,
    title: l.themePickerTitle,
    icon: HIcons.moon,
    builder: (ctx) => ValueListenableBuilder(
      valueListenable: s.theme,
      builder: (ctx, current, _) {
        String name(AppTheme t) => switch (t) {
              AppTheme.system => l.themeSystem,
              AppTheme.light => l.themeLight,
              AppTheme.dark => l.themeDark,
              AppTheme.oledBlack => l.themeOled,
            };
        return Column(mainAxisSize: MainAxisSize.min, children: [
          for (final t in AppTheme.values)
            _ChoiceTile(
              icon: themeIcon(t),
              label: name(t),
              selected: t == current,
              swatch: _themeSwatch(t),
              onTap: () {
                s.theme.value = t;
                Navigator.pop(ctx);
              },
            ),
        ]);
      },
    ),
  );
}

List<Color> _themeSwatch(AppTheme t) => switch (t) {
      AppTheme.system => const [Heritage.paper, Heritage.night],
      AppTheme.light => const [Heritage.paper, Heritage.indigo],
      AppTheme.dark => const [Heritage.night, Heritage.ochreBright],
      AppTheme.oledBlack => const [Colors.black, Heritage.ochreBright],
    };

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.swatch,
  });
  final HIcons icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final List<Color>? swatch;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: AnimatedContainer(
        duration: motion(context, 200),
        decoration: BoxDecoration(
          color: selected ? cs.primary.withValues(alpha: 0.09) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: selected ? cs.primary.withValues(alpha: 0.6) : cs.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              HIcon(icon, color: selected ? cs.primary : cs.onSurfaceVariant),
              const SizedBox(width: 14),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 16))),
              if (swatch != null)
                Container(
                  width: 34,
                  height: 20,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: cs.outlineVariant),
                    gradient: LinearGradient(
                      colors: [swatch![0], swatch![0], swatch![1], swatch![1]],
                      stops: const [0, 0.5, 0.5, 1],
                    ),
                  ),
                ),
              const SizedBox(width: 10),
              AnimatedOpacity(
                duration: motion(context, 200),
                opacity: selected ? 1 : 0,
                child: HIcon(HIcons.check, size: 20, color: cs.primary),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ── Page colour ─────────────────────────────────────────────────────────────

void showPageColourSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  showHeritageSheet<void>(
    context,
    title: l.colourPickerTitle,
    icon: HIcons.palette,
    builder: (_) => const _PageColourBody(),
  );
}

class _PageColourBody extends StatefulWidget {
  const _PageColourBody();
  @override
  State<_PageColourBody> createState() => _PageColourBodyState();
}

class _PageColourBodyState extends State<_PageColourBody> {
  late final Settings _s = context.settings;
  late HSLColor _hsl = HSLColor.fromColor(_s.pageColor.value);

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
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final current = _hsl.toColor();
    final lightTheme = AppThemes.resolve(
            _s.theme.value, MediaQuery.platformBrightnessOf(context)) ==
        AppTheme.light;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!lightTheme)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(l.pageColourLightOnly,
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13)),
            ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final c in _presets)
                _Swatch(
                  color: c,
                  selected: (current.r - c.r).abs() < 0.01 &&
                      (current.g - c.g).abs() < 0.01 &&
                      (current.b - c.b).abs() < 0.01,
                  onTap: () => _set(HSLColor.fromColor(c)),
                ),
            ],
          ),
          const SizedBox(height: 18),
          _GradientSlider(
            label: l.colourPickerHue,
            value: _hsl.hue / 360,
            colors: [
              for (var i = 0; i <= 12; i++)
                HSLColor.fromAHSL(1, i * 30.0, _hsl.saturation.clamp(0.15, 1.0),
                        _hsl.lightness.clamp(0.3, 0.8))
                    .toColor()
            ],
            onChanged: (v) => _set(_hsl.withHue(v * 360)),
          ),
          _GradientSlider(
            label: l.colourPickerSaturation,
            value: _hsl.saturation,
            colors: [
              HSLColor.fromAHSL(1, _hsl.hue, 0, _hsl.lightness).toColor(),
              HSLColor.fromAHSL(1, _hsl.hue, 1, _hsl.lightness).toColor(),
            ],
            onChanged: (v) => _set(_hsl.withSaturation(v)),
          ),
          _GradientSlider(
            label: l.colourPickerLightness,
            value: _hsl.lightness,
            colors: [
              Colors.black,
              HSLColor.fromAHSL(1, _hsl.hue, _hsl.saturation, 0.5).toColor(),
              Colors.white,
            ],
            onChanged: (v) => _set(_hsl.withLightness(v)),
          ),
        ],
      ),
    );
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
    required this.label,
    required this.value,
    required this.colors,
    required this.onChanged,
  });
  final String label;
  final double value;
  final List<Color> colors;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Container(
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
      ]),
    );
  }
}

// ── Brightness ──────────────────────────────────────────────────────────────

void showBrightnessSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  final s = context.settings;
  showHeritageSheet<void>(
    context,
    title: l.brightnessTitle,
    icon: HIcons.lamp,
    builder: (ctx) => ValueListenableBuilder(
      valueListenable: s.screenDim,
      builder: (ctx, dim, _) {
        final cs = Theme.of(ctx).colorScheme;
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.brightnessHint, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14)),
          const SizedBox(height: 12),
          Row(children: [
            HIcon(HIcons.moon, size: 20, color: cs.onSurfaceVariant),
            Expanded(
              child: Slider(
                min: 1 - Settings.maxDim,
                max: 1,
                value: (1 - dim).clamp(1 - Settings.maxDim, 1),
                onChanged: (v) => s.screenDim.value = 1 - v,
              ),
            ),
            HIcon(HIcons.sun, size: 22, color: cs.onSurfaceVariant),
          ]),
        ]);
      },
    ),
  );
}

// ── Language ────────────────────────────────────────────────────────────────

const appLanguages = <(String?, String)>[
  (null, ''),
  ('en', 'English'),
  ('ar', 'العربية'),
  ('ha', 'Hausa'),
  ('yo', 'Yorùbá'),
  ('ig', 'Igbo'),
  ('fr', 'Français'),
];

void showLanguageSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  final s = context.settings;
  showHeritageSheet<void>(
    context,
    title: l.languagePickerTitle,
    icon: HIcons.language,
    builder: (ctx) => SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (code, name) in appLanguages)
          _ChoiceTile(
            icon: code == null ? HIcons.system : HIcons.language,
            label: code == null ? l.themeSystem : name,
            selected: s.locale.value?.languageCode == code,
            onTap: () {
              s.locale.value = code == null ? null : Locale(code);
              Navigator.pop(ctx);
            },
          ),
      ]),
    ),
  );
}

// ── Bookmarks ───────────────────────────────────────────────────────────────

void showBookmarksSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  final app = context.app;
  final s = app.settings;
  showHeritageSheet<void>(
    context,
    title: l.bookmarksTitle,
    icon: HIcons.bookmark,
    builder: (ctx) => ValueListenableBuilder(
      valueListenable: s.bookmarks,
      builder: (ctx, marks, _) {
        final cs = Theme.of(ctx).colorScheme;
        final cur = s.lastPage.value;
        final marked = marks.contains(cur);
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(
            onPressed: () => s.toggleBookmark(cur),
            style: FilledButton.styleFrom(
              backgroundColor: marked ? cs.surfaceContainerHighest : cs.primary,
              foregroundColor: marked ? cs.onSurface : cs.onPrimary,
            ),
            icon: HIcon(marked ? HIcons.bookmarkRemove : HIcons.bookmarkAdd, size: 20),
            label: Text(marked ? l.bookmarkRemove(cur + 1) : l.bookmarkAdd(cur + 1)),
          ),
          const SizedBox(height: 10),
          if (marks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(children: [
                HIcon(HIcons.bookmark, size: 40, color: cs.outline),
                const SizedBox(height: 10),
                Text(l.bookmarksEmpty, style: TextStyle(color: cs.onSurfaceVariant)),
              ]),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: marks.length,
                itemBuilder: (_, i) {
                  final page = marks[i];
                  return ListTile(
                    leading: StarMedallion(
                      size: 38,
                      child: Text('${page + 1}',
                          style: TextStyle(
                              fontSize: page >= 99 ? 10.5 : 12.5,
                              fontWeight: FontWeight.w700,
                              color: cs.onPrimaryContainer)),
                    ),
                    title: Text(l.bookmarkPage(page + 1)),
                    subtitle: Text(surahNameForPage(page + 1)),
                    trailing: IconButton(
                      icon: HIcon(HIcons.close, size: 18, color: cs.onSurfaceVariant),
                      onPressed: () => s.removeBookmark(page),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      app.reader.jumpToPage(page);
                    },
                  );
                },
              ),
            ),
        ]);
      },
    ),
  );
}

// ── Page layout (borders / margins / header / footer) ───────────────────────

void showPageLayoutSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  final s = context.settings;
  final page = s.lastPage.value;
  showHeritageSheet<void>(
    context,
    title: l.pageLayoutTitle,
    icon: HIcons.pageLayout,
    builder: (ctx) => ValueListenableBuilder<PageVisibility>(
      valueListenable: s.visibility,
      builder: (ctx, v, _) {
        PageVisibility w({bool? b, bool? m, bool? h, bool? f}) => PageVisibility(
              borders: b ?? v.borders,
              margins: m ?? v.margins,
              header: h ?? v.header,
              footer: f ?? v.footer,
            );
        final toggles = Column(mainAxisSize: MainAxisSize.min, children: [
          HeritageToggleTile(
            icon: HIcons.knot,
            label: l.layoutBorders,
            value: v.borders,
            onChanged: (x) => s.visibility.value = w(b: x),
          ),
          HeritageToggleTile(
            icon: HIcons.pages,
            label: l.layoutMargins,
            value: v.margins,
            onChanged: (x) => s.visibility.value = w(m: x),
          ),
          HeritageToggleTile(
            icon: HIcons.surahs,
            label: l.layoutHeader,
            value: v.header,
            onChanged: (x) => s.visibility.value = w(h: x),
          ),
          HeritageToggleTile(
            icon: HIcons.verses,
            label: l.layoutFooter,
            value: v.footer,
            onChanged: (x) => s.visibility.value = w(f: x),
          ),
        ]);
        final preview = PageStyleScope(
          child: Builder(
            builder: (c) => Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: PageStyle.of(c).palette.surround,
                borderRadius: BorderRadius.circular(14),
              ),
              child: AspectRatio(
                aspectRatio: PageStyle.of(c).aspect,
                child: PageCanvas(index: page),
              ),
            ),
          ),
        );
        final wideSheet = MediaQuery.sizeOf(ctx).width > 460;
        return SingleChildScrollView(
          child: wideSheet
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 150, child: preview),
                  const SizedBox(width: 18),
                  Expanded(child: toggles),
                ])
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(height: 210, child: Center(child: preview)),
                  const SizedBox(height: 14),
                  toggles,
                ]),
        );
      },
    ),
  );
}

// ── Go to page ──────────────────────────────────────────────────────────────

Future<void> showGoToPageDialog(BuildContext context) {
  final l = AppLocalizations.of(context);
  final app = context.app;
  final ctrl = TextEditingController(text: '${app.settings.lastPage.value + 1}')
    ..selection = TextSelection(baseOffset: 0, extentOffset: '${app.settings.lastPage.value + 1}'.length);
  void go(BuildContext ctx) {
    final n = int.tryParse(ctrl.text.trim());
    if (n == null || n < 1 || n > kTotalPages) return;
    Navigator.pop(ctx);
    app.reader.jumpToPage(n - 1);
  }

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: HIcon(HIcons.goTo, size: 28, color: Theme.of(ctx).colorScheme.tertiary),
      title: Text(l.actGoToPage),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        decoration: InputDecoration(helperText: l.goToPageHint(kTotalPages)),
        onSubmitted: (_) => go(ctx),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
        FilledButton(onPressed: () => go(ctx), child: Text(l.goToPageGo)),
      ],
    ),
  );
}
