// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Ikizle';

  @override
  String get practiceTitle => 'Practice';

  @override
  String get score => 'SCORE';

  @override
  String get moves => 'MOVES';

  @override
  String get newGame => 'New game';

  @override
  String get undo => 'Undo';

  @override
  String get chooseRule => 'Rule of the day';

  @override
  String get gameOver => 'Game over';

  @override
  String get outOfMoves => 'Out of moves';

  @override
  String get noMovesLeft => 'No moves left';

  @override
  String maxTile(String value) {
    return 'Highest tile: $value';
  }

  @override
  String stonesBroken(int count) {
    return 'Stones broken: $count';
  }

  @override
  String combo(String multiplier) {
    return 'Combo ×$multiplier';
  }

  @override
  String seed(int seed) {
    return 'Seed $seed';
  }

  @override
  String get ruleClassic => 'Classic';

  @override
  String get ruleWalls => 'Walls';

  @override
  String get ruleMultiplier => 'Multiplier';

  @override
  String get ruleStones => 'Stones';

  @override
  String get ruleJoker => 'Joker';

  @override
  String get ruleBigBoard => 'Big board';

  @override
  String get ruleMixed => 'Mixed';

  @override
  String get ruleClassicInfo => 'No twists. Merge equal tiles.';

  @override
  String get ruleWallsInfo => 'Fixed walls split rows and columns.';

  @override
  String get ruleMultiplierInfo =>
      'Every 8th tile carries ×2. The mark stays on the merged tile: grow it to multiply points.';

  @override
  String get ruleStonesInfo =>
      'Stones slide but never merge. Merge next to a stone twice to break it.';

  @override
  String get ruleJokerInfo =>
      'Every 12th tile is a joker ★ that merges with any number.';

  @override
  String get ruleBigBoardInfo => '5×5 board, 90 moves.';

  @override
  String get ruleMixedInfo => 'Two random twists, 70 moves.';

  @override
  String get practiceSubtitle => 'Unlimited, offline';

  @override
  String get nextLabel => 'NEXT';

  @override
  String movesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count moves left',
      one: '1 move left',
    );
    return '$_temp0';
  }

  @override
  String get swipeHint => 'Swipe to play · invalid moves don\'t count';

  @override
  String ruleTitle(String name) {
    return 'Rule: $name';
  }

  @override
  String get newRecord => 'New record!';

  @override
  String bestScore(String score) {
    return 'Best: $score';
  }

  @override
  String get breakdownMerges => 'Merges';

  @override
  String get breakdownMarks => '×2 bonus';

  @override
  String get breakdownCombo => 'Combo bonus';

  @override
  String get breakdownStones => 'Stone bonus';

  @override
  String get time => 'TIME';

  @override
  String secondsLeft(int count) {
    return '$count s left';
  }

  @override
  String get timeUp => 'Time\'s up';

  @override
  String timeBonus(int seconds) {
    return '+$seconds s';
  }

  @override
  String get timeStartsHint => 'Time starts with your first swipe';

  @override
  String get limitMoves => 'Move limit';

  @override
  String get limitTime => '90 seconds';

  @override
  String get movesInfo => 'Each rule has its own move budget. Undo is allowed.';

  @override
  String get timedInfo => 'No move limit · big merge +2 s, combo +1 s';

  @override
  String get timedSubtitle => 'Timed · offline';

  @override
  String get ruleBigBoardInfoTimed => '5×5 board.';

  @override
  String get ruleMixedInfoTimed => 'Two random rules.';

  @override
  String get soundOn => 'Turn sound on';

  @override
  String get soundOff => 'Turn sound off';

  @override
  String get analytics => 'Usage statistics';

  @override
  String get analyticsInfo =>
      'Helps us improve the game. Anonymous, no personal data.';

  @override
  String get dailyTitle => 'Daily puzzle';

  @override
  String puzzleNo(int n) {
    return '#$n';
  }

  @override
  String dailyRule(String rule) {
    return 'Today\'s rule: $rule';
  }

  @override
  String get dailySubtitle => 'One official try · no undo';

  @override
  String get play => 'Play';

  @override
  String get continueGame => 'Continue';

  @override
  String get practice => 'Practice';

  @override
  String get leaderboard => 'Leaderboard';

  @override
  String get home => 'Home';

  @override
  String nextPuzzleIn(String time) {
    return 'Next puzzle in $time';
  }

  @override
  String betterThan(String pct) {
    return 'Better than $pct of players';
  }

  @override
  String get firstToday => 'You\'re the first to play today';

  @override
  String rankOf(int rank, int players) {
    return '#$rank of $players';
  }

  @override
  String streakDays(int n) {
    return '$n-day streak';
  }

  @override
  String get offlineTitle => 'Can\'t reach the server';

  @override
  String get offlineInfo =>
      'The daily puzzle needs an internet connection to start. Practice works offline.';

  @override
  String get retry => 'Retry';

  @override
  String get submitting => 'Sending your score…';

  @override
  String get pendingSubmit => 'Your score will be sent when you\'re online.';

  @override
  String get todayDone => 'Today\'s puzzle is done';

  @override
  String get scopeGlobal => 'Global';

  @override
  String get scopeCountry => 'Country';

  @override
  String get noPlayersYet => 'No one has played yet';

  @override
  String get you => 'You';

  @override
  String get dailyError => 'Something went wrong. Please try again.';

  @override
  String get share => 'Share';

  @override
  String sharePoints(String score) {
    return '$score points';
  }

  @override
  String shareHighest(String tile) {
    return 'Highest: $tile';
  }

  @override
  String shareTop(int p) {
    return 'Top $p%';
  }
}
