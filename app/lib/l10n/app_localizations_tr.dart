// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Merge (dev)';

  @override
  String get practiceTitle => 'Pratik';

  @override
  String get score => 'SKOR';

  @override
  String get moves => 'HAMLE';

  @override
  String get newGame => 'Yeni oyun';

  @override
  String get undo => 'Geri al';

  @override
  String get chooseRule => 'Günün kuralı';

  @override
  String get gameOver => 'Oyun bitti';

  @override
  String get outOfMoves => 'Hamlelerin bitti';

  @override
  String get noMovesLeft => 'Hamle kalmadı';

  @override
  String maxTile(String value) {
    return 'En büyük kare: $value';
  }

  @override
  String stonesBroken(int count) {
    return 'Kırılan taş: $count';
  }

  @override
  String combo(String multiplier) {
    return 'Kombo ×$multiplier';
  }

  @override
  String seed(int seed) {
    return 'Tohum $seed';
  }

  @override
  String get ruleClassic => 'Klasik';

  @override
  String get ruleWalls => 'Duvarlar';

  @override
  String get ruleMultiplier => 'Çarpan';

  @override
  String get ruleStones => 'Taşlar';

  @override
  String get ruleJoker => 'Joker';

  @override
  String get ruleBigBoard => 'Büyük tahta';

  @override
  String get ruleMixed => 'Karışık';

  @override
  String get ruleClassicInfo => 'Sürpriz yok. Eş kareleri birleştir.';

  @override
  String get ruleWallsInfo => 'Sabit duvarlar satır ve sütunları böler.';

  @override
  String get ruleMultiplierInfo =>
      'Her 8. karede ×2 var. İşaret birleşince büyüyen kareye geçer: büyüt, puanı katla.';

  @override
  String get ruleStonesInfo =>
      'Taşlar kayar ama birleşmez. Yanında iki kez birleştirme yaparak kır.';

  @override
  String get ruleJokerInfo =>
      'Her 12. kare, herhangi bir sayıyla birleşen joker ★.';

  @override
  String get ruleBigBoardInfo => '5×5 tahta, 90 hamle.';

  @override
  String get ruleMixedInfo => 'Rastgele iki kural, 70 hamle.';

  @override
  String get practiceSubtitle => 'Sınırsız, çevrimdışı';

  @override
  String get nextLabel => 'SIRADAKİ';

  @override
  String movesLeft(int count) {
    return '$count hamle kaldı';
  }

  @override
  String get swipeHint => 'Kaydırarak oyna · geçersiz hamle sayılmaz';

  @override
  String ruleTitle(String name) {
    return 'Kural: $name';
  }

  @override
  String get newRecord => 'Yeni rekor!';

  @override
  String bestScore(String score) {
    return 'Rekor: $score';
  }

  @override
  String get breakdownMerges => 'Birleşmeler';

  @override
  String get breakdownMarks => '×2 bonusu';

  @override
  String get breakdownCombo => 'Kombo bonusu';

  @override
  String get breakdownStones => 'Taş bonusu';

  @override
  String get time => 'SÜRE';

  @override
  String secondsLeft(int count) {
    return '$count sn kaldı';
  }

  @override
  String get timeUp => 'Süre doldu';

  @override
  String timeBonus(int seconds) {
    return '+$seconds sn';
  }

  @override
  String get timeStartsHint => 'Süre ilk kaydırmanla başlar';

  @override
  String get limitMoves => 'Hamle sınırı';

  @override
  String get limitTime => '90 saniye';

  @override
  String get movesInfo =>
      'Her kuralın kendi hamle bütçesi var. Geri alma serbest.';

  @override
  String get timedInfo =>
      'Hamle sınırı yok · büyük birleşme +2 sn, kombo +1 sn';

  @override
  String get timedSubtitle => 'Süreli · çevrimdışı';

  @override
  String get ruleBigBoardInfoTimed => '5×5 tahta.';

  @override
  String get ruleMixedInfoTimed => 'Rastgele iki kural.';

  @override
  String get soundOn => 'Sesi aç';

  @override
  String get soundOff => 'Sesi kapat';

  @override
  String get analytics => 'Kullanım istatistikleri';

  @override
  String get analyticsInfo =>
      'Oyunu geliştirmemize yardım eder. Anonimdir, kişisel veri içermez.';
}
