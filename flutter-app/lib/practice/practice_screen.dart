import 'dart:math';

import 'package:core/core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../board/board_view.dart';
import '../daily/daily_session.dart';
import '../daily/format.dart';
import '../daily/leaderboard_sheet.dart';
import '../daily/share_text.dart';
import '../board/cell_view.dart';
import '../feedback/haptics.dart';
import '../analytics/analytics.dart';
import '../feedback/sfx.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import 'practice_controller.dart';
import 'score_flight.dart';
import 'score_records.dart';

/// Pratik modu: rastgele seed, istenen günün kuralı, geri alma serbest.
/// Yerleşim Figma "Game" ekranını izler (başlık, istatistik kartları,
/// hamle çubuğu, kural kartı, tahta).
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key, this.controller, this.records, this.daily});

  /// Günlük bulmaca: denetleyici oturumdan gelir, geri alma ve kural seçimi
  /// yok, oyun sonunda sunucunun sonucu gösterilir.
  final DailySession? daily;

  /// Testlerde sabit seed'li bir denetleyici vermek için.
  final PracticeController? controller;

  /// [controller] verilmediğinde yeni denetleyicinin rekor deposu.
  final ScoreRecords? records;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  late final PracticeController _c =
      widget.controller ??
      widget.daily?.controller ??
      PracticeController(records: widget.records);

  final _scoreKey = GlobalKey();
  final _flights = GlobalKey<ScoreFlightLayerState>();

  /// Havada olup henüz skora eklenmemiş puan. Skor kartı bu kadar geriden
  /// gelir; puan varınca sayarak yükselir.
  int _pending = 0;
  late int _generation = _c.generation;

  /// Zamana karşı: uygulama arka plana geçince saat durur.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: _c.pause,
    onShow: _c.resume,
  );

  /// Son 10 saniyede her saniye bir kalp atışı (son çalındığı saniye).
  int _lastBeat = -1;
  bool _wasTimeUp = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onController);
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _c.removeListener(_onController);
    if (widget.controller == null && widget.daily == null) _c.dispose();
    super.dispose();
  }

  /// Geri alma ya da yeni oyun: havadaki puanlar iptal.
  void _onController() {
    _timeHaptics();
    if (_c.generation == _generation) return;
    _generation = _c.generation;
    _pending = 0;
    _lastBeat = -1;
    _wasTimeUp = false;
    Sfx.newGame();
    _flights.currentState?.clear();
  }

  void _timeHaptics() {
    if (!_c.timed) return;
    if (_c.timeUp && !_wasTimeUp) {
      _wasTimeUp = true;
      Haptics.timeUp();
      Sfx.ending();
      return;
    }
    if (!_c.clockRunning) return;
    final secs = _secondsLeft(_c.timeLeft);
    if (secs <= 10 && secs != _lastBeat) {
      _lastBeat = secs;
      Haptics.timeTick();
    }
  }

  void _onPoints(ScoreFlight flight) {
    final layer = _flights.currentState;
    if (layer == null) return;
    setState(() => _pending += flight.points);
    layer.launch(flight, () {
      if (mounted) setState(() => _pending -= flight.points);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);

    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        // Büyük sistem yazısında az önemli metinler gizlenir (GDD 03 §6).
        final compact = isCompactText(context);
        return Scaffold(
          backgroundColor: colors.bg,
          body: SafeArea(
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // Önce tahtanın yeri ayrılır, üst alan kalan yere sığar.
                      // Böylece büyük yazı tahtayı küçültmez. Çok kısa ekranda
                      // tahta yüksekliğin en fazla %58'ini alır.
                      final boardSide = min(
                        min(box.maxWidth, _maxBoardSide),
                        box.maxHeight * 0.58,
                      );
                      return Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                children: [
                                  if (widget.daily case final daily?)
                                    _Header(
                                      title:
                                          '${l10n.puzzleNo(daily.puzzleNo)} · '
                                          '${ruleName(l10n, _c.rule)}',
                                      subtitle: compact
                                          ? null
                                          : l10n.dailySubtitle,
                                      leading: _CircleButton(
                                        icon: Icons.arrow_back_rounded,
                                        tooltip: l10n.home,
                                        onPressed: () =>
                                            Navigator.maybePop(context),
                                      ),
                                      trailing: _CircleButton(
                                        icon: Icons.info_outline_rounded,
                                        tooltip: ruleName(l10n, _c.rule),
                                        onPressed: () => _showRuleInfo(context),
                                      ),
                                    )
                                  else
                                    _Header(
                                      title:
                                          '${l10n.practiceTitle} · '
                                          '${ruleName(l10n, _c.rule)}',
                                      subtitle: compact
                                          ? null
                                          : _c.timed
                                          ? l10n.timedSubtitle
                                          : l10n.practiceSubtitle,
                                      leading: _CircleButton(
                                        icon: Icons.refresh_rounded,
                                        tooltip: l10n.newGame,
                                        onPressed: () => _c.newGame(),
                                      ),
                                      trailing: _CircleButton(
                                        icon: Icons.info_outline_rounded,
                                        tooltip: l10n.chooseRule,
                                        onPressed: () => _showRules(context),
                                      ),
                                    ),
                                  SizedBox(height: compact ? 10 : 16),
                                  _Stats(
                                    game: _c.game,
                                    shownScore: _c.game.score - _pending,
                                    scoreKey: _scoreKey,
                                    record: _c.isNewRecord,
                                    middle: _c.timed
                                        ? _TimeValue(
                                            left: _c.timeLeft,
                                            bonus: _c.lastBonus,
                                            bonusCount: _c.bonusCount,
                                          )
                                        : null,
                                  ),
                                  SizedBox(height: compact ? 10 : 14),
                                  if (_c.timed)
                                    _TimeBar(
                                      left: _c.timeLeft,
                                      started: _c.clockRunning || _c.isOver,
                                    )
                                  else
                                    _MovesBar(game: _c.game),
                                  // Kompakt düzende kural adı zaten başlıkta;
                                  // kart yalnızca karışık günde (etkin kurallar
                                  // için) kalır. Menü ⓘ düğmesiyle açılır.
                                  if (!compact ||
                                      _c.rule == DailyRule.mixed) ...[
                                    SizedBox(height: compact ? 10 : 14),
                                    _RuleCard(
                                      timed: _c.timed,
                                      rule: _c.rule,
                                      game: _c.game,
                                      compact: compact,
                                      onTap: () => widget.daily != null
                                          ? _showRuleInfo(context)
                                          : _showRules(context),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          // Kombo rozeti tahtanın hemen üstünde bu boşlukta
                          // belirir.
                          SizedBox(height: compact ? 28 : 40),
                          // Tahta alta yaslı: tek elle başparmakla oynanır
                          // (GDD 03 §2).
                          SizedBox.square(
                            dimension: boardSide,
                            child: Stack(
                              children: [
                                BoardView(
                                  controller: _c,
                                  onMove: _onMove,
                                  onPoints: _onPoints,
                                ),
                                // Son puan skora varınca açılır.
                                if (_c.isOver && _pending == 0)
                                  Positioned.fill(
                                    child: widget.daily != null
                                        ? _DailyOver(session: widget.daily!)
                                        : _GameOver(controller: _c),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          _Footer(
                            hint: compact ? null : l10n.swipeHint,
                            undoLabel: widget.daily != null ? null : l10n.undo,
                            onUndo: _c.canUndo ? _c.undo : null,
                          ),
                        ],
                      );
                    },
                  ),
                ),
                // Puanlar tahtadan skor kartına bu katmanda uçar.
                Positioned.fill(
                  child: ScoreFlightLayer(key: _flights, target: _scoreKey),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onMove(MoveOutcome outcome) {
    Haptics.onMove(outcome);
    // Müziğin heyecanı oyunun ilerleyişine bağlı: süreli oyunda geçen süre
    // (ek süre müziği biraz sakinleştirir), değilse kullanılan hamle.
    final game = outcome.game;
    final double progress;
    final bool finale;
    if (_c.timed) {
      final left = _c.timeLeft.inMilliseconds;
      progress = 1 - left / timedLimit.inMilliseconds;
      finale = left <= 10000;
    } else {
      progress = (game.movesUsed - 1) / game.moveBudget;
      finale = game.movesLeft < 3;
    }
    Sfx.onMove(outcome, progress: progress.clamp(0.0, 1.0), finale: finale);
  }

  /// Günlük bulmacada ⓘ: yalnızca günün kuralını anlatır.
  Future<void> _showRuleInfo(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Row(
            children: [
              _RuleIcons(rules: _c.game.rules, rule: _c.rule, size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.ruleTitle(ruleName(l10n, _c.rule)),
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(ruleInfo(l10n, _c.rule)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showRules(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    // Kural ve sınır bağımsız: her kural hamle sınırıyla ya da süreyle
    // oynanır. Seçici yalnızca menüde; kurala dokununca oyun başlar.
    var timed = _c.timed;
    final picked = await showModalBottomSheet<DailyRule>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.chooseRule,
                        style: GoogleFonts.nunito(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    // Ses aç/kapa: ayrı bir ayarlar ekranı olana kadar burada.
                    ValueListenableBuilder(
                      valueListenable: Sfx.enabled,
                      builder: (context, on, _) => IconButton(
                        tooltip: on ? l10n.soundOff : l10n.soundOn,
                        icon: Icon(
                          on
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                        ),
                        onPressed: () {
                          Sfx.setEnabled(!on);
                          Analytics.event(
                            'settings',
                            'sound',
                            name: on ? 'off' : 'on',
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.swipe_rounded),
                      label: Text(l10n.limitMoves),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.timer_outlined),
                      label: Text(l10n.limitTime),
                    ),
                  ],
                  selected: {timed},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) => setSheet(() => timed = v.first),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
                child: Text(
                  timed ? l10n.timedInfo : l10n.movesInfo,
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: GameColors.of(context).textSecondary,
                  ),
                ),
              ),
              for (final r in DailyRule.values)
                ListTile(
                  selected: r == _c.rule && timed == _c.timed,
                  // Karışık günün kuralları seed'e bağlı; listede genel simge.
                  leading: _RuleIcons(
                    rules: r == DailyRule.mixed
                        ? const {}
                        : buildPuzzle(0, r).rules,
                    rule: r,
                    size: 32,
                  ),
                  title: Text(ruleName(l10n, r)),
                  subtitle: Text(ruleInfo(l10n, r, timed: timed)),
                  onTap: () => Navigator.pop(context, r),
                ),
              // İstatistik paylaşımı: ayrı bir ayarlar ekranı olana kadar burada.
              const Divider(indent: 24, endIndent: 24),
              ValueListenableBuilder(
                valueListenable: Analytics.enabled,
                builder: (context, on, _) => SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  title: Text(l10n.analytics),
                  subtitle: Text(l10n.analyticsInfo),
                  value: on,
                  onChanged: Analytics.setEnabled,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) _c.newGame(picked, timed);
  }
}

String ruleName(AppLocalizations l10n, DailyRule rule) => switch (rule) {
  DailyRule.classic => l10n.ruleClassic,
  DailyRule.walls => l10n.ruleWalls,
  DailyRule.multiplier => l10n.ruleMultiplier,
  DailyRule.stones => l10n.ruleStones,
  DailyRule.joker => l10n.ruleJoker,
  DailyRule.bigBoard => l10n.ruleBigBoard,
  DailyRule.mixed => l10n.ruleMixed,
};

/// Kuralın açıklaması. Süreli oyunda hamle sayısı geçen açıklamalar
/// (Büyük tahta, Karışık) hamlesiz biçimiyle verilir.
String ruleInfo(AppLocalizations l10n, DailyRule rule, {bool timed = false}) =>
    switch (rule) {
      DailyRule.bigBoard when timed => l10n.ruleBigBoardInfoTimed,
      DailyRule.mixed when timed => l10n.ruleMixedInfoTimed,
      DailyRule.classic => l10n.ruleClassicInfo,
      DailyRule.walls => l10n.ruleWallsInfo,
      DailyRule.multiplier => l10n.ruleMultiplierInfo,
      DailyRule.stones => l10n.ruleStonesInfo,
      DailyRule.joker => l10n.ruleJokerInfo,
      DailyRule.bigBoard => l10n.ruleBigBoardInfo,
      DailyRule.mixed => l10n.ruleMixedInfo,
    };

String _singleRuleName(AppLocalizations l10n, Rule rule) => switch (rule) {
  Rule.walls => l10n.ruleWalls,
  Rule.multiplier => l10n.ruleMultiplier,
  Rule.stones => l10n.ruleStones,
  Rule.joker => l10n.ruleJoker,
};

// --- Ortak parçalar --------------------------------------------------------

TextStyle _label(GameColors colors) => GoogleFonts.nunito(
  fontSize: 11,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.2,
  color: colors.textSecondary,
);

BoxDecoration _card(GameColors colors) => BoxDecoration(
  color: colors.surface,
  borderRadius: BorderRadius.circular(16),
  boxShadow: [
    BoxShadow(
      color: const Color(0xFF1C2340).withValues(alpha: 0.05),
      offset: const Offset(0, 1),
      blurRadius: 3,
    ),
  ],
);

const double _maxBoardSide = 480;

/// Sistem yazı ölçeği büyük mü (yaklaşık %130'un üstü)? O zaman ekran
/// kompakt düzene geçer: açıklama ve ipucu metinleri gizlenir.
bool isCompactText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) > 14 * 1.3;

/// Tek satırda kalması gereken metin (sayılar, kısa etiketler). Sığmazsa
/// bölünmek ya da kesilmek yerine sığacak kadar küçülür.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text, {required this.style, this.center = false});

  final String text;
  final TextStyle style;
  final bool center;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: center ? Alignment.center : AlignmentDirectional.centerStart,
    child: Text(text, style: style, maxLines: 1, softWrap: false),
  );
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 22, color: colors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget leading;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return Row(
      children: [
        leading,
        Expanded(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _OneLine(
                  title,
                  center: true,
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (subtitle case final subtitle?)
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        trailing,
      ],
    );
  }
}

/// Skor, hamle ve sıradaki kare kartları.
class _Stats extends StatelessWidget {
  const _Stats({
    required this.game,
    required this.shownScore,
    required this.scoreKey,
    required this.record,
    this.middle,
  });

  /// Orta kart: verilirse HAMLE yerine bu (zamana karşı: SÜRE).
  final Widget? middle;

  final Game game;

  /// Kartta görünen skor: havadaki puanlar henüz eklenmemiştir.
  final int shownScore;

  /// Uçan puanların hedefi.
  final GlobalKey scoreKey;

  /// Bu oyun önceki rekoru geçti mi?
  final bool record;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final value = GoogleFonts.nunito(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      color: colors.textPrimary,
      height: 1.2,
    );

    Widget card(String label, Widget child) => Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: _card(colors),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Dar kartta (ör. "SIRADAKİ", büyük sistem yazısı) kesilmek
          // yerine sığacak kadar küçülür; sığıyorsa boyutu değişmez.
          _OneLine(label, style: _label(colors)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );

    // Kartlar aynı yükseklikte; büyük sistem yazısında birlikte uzarlar.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: card(
              l10n.score,
              _ScoreValue(
                key: scoreKey,
                score: shownScore,
                number: number,
                // Rekor geçilince skor rekor renginde (GDD 03 §2 seri rengi).
                style: record ? value.copyWith(color: colors.streak) : value,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: middle != null
                ? card(l10n.time, middle!)
                : card(
                    l10n.moves,
                    _OneLine(
                      '${game.movesUsed}/${game.moveBudget}',
                      style: value,
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: card(
              l10n.nextLabel,
              CellView(cell: game.nextCell, size: 30),
            ),
          ),
        ],
      ),
    );
  }
}

/// Skor değeri: artınca (uçan puan varınca) sayarak yükselir ve kısa bir
/// "pulse" atar (GDD 04 §2.3). Azalınca (geri alma, yeni oyun) animasyonsuz
/// değişir.
class _ScoreValue extends StatefulWidget {
  const _ScoreValue({
    super.key,
    required this.score,
    required this.number,
    required this.style,
  });

  final int score;
  final NumberFormat number;
  final TextStyle style;

  @override
  State<_ScoreValue> createState() => _ScoreValueState();
}

class _ScoreValueState extends State<_ScoreValue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late int _from = widget.score;
  int _delta = 0;

  @override
  void didUpdateWidget(_ScoreValue old) {
    super.didUpdateWidget(old);
    if (widget.score == old.score) return;
    if (widget.score < old.score || MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
      _from = widget.score;
      _delta = 0;
      return;
    }
    _from = _shown;
    _delta = widget.score - old.score;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Sayım ilk 450 ms'de biter.
  double get _countT =>
      Curves.easeOutCubic.transform((_c.value / 0.75).clamp(0.0, 1.0));

  int get _shown => _c.isAnimating
      ? (_from + (widget.score - _from) * _countT).round()
      : widget.score;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final t = _c.value;
      final animating = _c.isAnimating;
      // Puan varınca sayı belirgin biçimde büyüyüp söner ve kısa bir an
      // vurgu renginde parlar. Büyük kazanç daha güçlü atar (64 puanda tam).
      // Önceki %3'lük atış gözle görülmüyordu.
      final power = (_delta / 64).clamp(0.0, 1.0);
      final p = animating && t < 0.5 ? sin(pi * t / 0.5) : 0.0;
      final accent = GameColors.of(context).accent;
      final base = widget.style.color ?? accent;
      return Transform.scale(
        scale: 1 + (0.15 + 0.15 * power) * p,
        alignment: AlignmentDirectional.centerStart,
        child: _OneLine(
          widget.number.format(_shown),
          style: widget.style.copyWith(color: Color.lerp(base, accent, p)),
        ),
      );
    },
  );
}

/// Kullanılan hamle çubuğu. Son 10 hamlede vurgu rengine döner (GDD 03 §2).
class _MovesBar extends StatelessWidget {
  const _MovesBar({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);
    final low = game.movesLeft <= 10;
    final color = low ? colors.streak : colors.accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: game.movesUsed / game.moveBudget),
            duration: const Duration(milliseconds: 200),
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 6,
              color: color,
              backgroundColor: colors.surfaceMuted,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.movesLeft(game.movesLeft),
          style: GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: low ? FontWeight.w800 : FontWeight.w600,
            color: low ? colors.streak : colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Kuralın küçük simgeleri. Karışık günde etkin iki kuralın simgesi yan yana.
class _RuleIcons extends StatelessWidget {
  const _RuleIcons({
    required this.rules,
    required this.rule,
    required this.size,
  });

  final Set<Rule> rules;
  final DailyRule rule;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    Widget icon(Rule r) => switch (r) {
      Rule.walls => WallView(size: size),
      Rule.multiplier => CellView(
        cell: const Tile(2, marked: true),
        size: size,
      ),
      Rule.stones => CellView(cell: const Stone(), size: size),
      Rule.joker => CellView(cell: joker, size: size),
    };

    final List<Widget> icons;
    if (rules.isNotEmpty) {
      icons = [
        for (final r in Rule.values)
          if (rules.contains(r)) icon(r),
      ];
    } else if (rule == DailyRule.mixed) {
      icons = [
        Pebble(
          size: size,
          fill: colors.streak,
          child: Icon(
            Icons.shuffle_rounded,
            color: Colors.white,
            size: size * 0.55,
          ),
        ),
      ];
    } else if (rule == DailyRule.bigBoard) {
      icons = [
        Pebble(
          size: size,
          fill: colors.accent,
          child: Text(
            '5×5',
            textScaler: TextScaler.noScaling,
            style: GoogleFonts.nunito(
              fontSize: size * 0.3,
              fontWeight: FontWeight.w900,
              color: colors.onAccent,
            ),
          ),
        ),
      ];
    } else {
      icons = [CellView(cell: const Tile(2), size: size)];
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < icons.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          icons[i],
        ],
      ],
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.timed,
    required this.rule,
    required this.game,
    required this.compact,
    required this.onTap,
  });

  /// Süreli oyun: açıklamada hamle sayısı geçmez.
  final bool timed;
  final DailyRule rule;
  final Game game;

  /// Büyük yazıda açıklama gizlenir; menüde (karta dokununca) okunur.
  /// Karışık günde etkin kuralların adları yine gösterilir.
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);
    final name = ruleName(l10n, rule);
    String? info = compact ? null : ruleInfo(l10n, rule, timed: timed);
    if (rule == DailyRule.mixed) {
      final names = [
        for (final r in Rule.values)
          if (game.rules.contains(r)) _singleRuleName(l10n, r),
      ].join(' + ');
      info = info == null ? names : '$names. $info';
    }
    final Widget body;
    if (compact) {
      // Tek satır: simgeler ve (karışık günde) etkin kuralların adları.
      body = Row(
        children: [
          _icon(28),
          const SizedBox(width: 10),
          Expanded(
            child: _OneLine(
              info ?? name,
              style: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      );
    } else {
      body = _fullBody(l10n, colors, info, name);
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: _card(colors),
          child: body,
        ),
      ),
    );
  }

  Widget _icon(double size) =>
      _RuleIcons(rules: game.rules, rule: rule, size: size);

  Widget _fullBody(
    AppLocalizations l10n,
    GameColors colors,
    String? info,
    String name,
  ) => Row(
    children: [
      _icon(36),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.ruleTitle(name),
              style: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            if (info != null) ...[
              const SizedBox(height: 2),
              Text(
                info,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _Footer extends StatelessWidget {
  const _Footer({required this.hint, required this.undoLabel, this.onUndo});

  /// Büyük yazıda gizlenir (null): yer tahtaya kalır.
  final String? hint;

  /// `null`: geri alma düğmesi yok (günlük bulmaca).
  final String? undoLabel;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return Row(
      children: [
        Expanded(
          child: hint == null
              ? const SizedBox.shrink()
              : Text(
                  hint!,
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                ),
        ),
        if (undoLabel case final undoLabel?)
          TextButton.icon(
            onPressed: onUndo,
            icon: const Icon(Icons.undo_rounded, size: 18),
            label: Text(undoLabel),
            style: TextButton.styleFrom(
              foregroundColor: colors.accent,
              textStyle: GoogleFonts.nunito(fontWeight: FontWeight.w800),
            ),
          ),
      ],
    );
  }
}

/// Figma "Button": altında koyu kenarı olan dolu ya da çerçeveli düğme.
class _LipButton extends StatelessWidget {
  const _LipButton({
    required this.label,
    required this.onPressed,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    final fill = outlined ? colors.surface : colors.accent;
    final lip = outlined ? colors.accent : Pebble.lipOf(colors.accent);
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
          color: lip,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(999),
            border: outlined
                ? Border.all(color: colors.accent, width: 2)
                : null,
          ),
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: outlined ? colors.accent : colors.onAccent,
            ),
          ),
        ),
      ),
    );
  }
}

