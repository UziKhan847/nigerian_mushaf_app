import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/verses.dart';
import '../mushaf/render/atlas_quality.dart';
import '../mushaf/render/atlas_store.dart';
import '../mushaf/render/page_view_box.dart';
import '../mushaf/zoom.dart';
import '../ui/theme.dart';
import 'shortcuts.dart';

const kTotalPages = 604;

/// A [ValueNotifier] that persists itself whenever its value changes.
class Pref<T> extends ValueNotifier<T> {
  Pref(super.value, this._save);
  final void Function(T) _save;

  @override
  set value(T v) {
    if (v == super.value) return;
    super.value = v;
    _save(v);
  }
}

/// Every persisted user setting. Keys are unchanged from the Riverpod
/// version so existing installs keep their settings.
class Settings {
  Settings(SharedPreferencesWithCache p)
      : theme = Pref(_readTheme(p), (v) => p.setString('appTheme', v.name)),
        pageColor = Pref(
            _readPageColor(p), (v) => p.setInt('customBgColor', v.toARGB32())),
        locale = Pref(_readLocale(p), (v) {
          v == null ? p.remove('locale') : p.setString('locale', v.languageCode);
        }),
        scrollDirection = Pref(
            p.getString('scrollDirection') == 'horizontal'
                ? Axis.horizontal
                : Axis.vertical,
            (v) => p.setString('scrollDirection', v.name)),
        scrollMode = Pref(p.getBool('isScrollMode') ?? false,
            (v) => p.setBool('isScrollMode', v)),
        dualPage = Pref(p.getBool('isDualPageEnabled') ?? false,
            (v) => p.setBool('isDualPageEnabled', v)),
        screenDim = Pref((p.getDouble('screenDim') ?? 0.0).clamp(0.0, maxDim),
            (v) => p.setDouble('screenDim', v)),
        lastPage = Pref((p.getInt('lastPage') ?? 0).clamp(0, kTotalPages - 1),
            (v) => p.setInt('lastPage', v)),
        bookmarks = Pref(
            ((p.getStringList('bookmarks') ?? const [])
                    .map(int.tryParse)
                    .whereType<int>()
                    .toList()
                  ..sort()),
            (v) => p.setStringList('bookmarks', [for (final b in v) '$b'])),
        visibility = Pref(
            PageVisibility(
              borders: p.getBool('showBorders') ?? true,
              margins: p.getBool('showMargins') ?? true,
              header: p.getBool('showHeader') ?? true,
              footer: p.getBool('showFooter') ?? true,
            ), (v) {
          p.setBool('showBorders', v.borders);
          p.setBool('showMargins', v.margins);
          p.setBool('showHeader', v.header);
          p.setBool('showFooter', v.footer);
        }),
        keyBindings = KeyBindings(
          saved: p.getString('keyBindings'),
          save: (v) => p.setString('keyBindings', v),
        );

  static const maxDim = 0.8;

  static const allowList = <String>{
    'isDarkMode', // legacy, read for migration
    'appTheme',
    'customBgColor',
    'scrollDirection',
    'isScrollMode',
    'isDualPageEnabled',
    'lastPage',
    'bookmarks',
    'screenDim',
    'locale',
    'showBorders',
    'showMargins',
    'showHeader',
    'showFooter',
    'keyBindings',
  };

  static Future<Settings> load() async => Settings(
        await SharedPreferencesWithCache.create(
          cacheOptions: const SharedPreferencesWithCacheOptions(allowList: allowList),
        ),
      );

  final Pref<AppTheme> theme;
  final Pref<Color> pageColor;
  final Pref<Locale?> locale;
  final Pref<Axis> scrollDirection;
  final Pref<bool> scrollMode;
  final Pref<bool> dualPage;
  final Pref<double> screenDim;
  final Pref<int> lastPage;
  final Pref<List<int>> bookmarks;
  final Pref<PageVisibility> visibility;

  /// Desktop keyboard shortcuts (defaults + the user's changes).
  final KeyBindings keyBindings;

  bool isBookmarked(int page) => bookmarks.value.contains(page);

  void toggleBookmark(int page) {
    final s = {...bookmarks.value};
    s.contains(page) ? s.remove(page) : s.add(page);
    bookmarks.value = s.toList()..sort();
  }

  void removeBookmark(int page) =>
      bookmarks.value = [...bookmarks.value]..remove(page);

  static AppTheme _readTheme(SharedPreferencesWithCache p) {
    switch (p.getString('appTheme')) {
      case 'system':
        return AppTheme.system;
      case 'light':
      case 'white':
      case 'yellowCream':
      case 'custom':
        return AppTheme.light;
      case 'dark':
        return AppTheme.dark;
      case 'oledBlack':
        return AppTheme.oledBlack;
      default:
        final legacy = p.getBool('isDarkMode');
        if (legacy == null) return AppTheme.system;
        return legacy ? AppTheme.dark : AppTheme.light;
    }
  }

  static Color _readPageColor(SharedPreferencesWithCache p) {
    if (p.getString('appTheme') == 'yellowCream') return const Color(0xFFF7EEC7);
    if (p.getString('appTheme') == 'white') return Colors.white;
    return Color(p.getInt('customBgColor') ?? 0xFFFFFFFF);
  }

