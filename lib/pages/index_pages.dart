import 'package:flutter/material.dart';

import '../data/mushaf_index_data.dart';
import '../data/verses.dart';
import '../l10n/app_localizations.dart';
import '../search/search_delegate.dart';
import '../state/app_state.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';

void _open(BuildContext context, int page) {
  Navigator.pop(context);
  context.app.reader.jumpToPage(page);
}

// ── Shared tile ─────────────────────────────────────────────────────────────

class _IndexTile extends StatelessWidget {
  const _IndexTile({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.arabic,
    required this.onTap,
    this.highlight = false,
  });
  final int number;
  final String title;
  final String subtitle;
  final String arabic;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Card(
        color: highlight ? cs.primaryContainer.withValues(alpha: 0.55) : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            // Same layout in every locale: medallion left, Arabic right.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(children: [
                StarMedallion(
                  size: 44,
                  child: Text('$number',
                      style: TextStyle(
                        fontSize: number >= 100 ? 12 : 14,
                        fontWeight: FontWeight.w700,
                        color: cs.onPrimaryContainer,
                      )),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title,
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                  ]),
                ),
                const SizedBox(width: 8),
                Text(arabic,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Ruwudu',
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    )),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the list near the current reading position.
ScrollController _controllerNear(int index, double itemHeight) =>
    ScrollController(initialScrollOffset: (index - 2).clamp(0, 1 << 20) * itemHeight);

// ── Surahs ──────────────────────────────────────────────────────────────────

class SurahIndexPage extends StatefulWidget {
  const SurahIndexPage({super.key});
  @override
  State<SurahIndexPage> createState() => _SurahIndexPageState();
}

class _SurahIndexPageState extends State<SurahIndexPage> {
  String _filter = '';
  Map<int, int>? _lastPages;

  @override
  void initState() {
    super.initState();
    context.app.data.verses.then((v) {
      final m = <int, int>{};
      for (final x in v) {
        m[x.surahNum] = x.page;
      }
      if (mounted) setState(() => _lastPages = m);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cur = context.settings.lastPage.value + 1;
    final current = surahList.lastWhere((s) => s.page <= cur);
    final f = _filter.trim().toLowerCase();
    final list = f.isEmpty
        ? surahList
        : surahList
            .where((s) =>
                s.name.toLowerCase().contains(f) ||
                s.nameAr.contains(_filter.trim()) ||
                '${s.number}' == f)
            .toList();

    return HeritageScaffold(
      title: l.surahIndexTitle,
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _filter = v),
            decoration: InputDecoration(
              hintText: l.searchHint,
              prefixIcon: const Padding(
                padding: EdgeInsets.all(12),
                child: HIcon(HIcons.search, size: 20),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: f.isEmpty ? _controllerNear(current.number - 1, 76) : null,
            itemExtent: 76,
            itemCount: list.length,
            itemBuilder: (_, i) {
              final s = list[i];
              final last = _lastPages?[s.number] ?? surahLastPage(s);
              return _IndexTile(
                number: s.number,
                title: s.name,
                subtitle: l.surahPageRange(s.page, last, s.verses),
                arabic: s.nameAr,
                highlight: s.number == current.number,
                onTap: () => _open(context, s.page - 1),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ── Juz ─────────────────────────────────────────────────────────────────────

class JuzIndexPage extends StatelessWidget {
  const JuzIndexPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cur = juzForPage(context.settings.lastPage.value + 1);
    return HeritageScaffold(
      title: l.juzIndexTitle,
      body: ListView.builder(
        controller: _controllerNear(cur - 1, 76),
        itemExtent: 76,
        itemCount: juzList.length,
        itemBuilder: (_, i) {
          final j = juzList[i];
          return _IndexTile(
            number: j.number,
            title: l.juzListTitle(j.number),
            subtitle: l.juzStartsAt(j.startsAt),
            arabic: 'جزء ${toArabicDigits(j.number)}',
            highlight: j.number == cur,
            onTap: () => _open(context, j.page - 1),
          );
        },
      ),
    );
  }
}

// ── Pages ───────────────────────────────────────────────────────────────────

class PageIndexPage extends StatelessWidget {
  const PageIndexPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = context.app;
    final cur = app.settings.lastPage.value;
    return HeritageScaffold(
      title: l.pageIndexTitle,
      body: FutureBuilder<List<MushafVerse>>(
        future: app.data.verses,
        initialData: app.data.versesOrNull,
        builder: (context, snap) {
          final verses = snap.data;
          if (verses == null) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }
          // One pass: page → surahs on it.
          final onPage = List.generate(kTotalPages, (_) => <int>[]);
          for (final v in verses) {
            final list = onPage[v.page - 1];
            if (list.isEmpty || list.last != v.surahNum) list.add(v.surahNum);
          }
          return ListView.builder(
            controller: _controllerNear(cur, 76),
            itemExtent: 76,
            itemCount: kTotalPages,
            itemBuilder: (_, i) {
              final names = [for (final n in onPage[i]) surahList[n - 1].name];
              return _IndexTile(
                number: i + 1,
                title: l.bookmarkPage(i + 1),
                subtitle: names.join(' · '),
                arabic: 'صفحة ${toArabicDigits(i + 1)}',
                highlight: i == cur,
                onTap: () => _open(context, i),
              );
            },
          );
        },
      ),
    );
  }
}

// ── Verses ──────────────────────────────────────────────────────────────────

class VerseIndexPage extends StatelessWidget {
  const VerseIndexPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final app = context.app;
    return HeritageScaffold(
      title: l.verseIndexTitle,
      body: FutureBuilder<List<MushafVerse>>(
        future: app.data.verses,
        initialData: app.data.versesOrNull,
        builder: (context, snap) {
          final verses = snap.data;
          if (verses == null) {
            return const Center(child: CircularProgressIndicator(strokeWidth: 2));
          }
          return ListView.separated(
            itemCount: verses.length,
            separatorBuilder: (_, _) => Divider(
                height: 1,
                indent: 20,
                endIndent: 20,
                color: Theme.of(context).colorScheme.outlineVariant),
            itemBuilder: (_, i) => VerseTile(
              verse: verses[i],
              compact: true,
              onTap: (p) => _open(context, p),
            ),
          );
        },
      ),
    );
  }
}
