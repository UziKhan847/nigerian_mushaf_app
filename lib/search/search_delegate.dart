import 'dart:async';

import 'package:flutter/material.dart';

import '../data/mushaf_index_data.dart';
import '../data/verses.dart';
import '../extensions/string_extension.dart';
import '../l10n/app_localizations.dart';
import '../state/app_state.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';

enum SearchMode { qiyas, uthmani, root }

void openSearch(BuildContext context) {
  final app = context.app;
  showSearch<void>(
    context: context,
    delegate: MushafSearchDelegate(
      data: app.data,
      onOpen: app.reader.jumpToPage,
      hint: AppLocalizations.of(context).searchHint,
    ),
  );
}

/// Normalised verse text per search mode, computed once on first use.
class _Index {
  _Index(this.verses);
  final List<MushafVerse> verses;
  final _byMode = <SearchMode, List<String>>{};

  static final _prefix = RegExp(r'^(وال|فال|بال|كال|لل|و|ف|ب|ل|ك|ال)');
  static final _suffix = RegExp(r'(تان|ين|ون|ات|ة|ها|هم|هن|كم|وا|ني|تم|نا)$');

  static String normalise(String text, SearchMode mode) => switch (mode) {
        SearchMode.qiyas => text.removeTashkilExceptSmallMaddLetters,
        SearchMode.uthmani => text.removeTashkil,
        SearchMode.root => text.removeTashkilExceptSmallMaddLetters
            .split(' ')
            .map((w) => w.replaceFirst(_prefix, '').replaceFirst(_suffix, ''))
            .join(' ')
            .trim(),
      };

  List<MushafVerse> search(String query, SearchMode mode) {
    final q = normalise(query.trim(), mode);
    if (q.isEmpty) return const [];
    final texts = _byMode[mode] ??= [for (final v in verses) normalise(v.text, mode)];
    return [
      for (var i = 0; i < texts.length; i++)
        if (texts[i].contains(q)) verses[i],
    ];
  }
}

class MushafSearchDelegate extends SearchDelegate<void> {
  MushafSearchDelegate({required this.data, required this.onOpen, required this.hint})
      : super(searchFieldLabel: hint);

  final MushafData data;
  final void Function(int page) onOpen;
  final String hint;
  final _mode = ValueNotifier(SearchMode.qiyas);
  _Index? _index;

  @override
  ThemeData appBarTheme(BuildContext context) {
    final base = Theme.of(context);
    return base.copyWith(
      inputDecorationTheme: InputDecorationTheme(
        border: InputBorder.none,
        hintStyle: TextStyle(color: base.colorScheme.onSurface.withValues(alpha: 0.45)),
      ),
      textTheme: base.textTheme.copyWith(
        titleLarge: base.textTheme.titleLarge
            ?.copyWith(fontFamily: 'Nigerian', fontSize: 20),
      ),
    );
  }

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            icon: const HIcon(HIcons.close, size: 20),
            onPressed: () => query = '',
          ),
      ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
        icon: const HIcon(HIcons.back),
        onPressed: () => close(context, null),
      );

  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);

  @override
  Widget buildSuggestions(BuildContext context) {
    return FutureBuilder<List<MushafVerse>>(
      future: data.verses,
      initialData: data.versesOrNull,
      builder: (context, snap) {
        final verses = snap.data;
        if (verses == null) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
        final index = _index ??= _Index(verses);
        return ValueListenableBuilder(
          valueListenable: _mode,
          builder: (context, mode, _) => Column(children: [
            _ModeBar(current: mode, onChanged: (m) => _mode.value = m),
            Expanded(
              child: _Results(
                index: index,
                query: query,
                mode: mode,
                onOpen: (page) {
                  close(context, null);
                  onOpen(page);
                },
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _ModeBar extends StatelessWidget {
  const _ModeBar({required this.current, required this.onChanged});
  final SearchMode current;
  final ValueChanged<SearchMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<SearchMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: SearchMode.qiyas, label: Text(l.searchModeQiyas)),
            ButtonSegment(value: SearchMode.uthmani, label: Text(l.searchModeUthmani)),
            ButtonSegment(value: SearchMode.root, label: Text(l.searchModeRoot)),
          ],
          selected: {current},
          onSelectionChanged: (s) => onChanged(s.first),
        ),
      ),
    );
  }
}

/// Debounced, paginated results. The result list only changes when the
/// query or mode does, so scrolling position and pagination survive rebuilds.
class _Results extends StatefulWidget {
  const _Results({
    required this.index,
    required this.query,
    required this.mode,
    required this.onOpen,
  });
  final _Index index;
  final String query;
  final SearchMode mode;
  final void Function(int page) onOpen;

  @override
  State<_Results> createState() => _ResultsState();
}

class _ResultsState extends State<_Results> {
  static const _pageSize = 40;
  List<MushafVerse> _results = const [];
  int _visible = _pageSize;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void didUpdateWidget(_Results old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query || old.mode != widget.mode) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 150), () {
        if (mounted) setState(_run);
      });
    }
  }

  void _run() {
    _results = widget.index.search(widget.query, widget.mode);
    _visible = _pageSize;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;

    if (widget.query.trim().isEmpty) {
      final hint = switch (widget.mode) {
        SearchMode.qiyas => l.searchHintQiyas,
        SearchMode.uthmani => l.searchHintUthmani,
        SearchMode.root => l.searchHintRoot,
      };
      return _Empty(icon: HIcons.search, text: hint);
    }
    if (_results.isEmpty) return _Empty(icon: HIcons.searchOff, text: l.searchNoResults);

    final shown = _visible.clamp(0, _results.length);
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.extentAfter < 400 && shown < _results.length) {
          setState(() => _visible += _pageSize);
        }
        return false;
      },
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: shown + 1,
        separatorBuilder: (_, i) => i == 0
            ? const SizedBox.shrink()
            : Divider(height: 1, indent: 20, endIndent: 20, color: cs.outlineVariant),
        itemBuilder: (_, i) {
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              child: Text(l.searchResultCount(_results.length),
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
            );
          }
          return VerseTile(verse: _results[i - 1], onTap: widget.onOpen);
        },
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.text});
  final HIcons icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          HIcon(icon, size: 56, color: cs.tertiary.withValues(alpha: 0.6)),
          const SizedBox(height: 16),
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.6, color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

/// A verse with its location chip; used by search and the verse index.
class VerseTile extends StatelessWidget {
  const VerseTile({super.key, required this.verse, required this.onTap, this.compact = false});
  final MushafVerse verse;
  final void Function(int page) onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final surah = surahList[verse.surahNum - 1].name;
    final where = verse.verseNum == 0
        ? l.verseHeaderLocation(surah)
        : l.verseLocation(surah, verse.verseNum, verse.page);
    return InkWell(
      onTap: () => onTap(verse.page - 1),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
            verse.text,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: 'Nigerian',
              fontSize: compact ? 16 : 19,
              height: 1.9,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: cs.secondaryContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(where,
                  style: TextStyle(
                      fontSize: 12, color: cs.onSecondaryContainer, fontWeight: FontWeight.w500)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Small fade+rise for list items entering the screen.
class FadeInItem extends StatelessWidget {
  const FadeInItem({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: motion(context, 260),
        curve: Curves.easeOutCubic,
        builder: (_, t, c) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * 10), child: c),
        ),
        child: child,
      );
}
