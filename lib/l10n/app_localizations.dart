import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ha.dart';
import 'app_localizations_ig.dart';
import 'app_localizations_yo.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
    Locale('ha'),
    Locale('ig'),
    Locale('yo'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Nigerian Mushaf'**
  String get appTitle;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'A word, a sūrah, a page or 2:255'**
  String get searchHint;

  /// No description provided for @searchHelp.
  ///
  /// In en, this message translates to:
  /// **'Type Arabic with or without vowel marks. Everyday spelling works too.'**
  String get searchHelp;

  /// No description provided for @searchNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get searchNone;

  /// No description provided for @index.
  ///
  /// In en, this message translates to:
  /// **'Index'**
  String get index;

  /// No description provided for @surahs.
  ///
  /// In en, this message translates to:
  /// **'Sūrahs'**
  String get surahs;

  /// No description provided for @juzs.
  ///
  /// In en, this message translates to:
  /// **'Juz'**
  String get juzs;

  /// No description provided for @pages.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get pages;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @bookmarkAdd.
  ///
  /// In en, this message translates to:
  /// **'Bookmark this page'**
  String get bookmarkAdd;

  /// No description provided for @bookmarkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the bookmark'**
  String get bookmarkRemove;

  /// No description provided for @bookmarksEmpty.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet'**
  String get bookmarksEmpty;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeOled.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get themeOled;

  /// No description provided for @pageColour.
  ///
  /// In en, this message translates to:
  /// **'Page colour'**
  String get pageColour;

  /// No description provided for @pageColourNote.
  ///
  /// In en, this message translates to:
  /// **'Used with the light theme'**
  String get pageColourNote;

  /// No description provided for @brightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get brightness;

  /// No description provided for @page.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get page;

  /// No description provided for @design.
  ///
  /// In en, this message translates to:
  /// **'Design'**
  String get design;

  /// No description provided for @designClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get designClassic;

  /// No description provided for @designTop.
  ///
  /// In en, this message translates to:
  /// **'Top line'**
  String get designTop;

  /// No description provided for @borders.
  ///
  /// In en, this message translates to:
  /// **'Borders and ornaments'**
  String get borders;

  /// No description provided for @margins.
  ///
  /// In en, this message translates to:
  /// **'Margins'**
  String get margins;

  /// No description provided for @header.
  ///
  /// In en, this message translates to:
  /// **'Sūrah name'**
  String get header;

  /// No description provided for @pageNumber.
  ///
  /// In en, this message translates to:
  /// **'Page number'**
  String get pageNumber;

  /// No description provided for @reading.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get reading;

  /// No description provided for @direction.
  ///
  /// In en, this message translates to:
  /// **'Pages move'**
  String get direction;

  /// No description provided for @directionSideways.
  ///
  /// In en, this message translates to:
  /// **'Sideways'**
  String get directionSideways;

  /// No description provided for @directionUpDown.
  ///
  /// In en, this message translates to:
  /// **'Up and down'**
  String get directionUpDown;

  /// No description provided for @turning.
  ///
  /// In en, this message translates to:
  /// **'Turning'**
  String get turning;

  /// No description provided for @turningPage.
  ///
  /// In en, this message translates to:
  /// **'One page at a time'**
  String get turningPage;

  /// No description provided for @turningContinuous.
  ///
  /// In en, this message translates to:
  /// **'Continuous'**
  String get turningContinuous;

  /// No description provided for @pagesShown.
  ///
  /// In en, this message translates to:
  /// **'Pages shown'**
  String get pagesShown;

  /// No description provided for @one.
  ///
  /// In en, this message translates to:
  /// **'One'**
  String get one;

  /// No description provided for @two.
  ///
  /// In en, this message translates to:
  /// **'Two'**
  String get two;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get shortcuts;

  /// No description provided for @shortcutsHint.
  ///
  /// In en, this message translates to:
  /// **'Click a key to change it. Ctrl and the wheel, or a pinch, zooms.'**
  String get shortcutsHint;

  /// No description provided for @shortcutsReset.
  ///
  /// In en, this message translates to:
  /// **'Restore default'**
  String get shortcutsReset;

  /// No description provided for @shortcutsResetAll.
  ///
  /// In en, this message translates to:
  /// **'Restore all'**
  String get shortcutsResetAll;

  /// No description provided for @shortcutsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a key'**
  String get shortcutsAdd;

  /// No description provided for @shortcutsPress.
  ///
  /// In en, this message translates to:
  /// **'Press the keys to use'**
  String get shortcutsPress;

  /// No description provided for @shortcutsTaken.
  ///
  /// In en, this message translates to:
  /// **'{key} is used for “{other}”. Use it here instead?'**
  String shortcutsTaken(String key, String other);

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Use it here'**
  String get replace;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutText.
  ///
  /// In en, this message translates to:
  /// **'All 604 pages of the Nigerian mushaf, in the reading of Warsh, with its coloured marks and ornaments. Every page stays sharp at any size.'**
  String get aboutText;

  /// No description provided for @aboutBy.
  ///
  /// In en, this message translates to:
  /// **'Made by Quran Quorum'**
  String get aboutBy;

  /// No description provided for @aboutRights.
  ///
  /// In en, this message translates to:
  /// **'The rights to the script of the Nigerian mushaf belong to its custodians.'**
  String get aboutRights;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get licences;

  /// No description provided for @loadingFailed.
  ///
  /// In en, this message translates to:
  /// **'The mushaf could not be loaded'**
  String get loadingFailed;

  /// No description provided for @groupMove.
  ///
  /// In en, this message translates to:
  /// **'Moving around'**
  String get groupMove;

  /// No description provided for @groupOpen.
  ///
  /// In en, this message translates to:
  /// **'Opening'**
  String get groupOpen;

  /// No description provided for @zoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get zoom;

  /// No description provided for @zoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// No description provided for @zoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// No description provided for @zoomReset.
  ///
  /// In en, this message translates to:
  /// **'Normal size'**
  String get zoomReset;

  /// No description provided for @nextPage.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get nextPage;

  /// No description provided for @prevPage.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get prevPage;

  /// No description provided for @firstPage.
  ///
  /// In en, this message translates to:
  /// **'First page'**
  String get firstPage;

  /// No description provided for @lastPage.
  ///
  /// In en, this message translates to:
  /// **'Last page'**
  String get lastPage;

  /// No description provided for @nextSurah.
  ///
  /// In en, this message translates to:
  /// **'Next sūrah'**
  String get nextSurah;

  /// No description provided for @prevSurah.
  ///
  /// In en, this message translates to:
  /// **'Previous sūrah'**
  String get prevSurah;

  /// No description provided for @nextJuz.
  ///
  /// In en, this message translates to:
  /// **'Next juz'**
  String get nextJuz;

  /// No description provided for @prevJuz.
  ///
  /// In en, this message translates to:
  /// **'Previous juz'**
  String get prevJuz;

  /// No description provided for @showBars.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the bars'**
  String get showBars;

  /// No description provided for @offlineSave.
  ///
  /// In en, this message translates to:
  /// **'Save for reading offline'**
  String get offlineSave;

  /// No description provided for @offlineSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: works without internet'**
  String get offlineSaved;

  /// No description provided for @pageN.
  ///
  /// In en, this message translates to:
  /// **'Page {n}'**
  String pageN(String n);

  /// No description provided for @juzN.
  ///
  /// In en, this message translates to:
  /// **'Juz {n}'**
  String juzN(String n);

  /// No description provided for @versesN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 verse} other{{n} verses}}'**
  String versesN(int n);

  /// No description provided for @resultsN.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 result} other{{n} results}}'**
  String resultsN(int n);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'ar',
    'en',
    'fr',
    'ha',
    'ig',
    'yo',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'ha':
      return AppLocalizationsHa();
    case 'ig':
      return AppLocalizationsIg();
    case 'yo':
      return AppLocalizationsYo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
