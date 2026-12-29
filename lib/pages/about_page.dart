import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../ui/heritage.dart';
import '../ui/icons/heritage_icons.dart';
import '../ui/theme.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return HeritageScaffold(
      title: l.about,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Heritage.indigo, Heritage.indigoDeep],
                  ),
                ),
                child: Column(children: [
                  const StarMedallion(
                    size: 84,
                    color: Heritage.ochre,
                    ringColor: Color(0x88FFFFFF),
                    child: HIcon(HIcons.book, size: 40, color: Colors.white),
                  ),
                  const SizedBox(height: 18),
                  const Text('المصحف النيجيري',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: 'Ruwudu',
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  if (l.localeName != 'ar')
                    Text(l.appTitle,
                        style: const TextStyle(fontSize: 16, color: Color(0xFFE9E2D3))),
                ]),
              ),
              const SizedBox(height: 24),
              Text(l.aboutText, style: const TextStyle(fontSize: 15.5, height: 1.65)),
              const SizedBox(height: 20),
              const ZigzagDivider(height: 8),
              const SizedBox(height: 20),
              Text(l.aboutBy,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(l.aboutRights,
                  style: TextStyle(fontSize: 13.5, height: 1.5, color: cs.onSurfaceVariant)),
              const SizedBox(height: 20),
              // Every font's and package's own.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => showLicensePage(context: context, applicationName: l.appTitle),
                  child: Text(l.licences),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
