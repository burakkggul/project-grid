import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../feedback/haptics.dart';
import '../l10n/app_localizations.dart';
import '../practice/practice_controller.dart';
import '../practice/score_flight.dart';
import '../theme/game_colors.dart';
import 'cell_view.dart';
import 'move_animation.dart';

/// Oynanabilir tahta: jestler, girdi tamponu ve hamle animasyonları.
///
/// Kurallar `core` içinde. Bu widget yalnızca [PracticeController.move]
/// çağırır ve dönen [MoveOutcome]'u canlandırır.
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.controller,
    this.onMove,
    this.onPoints,
  });

  final PracticeController controller;

  /// Geçerli ya da geçersiz her hamleden sonra (titreşim vb. için).
  final void Function(MoveOutcome outcome)? onMove;

  /// Verilirse kazanılan puan tahtada yazılmaz, bu geri çağrıyla dışarıya
  /// (skor kartına uçmak üzere) verilir. Hareket azaltıldığında çağrılmaz.
  final void Function(ScoreFlight flight)? onPoints;

  @override
  State<BoardView> createState() => _BoardViewState();
}

/// Kaydırmanın hamle sayılması için en kısa mesafe (GDD 03 §3).
const double _minSwipe = 24;

/// Baskın eksen bu oranda baskın değilse jest "çapraz" sayılır.
const double _dominance = 1.3;

class _BoardViewState extends State<BoardView> with TickerProviderStateMixin {
  final _ids = SpriteIds();
  late List<RestSprite> _rest;
  late int _generation;
  MoveAnimation? _anim;

  /// Animasyon sırasında gelen tek hamle (GDD 03 §3 girdi tamponu).
  Direction? _queued;

