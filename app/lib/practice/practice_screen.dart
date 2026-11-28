import 'dart:math';

import 'package:core/core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../board/board_view.dart';
import '../board/cell_view.dart';
import '../feedback/haptics.dart';
import '../l10n/app_localizations.dart';
import '../theme/game_colors.dart';
import 'practice_controller.dart';
import 'score_records.dart';

/// Pratik modu: rastgele seed, istenen günün kuralı, geri alma serbest.
/// Yerleşim Figma "Game" ekranını izler (başlık, istatistik kartları,
/// hamle çubuğu, kural kartı, tahta).
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key, this.controller, this.records});

  /// Testlerde sabit seed'li bir denetleyici vermek için.
  final PracticeController? controller;

  /// [controller] verilmediğinde yeni denetleyicinin rekor deposu.
  final ScoreRecords? records;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  late final PracticeController _c =
      widget.controller ?? PracticeController(records: widget.records);

  @override
  void dispose() {
    if (widget.controller == null) _c.dispose();
    super.dispose();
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
            child: Padding(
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
                              _Header(
                                title:
                                    '${l10n.practiceTitle} · '
                                    '${ruleName(l10n, _c.rule)}',
                                subtitle: compact
                                    ? null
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
                              _Stats(game: _c.game, record: _c.isNewRecord),
                              SizedBox(height: compact ? 10 : 14),
                              _MovesBar(game: _c.game),
                              // Kompakt düzende kural adı zaten başlıkta;
                              // kart yalnızca karışık günde (etkin kurallar
                              // için) kalır. Menü ⓘ düğmesiyle açılır.
                              if (!compact || _c.rule == DailyRule.mixed) ...[
                                SizedBox(height: compact ? 10 : 14),
                                _RuleCard(
                                  rule: _c.rule,
                                  game: _c.game,
                                  compact: compact,
                                  onTap: () => _showRules(context),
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
                            BoardView(controller: _c, onMove: Haptics.onMove),
                            if (_c.game.isOver)
                              Positioned.fill(child: _GameOver(controller: _c)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      _Footer(
                        hint: compact ? null : l10n.swipeHint,
                        undoLabel: l10n.undo,
                        onUndo: _c.canUndo ? _c.undo : null,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showRules(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final picked = await showModalBottomSheet<DailyRule>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                l10n.chooseRule,
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final r in DailyRule.values)
              ListTile(
                selected: r == _c.rule,
                // Karışık günün kuralları seed'e bağlı; listede genel simge.
                leading: _RuleIcons(
                  rules: r == DailyRule.mixed
                      ? const {}
                      : buildPuzzle(0, r).rules,
                  rule: r,
                  size: 32,
                ),
                title: Text(ruleName(l10n, r)),
                subtitle: Text(ruleInfo(l10n, r)),
                onTap: () => Navigator.pop(context, r),
              ),
          ],
        ),
      ),
    );
    if (picked != null) _c.newGame(picked);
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

String ruleInfo(AppLocalizations l10n, DailyRule rule) => switch (rule) {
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
  const _Stats({required this.game, required this.record});

  final Game game;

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
                score: game.score,
                number: number,
                // Rekor geçilince skor rekor renginde (GDD 03 §2 seri rengi).
                style: record ? value.copyWith(color: colors.streak) : value,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: card(
              l10n.moves,
              _OneLine('${game.movesUsed}/${game.moveBudget}', style: value),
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

/// Skor değeri: artınca sayarak yükselir, kısa bir "pulse" atar ve sağında
/// kazanılan puan ("+72") yükselip kaybolur (GDD 04 §2.3). Azalınca (geri
/// alma, yeni oyun) animasyonsuz değişir.
class _ScoreValue extends StatefulWidget {
  const _ScoreValue({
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
      // Büyük kazanç daha belirgin atar (64 puanda tam güç).
      final power = (_delta / 64).clamp(0.3, 1.0);
      final pulse = animating && t < 0.4
          ? 1 + 0.1 * power * sin(pi * t / 0.4)
          : 1.0;
      final value = SizedBox(
        width: double.infinity,
        child: _OneLine(widget.number.format(_shown), style: widget.style),
      );
      // Kart genişliğine yayılır ki "+72" sayının değil kartın sağında dursun.
      return Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          Transform.scale(
            scale: pulse,
            alignment: AlignmentDirectional.centerStart,
            child: value,
          ),
          if (animating && _delta > 0)
            PositionedDirectional(
              end: 0,
              top: 4 - 22 * Curves.easeOut.transform(t),
              child: Opacity(
                opacity: t < 0.6 ? 1 : 1 - (t - 0.6) / 0.4,
                child: Text(
                  '+${widget.number.format(_delta)}',
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.3),
                  style: widget.style.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: GameColors.of(context).accent,
                  ),
                ),
              ),
            ),
        ],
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
    required this.rule,
    required this.game,
    required this.compact,
    required this.onTap,
  });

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
    String? info = compact ? null : ruleInfo(l10n, rule);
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
          _RuleIcons(rules: game.rules, rule: rule, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: _OneLine(
              info ?? ruleName(l10n, rule),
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
      body = _fullBody(l10n, colors, info);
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

  Widget _fullBody(AppLocalizations l10n, GameColors colors, String? info) =>
      Row(
        children: [
          _RuleIcons(rules: game.rules, rule: rule, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.ruleTitle(ruleName(l10n, rule)),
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
  final String undoLabel;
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
    final reason = game.movesLeft <= 0 ? l10n.outOfMoves : l10n.noMovesLeft;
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
          _LipButton(
            label: l10n.undo,
            outlined: true,
            onPressed: controller.undo,
          ),
          const SizedBox(width: 12),
          _LipButton(
            label: l10n.newGame,
            onPressed: () => controller.newGame(),
          ),
        ],
      ),
    ],
  );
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
