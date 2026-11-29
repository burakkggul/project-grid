import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// Ürün adı (GDD karar günlüğü 2026-11-29). Türkçede İkizle yazılır. Paket adı com.gulbyte.katla bundan bağımsız.
  ///
  /// In en, this message translates to:
  /// **'Ikizle'**
  String get appTitle;

  /// No description provided for @practiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practiceTitle;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'SCORE'**
  String get score;

  /// No description provided for @moves.
  ///
  /// In en, this message translates to:
  /// **'MOVES'**
  String get moves;

  /// No description provided for @newGame.
  ///
  /// In en, this message translates to:
  /// **'New game'**
  String get newGame;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @chooseRule.
  ///
  /// In en, this message translates to:
  /// **'Rule of the day'**
  String get chooseRule;

  /// No description provided for @gameOver.
  ///
  /// In en, this message translates to:
  /// **'Game over'**
  String get gameOver;

  /// No description provided for @outOfMoves.
  ///
  /// In en, this message translates to:
  /// **'Out of moves'**
  String get outOfMoves;

  /// No description provided for @noMovesLeft.
  ///
  /// In en, this message translates to:
  /// **'No moves left'**
  String get noMovesLeft;

  /// No description provided for @maxTile.
  ///
  /// In en, this message translates to:
  /// **'Highest tile: {value}'**
  String maxTile(String value);

  /// No description provided for @stonesBroken.
  ///
  /// In en, this message translates to:
  /// **'Stones broken: {count}'**
  String stonesBroken(int count);

  /// No description provided for @combo.
  ///
  /// In en, this message translates to:
  /// **'Combo ×{multiplier}'**
  String combo(String multiplier);

  /// No description provided for @seed.
  ///
  /// In en, this message translates to:
  /// **'Seed {seed}'**
  String seed(int seed);

  /// No description provided for @ruleClassic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get ruleClassic;

  /// No description provided for @ruleWalls.
  ///
  /// In en, this message translates to:
  /// **'Walls'**
  String get ruleWalls;

  /// No description provided for @ruleMultiplier.
  ///
  /// In en, this message translates to:
  /// **'Multiplier'**
  String get ruleMultiplier;

  /// No description provided for @ruleStones.
  ///
  /// In en, this message translates to:
  /// **'Stones'**
  String get ruleStones;

  /// No description provided for @ruleJoker.
  ///
  /// In en, this message translates to:
  /// **'Joker'**
  String get ruleJoker;

  /// No description provided for @ruleBigBoard.
  ///
  /// In en, this message translates to:
  /// **'Big board'**
  String get ruleBigBoard;

  /// No description provided for @ruleMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get ruleMixed;

  /// No description provided for @ruleClassicInfo.
  ///
  /// In en, this message translates to:
  /// **'No twists. Merge equal tiles.'**
  String get ruleClassicInfo;

  /// No description provided for @ruleWallsInfo.
  ///
  /// In en, this message translates to:
  /// **'Fixed walls split rows and columns.'**
  String get ruleWallsInfo;

  /// No description provided for @ruleMultiplierInfo.
  ///
  /// In en, this message translates to:
  /// **'Every 8th tile carries ×2. The mark stays on the merged tile: grow it to multiply points.'**
  String get ruleMultiplierInfo;

  /// No description provided for @ruleStonesInfo.
  ///
  /// In en, this message translates to:
  /// **'Stones slide but never merge. Merge next to a stone twice to break it.'**
  String get ruleStonesInfo;

  /// No description provided for @ruleJokerInfo.
  ///
  /// In en, this message translates to:
  /// **'Every 12th tile is a joker ★ that merges with any number.'**
  String get ruleJokerInfo;

  /// No description provided for @ruleBigBoardInfo.
  ///
  /// In en, this message translates to:
  /// **'5×5 board, 90 moves.'**
  String get ruleBigBoardInfo;

  /// No description provided for @ruleMixedInfo.
  ///
  /// In en, this message translates to:
  /// **'Two random twists, 70 moves.'**
  String get ruleMixedInfo;

  /// No description provided for @practiceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlimited, offline'**
  String get practiceSubtitle;

  /// No description provided for @nextLabel.
  ///
  /// In en, this message translates to:
  /// **'NEXT'**
  String get nextLabel;

  /// No description provided for @movesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 move left} other{{count} moves left}}'**
  String movesLeft(int count);

  /// No description provided for @swipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe to play · invalid moves don\'t count'**
  String get swipeHint;

  /// No description provided for @ruleTitle.
  ///
  /// In en, this message translates to:
  /// **'Rule: {name}'**
  String ruleTitle(String name);

  /// No description provided for @newRecord.
  ///
  /// In en, this message translates to:
  /// **'New record!'**
  String get newRecord;

  /// No description provided for @bestScore.
  ///
  /// In en, this message translates to:
  /// **'Best: {score}'**
  String bestScore(String score);

  /// No description provided for @breakdownMerges.
  ///
  /// In en, this message translates to:
  /// **'Merges'**
  String get breakdownMerges;

  /// No description provided for @breakdownMarks.
  ///
  /// In en, this message translates to:
  /// **'×2 bonus'**
  String get breakdownMarks;

  /// No description provided for @breakdownCombo.
  ///
  /// In en, this message translates to:
  /// **'Combo bonus'**
  String get breakdownCombo;

  /// No description provided for @breakdownStones.
  ///
  /// In en, this message translates to:
  /// **'Stone bonus'**
  String get breakdownStones;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'TIME'**
  String get time;

  /// No description provided for @secondsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} s left'**
  String secondsLeft(int count);

  /// No description provided for @timeUp.
  ///
  /// In en, this message translates to:
  /// **'Time\'s up'**
  String get timeUp;

  /// No description provided for @timeBonus.
  ///
  /// In en, this message translates to:
  /// **'+{seconds} s'**
  String timeBonus(int seconds);

  /// No description provided for @timeStartsHint.
  ///
  /// In en, this message translates to:
  /// **'Time starts with your first swipe'**
  String get timeStartsHint;

  /// No description provided for @limitMoves.
  ///
  /// In en, this message translates to:
  /// **'Move limit'**
  String get limitMoves;

  /// No description provided for @limitTime.
  ///
  /// In en, this message translates to:
  /// **'90 seconds'**
  String get limitTime;

  /// No description provided for @movesInfo.
  ///
  /// In en, this message translates to:
  /// **'Each rule has its own move budget. Undo is allowed.'**
  String get movesInfo;

  /// No description provided for @timedInfo.
  ///
  /// In en, this message translates to:
  /// **'No move limit · big merge +2 s, combo +1 s'**
  String get timedInfo;

  /// No description provided for @timedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Timed · offline'**
  String get timedSubtitle;

  /// No description provided for @ruleBigBoardInfoTimed.
  ///
  /// In en, this message translates to:
  /// **'5×5 board.'**
  String get ruleBigBoardInfoTimed;

  /// No description provided for @ruleMixedInfoTimed.
  ///
  /// In en, this message translates to:
  /// **'Two random rules.'**
  String get ruleMixedInfoTimed;

  /// No description provided for @soundOn.
  ///
  /// In en, this message translates to:
  /// **'Turn sound on'**
  String get soundOn;

  /// No description provided for @soundOff.
  ///
  /// In en, this message translates to:
  /// **'Turn sound off'**
  String get soundOff;

  /// No description provided for @analytics.
  ///
  /// In en, this message translates to:
  /// **'Usage statistics'**
  String get analytics;

  /// No description provided for @analyticsInfo.
  ///
  /// In en, this message translates to:
  /// **'Helps us improve the game. Anonymous, no personal data.'**
  String get analyticsInfo;

  /// No description provided for @dailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily puzzle'**
  String get dailyTitle;

  /// No description provided for @puzzleNo.
  ///
  /// In en, this message translates to:
  /// **'#{n}'**
  String puzzleNo(int n);

  /// No description provided for @dailyRule.
  ///
  /// In en, this message translates to:
  /// **'Today\'s rule: {rule}'**
  String dailyRule(String rule);

  /// No description provided for @dailySubtitle.
  ///
  /// In en, this message translates to:
  /// **'One official try · no undo'**
  String get dailySubtitle;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @continueGame.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueGame;

  /// No description provided for @practice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practice;

  /// No description provided for @leaderboard.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboard;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @nextPuzzleIn.
  ///
  /// In en, this message translates to:
  /// **'Next puzzle in {time}'**
  String nextPuzzleIn(String time);

  /// No description provided for @betterThan.
  ///
  /// In en, this message translates to:
  /// **'Better than {pct} of players'**
  String betterThan(String pct);

  /// No description provided for @firstToday.
  ///
  /// In en, this message translates to:
  /// **'You\'re the first to play today'**
  String get firstToday;

  /// No description provided for @rankOf.
  ///
  /// In en, this message translates to:
  /// **'#{rank} of {players}'**
  String rankOf(int rank, int players);

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{n}-day streak'**
  String streakDays(int n);

  /// No description provided for @offlineTitle.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server'**
  String get offlineTitle;

  /// No description provided for @offlineInfo.
  ///
  /// In en, this message translates to:
  /// **'The daily puzzle needs an internet connection to start. Practice works offline.'**
  String get offlineInfo;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @submitting.
  ///
  /// In en, this message translates to:
  /// **'Sending your score…'**
  String get submitting;

  /// No description provided for @pendingSubmit.
  ///
  /// In en, this message translates to:
  /// **'Your score will be sent when you\'re online.'**
  String get pendingSubmit;

  /// No description provided for @todayDone.
  ///
  /// In en, this message translates to:
  /// **'Today\'s puzzle is done'**
  String get todayDone;

  /// No description provided for @scopeGlobal.
  ///
  /// In en, this message translates to:
  /// **'Global'**
  String get scopeGlobal;

  /// No description provided for @scopeCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get scopeCountry;

  /// No description provided for @noPlayersYet.
  ///
  /// In en, this message translates to:
  /// **'No one has played yet'**
  String get noPlayersYet;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @dailyError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get dailyError;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @sharePoints.
  ///
  /// In en, this message translates to:
  /// **'{score} points'**
  String sharePoints(String score);

  /// No description provided for @shareHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest: {tile}'**
  String shareHighest(String tile);

  /// No description provided for @shareTop.
  ///
  /// In en, this message translates to:
  /// **'Top {p}%'**
  String shareTop(int p);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
