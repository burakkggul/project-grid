import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';

/// "Oyuncuların %88'inden iyi" için yüzde. Türkçede ek, sayının okunuşunun
/// son sözcüğüne göre değişir (%50'sinden, %10'undan, %40'ından).
String percentText(Locale locale, int p) {
  if (locale.languageCode != 'tr') return '$p%';
  return "%$p'${_trAblative(p)}";
}

String _trAblative(int n) {
  if (n == 0) return 'ından'; // sıfır
  if (n % 100 == 0) return 'ünden'; // yüz
  const ones = {
    1: 'inden', // bir
    2: 'sinden', // iki
    3: 'ünden', // üç
    4: 'ünden', // dört
    5: 'inden', // beş
    6: 'sından', // altı
    7: 'sinden', // yedi
    8: 'inden', // sekiz
    9: 'undan', // dokuz
  };
  const tens = {
    1: 'undan', // on
    2: 'sinden', // yirmi
    3: 'undan', // otuz
    4: 'ından', // kırk
    5: 'sinden', // elli
    6: 'ından', // altmış
    7: 'inden', // yetmiş
    8: 'inden', // seksen
    9: 'ından', // doksan
  };
  final one = n % 10;
  return one != 0 ? ones[one]! : tens[(n % 100) ~/ 10]!;
}

/// Gönderim sonucunun satırları: yüzdelik, sıra, seri.
List<Widget> dailyResultLines(
  BuildContext context,
  Map<String, Object?> result, {
  required TextStyle strong,
  required TextStyle detail,
}) {
  final l10n = AppLocalizations.of(context);
  final colors = GameColors.of(context);
  final locale = Localizations.localeOf(context);
  final better = (result['betterThan'] as num?)?.toInt();
  final rank = (result['rank'] as num?)?.toInt() ?? 1;
  final players = (result['players'] as num?)?.toInt() ?? 1;
  final streak = ((result['streak'] as Map?)?['current'] as num?)?.toInt() ?? 0;
  return [
    Text(
      better == null
          ? l10n.firstToday
          : l10n.betterThan(percentText(locale, better)),
      style: strong,
      textAlign: TextAlign.center,
    ),
    if (players > 1) Text(l10n.rankOf(rank, players), style: detail),
    if (streak > 0)
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          '🔥 ${l10n.streakDays(streak)}',
          style: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: colors.streak,
          ),
        ),
      ),
  ];
}