class _GameOver extends StatelessWidget {
  const _GameOver({required this.controller});

  final PracticeController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);
    final game = controller.game;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final reason = controller.timeUp
        ? l10n.timeUp
        : game.movesLeft <= 0
        ? l10n.outOfMoves
        : l10n.noMovesLeft;
    final detail = GoogleFonts.nunito(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: colors.textSecondary,
    );

    return Container(
      decoration: BoxDecoration(
        color: colors.bg.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      // Büyük yazıda içerik tahtanın içine sığacak kadar küçülür; hiçbir
      // satır bölünmez ya da taşmaz. Ölçek %150'de sınırlı, yoksa küçülme
      // düğmeleri gereğinden fazla ufaltır.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: _gameOverContent(
            l10n,
            colors,
            game,
            number,
            reason,
            detail,
            reduceMotion: MediaQuery.disableAnimationsOf(context),
          ),
        ),
      ),
    );
  }

  Widget _gameOverContent(
    AppLocalizations l10n,
    GameColors colors,
    Game game,
    NumberFormat number,
    String reason,
    TextStyle detail, {
    required bool reduceMotion,
  }) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('${l10n.gameOver} · $reason', style: _label(colors)),
      const SizedBox(height: 6),
      // Skor sayarak yükselir (GDD 04 §2.3, oyun sonu).
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: game.score.toDouble()),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Text(
          number.format(v.round()),
          style: GoogleFonts.nunito(
            fontSize: 52,
            fontWeight: FontWeight.w900,
            color: controller.isNewRecord ? colors.streak : colors.textPrimary,
            height: 1.1,
          ),
        ),
      ),
      if (controller.isNewRecord)
        _RecordStamp(label: '★ ${l10n.newRecord}', reduceMotion: reduceMotion)
      else if (controller.bestBefore > 0)
        Text(
          l10n.bestScore(number.format(controller.bestBefore)),
          style: detail.copyWith(fontWeight: FontWeight.w800),
        ),
      const SizedBox(height: 10),
      _Breakdown(
        breakdown: controller.breakdown,
        number: number,
        colors: colors,
      ),
      const SizedBox(height: 10),
      Text(l10n.maxTile(number.format(game.maxTile)), style: detail),
      if (game.rules.contains(Rule.stones))
        Text(l10n.stonesBroken(game.stonesBroken), style: detail),
      Text(l10n.seed(controller.seed), style: detail),
      const SizedBox(height: 20),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Zamana karşı modda geri alma yok.
          if (controller.canUndo) ...[
            _LipButton(
              label: l10n.undo,
              outlined: true,
              onPressed: controller.undo,
            ),
            const SizedBox(width: 12),
          ],
          _LipButton(
            label: l10n.newGame,
            onPressed: () => controller.newGame(),
          ),
        ],
      ),
    ],
  );
}

