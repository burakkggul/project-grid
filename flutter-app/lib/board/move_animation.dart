/// Bir hamlenin animasyon planı. Flutter'a bağlı değil, bu yüzden birim
/// testiyle doğrulanabilir.
///
/// Tahtadaki her hareketli öğe (kare, joker, taş) kimliği olan bir "sprite"
/// ile çizilir. `core`'un [MoveOutcome] içinde verdiği kayma, birleşme, taş
/// hasarı ve yeni kare bilgisinden, her sprite'ın nereden nereye gideceği ve
/// ne zaman belirip kaybolacağı çıkarılır.
library;

import 'package:core/core.dart';

/// Hareketsiz durumdaki bir öğe.
class RestSprite {
  const RestSprite(this.id, this.cell, this.pos);

  final int id;
  final Cell cell;
  final Pos pos;
}

/// Süreler (ms). GDD 04 §2.3.
class MoveTiming {
  const MoveTiming({
    this.slide = 100,
    this.pop = 120,
    this.spawnDelay = 40,
    this.spawn = 120,
    this.stoneBreak = 150,
  });

  /// "Hareketi azalt" açıkken: kayma kısa, pop yok.
  const MoveTiming.reduced()
    : slide = 60,
      pop = 0,
      spawnDelay = 0,
      spawn = 60,
      stoneBreak = 60;

  final double slide;
  final double pop;
  final double spawnDelay;
  final double spawn;
  final double stoneBreak;

  double get total => [
    slide + pop,
    slide + spawnDelay + spawn,
    slide + stoneBreak,
  ].reduce((a, b) => a > b ? a : b);
}

enum SpriteEffect {
  none,

  /// Belirdiği anda büyüyüp küçülür (birleşim karesi).
  pop,

  /// 0'dan tam boyuta büyüyerek belirir (yeni kare).
  spawnIn,

  /// Küçülerek kaybolur (kırılan taş).
  fadeOut,
}

/// Bir sprite'ın hamle boyunca davranışı.
class SpriteAnim {
  const SpriteAnim({
    required this.id,
    required this.cell,
    required this.from,
    required this.to,
    this.cellAfter,
    this.appearAt,
    this.removeAt,
    this.effect = SpriteEffect.none,
  });

  final int id;

  /// Kayma bitene kadar gösterilen içerik.
  final Cell cell;

  /// Kayma bittikten sonraki içerik (ör. canı azalan taş). `null`: değişmez.
  final Cell? cellAfter;
  final Pos from;
  final Pos to;

  /// Bu andan önce görünmez. `null`: baştan görünür.
  final double? appearAt;

  /// Bu anda kaldırılır ([SpriteEffect.fadeOut] ise kaybolmaya başlar).
  /// `null`: hamleden sonra tahtada kalır.
  final double? removeAt;
  final SpriteEffect effect;

  bool get survives => removeAt == null;

  SpriteAnim copyWith({
    Cell? cellAfter,
    double? removeAt,
    SpriteEffect? effect,
  }) => SpriteAnim(
    id: id,
    cell: cell,
    from: from,
    to: to,
    cellAfter: cellAfter ?? this.cellAfter,
    appearAt: appearAt,
    removeAt: removeAt ?? this.removeAt,
    effect: effect ?? this.effect,
  );
}

class MoveAnimation {
  const MoveAnimation(this.sprites, this.timing);

  /// Çizim sırasına göre: önce sabit ve kayanlar, sonra birleşmeye gidenler,
  /// sonra birleşim kareleri ve en son yeni kare.
  final List<SpriteAnim> sprites;
  final MoveTiming timing;

  /// Animasyon bittiğinde tahtada kalanlar.
  List<RestSprite> settle() => [
    for (final s in sprites)
      if (s.survives) RestSprite(s.id, s.cellAfter ?? s.cell, s.to),
  ];
}

/// Sprite kimliği üretir.
class SpriteIds {
  int _next = 0;
  int next() => _next++;
}

/// Tahtadaki hareketli öğelerden sprite listesi kurar (animasyonsuz).
List<RestSprite> spritesFromBoard(Board board, SpriteIds ids) => [
  for (final p in board.positions)
    if (isMovable(board.at(p))) RestSprite(ids.next(), board.at(p), p),
];

/// [rest] sprite'larının [outcome] hamlesindeki animasyon planı.
MoveAnimation animateMove(
  List<RestSprite> rest,
  MoveOutcome outcome,
  SpriteIds ids, {
  MoveTiming timing = const MoveTiming(),
}) {
  final byPos = {for (final s in rest) s.pos: s};
  final used = <int>{};

  final moving = <SpriteAnim>[];
  final mergeSources = <SpriteAnim>[];
  final mergeResults = <SpriteAnim>[];

  for (final step in outcome.steps) {
    final s = byPos[step.from]!;
    used.add(s.id);
    moving.add(SpriteAnim(id: s.id, cell: s.cell, from: s.pos, to: step.to));
  }

  for (final m in outcome.merges) {
    for (final from in [m.first, m.second]) {
      final s = byPos[from]!;
      used.add(s.id);
      mergeSources.add(
        SpriteAnim(
          id: s.id,
          cell: s.cell,
          from: from,
          to: m.at,
          removeAt: timing.slide,
        ),
      );
    }
    mergeResults.add(
      SpriteAnim(
        id: ids.next(),
        cell: m.result,
        from: m.at,
        to: m.at,
        appearAt: timing.slide,
        effect: SpriteEffect.pop,
      ),
    );
  }

  final still = [
    for (final s in rest)
      if (!used.contains(s.id))
        SpriteAnim(id: s.id, cell: s.cell, from: s.pos, to: s.pos),
  ];

  final base = [...still, ...moving];

  // Taş hasarı kaymadan sonraki konumlarda hesaplanır.
  for (final hit in outcome.stoneHits) {
    final i = base.indexWhere((a) => a.to == hit.at && a.cell is Stone);
    final stone = base[i].cell as Stone;
    base[i] = hit.broken
        ? base[i].copyWith(removeAt: timing.slide, effect: SpriteEffect.fadeOut)
        : base[i].copyWith(cellAfter: Stone(stone.hp - 1));
  }

  final spawn = outcome.spawn;
  return MoveAnimation([
    ...base,
    ...mergeSources,
    ...mergeResults,
    if (spawn != null)
      SpriteAnim(
        id: ids.next(),
        cell: spawn.cell,
        from: spawn.at,
        to: spawn.at,
        appearAt: timing.slide + timing.spawnDelay,
        effect: SpriteEffect.spawnIn,
      ),
  ], timing);
}
