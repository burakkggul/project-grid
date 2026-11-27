import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'practice/practice_screen.dart';
import 'theme/game_colors.dart';

void main() {
  runApp(const GameApp());
}

class GameApp extends StatelessWidget {
  const GameApp({super.key, this.home});

  /// Testlerde farklı bir başlangıç ekranı vermek için.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light, GameColors.light),
      darkTheme: _theme(Brightness.dark, GameColors.dark),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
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
