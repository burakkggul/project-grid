import 'package:app/board/move_animation.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sprite durumunu tahtaya çevirir (duvarlar hariç).
Map<Pos, Cell> _cells(List<RestSprite> sprites) => {
  for (final s in sprites) s.pos: s.cell,
};

Map<Pos, Cell> _movable(Board b) => {
  for (final p in b.positions)
    if (isMovable(b.at(p))) p: b.at(p),
};

void main() {
  test('Her kural için animasyon sonrası sprite durumu tahtayla aynı', () {
    for (final rule in DailyRule.values) {
      for (var seed = 1; seed <= 40; seed++) {
        final ids = SpriteIds();
        var game = Game.start(buildPuzzle(seed * 7919, rule));
        var sprites = spritesFromBoard(game.board, ids);
        var i = 0;
        while (!game.isOver) {
          // Basit, tekrarlanabilir hamle dizisi.
          final dir = Direction.values[(i * 3 + seed) % 4];
          i++;
          final outcome = game.move(dir);
          if (!outcome.valid) continue;
          sprites = animateMove(sprites, outcome, ids).settle();
          game = outcome.game;
          expect(
            _cells(sprites),
            _movable(game.board),
            reason: '$rule seed=$seed hamle=$i',
          );
          expect(
            sprites.map((s) => s.id).toSet().length,
            sprites.length,
            reason: 'Sprite kimlikleri tekil olmalı',
          );
        }
      }
    }
  });

  test('Birleşme: iki kaynak kaybolur, sonuç pop ile belirir', () {
    final game = Game.fromBoard(Board.parse('2 2 _ / _ _ _ / _ _ _'), seed: 1);
    final ids = SpriteIds();
    final rest = spritesFromBoard(game.board, ids);
    final anim = animateMove(rest, game.move(Direction.left), ids);

    final sources = anim.sprites.where((s) => s.removeAt != null).toList();
    expect(sources, hasLength(2));
    expect(sources.every((s) => s.to == (row: 0, col: 0)), isTrue);

    final result = anim.sprites.singleWhere(
      (s) => s.effect == SpriteEffect.pop,
    );
    expect(result.cell, const Tile(4));
    expect(result.appearAt, anim.timing.slide);
  });

  test('Taş hasarı: canı düşer, kırılınca kaybolur', () {
    final game = Game.fromBoard(Board.parse('2 2 S1 / _ _ S / _ _ _'), seed: 1);
    final ids = SpriteIds();
    final rest = spritesFromBoard(game.board, ids);
    final outcome = game.move(Direction.left);
    final anim = animateMove(rest, outcome, ids);

    expect(
      anim.sprites.where((s) => s.effect == SpriteEffect.fadeOut),
      hasLength(outcome.stoneHits.where((h) => h.broken).length),
    );
    expect(_cells(anim.settle()), _movable(outcome.game.board));
  });
}
