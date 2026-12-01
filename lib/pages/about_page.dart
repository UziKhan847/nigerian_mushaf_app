import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../mushaf/render/atlas_quality.dart';
import '../state/app_state.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return HeritageScaffold(
      title: l.aboutTitle,
      body: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth > 760;
        const hero = _Hero();
        final cards = [
          _Section(icon: HIcons.info, title: l.aboutSectionAbout, child: Text(l.aboutDescription, style: const TextStyle(fontSize: 15, height: 1.7))),
          const _Features(),
          const _Tech(),
          _Section(
            icon: HIcons.knot,
            title: l.aboutSectionCredits,
            child: Text(l.aboutCreditsBody, style: const TextStyle(fontSize: 13.5, height: 1.6)),
          ),
        ];
        if (!wide) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [hero, for (final w in cards) ...[const SizedBox(height: 14), w]],
          );
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(width: 340, child: Padding(padding: EdgeInsets.all(16), child: hero)),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(0, 16, 16, 32),
              children: [for (final w in cards) ...[w, const SizedBox(height: 14)]],
            ),
          ),
        ]);
      }),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Heritage.indigo, Heritage.indigoDeep],
        ),
      ),
      child: Column(children: [
        const StarMedallion(
          size: 84,
          color: Heritage.ochre,
          ringColor: Color(0x88FFFFFF),
          child: HIcon(HIcons.book, size: 40, color: Colors.white),
        ),
        const SizedBox(height: 18),
        const Text('المصحف النيجيري',
            textDirection: TextDirection.rtl,
            style: TextStyle(fontFamily: 'Ruwudu', fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white, height: 1.4)),
        Text(l.appTitle,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Color(0xFFE9E2D3))),
        const SizedBox(height: 14),
        const ZigzagDivider(color: Heritage.ochreBright, height: 8, indent: 30),
        const SizedBox(height: 14),
        Text(l.appBy, style: const TextStyle(fontSize: 13, color: Color(0xFFD9DDF0))),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.child});
  final HIcons icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            HIcon(icon, size: 20, color: cs.tertiary),
            const SizedBox(width: 10),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: cs.primary)),
          ]),
          const SizedBox(height: 14),
          child,
        ]),
      ),
    );
  }
}

class _Features extends StatelessWidget {
  const _Features();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final items = <(HIcons, String)>[
      (HIcons.book, l.featImages),
      (HIcons.moon, l.featThemes),
      (HIcons.vertical, l.featModes),
      (HIcons.dualPage, l.featDualZoom),
      (HIcons.pageLayout, l.featLayout),
      (HIcons.search, l.featSearch),
      (HIcons.surahs, l.featIndexes),
      (HIcons.bookmark, l.featBookmarks),
      (HIcons.lamp, l.featBrightness),
    ];
    return _Section(
      icon: HIcons.star,
      title: l.aboutSectionFeatures,
      child: Column(children: [
        for (final (icon, text) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 36,
                height: 36,
                margin: const EdgeInsetsDirectional.only(end: 14),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(child: HIcon(icon, size: 20, color: cs.primary)),
              ),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.5))),
            ]),
          ),
      ]),
    );
  }
}

class _Tech extends StatelessWidget {
  const _Tech();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final q = context.app.data.atlas.quality;
    final rows = <(String, String)>[
      (l.techFramework, 'Flutter (Dart)'),
      (l.techState, 'ValueNotifier'),
      (l.techRendering, 'Sprite atlas · drawRawAtlas'),
      (l.techImagesLabel, q == AtlasQuality.high ? '4096 × 4096 atlas' : '2048 × 2048 atlas'),
      (l.techPagesLabel, '604'),
    ];
    return _Section(
      icon: HIcons.code,
      title: l.aboutSectionTechnical,
      child: Column(children: [
        for (final (k, v) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              SizedBox(
                width: 120,
                child: Text(k, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant)),
              ),
              Expanded(child: Text(v, style: const TextStyle(fontSize: 13))),
            ]),
          ),
      ]),
    );
  }
}
