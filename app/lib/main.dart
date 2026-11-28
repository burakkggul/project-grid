import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'practice/practice_screen.dart';
import 'theme/game_colors.dart';

void main() {
  runApp(const GameApp());
}

class GameApp extends StatelessWidget {
  const GameApp({super.key, this.home, this.locale});

  /// Testlerde farklı bir başlangıç ekranı vermek için.
  final Widget? home;

  /// Testlerde dili sabitlemek için. Uygulamada cihaz dili kullanılır.
  final Locale? locale;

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
      home: home ?? const PracticeScreen(),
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
