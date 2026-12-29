// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Nigerian Mushaf';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'A word, a sūrah, a page or 2:255';

  @override
  String get searchHelp =>
      'Type Arabic with or without vowel marks. Everyday spelling works too.';

  @override
  String get searchNone => 'Nothing found';

  @override
  String get index => 'Index';

  @override
  String get surahs => 'Sūrahs';

  @override
  String get juzs => 'Juz';

  @override
  String get pages => 'Pages';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get bookmarkAdd => 'Bookmark this page';

  @override
  String get bookmarkRemove => 'Remove the bookmark';

  @override
  String get bookmarksEmpty => 'No bookmarks yet';

  @override
  String get appearance => 'Appearance';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'Automatic';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeOled => 'Black';

  @override
  String get pageColour => 'Page colour';

  @override
  String get pageColourNote => 'Used with the light theme';

  @override
  String get brightness => 'Brightness';

  @override
  String get page => 'Page';

  @override
  String get design => 'Design';

  @override
  String get designClassic => 'Classic';

  @override
  String get designTop => 'Top line';

  @override
  String get borders => 'Borders and ornaments';

  @override
  String get margins => 'Margins';

  @override
  String get header => 'Sūrah name';

  @override
  String get pageNumber => 'Page number';

  @override
  String get reading => 'Reading';

  @override
  String get direction => 'Pages move';

  @override
  String get directionSideways => 'Sideways';

  @override
  String get directionUpDown => 'Up and down';

  @override
  String get turning => 'Turning';

  @override
  String get turningPage => 'One page at a time';

  @override
  String get turningContinuous => 'Continuous';

  @override
  String get pagesShown => 'Pages shown';

  @override
  String get one => 'One';

  @override
  String get two => 'Two';

  @override
  String get more => 'More';

  @override
  String get language => 'Language';

  @override
  String get shortcuts => 'Keyboard shortcuts';

  @override
  String get shortcutsHint =>
      'Click a key to change it. Ctrl and the wheel, or a pinch, zooms.';

  @override
  String get shortcutsReset => 'Restore default';

  @override
  String get shortcutsResetAll => 'Restore all';

  @override
  String get shortcutsAdd => 'Add a key';

  @override
  String get shortcutsPress => 'Press the keys to use';

  @override
  String shortcutsTaken(String key, String other) {
    return '$key is used for “$other”. Use it here instead?';
  }

  @override
  String get replace => 'Use it here';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get clear => 'Clear';

  @override
  String get retry => 'Try again';

  @override
  String get about => 'About';

  @override
  String get aboutText =>
      'All 604 pages of the Nigerian mushaf, in the reading of Warsh, with its coloured marks and ornaments. Every page stays sharp at any size.';

  @override
  String get aboutBy => 'Made by Quran Quorum';

  @override
  String get aboutRights =>
      'The rights to the script of the Nigerian mushaf belong to its custodians.';

  @override
  String get licences => 'Open-source licences';

  @override
  String get loadingFailed => 'The mushaf could not be loaded';

  @override
  String get groupMove => 'Moving around';

  @override
  String get groupOpen => 'Opening';

  @override
  String get zoom => 'Zoom';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get zoomReset => 'Normal size';

  @override
  String get nextPage => 'Next page';

  @override
  String get prevPage => 'Previous page';

  @override
  String get firstPage => 'First page';

  @override
  String get lastPage => 'Last page';

  @override
  String get nextSurah => 'Next sūrah';

  @override
  String get prevSurah => 'Previous sūrah';

  @override
  String get nextJuz => 'Next juz';

  @override
  String get prevJuz => 'Previous juz';

  @override
  String get showBars => 'Show or hide the bars';

  @override
  String get offlineSave => 'Save for reading offline';

  @override
  String get offlineSaved => 'Saved: works without internet';

  @override
  String pageN(String n) {
    return 'Page $n';
  }

  @override
  String juzN(String n) {
    return 'Juz $n';
  }

  @override
  String versesN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n verses',
      one: '1 verse',
    );
    return '$_temp0';
  }

  @override
  String resultsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n results',
      one: '1 result',
    );
    return '$_temp0';
  }
}
