import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../practice/practice_controller.dart';
import '../theme/game_colors.dart';
import 'cell_view.dart';
import 'move_animation.dart';

/// Oynanabilir tahta: jestler, girdi tamponu ve hamle animasyonları.
///
/// Kurallar `core` içinde. Bu widget yalnızca [PracticeController.move]
/// çağırır ve dönen [MoveOutcome]'u canlandırır.
class BoardView extends StatefulWidget {
  const BoardView({super.key, required this.controller, this.onMove});

  final PracticeController controller;

  /// Geçerli ya da geçersiz her hamleden sonra (titreşim vb. için).
  final void Function(MoveOutcome outcome)? onMove;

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
    if (_anim != null) {
      _queued ??= dir;
      _onMoveTick();
      return;
    }
    _apply(dir);
  }

  void _apply(Direction dir) {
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
    if (_popupData != null) _popup.forward(from: 0);
    _move
      ..duration = Duration(milliseconds: timing.total.round())
      ..forward(from: 0);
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
                animation: _shake,
                builder: (context, child) {
                  final v = _shake.value;
                  final dx = _shake.isAnimating
                      ? sin(v * pi * 4) * 4 * (1 - v)
                      : 0.0;
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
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
                            animation: _popup,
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
    if (data == null || !_popup.isAnimating) return const SizedBox.shrink();
    final ms = _popup.value * 600;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final children = <Widget>[];

    // Kombo varsa puan rozetin içinde yazar (Figma: "Kombo ×1,5 +18").
    if (ms <= 500 && data.combo < 2) {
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
                color: data.golden
                    ? const Color(0xFFE0A100)
                    : colors.textPrimary,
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
      final grow = 1 + 0.06 * (data.combo - 2).clamp(0, 3);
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
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${l10n.combo(multiplier)}  +$points',
                  // Tahtanın üstündeki dar boşluğa sığmalı (GDD 03 §6).
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.3),
                  maxLines: 1,
                  softWrap: false,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: colors.onAccent,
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
}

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
