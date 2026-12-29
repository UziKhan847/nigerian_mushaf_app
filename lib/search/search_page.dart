import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/verses.dart';
import '../l10n/app_localizations.dart';
import '../l10n/names.dart';
import '../state/app_state.dart';
import '../ui/icons/heritage_icons.dart';
import 'verse_search.dart';

void openSearch(BuildContext context) => Navigator.of(context).pushNamed('/search_page');

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  /// (Kept, with what it has folded, for the next time.)
  static VerseSearch? _search;

  final _text = TextEditingController();
  Timer? _wait;
  List<Place> _places = const [];
  List<MushafVerse> _found = const [];
  String _asked = '';

  @override
  void initState() {
    super.initState();
    final data = context.app.data, ready = data.versesOrNull;
    if (ready != null) {
      _search ??= VerseSearch(ready);
    } else {
      data.verses.then((v) {
        _search ??= VerseSearch(v);
        if (mounted) _run();
      });
    }
  }

  @override
  void dispose() {
    _wait?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _typed(String _) {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 140), _run);
  }

  void _run() {
    final q = _text.text.trim(), search = _search;
    if (search == null) return;
    setState(() {
      _asked = q;
      _places = q.isEmpty ? const [] : search.places(q);
      _found = q.isEmpty ? const [] : search.find(q);
    });
  }

  void _go(int page) {
    final reader = context.app.reader;
    Navigator.pop(context);
    reader.bars.value = false;
    reader.jumpToPage(page - 1);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l.back,
          icon: const HIcon(HIcons.back),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: TextField(
          controller: _text,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _typed,
          onSubmitted: (_) {
            _run();
            // A place, and nothing else it could be: there at once.
            if (_places.length == 1 && _found.isEmpty) _go(_places.single.page);
          },
          decoration: InputDecoration(
            isDense: true,
            hintText: l.searchHint,
            suffixIcon: ListenableBuilder(
              listenable: _text,
              builder: (_, _) => _text.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: l.clear,
                      icon: const HIcon(HIcons.close, size: 16),
                      onPressed: () {
                        _text.clear();
                        _run();
                      },
                    ),
            ),
          ),
        ),
        actions: const [SizedBox(width: 16)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: _asked.isEmpty
              ? _Note(HIcons.search, l.searchHelp)
              : _places.isEmpty && _found.isEmpty
                  ? _Note(HIcons.searchOff, l.searchNone)
                  : ListView.builder(
                      key: ValueKey(_asked),
                      padding: const EdgeInsets.only(bottom: 32),
                      itemCount: _places.length + 1 + _found.length,
                      itemBuilder: (context, i) {
                        if (i < _places.length) return _placeTile(_places[i]);
                        if (i == _places.length) {
                          return _found.isEmpty
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
                                  child: Text(digits(context, l.resultsN(_found.length)),
                                      style: TextStyle(
                                          fontSize: 13, color: cs.onSurfaceVariant)),
                                );
                        }
                        return _VerseTile(_found[i - _places.length - 1], _go);
                      },
                    ),
        ),
      ),
    );
  }

  Widget _placeTile(Place p) {
    final l = AppLocalizations.of(context);
    final v = p.verse;
    if (v != null) return _VerseTile(v, _go);
    final page = l.pageN(numeral(context, p.page));
    return ListTile(
      leading: HIcon(p.surah == null ? HIcons.pages : HIcons.surahs,
          color: Theme.of(context).colorScheme.tertiary),
      title: Text(p.surah?.nameIn(context) ?? page,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: p.surah == null ? null : Text(page),
      onTap: () => _go(p.page),
    );
  }
}

class _VerseTile extends StatelessWidget {
  const _VerseTile(this.verse, this.go);
  final MushafVerse verse;
  final void Function(int page) go;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => go(verse.page),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(verse.text,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                  fontFamily: 'Nigerian', fontSize: 20, height: 1.9, color: cs.onSurface)),
          const SizedBox(height: 4),
          Text(
            '${verseRef(context, verse.surah, verse.verse)}  ·  '
            '${l.pageN(numeral(context, verse.page))}',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.primary),
          ),
        ]),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.icon, this.text);
  final HIcons icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 72, 40, 0),
      child: Column(children: [
        HIcon(icon, size: 48, color: cs.tertiary),
        const SizedBox(height: 16),
        Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, height: 1.5, color: cs.onSurfaceVariant)),
      ]),
    );
  }
}
