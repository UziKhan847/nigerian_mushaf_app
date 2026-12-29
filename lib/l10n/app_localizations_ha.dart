// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hausa (`ha`).
class AppLocalizationsHa extends AppLocalizations {
  AppLocalizationsHa([String locale = 'ha']) : super(locale);

  @override
  String get appTitle => 'Mushaf na Najeriya';

  @override
  String get search => 'Bincike';

  @override
  String get searchHint => 'Kalma, sura, shafi ko 2:255';

  @override
  String get searchHelp =>
      'Rubuta Larabci da wasali ko babu. Rubutun yau da kullum ma ya yi.';

  @override
  String get searchNone => 'Ba a sami komai ba';

  @override
  String get index => 'Jeri';

  @override
  String get surahs => 'Surori';

  @override
  String get juzs => 'Juzu’i';

  @override
  String get pages => 'Shafuka';

  @override
  String get bookmarks => 'Alamomi';

  @override
  String get bookmarkAdd => 'Sa alama a shafin nan';

  @override
  String get bookmarkRemove => 'Cire alamar';

  @override
  String get bookmarksEmpty => 'Babu alama tukuna';

  @override
  String get appearance => 'Kamanni';

  @override
  String get theme => 'Jigo';

  @override
  String get themeSystem => 'Kamar na’ura';

  @override
  String get themeLight => 'Mai haske';

  @override
  String get themeDark => 'Mai duhu';

  @override
  String get themeOled => 'Baƙi';

  @override
  String get pageColour => 'Launin shafi';

  @override
  String get pageColourNote => 'Ana amfani da shi da jigo mai haske';

  @override
  String get brightness => 'Hasken shafi';

  @override
  String get page => 'Shafi';

  @override
  String get design => 'Zane';

  @override
  String get designClassic => 'Na asali';

  @override
  String get designTop => 'Layin sama';

  @override
  String get borders => 'Iyakoki da ado';

  @override
  String get margins => 'Gefen shafi';

  @override
  String get header => 'Sunan sura';

  @override
  String get pageNumber => 'Lambar shafi';

  @override
  String get reading => 'Karatu';

  @override
  String get direction => 'Motsin shafi';

  @override
  String get directionSideways => 'A kwance';

  @override
  String get directionUpDown => 'A tsaye';

  @override
  String get turning => 'Juya shafi';

  @override
  String get turningPage => 'Shafi-shafi';

  @override
  String get turningContinuous => 'A ci gaba';

  @override
  String get pagesShown => 'Shafukan da ake nunawa';

  @override
  String get one => 'Ɗaya';

  @override
  String get two => 'Biyu';

  @override
  String get more => 'Ƙari';

  @override
  String get language => 'Harshe';

  @override
  String get shortcuts => 'Gajerun hanyoyin madannai';

  @override
  String get shortcutsHint =>
      'Danna maɓalli don canza shi. Ctrl da gungurawa, ko yatsu biyu, suna ƙara girma.';

  @override
  String get shortcutsReset => 'Mayar da na asali';

  @override
  String get shortcutsResetAll => 'Mayar da duka';

  @override
  String get shortcutsAdd => 'Ƙara maɓalli';

  @override
  String get shortcutsPress => 'Danna maɓallan da kake so';

  @override
  String shortcutsTaken(String key, String other) {
    return 'Ana amfani da $key don “$other”. A yi amfani da shi a nan maimakon haka?';
  }

  @override
  String get replace => 'A yi amfani da shi a nan';

  @override
  String get cancel => 'Soke';

  @override
  String get close => 'Rufe';

  @override
  String get back => 'Koma baya';

  @override
  String get clear => 'Share';

  @override
  String get retry => 'Sake gwadawa';

  @override
  String get about => 'Game da manhaja';

  @override
  String get aboutText =>
      'Dukkan shafuka 604 na Mushaf na Najeriya, a ruwayar Warsh, tare da alamominsa masu launi da adonsa. Kowane shafi yana fitowa sarai a kowane girma.';

  @override
  String get aboutBy => 'Quran Quorum ne ya yi';

  @override
  String get aboutRights =>
      'Haƙƙin rubutun Mushaf na Najeriya na masu kula da shi ne.';

  @override
  String get licences => 'Lasisin buɗaɗɗun manhajoji';

  @override
  String get loadingFailed => 'Ba a iya loda Mushaf ba';

  @override
  String get groupMove => 'Kewayawa';

  @override
  String get groupOpen => 'Buɗewa';

  @override
  String get zoom => 'Girma';

  @override
  String get zoomIn => 'Ƙara girma';

  @override
  String get zoomOut => 'Rage girma';

  @override
  String get zoomReset => 'Girman asali';

  @override
  String get nextPage => 'Shafi na gaba';

  @override
  String get prevPage => 'Shafi na baya';

  @override
  String get firstPage => 'Shafi na farko';

  @override
  String get lastPage => 'Shafi na ƙarshe';

  @override
  String get nextSurah => 'Sura ta gaba';

  @override
  String get prevSurah => 'Sura ta baya';

  @override
  String get nextJuz => 'Juzu’i na gaba';

  @override
  String get prevJuz => 'Juzu’i na baya';

  @override
  String get showBars => 'Nuna ko ɓoye sandunan';

  @override
  String get offlineSave => 'Adana don karatu babu intanet';

  @override
  String get offlineSaved => 'An adana: yana aiki babu intanet';

  @override
  String pageN(String n) {
    return 'Shafi $n';
  }

  @override
  String juzN(String n) {
    return 'Juzu’i $n';
  }

  @override
  String versesN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ayoyi $n',
    );
    return '$_temp0';
  }

  @override
  String resultsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'sakamako $n',
    );
    return '$_temp0';
  }
}
