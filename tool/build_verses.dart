// Makes assets/verses.json — the mushaf's own Warsh text, verse by verse —
// from the lines the mushaf was typeset from (the package's proofing desk).
//
//   dart run tool/build_verses.dart <unzipped nigerian_updated dir> [out-file]
//
// Output: {"verses": [[surah, verse, page, "text"], …],
//          "juz":    [[surah, verse, page], …]}      (30, where each begins)
// Fails unless it finds 114 sūrahs and 6,214 verses numbered without a gap.
import 'dart:convert';
import 'dart:io';

final _number = RegExp(r'[\u0660-\u0669]+');
final _notLetters = RegExp(r'[^\u0621-\u064A ]');
const _basmala = 4; // words

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/build_verses.dart <src-dir> [out-file]');
    exit(64);
  }
  final lines = <int, List<String>>{};
  for (var c = 0; c < 31; c++) {
    final file = File('${args[0]}/N16_proofing_desk/data/c${'$c'.padLeft(2, '0')}.json');
    final chunk = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    chunk.forEach((page, v) => lines[int.parse(page)] = [
          for (final l in v['lines'] as List) (l as List)[1] as String,
        ]);
  }
  if (lines.length != 604) throw StateError('${lines.length} pages');

  final verses = <List<Object>>[], eighths = <List<int>>[];
  final words = <String>[];
  var surah = 0, page = 0, start = 0;

  void end(int n) {
    final want = verses.isEmpty || verses.last[0] != surah ? 1 : (verses.last[1] as int) + 1;
    if (n != want) throw StateError('$surah: verse $n where $want should be (page $page)');
    if (n == 1 && surah != 9) {
      final first = words.take(_basmala).join(' ').replaceAll(_notLetters, '');
      if (first != 'بسم الله الرحمن الرحيم') throw StateError('$surah: no basmala: $first');
      words.removeRange(0, _basmala);
      start = page;
    }
    verses.add([surah, n, start, words.join(' ')]);
    words.clear();
  }

  for (page = 1; page <= 604; page++) {
    for (final line in lines[page]!) {
      final bare = line.replaceAll(_notLetters, '');
      if (bare.startsWith('سورة') && (bare.contains('مكية') || bare.contains('مدنية'))) {
        if (words.isNotEmpty) throw StateError('left over before sūrah ${surah + 1}: $words');
        surah++;
        continue;
      }
      // (A number is a word of its own, save one that's against the word before.)
      for (var word in line.replaceAllMapped(_number, (m) => ' ${m[0]} ').split(RegExp(r'\s+'))) {
        word = word.replaceAll('\u200F', '');
        if (word.isEmpty) continue;
        if (_number.hasMatch(word)) {
          end(int.parse(String.fromCharCodes(word.runes.map((r) => r - 0x0660 + 0x30))));
          continue;
        }
        if (words.isEmpty) start = page;
        // ۞ begins each eighth of a ḥizb: sixteen to a juz.
        if (word.startsWith('۞')) {
          final n = verses.isEmpty || verses.last[0] != surah ? 1 : (verses.last[1] as int) + 1;
          eighths.add([surah, n, page, words.length]);
          word = word.substring(1);
        }
        if (word.isNotEmpty) words.add(word);
      }
    }
  }
  if (surah != 114 || verses.length != 6214 || words.isNotEmpty) {
    throw StateError('$surah sūrahs, ${verses.length} verses, left over: $words');
  }
  stdout.writeln('$surah sūrahs, ${verses.length} verses, ${eighths.length} eighths');
  final out = File(args.length > 1 ? args[1] : 'assets/verses.json');
  out.writeAsStringSync(jsonEncode({'verses': verses, 'eighths': eighths}));
}
