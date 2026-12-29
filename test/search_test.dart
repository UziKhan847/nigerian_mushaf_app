import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nigerian_mushaf_app/data/mushaf_index_data.dart';
import 'package:nigerian_mushaf_app/data/verses.dart';
import 'package:nigerian_mushaf_app/search/verse_search.dart';

void main() {
  final verses = [
    for (final v in ((jsonDecode(File('assets/verses.json').readAsStringSync()) as Map)['verses']
            as List)
        .cast<List>())
      MushafVerse(v[0] as int, v[1] as int, v[2] as int, v[3] as String),
  ];
  final search = VerseSearch(verses);

  test('verses, counts and start pages agree with the index', () {
    expect(verses.length, 6214);
    for (final s in surahList) {
      final own = verses.where((v) => v.surah == s.number).toList();
      expect([for (final v in own) v.verse], [for (var i = 1; i <= s.verses; i++) i]);
      expect(own.first.page, inInclusiveRange(s.page, s.page + 1), reason: s.name);
    }
    for (final j in juzList) {
      expect(verses.singleWhere((v) => v.surah == j.surah && v.verse == j.verse).page, j.page);
    }
  });

  bool finds(String q, int surah, int verse) =>
      search.find(q).any((v) => v.surah == surah && v.verse == verse);

  test('everyday spelling finds the mushaf’s own', () {
    expect(finds('يؤمنون', 2, 2), isTrue); // يُومِنُونَ
    expect(finds('العالمين', 1, 1), isTrue); // اِ۬لْعَٰلَمِينَ
    expect(finds('الرحمن', 1, 2), isTrue); // اَ۬لرَّحْمَٰنِ
    expect(finds('الصلاة', 2, 2), isTrue); // اَ۬لصَّلَوٰةَ
    expect(finds('الرحمن الرحيم', 1, 2), isTrue);
    expect(finds('الْحَمْدُ لِلَّهِ', 1, 1), isTrue);
    expect(finds('السماوات والارض', 2, 254), isTrue);
    expect(finds('مالك يوم الدين', 1, 3), isTrue);
    expect(finds('الذين', 1, 6), isTrue);
    expect(search.find('ززززز'), isEmpty);
    expect(search.find('hello'), isEmpty);
  });

  test('places', () {
    expect(search.places('2:141').single.page, 22);
    expect(search.places('٢:١٤١').single.page, 22);
    expect(search.places('2:286'), isEmpty); // 285 here
    expect([for (final p in search.places('50')) p.page], [50, 518]);
    expect(search.places('baqara').single.page, 2);
    expect(search.places('البقرة').single.page, 2);
    expect(search.places('يس').map((p) => p.surah!.number), contains(36));
    expect(search.places('ikhlas').single.surah!.number, 112);
  });
}