  static Locale? _readLocale(SharedPreferencesWithCache p) {
    final code = p.getString('locale');
    return (code == null || code.isEmpty) ? null : Locale(code);
  }
}

/// Owns whichever scroll controller the reader is using and routes
/// navigation to it.
class ReaderController {
  ReaderController(this.settings) {
    zoom.addListener(_onZoomChanged);
    zoomed.addListener(_onZoomModeChanged);
  }
  final Settings settings;

  /// Zoom mode: paging is locked, zoom controls show, pan/pinch is active.
  final ValueNotifier<bool> zoomed = ValueNotifier(false);

  /// Scale/translation of the reader viewport.
  final ZoomController zoom = ZoomController();

  /// Ctrl/⌘ is held: scrollables lock so the wheel zooms instead.
  final ValueNotifier<bool> modifierHeld = ValueNotifier(false);

  /// True when zoom mode was switched on by zooming in (Ctrl+scroll, pinch,
  /// keyboard) rather than from the menu; it then switches off again when
  /// the zoom returns to 100 %.
  bool _autoZoomMode = false;

  /// Set while the zoom animates back to 100 % after leaving zoom mode, so
  /// the in-between frames don't switch zoom mode back on.
  bool _exitingZoom = false;

  void _onZoomChanged() {
    if (_exitingZoom) {
      if (!zoom.isZoomed) _exitingZoom = false;
      return;
    }
    if (zoom.isZoomed && !zoomed.value) {
      _autoZoomMode = true;
      zoomed.value = true;
    } else if (!zoom.isZoomed && zoomed.value && _autoZoomMode) {
      _autoZoomMode = false;
      zoomed.value = false;
    }
  }

  void _onZoomModeChanged() {
    if (!zoomed.value) {
      _autoZoomMode = false;
      if (zoom.isZoomed) {
        _exitingZoom = true;
        zoom.reset();
      }
    }
  }

  /// Turns zoom mode on from the menu / shortcut (stays on at 100 %).
  void setZoomMode(bool on) {
    _autoZoomMode = false;
    zoomed.value = on;
  }

  /// Fires when a long jump happens so the reader can play a fade-through.
  final ValueNotifier<int> jumpTick = ValueNotifier(0);

  PageController? pageController;
  ScrollController? listController;
  bool isDual = false;
  bool useList = false;
  double itemExtent = 0;

  int get currentPage => settings.lastPage.value;

  /// The scroll item (page or spread) holding [page].
  int itemFor(int page) => isDual ? page ~/ 2 : page;

  void jumpToPage(int page, {bool animate = true}) {
    final p = page.clamp(0, kTotalPages - 1);
    final near = (itemFor(p) - itemFor(currentPage)).abs() <= 2;
    if (useList) {
      final lc = listController;
      if (lc == null || !lc.hasClients || itemExtent <= 0) return;
      final target = (p * itemExtent).clamp(0.0, lc.position.maxScrollExtent);
      if (animate && near) {
        lc.animateTo(target,
            duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
      } else {
        lc.jumpTo(target);
        if (!near) jumpTick.value++;
      }
    } else {
      final pc = pageController;
      if (pc == null || !pc.hasClients) return;
      if (animate && near) {
        pc.animateToPage(itemFor(p),
            duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
      } else {
        pc.jumpToPage(itemFor(p));
        if (!near) jumpTick.value++;
      }
    }
    settings.lastPage.value = p;
  }

  void step(int delta) => jumpToPage(
      isDual ? (itemFor(currentPage) + delta) * 2 : currentPage + delta);
}

/// Loaded mushaf data: the atlas (always) and the verse text (lazily, for
/// search and the verse index).
class MushafData {
  AtlasStore? _atlas;

  /// Available once [loadAtlas] has completed (the splash waits for it).
  AtlasStore get atlas => _atlas!;

  Future<void>? _atlasLoad;
  Future<void> loadAtlas({required int initialPage}) =>
      _atlasLoad ??= () async {
        final quality = await detectAtlasQuality();
        _atlas = await AtlasStore.load(quality: quality, initialPage: initialPage);
      }();

  Future<List<MushafVerse>>? _verses;
  List<MushafVerse>? _versesSync;

  Future<List<MushafVerse>> get verses =>
      _verses ??= loadVerses().then((v) => _versesSync = v);

  /// Verses if already loaded.
  List<MushafVerse>? get versesOrNull => _versesSync;
}

/// Makes the long-lived app objects available to the widget tree. They are
/// listened to individually with ValueListenableBuilder/ListenableBuilder,
/// so this widget itself never notifies.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.settings,
    required this.reader,
    required this.data,
    required super.child,
  });

  final Settings settings;
  final ReaderController reader;
  final MushafData data;

  static AppScope of(BuildContext context) {
    final s = context.getInheritedWidgetOfExactType<AppScope>();
    assert(s != null, 'No AppScope above this context');
    return s!;
  }

  @override
  bool updateShouldNotify(AppScope old) => false;
}

extension AppScopeX on BuildContext {
  AppScope get app => AppScope.of(this);
  Settings get settings => AppScope.of(this).settings;
}
