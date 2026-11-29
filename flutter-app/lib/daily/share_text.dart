import 'package:core/core.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../practice/practice_screen.dart';
import 'daily_store.dart';

/// Paylaşım kartındaki bağlantı.
const String shareLink = 'gulbyte.com/ikizle';

/// Bir karenin paylaşım rengi.
String tileEmoji(int value) => switch (value) {
  <= 16 => '⬜',
  32 => '🟦',
  64 => '🟩',
  128 => '🟨',
  256 => '🟧',
  512 => '🟥',
  _ => '🟪',
};

/// Oyunun 4 çeyreğinin sonunda ulaşılan en büyük karenin rengi (GDD 02 §7).
/// Çeyrek, hamle bütçesinin dörtte biri (60 hamlede 15). Oyun erken biterse
/// kalan çeyrekler son durumu gösterir. Kart oyunun gidişini anlatır,
/// çözümü vermez.
String emojiStory(Puzzle puzzle, String moves) {
  var game = Game.start(puzzle);
  final quarter = (puzzle.moveBudget / 4).ceil();
  final out = StringBuffer();
  var i = 0;
  for (var q = 1; q <= 4; q++) {
    final until = q == 4 ? moves.length : q * quarter;
    while (i < until && i < moves.length) {
      final r = game.move(Direction.fromCode(moves[i]));
      if (!r.valid) break;
      game = r.game;
      i++;
    }
    out.write(tileEmoji(game.maxTile));
  }
  return out.toString();
}

/// Paylaşılacak metin:
///
/// ```
/// İkizle #142 · Salı: Duvarlar
/// 🟦🟩🟨🟧  2.340 puan
/// En büyük: 256 · İlk %12
/// gulbyte.com/ikizle
/// ```
String shareText(AppLocalizations l10n, Locale locale, DailyEntry e) {
  final r = e.result ?? const {};
  final number = NumberFormat.decimalPattern(locale.toString());
  final weekday = DateFormat.EEEE(locale.toString())
      .format(DateTime.parse(e.date));
  final day = weekday[0].toUpperCase() + weekday.substring(1);
  final rule = ruleName(l10n, DailyRule.fromName(e.rule));
  final score = (r['score'] as num?)?.toInt() ?? 0;
  final maxTile = (r['maxTile'] as num?)?.toInt() ?? 0;
  final better = (r['betterThan'] as num?)?.toInt();
  // Hamleler bu cihazda yoksa (başka cihazda oynanmış) emoji satırı yok.
  final story = e.moves.isEmpty
      ? ''
      : '${emojiStory(Puzzle.fromJson(e.puzzle), e.moves)}  ';
  final top = better == null ? null : (100 - better).clamp(1, 100);
  return [
    '${l10n.appTitle} ${l10n.puzzleNo(e.puzzleNo)} · $day: $rule',
    '$story${l10n.sharePoints(number.format(score))}',
    [
      l10n.shareHighest(number.format(maxTile)),
      if (top != null) l10n.shareTop(top),
    ].join(' · '),
    shareLink,
  ].join('\n');
}

/// Bugünün sonucunu sistem paylaşım menüsüyle paylaşır.
Future<void> shareDaily(BuildContext context, DailyEntry e) {
  final text = shareText(
    AppLocalizations.of(context),
    Localizations.localeOf(context),
    e,
  );
  return SharePlus.instance.share(ShareParams(text: text));
}
