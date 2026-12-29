import 'dart:convert';

import 'package:flutter/services.dart';

/// One verse, in the mushaf's own (Warsh) text and numbering.
class MushafVerse {
  const MushafVerse(this.surah, this.verse, this.page, this.text);

  final int surah;
  final int verse;

  /// 1-based page the verse begins on.
  final int page;
  final String text;
}

/// Made by tool/build_verses.dart.
Future<List<MushafVerse>> loadVerses({AssetBundle? bundle}) async {
  final raw = await (bundle ?? rootBundle).loadString('assets/verses.json', cache: false);
  return List.unmodifiable([
    for (final v in ((jsonDecode(raw) as Map<String, dynamic>)['verses'] as List).cast<List>())
      MushafVerse(v[0] as int, v[1] as int, v[2] as int, v[3] as String),
  ]);
}
