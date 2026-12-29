// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'المصحف النيجيري';

  @override
  String get search => 'بحث';

  @override
  String get searchHint => 'كلمة أو سورة أو صفحة أو ٢:٢٥٥';

  @override
  String get searchHelp =>
      'اكتب بالتشكيل أو بدونه، والإملاء المعتاد مقبول أيضًا.';

  @override
  String get searchNone => 'لا توجد نتائج';

  @override
  String get index => 'الفهرس';

  @override
  String get surahs => 'السور';

  @override
  String get juzs => 'الأجزاء';

  @override
  String get pages => 'الصفحات';

  @override
  String get bookmarks => 'العلامات';

  @override
  String get bookmarkAdd => 'وضع علامة على الصفحة';

  @override
  String get bookmarkRemove => 'إزالة العلامة';

  @override
  String get bookmarksEmpty => 'لا توجد علامات بعد';

  @override
  String get appearance => 'المظهر';

  @override
  String get theme => 'السمة';

  @override
  String get themeSystem => 'تلقائي';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get themeOled => 'أسود';

  @override
  String get pageColour => 'لون الصفحة';

  @override
  String get pageColourNote => 'يُستخدم مع السمة الفاتحة';

  @override
  String get brightness => 'السطوع';

  @override
  String get page => 'الصفحة';

  @override
  String get design => 'التصميم';

  @override
  String get designClassic => 'تقليدي';

  @override
  String get designTop => 'سطر علوي';

  @override
  String get borders => 'الإطارات والزخارف';

  @override
  String get margins => 'الهوامش';

  @override
  String get header => 'اسم السورة';

  @override
  String get pageNumber => 'رقم الصفحة';

  @override
  String get reading => 'القراءة';

  @override
  String get direction => 'حركة الصفحات';

  @override
  String get directionSideways => 'أفقيًّا';

  @override
  String get directionUpDown => 'عموديًّا';

  @override
  String get turning => 'التقليب';

  @override
  String get turningPage => 'صفحة صفحة';

  @override
  String get turningContinuous => 'متواصل';

  @override
  String get pagesShown => 'عدد الصفحات';

  @override
  String get one => 'واحدة';

  @override
  String get two => 'اثنتان';

  @override
  String get more => 'المزيد';

  @override
  String get language => 'اللغة';

  @override
  String get shortcuts => 'اختصارات لوحة المفاتيح';

  @override
  String get shortcutsHint =>
      'انقر على مفتاح لتغييره. التكبير بمفتاح Ctrl مع العجلة أو بإصبعين.';

  @override
  String get shortcutsReset => 'استعادة الافتراضي';

  @override
  String get shortcutsResetAll => 'استعادة الكل';

  @override
  String get shortcutsAdd => 'إضافة مفتاح';

  @override
  String get shortcutsPress => 'اضغط المفاتيح المطلوبة';

  @override
  String shortcutsTaken(String key, String other) {
    return 'المفتاح $key مستخدم لـ«$other». هل تريد استخدامه هنا بدلًا من ذلك؟';
  }

  @override
  String get replace => 'استخدامه هنا';

  @override
  String get cancel => 'إلغاء';

  @override
  String get close => 'إغلاق';

  @override
  String get back => 'رجوع';

  @override
  String get clear => 'مسح';

  @override
  String get retry => 'إعادة المحاولة';

  @override
  String get about => 'حول التطبيق';

  @override
  String get aboutText =>
      'صفحات المصحف النيجيري كاملةً، وعددها ٦٠٤ صفحات، برواية ورش، بعلاماته الملوّنة وزخارفه. وتبقى كل صفحة واضحة مهما كبّرتها.';

  @override
  String get aboutBy => 'من إعداد Quran Quorum';

  @override
  String get aboutRights => 'حقوق خط المصحف النيجيري محفوظة لأصحابه.';

  @override
  String get licences => 'تراخيص المصادر المفتوحة';

  @override
  String get loadingFailed => 'تعذّر تحميل المصحف';

  @override
  String get groupMove => 'التنقل';

  @override
  String get groupOpen => 'الفتح';

  @override
  String get zoom => 'التكبير';

  @override
  String get zoomIn => 'تكبير';

  @override
  String get zoomOut => 'تصغير';

  @override
  String get zoomReset => 'الحجم المعتاد';

  @override
  String get nextPage => 'الصفحة التالية';

  @override
  String get prevPage => 'الصفحة السابقة';

  @override
  String get firstPage => 'الصفحة الأولى';

  @override
  String get lastPage => 'الصفحة الأخيرة';

  @override
  String get nextSurah => 'السورة التالية';

  @override
  String get prevSurah => 'السورة السابقة';

  @override
  String get nextJuz => 'الجزء التالي';

  @override
  String get prevJuz => 'الجزء السابق';

  @override
  String get showBars => 'إظهار الشريطين أو إخفاؤهما';

  @override
  String get offlineSave => 'حفظ للقراءة دون إنترنت';

  @override
  String get offlineSaved => 'تم الحفظ: يعمل دون إنترنت';

  @override
  String pageN(String n) {
    return 'صفحة $n';
  }

  @override
  String juzN(String n) {
    return 'الجزء $n';
  }

  @override
  String versesN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n آية',
      many: '$n آية',
      few: '$n آيات',
      two: 'آيتان',
      one: 'آية واحدة',
    );
    return '$_temp0';
  }

  @override
  String resultsN(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n نتيجة',
      many: '$n نتيجة',
      few: '$n نتائج',
      two: 'نتيجتان',
      one: 'نتيجة واحدة',
    );
    return '$_temp0';
  }
}
