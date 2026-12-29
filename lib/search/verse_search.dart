import '../data/mushaf_index_data.dart';
import '../data/verses.dart';

/// Finds verses however they're spelled. The mushaf writes ٱلصَّلَوٰةَ and
/// يُومِنُونَ; a reader types الصلاة and يؤمنون. (The website's copy is
/// src/search.ts: keep the two alike.)

const _alef = 0x0627, _waw = 0x0648, _ya = 0x064A, _ha = 0x0647, _dagger = 0x0670;

/// Letters alone, hamzas left to their seats. A dagger alef is an alef
/// ([dagger]), or isn't there: العالمين has one in everyday spelling, الرحمن
/// hasn't.
String fold(String text, {required bool dagger}) {
  final out = StringBuffer();
  final runes = text.runes.toList();
  for (var i = 0; i < runes.length; i++) {
    final c = runes[i];
    final to = switch (c) {
      0x0622 || 0x0623 || 0x0625 || 0x0671 => _alef,
      0x0624 => _waw,
      0x0626 || 0x0649 || 0x06D2 => _ya,
      0x0629 => _ha,
      _dagger => dagger ? _alef : 0,
      0x0621 || 0x0640 => 0,
      >= 0x0627 && <= 0x064A || 0x20 => c,
      _ => 0,
    };
    if (to == 0) continue;
    // صلوٰة: its waw is said, and written now, as an alef.
    if (to == _waw && i + 2 < runes.length && runes[i + 1] == _dagger && runes[i + 2] == 0x0629) {
      if (dagger) out.writeCharCode(_alef);
      i++;
      continue;
    }
    out.writeCharCode(to);
  }
  return out.toString();
}

/// Without its alefs: the same for every way of writing them.
String _skeleton(String s) => s.replaceAll('ا', '');

final _before = RegExp(r'^(وال|فال|بال|كال|لل|ال|و|ف|ب|ل|ك)');
final _after = RegExp(r'(هما|كما|تما|ون|ين|ان|ات|وا|ها|هم|هن|كم|نا|تم|ه|ي)$');

/// A word without what's joined to it; left whole if little would remain.
String _stem(String word) {
  for (final part in [_before, _after]) {
    final less = word.replaceFirst(part, '');
    if (less.length >= 3) word = less;
  }
  return word;
}

/// A place asked for, not a word: a page, a sūrah, or a verse.
class Place {
  const Place({required this.page, this.surah, this.verse});
  final int page;
  final SurahInfo? surah;
  final MushafVerse? verse;
}

class VerseSearch {
  VerseSearch(this.verses);
  final List<MushafVerse> verses;

  late final _with = [for (final v in verses) fold(v.text, dagger: true)];
  late final _without = [for (final v in verses) fold(v.text, dagger: false)];
  late final _bones = [for (final t in _with) _skeleton(t)];

  /// Verses with [query] in them, by its everyday spelling; if there are none,
  /// however its long vowels are written; if none, by its words' stems.
  List<MushafVerse> find(String query) {
    final q = fold(query, dagger: true).trim().replaceAll(RegExp(' +'), ' ');
    if (q.length < 2) return const [];
    List<MushafVerse> where(bool Function(int) has) =>
        [for (var i = 0; i < verses.length; i++) if (has(i)) verses[i]];

    var found = where((i) => _with[i].contains(q) || _without[i].contains(q));
    if (found.isNotEmpty) return found;
    final bones = _skeleton(q);
    if (bones.replaceAll(' ', '').length < 3) return const [];
    found = where((i) => _bones[i].contains(bones));
    if (found.isNotEmpty) return found;
    final stems = [for (final w in q.split(' ')) _skeleton(_stem(w))]
      ..removeWhere((w) => w.length < 2);
    if (stems.isEmpty) return const [];
    return where((i) => stems.every(_bones[i].contains));
  }

  /// Pages, sūrahs and verses that [query] names.
  List<Place> places(String query) {
    final q = String.fromCharCodes(
        query.trim().runes.map((c) => c >= 0x660 && c <= 0x669 ? c - 0x660 + 0x30 : c));
    final pair = RegExp(r'^(\d{1,3})\s*[:.\s]\s*(\d{1,3})$').firstMatch(q);
    if (pair != null) {
      final s = int.parse(pair[1]!), n = int.parse(pair[2]!);
      return [
        for (final v in verses)
          if (v.surah == s && v.verse == n) Place(page: v.page, surah: surahList[s - 1], verse: v),
      ];
    }
    final n = int.tryParse(q);
    if (n != null) {
      return [
        if (n >= 1 && n <= 604) Place(page: n),
        if (n >= 1 && n <= 114) Place(page: surahList[n - 1].page, surah: surahList[n - 1]),
      ];
    }
    return [for (final s in findSurahs(query)) Place(page: s.page, surah: s)];
  }
}

const _plain = {
  'ā': 'a', 'ī': 'i', 'ū': 'u', 'ḥ': 'h', 'ṣ': 's', 'ḍ': 'd', 'ṭ': 't', 'ẓ': 'z',
};
String _latin(String s) =>
    s.toLowerCase().split('').map((c) => _plain[c] ?? c).join().replaceAll(RegExp('[^a-z0-9]'), '');

/// Sūrahs by name, in either script and any spelling of it; or by number.
List<SurahInfo> findSurahs(String query) {
  final latin = _latin(query), arabic = fold(query, dagger: true).replaceAll(' ', '');
  if (latin.length < 2 && arabic.length < 2) {
    return [for (final s in surahList) if ('${s.number}' == latin) s];
  }
  bool named(SurahInfo s) => [true, false]
      .any((d) => fold(s.nameAr, dagger: d).replaceAll(' ', '').contains(arabic));
  return [
    for (final s in surahList)
      if (latin.length >= 2 && _latin(s.name).contains(latin) || arabic.length >= 2 && named(s)) s,
  ];
}
