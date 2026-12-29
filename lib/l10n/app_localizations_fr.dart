// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Mushaf nigérian';

  @override
  String get search => 'Rechercher';

  @override
  String get searchHint => 'Un mot, une sourate, une page ou 2:255';

  @override
  String get searchHelp =>
      'Écrivez en arabe avec ou sans voyelles. L’orthographe courante convient aussi.';

  @override
  String get searchNone => 'Aucun résultat';

  @override
  String get index => 'Index';

  @override
  String get surahs => 'Sourates';

  @override
  String get juzs => 'Juz';

  @override
  String get pages => 'Pages';

  @override
  String get bookmarks => 'Signets';

  @override
  String get bookmarkAdd => 'Marquer cette page';

  @override
  String get bookmarkRemove => 'Retirer le signet';

  @override
  String get bookmarksEmpty => 'Aucun signet pour l’instant';

  @override
  String get appearance => 'Apparence';

  @override
  String get theme => 'Thème';

  @override
  String get themeSystem => 'Automatique';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get themeOled => 'Noir';

  @override
  String get pageColour => 'Couleur de la page';

  @override
  String get pageColourNote => 'Utilisée avec le thème clair';

  @override
  String get brightness => 'Luminosité';

  @override
  String get page => 'Page';

  @override
  String get design => 'Présentation';

  @override
  String get designClassic => 'Classique';

  @override
  String get designTop => 'Ligne en haut';

  @override
  String get borders => 'Cadres et ornements';

  @override
  String get margins => 'Marges';

  @override
  String get header => 'Nom de la sourate';

  @override
  String get pageNumber => 'Numéro de page';

  @override
  String get reading => 'Lecture';

  @override
  String get direction => 'Sens des pages';

  @override
  String get directionSideways => 'De côté';

  @override
  String get directionUpDown => 'De haut en bas';

  @override
  String get turning => 'Défilement';

  @override
  String get turningPage => 'Page par page';

  @override
  String get turningContinuous => 'Continu';

  @override
  String get pagesShown => 'Pages affichées';

  @override
  String get one => 'Une';

  @override
  String get two => 'Deux';

  @override
  String get more => 'Plus';

  @override
  String get language => 'Langue';

  @override
  String get shortcuts => 'Raccourcis clavier';

  @override
  String get shortcutsHint =>
      'Cliquez sur une touche pour la changer. Ctrl et la molette, ou un pincement, zoome.';

  @override
  String get shortcutsReset => 'Rétablir';

  @override
  String get shortcutsResetAll => 'Tout rétablir';

  @override
  String get shortcutsAdd => 'Ajouter une touche';

  @override
  String get shortcutsPress => 'Appuyez sur les touches voulues';

  @override
  String shortcutsTaken(String key, String other) {
    return '$key sert à « $other ». L’utiliser ici à la place ?';
  }

  @override
  String get replace => 'L’utiliser ici';

  @override
  String get cancel => 'Annuler';

  @override
  String get close => 'Fermer';

  @override
  String get back => 'Retour';

  @override
  String get clear => 'Effacer';

  @override
  String get retry => 'Réessayer';

  @override
  String get about => 'À propos';

  @override
  String get aboutText =>
      'Les 604 pages du mushaf nigérian, selon la lecture de Warsh, avec ses signes colorés et ses ornements. Chaque page reste nette à toutes les tailles.';

  @override
  String get aboutBy => 'Réalisé par Quran Quorum';

  @override
  String get aboutRights =>
      'Les droits sur l’écriture du mushaf nigérian appartiennent à ses dépositaires.';

  @override
  String get licences => 'Licences des logiciels libres';

  @override
  String get loadingFailed => 'Le mushaf n’a pas pu être chargé';

  @override
  String get groupMove => 'Se déplacer';

  @override
  String get groupOpen => 'Ouvrir';

  @override
  String get zoom => 'Zoom';

  @override
  String get zoomIn => 'Agrandir';

  @override
  String get zoomOut => 'Réduire';

  @override
  String get zoomReset => 'Taille normale';

  @override
  String get nextPage => 'Page suivante';

  @override
  String get prevPage => 'Page précédente';

  @override
  String get firstPage => 'Première page';

  @override
  String get lastPage => 'Dernière page';

  @override
  String get nextSurah => 'Sourate suivante';

  @override
  String get prevSurah => 'Sourate précédente';

  @override
  String get nextJuz => 'Juz suivant';

  @override
  String get prevJuz => 'Juz précédent';

  @override
  String get showBars => 'Afficher ou masquer les barres';

  @override
  String get offlineSave => 'Garder pour lire hors ligne';

  @override
  String get offlineSaved => 'Enregistré : marche sans internet';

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
      other: '$n versets',
      one: '1 verset',
    );
    return '$_temp0';
  }

  @override
  String resultsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n résultats',
      one: '1 résultat',
    );
    return '$_temp0';
  }
}