  late final AnimationController _move = AnimationController(vsync: this)
    ..addListener(_onMoveTick)
    ..addStatusListener(_onMoveStatus);
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 80),
  );
  late final AnimationController _popup = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  _Popup? _popupData;

  /// Büyük kombo (k ≥ 3) ya da rekor anında tahtanın kısa "zıplaması".
  late final AnimationController _bump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );

  /// "Yeni rekor!" rozeti. Kombo rozeti varsa onun ardından gelir.
  late final AnimationController _record = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  Duration _recordDelay = Duration.zero;

  Offset _drag = Offset.zero;
  bool _dragUsed = false;

  final _focus = FocusNode();

  PracticeController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _resetSprites();
    _c.addListener(_onController);
  }

  @override
  void didUpdateWidget(BoardView old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onController);
      widget.controller.addListener(_onController);
      _resetSprites();
    }
  }

  @override
  void dispose() {
    _c.removeListener(_onController);
    _move.dispose();
    _shake.dispose();
    _popup.dispose();
    _bump.dispose();
    _record.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _resetSprites() {
    _generation = _c.generation;
    _anim = null;
    _queued = null;
    _move.stop();
    _rest = spritesFromBoard(_c.game.board, _ids);
  }

  /// Yeni oyun ya da geri alma: animasyonsuz yeniden kur.
  void _onController() {
    if (_c.generation != _generation) setState(_resetSprites);
  }

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  void _input(Direction dir) {
    if (_c.isOver) return; // Süre doldu ya da oyun bitti.
    if (_anim != null) {
      _queued ??= dir;
      _onMoveTick();
      return;
    }
    _apply(dir);
  }

  void _apply(Direction dir) {
    final wasRecord = _c.isNewRecord;
    final outcome = _c.move(dir);
    widget.onMove?.call(outcome);
    if (!outcome.valid) {
      if (!_reduceMotion) _shake.forward(from: 0);
      return;
    }
    final timing = _reduceMotion
        ? const MoveTiming.reduced()
        : const MoveTiming();
    setState(() {
      _anim = animateMove(_rest, outcome, _ids, timing: timing);
      _popupData = _Popup.from(outcome);
    });
    if (_popupData case final data?) {
      _popup.forward(from: 0);
      _launchPoints(data);
    }
    final record = !wasRecord && _c.isNewRecord;
    if (!_reduceMotion && (outcome.combo >= 3 || record)) {
      _bump.forward(from: 0);
    }
    if (record) _showRecord(afterCombo: outcome.combo >= 2);
    _move
      ..duration = Duration(milliseconds: timing.total.round())
      ..forward(from: 0);
  }

  /// Puanı birleşmenin (komboda rozetin) yerinden skor kartına uçurur.
  void _launchPoints(_Popup data) {
    final onPoints = widget.onPoints;
    final box = context.findRenderObject() as RenderBox?;
    if (onPoints == null || box == null || _reduceMotion) return;
    final side = box.size.width;
    final n = _c.game.board.size;
    final gap = side * 0.025;
    final tile = (side - gap * (n + 1)) / n;
    final local = data.combo >= 2
        // Kombo rozeti: Alignment(0, -1.2) → tahtanın %10 üstü.
        ? Offset(side / 2, -0.1 * side)
        : Offset(
            gap + data.at.col * (tile + gap) + tile / 2,
            gap + data.at.row * (tile + gap) + tile * 0.3,
          );
    onPoints(
      ScoreFlight(
        points: data.points,
        from: box.localToGlobal(local),
        golden: data.golden,
        combo: data.combo,
      ),
    );
  }

  Future<void> _showRecord({required bool afterCombo}) async {
    _recordDelay = afterCombo && !_reduceMotion
        ? const Duration(milliseconds: 600)
        : Duration.zero;
    _record.value = 0;
    if (_recordDelay > Duration.zero) await Future.delayed(_recordDelay);
    if (!mounted) return;
    _record.forward(from: 0);
    Haptics.record();
  }

  /// Kayma bittiyse bekleyen hamleyi hemen oyna: efekt son karesine atlar
  /// (GDD 04 §2.1 ilke 2).
  void _onMoveTick() {
    final anim = _anim;
    if (anim == null || _queued == null) return;
    if (_move.value * anim.timing.total < anim.timing.slide) return;
    final next = _queued!;
    _queued = null;
    _settle();
    _apply(next);
  }

  void _onMoveStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _anim == null) return;
    setState(_settle);
    final next = _queued;
    _queued = null;
    if (next != null) _apply(next);
  }

  void _settle() {
    final anim = _anim;
    if (anim == null) return;
    _rest = anim.settle();
    _anim = null;
    _move.stop();
    assert(_matchesBoard(), 'Sprite durumu tahtayla uyuşmuyor');
  }

  bool _matchesBoard() {
    final board = _c.game.board;
    final byPos = {for (final s in _rest) s.pos: s.cell};
    return board.positions.every((p) {
      final cell = board.at(p);
      return isMovable(cell) ? byPos[p] == cell : !byPos.containsKey(p);
    });
  }

  // --- Girdi ---------------------------------------------------------------

  void _onPanStart(DragStartDetails _) {
    _drag = Offset.zero;
    _dragUsed = false;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_dragUsed) return;
    _drag += d.delta;
    if (_drag.distance < _minSwipe) return;
    final dx = _drag.dx.abs();
    final dy = _drag.dy.abs();
    final Direction dir;
    if (dx > dy * _dominance) {
      dir = _drag.dx > 0 ? Direction.right : Direction.left;
    } else if (dy > dx * _dominance) {
      dir = _drag.dy > 0 ? Direction.down : Direction.up;
    } else {
      return; // Kararsız: parmak biraz daha ilerlesin.
    }
    _dragUsed = true;
    _input(dir);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final dir = switch (e.logicalKey) {
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.keyW => Direction.up,
      LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.keyS => Direction.down,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA => Direction.left,
      LogicalKeyboardKey.arrowRight ||
      LogicalKeyboardKey.keyD => Direction.right,
      _ => null,
    };
    if (dir == null) return KeyEventResult.ignored;
    _input(dir);
    return KeyEventResult.handled;
  }

  // --- Çizim ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final colors = GameColors.of(context);
    final board = _c.game.board;
    final n = board.size;

    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: _onPanStart,
        onPanUpdate: _onPanUpdate,
        child: AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(
            builder: (context, box) {
              final side = box.maxWidth;
              final gap = side * 0.025;
              final tile = (side - gap * (n + 1)) / n;
              Offset at(Pos p) => Offset(
                gap + p.col * (tile + gap),
                gap + p.row * (tile + gap),
              );

              return AnimatedBuilder(
                animation: Listenable.merge([_shake, _bump]),
                builder: (context, child) {
                  final v = _shake.value;
                  final dx = _shake.isAnimating
                      ? sin(v * pi * 4) * 4 * (1 - v)
                      : 0.0;
                  final bump = _bump.isAnimating
                      ? 1 + 0.025 * sin(pi * _bump.value)
                      : 1.0;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: Transform.scale(scale: bump, child: child),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.board,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final p in board.positions)
                        Positioned(
                          left: at(p).dx,
                          top: at(p).dy,
                          width: tile,
                          height: tile,
                          child: board.at(p) is Wall
                              ? WallView(size: tile)
                              : DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: colors.cell,
                                    borderRadius: BorderRadius.circular(
                                      12 * tile / 72,
                                    ),
                                  ),
                                ),
                        ),
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _move,
                          builder: (context, _) => Stack(
                            clipBehavior: Clip.none,
                            children: _sprites(at, tile),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: Listenable.merge([_popup, _record]),
                            builder: (context, _) =>
                                _popupLayer(at, tile, colors),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _sprites(Offset Function(Pos) at, double tile) {
    final anim = _anim;
    if (anim == null) {
      return [
        for (final s in _rest)
          Positioned(
            key: ValueKey(s.id),
            left: at(s.pos).dx,
            top: at(s.pos).dy,
            child: CellView(cell: s.cell, size: tile),
          ),
      ];
    }

    final timing = anim.timing;
    final e = _move.value * timing.total;
    final slideT = Curves.easeOutCubic.transform(
      (e / timing.slide).clamp(0, 1),
    );
    final widgets = <Widget>[];

    for (final s in anim.sprites) {
      if (s.appearAt != null && e < s.appearAt!) continue;
      final removing = s.removeAt != null && e >= s.removeAt!;
      if (removing && s.effect != SpriteEffect.fadeOut) continue;

      var scale = 1.0;
      var opacity = 1.0;
      switch (s.effect) {
        case SpriteEffect.pop when timing.pop > 0:
          final p = ((e - s.appearAt!) / timing.pop).clamp(0.0, 1.0);
          scale = 1 + 0.12 * sin(pi * p);
        case SpriteEffect.spawnIn:
          final p = ((e - s.appearAt!) / timing.spawn).clamp(0.0, 1.0);
          scale = Curves.easeOutBack.transform(p);
          opacity = p;
        case SpriteEffect.fadeOut when removing:
          final p = ((e - s.removeAt!) / timing.stoneBreak).clamp(0.0, 1.0);
          if (p >= 1) continue;
          scale = 1 - 0.4 * p;
          opacity = 1 - p;
        default:
          break;
      }

      final pos = Offset.lerp(at(s.from), at(s.to), slideT)!;
      final cell = s.cellAfter != null && e >= timing.slide
          ? s.cellAfter!
          : s.cell;
      widgets.add(
        Positioned(
          key: ValueKey(s.id),
          left: pos.dx,
          top: pos.dy,
          child: Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Transform.scale(
              scale: scale,
              child: CellView(cell: cell, size: tile),
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  /// "+16" puan yazısı (500 ms) ve kombo rozeti (600 ms), GDD 04 §2.3.
  Widget _popupLayer(Offset Function(Pos) at, double tile, GameColors colors) {
    final data = _popupData;
    final l10n = AppLocalizations.of(context);
    final children = <Widget>[];
    if (_record.isAnimating) children.add(_recordBadge(l10n, colors));
    if (data == null || !_popup.isAnimating) {
      return Stack(clipBehavior: Clip.none, children: children);
    }
    final ms = _popup.value * 600;
    final locale = Localizations.localeOf(context).toString();

    // Kombo varsa puan rozetin içinde yazar (Figma: "Kombo ×1,5 +18").
    final flying = widget.onPoints != null && !_reduceMotion;
    if (ms <= 500 && data.combo < 2 && !flying) {
      final p = ms / 500;
      final origin = at(data.at);
      children.add(
        Positioned(
          left: origin.dx,
          top: origin.dy - tile * 0.55 * Curves.easeOut.transform(p),
          width: tile,
          child: Opacity(
            opacity: p < 0.6 ? 1 : (1 - (p - 0.6) / 0.4),
            child: Text(
              '+${NumberFormat.decimalPattern(locale).format(data.points)}',
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: GoogleFonts.nunito(
                fontSize: tile * 0.3,
                fontWeight: FontWeight.w900,
                color: data.golden ? _goldText : colors.textPrimary,
                shadows: [
                  Shadow(
                    color: colors.bg.withValues(alpha: 0.9),
                    blurRadius: 4,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (data.combo >= 2) {
      final p = ms / 600;
      // Kademeler: k=2 sade, k=3 turuncu, k≥4 altın ve parlak.
      final tier = (data.combo - 2).clamp(0, 2);
      final grow = 1 + 0.08 * (data.combo - 2).clamp(0, 3);
      final (Color bg, Color fg) = switch (tier) {
        0 => (colors.accent, colors.onAccent),
        1 => (colors.streak, Colors.white),
        _ => (_gold, TileColors.textDark),
      };
      final scale =
          (p < 0.15 ? Curves.easeOutBack.transform(p / 0.15) : 1.0) * grow;
      final multiplier = NumberFormat(
        '0.#',
        locale,
      ).format((data.combo + 1) / 2);
      final points = NumberFormat.decimalPattern(locale).format(data.points);
      children.add(
        Align(
          alignment: const Alignment(0, -1.2),
          child: Opacity(
            opacity: p < 0.75 ? 1 : (1 - (p - 0.75) / 0.25),
            child: Transform.scale(
              scale: scale,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    if (tier > 0)
                      BoxShadow(
                        color: bg.withValues(alpha: tier == 2 ? 0.7 : 0.4),
                        blurRadius: tier == 2 ? 18 : 10,
                      ),
                  ],
                ),
                child: Text(
                  flying
                      ? l10n.combo(multiplier)
                      : '${l10n.combo(multiplier)}  +$points',
                  // Tahtanın üstündeki dar boşluğa sığmalı (GDD 03 §6).
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.3),
                  maxLines: 1,
                  softWrap: false,
                  style: GoogleFonts.nunito(
                    fontSize: 15 + 1.5 * tier,
                    fontWeight: FontWeight.w900,
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }

  /// "Yeni rekor!" rozeti: tahtanın üstünde iner, kısa durur, kaybolur.
  Widget _recordBadge(AppLocalizations l10n, GameColors colors) {
    final p = _record.value;
    final scale = p < 0.2 ? Curves.easeOutBack.transform(p / 0.2) : 1.0;
    return Align(
      alignment: const Alignment(0, -1.2),
      child: Opacity(
        opacity: p < 0.8 ? 1 : 1 - (p - 0.8) / 0.2,
        child: Transform.scale(
          scale: scale,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: colors.streak,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: colors.streak.withValues(alpha: 0.5),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Text(
              '★ ${l10n.newRecord}',
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.3),
              maxLines: 1,
              softWrap: false,
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ×2 rozeti ve büyük kombo rengi.
const _gold = Color(0xFFFFC83D);
const _goldText = Color(0xFFE0A100);

class _Popup {
  const _Popup({
    required this.points,
    required this.at,
    required this.golden,
    required this.combo,
  });

  /// Aynı hamledeki bütün puanlar tek yazıda toplanır.
  static _Popup? from(MoveOutcome o) {
    if (o.moveScore == 0 || o.merges.isEmpty) return null;
    final best = o.merges.reduce(
      (a, b) => b.result.value > a.result.value ? b : a,
    );
    return _Popup(
      points: o.moveScore,
      at: best.at,
      golden: o.merges.any((m) => m.points > m.result.value),
      combo: o.combo,
    );
  }

  final int points;
  final Pos at;
  final bool golden;
  final int combo;
}
