import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'analytics/analytics.dart';
import 'daily/daily_screen.dart';
import 'daily/daily_session.dart';
import 'daily/daily_store.dart';
import 'feedback/sfx.dart';
import 'l10n/app_localizations.dart';
import 'online/api.dart';
import 'online/auth_store.dart';
import 'practice/practice_screen.dart';
import 'practice/score_records.dart';
import 'theme/game_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final records = await PrefsScoreRecords.load();
  final prefs = await SharedPreferences.getInstance();
  // Ses arka planda yüklenir; açılışı bekletmez.
  unawaited(Sfx.init());
  unawaited(Analytics.init());
  // Varsayılan görünen adın dili ve ülke sıralaması için cihaz bölgesi.
  final locale = WidgetsBinding.instance.platformDispatcher.locale;
  final country = locale.countryCode;
  final daily = DailySession(
    api: Api(
      auth: AuthStore(prefs),
      language: locale.languageCode == 'tr' ? 'tr' : 'en',
      country: country != null && RegExp(r'^[A-Z]{2}$').hasMatch(country)
          ? country
          : null,
    ),
    store: DailyStore(prefs),
  );
  runApp(GameApp(records: records, daily: daily));
}

class GameApp extends StatelessWidget {
  const GameApp({super.key, this.home, this.locale, this.records, this.daily});

  /// Günlük mod. Verilmezse açılış ekranı pratiktir (testler).
  final DailySession? daily;

  /// Testlerde farklı bir başlangıç ekranı vermek için.
  final Widget? home;

  /// Testlerde dili sabitlemek için. Uygulamada cihaz dili kullanılır.
  final Locale? locale;

  /// Pratik rekorları. Verilmezse yalnızca bellekte tutulur.
  final ScoreRecords? records;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light, GameColors.light),
      darkTheme: _theme(Brightness.dark, GameColors.dark),
      locale: locale,
      // `AppLocalizations.localizationsDelegates` kullanılmaz: gen-l10n oraya
      // flutter_localizations'ın delegelerini koyuyor, onlar da material_ui'nin
      // MaterialLocalizations türünü sağlamıyor. Sonuçta İngilizce dışındaki
      // dillerde (ör. Türkçe) showModalBottomSheet gibi bileşenler çöküyordu.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home:
          home ??
          (daily != null
              ? DailyScreen(session: daily!, records: records)
              : PracticeScreen(records: records)),
    );
  }
}

ThemeData _theme(Brightness brightness, GameColors colors) => ThemeData(
  brightness: brightness,
  colorScheme: ColorScheme.fromSeed(
    seedColor: colors.accent,
    brightness: brightness,
    primary: colors.accent,
    onPrimary: colors.onAccent,
    surface: colors.surface,
  ),
  scaffoldBackgroundColor: colors.bg,
  fontFamily: GoogleFonts.nunito().fontFamily,
  extensions: [colors],
);
