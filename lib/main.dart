import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_localizations.dart';
import 'loading_page.dart';
import 'pages/about_page.dart';
import 'pages/index_pages.dart';
import 'pages/shortcuts_page.dart';
import 'state/app_state.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  final settings = await Settings.load();
  final data = MushafData();
  // Start decoding the atlas while the first frame (splash) is built.
  data.loadAtlas(initialPage: settings.lastPage.value).ignore();

  runApp(AppScope(
    settings: settings,
    reader: ReaderController(settings),
    data: data,
    child: const MushafApp(),
  ));
}

class MushafApp extends StatelessWidget {
  const MushafApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.settings;
    return ListenableBuilder(
      listenable: Listenable.merge([s.theme, s.locale]),
      builder: (context, _) {
        final t = s.theme.value;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
          theme: AppThemes.light,
          darkTheme: AppThemes.darkFor(t),
          themeMode: switch (t) {
            AppTheme.system => ThemeMode.system,
            AppTheme.light => ThemeMode.light,
            _ => ThemeMode.dark,
          },
          locale: s.locale.value,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
                  .copyWith(statusBarColor: Colors.transparent),
              child: child!,
            );
          },
          home: const Material(type: MaterialType.transparency, child: LoadingPage()),
          routes: {
            '/surah_index_page': (_) => const SurahIndexPage(),
            '/page_index_page': (_) => const PageIndexPage(),
            '/verse_index_page': (_) => const VerseIndexPage(),
            '/juz_index_page': (_) => const JuzIndexPage(),
            '/about_page': (_) => const AboutPage(),
            '/shortcuts_page': (_) => const ShortcutsPage(),
          },
          navigatorObservers: [if (!kIsWeb) ImmersiveObserver()],
        );
      },
    );
  }
}

/// Immersive full screen in the reader; system bars back on pushed pages.
/// Sheets and dialogs have no route name, so they count as the reader.
class ImmersiveObserver extends NavigatorObserver {
  void _apply(Route<dynamic>? route) {
    final name = route?.settings.name;
    final reader = name == null || name == '/';
    SystemChrome.setEnabledSystemUIMode(
      reader ? SystemUiMode.immersiveSticky : SystemUiMode.manual,
      overlays: reader ? const [] : SystemUiOverlay.values,
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _apply(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _apply(previousRoute);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _apply(newRoute);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _apply(previousRoute);
}
