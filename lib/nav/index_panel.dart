import 'package:material_ui/material_ui.dart';

import '../data/mushaf_index_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/names.dart';
import '../search/verse_search.dart';
import '../state/app_state.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';

enum IndexTab { surahs, juzs, pages, bookmarks }

void showIndex(BuildContext context, IndexTab tab) => showPanel<void>(context,
    side: PanelSide.right,
    icon: HIcons.surahs,
    title: AppLocalizations.of(context).index,
    tall: true,
    child: _Index(tab));

class _Index extends StatelessWidget {
  const _Index(this.first);
  final IndexTab first;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DefaultTabController(
      length: 4,
      initialIndex: first.index,
      animationDuration: motion(context, 220),
      child: Column(children: [
        TabBar(
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: [
            for (final name in [l.surahs, l.juzs, l.pages, l.bookmarks])
              Tab(height: 44, child: FittedBox(fit: BoxFit.scaleDown, child: Text(name))),
          ],
        ),
        const Expanded(
          child: TabBarView(children: [_Surahs(), _Juzs(), _Pages(), _Bookmarks()]),
        ),
      ]),
    );
  }
}

void _go(BuildContext context, int page) {
  final reader = context.app.reader;
  Navigator.pop(context);
  reader.bars.value = false;
  reader.jumpToPage(page - 1);
}

const _row = 64.0;

/// Opened a little above the place being read.
ScrollController _near(int index) =>
    ScrollController(initialScrollOffset: (index - 1).clamp(0, 1 << 20) * _row);

class _Row extends StatelessWidget {
  const _Row({
    required this.number,
    required this.title,
    required this.note,
    required this.onTap,
    this.arabic,
    this.here = false,
    this.end,
  });
  final int number;
  final String title, note;
  final String? arabic;
  final bool here;
  final Widget? end;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: here ? cs.primaryContainer.withValues(alpha: 0.6) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            StarMedallion(
              size: 40,
              child: Text(numeral(context, number),
                  style: TextStyle(
                    fontSize: number > 99 ? 11 : 13,
                    fontWeight: FontWeight.w600,
                    color: cs.onPrimaryContainer,
                  )),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  Text(note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                ],
              ),
            ),
            if (arabic != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 10),
                child: Text(arabic!,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: 'Ruwudu',
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: cs.primary)),
              ),
            ?end,
          ]),
        ),
      ),
    );
  }
}

class _Surahs extends StatefulWidget {
  const _Surahs();
  @override
  State<_Surahs> createState() => _SurahsState();
}

class _SurahsState extends State<_Surahs> {
  late final int _here = surahForPage(context.settings.lastPage.value + 1).number;
  late final _scroll = _near(_here - 1);
  String _query = '';

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final arabic = l.localeName == 'ar';
    final all = _query.trim().isEmpty, list = all ? surahList : findSurahs(_query);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            isDense: true,
            hintText: l.search,
            prefixIcon: const Padding(
                padding: EdgeInsets.all(12), child: HIcon(HIcons.search, size: 18)),
          ),
        ),
      ),
      Expanded(
        child: ListView.builder(
          key: ValueKey(all),
          controller: all ? _scroll : null,
          itemExtent: _row,
          itemCount: list.length,
          itemBuilder: (context, i) {
            final s = list[i];
            return _Row(
              number: s.number,
              title: s.nameIn(context),
              note: '${l.pageN(numeral(context, s.page))}  ·  ${digits(context, l.versesN(s.verses))}',
              arabic: arabic ? null : s.nameAr,
              here: s.number == _here,
              onTap: () => _go(context, s.page),
            );
          },
        ),
      ),
    ]);
  }
}

class _Juzs extends StatefulWidget {
  const _Juzs();
  @override
  State<_Juzs> createState() => _JuzsState();
}

class _JuzsState extends State<_Juzs> {
  late final int _here = juzForPage(context.settings.lastPage.value + 1);
  late final _scroll = _near(_here - 1);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView.builder(
      controller: _scroll,
      itemExtent: _row,
      itemCount: juzList.length,
      itemBuilder: (context, i) {
        final j = juzList[i];
        return _Row(
          number: j.number,
          title: l.juzN(numeral(context, j.number)),
          note: '${verseRef(context, j.surah, j.verse)}  ·  ${l.pageN(numeral(context, j.page))}',
          here: j.number == _here,
          onTap: () => _go(context, j.page),
        );
      },
    );
  }
}

class _Pages extends StatefulWidget {
  const _Pages();
  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  static const _width = 58.0, _height = 46.0;
  ScrollController? _scroll;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final here = context.settings.lastPage.value;
    return LayoutBuilder(builder: (context, c) {
      final across = (c.maxWidth - 24) ~/ _width;
      _scroll ??= ScrollController(
          initialScrollOffset: (here ~/ across - 3).clamp(0, 604).toDouble() * _height);
      return GridView.builder(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: across, mainAxisExtent: _height),
        itemCount: kTotalPages,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.all(3),
          child: Material(
            color: i == here ? cs.primary : cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _go(context, i + 1),
              child: Center(
                child: Text(numeral(context, i + 1),
                    style: TextStyle(
                        fontSize: 13.5, color: i == here ? cs.onPrimary : cs.onSurface)),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _Bookmarks extends StatelessWidget {
  const _Bookmarks();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), s = context.settings;
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder(
      valueListenable: s.bookmarks,
      builder: (context, marks, _) => marks.isEmpty
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                HIcon(HIcons.bookmark, size: 44, color: cs.outline),
                const SizedBox(height: 12),
                Text(l.bookmarksEmpty, style: TextStyle(color: cs.onSurfaceVariant)),
              ]),
            )
          : ListView.builder(
              itemExtent: _row,
              itemCount: marks.length,
              itemBuilder: (context, i) {
                final page = marks[i] + 1;
                return _Row(
                  number: page,
                  title: surahForPage(page).nameIn(context),
                  note: '${l.pageN(numeral(context, page))}  ·  '
                      '${l.juzN(numeral(context, juzForPage(page)))}',
                  onTap: () => _go(context, page),
                  end: IconButton(
                    tooltip: l.bookmarkRemove,
                    icon: HIcon(HIcons.close, size: 16, color: cs.onSurfaceVariant),
                    onPressed: () => s.removeBookmark(page - 1),
                  ),
                );
              },
            ),
    );
  }
}