/// Günlük bulmacanın sonu: sunucunun sonucu (sıra, yüzdelik, seri),
/// gönderim bekliyorsa durumu (GDD 03 "Sonuç ekranı").
class _DailyOver extends StatelessWidget {
  const _DailyOver({required this.session});

  final DailySession session;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.bg.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.5,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ListenableBuilder(
            listenable: session,
            builder: (context, _) => _content(context, colors),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, GameColors colors) {
    final l10n = AppLocalizations.of(context);
    final c = session.controller!;
    final game = c.game;
    final number = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toString(),
    );
    final detail = GoogleFonts.nunito(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: colors.textSecondary,
    );
    final strong = GoogleFonts.nunito(
      fontSize: 16,
      fontWeight: FontWeight.w800,
      color: colors.textPrimary,
    );
    final reason = game.movesLeft <= 0 ? l10n.outOfMoves : l10n.noMovesLeft;
    final result = session.result;
    final List<Widget> status;
    if (result != null && result['score'] != null) {
      status = dailyResultLines(
        context,
        result,
        strong: strong,
        detail: detail,
      );
    } else if (session.submitState == SubmitState.pending) {
      status = [
        Text(l10n.pendingSubmit, style: detail),
        const SizedBox(height: 8),
        _LipButton(
          label: l10n.retry,
          outlined: true,
          onPressed: session.submit,
        ),
      ];
    } else {
      status = [
        const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        const SizedBox(height: 6),
        Text(l10n.submitting, style: detail),
      ];
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${l10n.gameOver} · $reason', style: _label(colors)),
        const SizedBox(height: 6),
        Text(
          number.format(game.score),
          style: GoogleFonts.nunito(
            fontSize: 52,
            fontWeight: FontWeight.w900,
            color: colors.textPrimary,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        ...status,
        const SizedBox(height: 10),
        _Breakdown(breakdown: c.breakdown, number: number, colors: colors),
        const SizedBox(height: 8),
        Text(l10n.maxTile(number.format(game.maxTile)), style: detail),
        if (game.rules.contains(Rule.stones))
          Text(l10n.stonesBroken(game.stonesBroken), style: detail),
        const SizedBox(height: 18),
        if (session.entry case final e? when e.result?['score'] != null) ...[
          _LipButton(
            label: l10n.share,
            onPressed: () => shareDaily(context, e),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LipButton(
              label: l10n.home,
              outlined: true,
              onPressed: () => Navigator.maybePop(context),
            ),
            const SizedBox(width: 12),
            _LipButton(
              label: l10n.leaderboard,
              outlined: true,
              onPressed: () => showLeaderboard(context, session),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Yeni rekor!" damgası: büyükten küçülerek yerine oturur (GDD 04 §2.3).
class _RecordStamp extends StatelessWidget {
  const _RecordStamp({required this.label, required this.reduceMotion});

  final String label;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, child) {
        // Sayım bitene kadar bekler, sonra 1,6 kattan "damga" gibi iner.
        final p = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
        return Opacity(
          opacity: p,
          child: Transform.scale(
            scale: 1.6 - 0.6 * Curves.easeOutBack.transform(p),
            child: Transform.rotate(angle: -0.06, child: child),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: colors.streak, width: 2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: colors.streak,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

/// Skorun nereden geldiği. Sıfır olan satırlar gösterilmez.
class _Breakdown extends StatelessWidget {
  const _Breakdown({
    required this.breakdown,
    required this.number,
    required this.colors,
  });

  final ScoreBreakdown breakdown;
  final NumberFormat number;
  final GameColors colors;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = [
      (l10n.breakdownMerges, breakdown.merges, false),
      (l10n.breakdownMarks, breakdown.marks, true),
      (l10n.breakdownCombo, breakdown.combo, true),
      (l10n.breakdownStones, breakdown.stones, true),
    ];
    final style = GoogleFonts.nunito(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: colors.textSecondary,
    );
    final shown = [
      for (final r in rows)
        if (r.$2 > 0) r,
    ];
    // Yan yana iki sütun: etiketler solda, sayılar sağa yaslı. İkisi de
    // içeriği kadar geniş; satır yükseklikleri aynı stil sayesinde eşit.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, _, _) in shown) Text(label, style: style),
          ],
        ),
        const SizedBox(width: 24),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (_, value, bonus) in shown)
              Text(
                '${bonus ? '+' : ''}${number.format(value)}',
                style: style.copyWith(
                  fontWeight: FontWeight.w900,
                  color: bonus ? colors.accent : colors.textPrimary,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Gösterilen saniye: yukarı yuvarlanır (0,3 sn kaldıysa "1").
int _secondsLeft(Duration d) => (d.inMilliseconds + 999) ~/ 1000;

/// "1:05" biçimi.
String _clock(Duration d) {
  final s = _secondsLeft(d);
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// SÜRE kartının değeri. Son 10 saniyede turuncu; ek süre kazanınca
/// sayı yeşil parlayıp atar ve yanında "+2 sn" yükselip kaybolur.
class _TimeValue extends StatefulWidget {
  const _TimeValue({
    required this.left,
    required this.bonus,
    required this.bonusCount,
  });

  final Duration left;
  final Duration bonus;
  final int bonusCount;

  @override
  State<_TimeValue> createState() => _TimeValueState();
}

class _TimeValueState extends State<_TimeValue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  static const _bonusColor = Color(0xFF2FA866);

  @override
  void didUpdateWidget(_TimeValue old) {
    super.didUpdateWidget(old);
    if (widget.bonusCount > old.bonusCount &&
        !MediaQuery.disableAnimationsOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);
    final low = _secondsLeft(widget.left) <= 10;
    final base = low ? colors.streak : colors.textPrimary;
    final style = GoogleFonts.nunito(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      color: base,
      height: 1.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final animating = _c.isAnimating;
        final p = animating && t < 0.4 ? sin(pi * t / 0.4) : 0.0;
        return Stack(
          clipBehavior: Clip.none,
          fit: StackFit.passthrough,
          children: [
            Transform.scale(
              scale: 1 + 0.2 * p,
              alignment: AlignmentDirectional.centerStart,
              child: SizedBox(
                width: double.infinity,
                child: _OneLine(
                  _clock(widget.left),
                  style: style.copyWith(
                    color: Color.lerp(base, _bonusColor, p),
                  ),
                ),
              ),
            ),
            if (animating)
              PositionedDirectional(
                end: 0,
                top: 2 - 22 * Curves.easeOut.transform(t),
                child: Opacity(
                  opacity: t < 0.6 ? 1 : 1 - (t - 0.6) / 0.4,
                  child: Text(
                    l10n.timeBonus(widget.bonus.inSeconds),
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.3),
                    style: style.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: _bonusColor,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Zamana karşı süre çubuğu: geçen süre dolar, son 10 saniyede turuncu.
class _TimeBar extends StatelessWidget {
  const _TimeBar({required this.left, required this.started});

  final Duration left;
  final bool started;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = GameColors.of(context);
    final secs = _secondsLeft(left);
    final low = started && secs <= 10;
    final color = low ? colors.streak : colors.accent;
    // Ek süreyle 90 sn'yi aşabilir; o zaman çubuk boş kalır.
    final used = (1 - left.inMilliseconds / timedLimit.inMilliseconds).clamp(
      0.0,
      1.0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: used),
            duration: const Duration(milliseconds: 300),
            builder: (context, v, _) => LinearProgressIndicator(
              value: v,
              minHeight: 6,
              color: color,
              backgroundColor: colors.surfaceMuted,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          !started
              ? l10n.timeStartsHint
              : secs == 0
              ? l10n.timeUp
              : l10n.secondsLeft(secs),
          style: GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: low ? FontWeight.w800 : FontWeight.w600,
            color: low ? colors.streak : colors.textSecondary,
          ),
        ),
      ],
    );
  }
}
