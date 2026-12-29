import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoLocalizations, GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import '../data/mushaf_index_data.dart';
import 'app_localizations.dart';

bool _arabic(BuildContext context) => AppLocalizations.of(context).localeName == 'ar';

/// [text] with its digits as the app's language writes them.
String digits(BuildContext context, String text) => _arabic(context)
    ? text.replaceAllMapped(
        RegExp('[0-9]'), (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0x30 + 0x660))
    : text;

String numeral(BuildContext context, int n) => digits(context, '$n');

extension SurahName on SurahInfo {
  /// Its name in Arabic for an Arabic reader, else in Latin letters.
  String nameIn(BuildContext context) => _arabic(context) ? nameAr : name;
}

/// "Al-Baqarah 2:141", or البقرة ١٤١.
String verseRef(BuildContext context, int surah, int verse) {
  final s = surahList[surah - 1];
  return _arabic(context)
      ? '${s.nameAr} ${numeral(context, verse)}'
      : '${s.name} $surah:$verse';
}

/// Flutter has no Material strings in Hausa, Yoruba or Igbo, and without any
/// its sheets, dialogs and text fields fail. They get the English ones (the
/// app's own words are never among them); and left-to-right text.
class FallbackDelegate<T> extends LocalizationsDelegate<T> {
  const FallbackDelegate(this.of);
  final LocalizationsDelegate<T> of;

  static final all = <LocalizationsDelegate<dynamic>>[
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
    const FallbackDelegate<MaterialLocalizations>(GlobalMaterialLocalizations.delegate),
    const FallbackDelegate<CupertinoLocalizations>(GlobalCupertinoLocalizations.delegate),
    const FallbackDelegate<WidgetsLocalizations>(GlobalWidgetsLocalizations.delegate),
  ];

  @override
  bool isSupported(Locale locale) => !of.isSupported(locale);

  @override
  Future<T> load(Locale locale) => of.load(const Locale('en'));

  @override
  bool shouldReload(FallbackDelegate<T> old) => false;
}
