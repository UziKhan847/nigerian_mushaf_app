import 'dart:convert';

import 'package:flutter/services.dart';

/// One verse (or a surah heading when [verseNum] is 0).
class MushafVerse {
  const MushafVerse({
    required this.verseNum,
    required this.text,
    required this.page,
    required this.surahNum,
  });

  final int verseNum;
  final String text;

  /// 1-based mushaf page.
  final int page;
  final int surahNum;

  factory MushafVerse.fromJson(Map<String, dynamic> j) => MushafVerse(
        verseNum: j['verseNum'] as int,
        text: j['text'] as String,
        page: j['page'] as int,
        surahNum: j['surahNum'] as int,
      );
}

Future<List<MushafVerse>> loadVerses({AssetBundle? bundle}) async {
  final raw = await (bundle ?? rootBundle)
      .loadString('assets/mushaf_verses_data.json', cache: false);
  final list = (jsonDecode(raw) as Map<String, dynamic>)['mushaf_verses_data'] as List;
  return List.unmodifiable(
      list.map((e) => MushafVerse.fromJson(e as Map<String, dynamic>)));
}
