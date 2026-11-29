/// Zorluk doğrulama botu (GDD 02 §2).
///
/// Bulmacayı farklı stratejilerle defalarca oynar; skorların medyanı o
/// bulmacanın zorluğunu ölçer. Oyun, hamleler bilindiğinde tamamen
/// deterministik olduğu için bot ileriye kesin bakabilir: yeni kareler de
/// seed'den gelir. Bu bir insanı değil, "makul bir oyuncuyu" taklit eder;
/// amaç aşırı kolay ya da tıkanan tahtaları elemek.
///
/// Rastgelelik Mulberry32'den: aynı bulmaca her makinede aynı sonucu verir.
library;

import 'package:core/core.dart';

/// Bir oyun stratejisi: tahtayı nasıl değerlendirdiği ve ne kadar ileri
/// baktığı.
class BotStrategy {
  const BotStrategy({
    required this.depth,
    required this.emptyWeight,
    required this.cornerWeight,
    required this.noise,
  });

  /// Kaç hamle ileri bakar (1 ya da 2).
  final int depth;

  /// Boş hücre başına değer (tahtayı açık tutma isteği).
  final double emptyWeight;

  /// En büyük kare köşedeyse eklenen değer, o karenin katı.
  final double cornerWeight;

  /// Rastgele hamle yapma olasılığı (dikkatsizlik).
  final double noise;

  /// [rng]'den çeşitli stratejiler.
  factory BotStrategy.random(Mulberry32 rng) => BotStrategy(
        depth: rng.next() % 2 == 0 ? 1 : 2,
        emptyWeight: _unit(rng) * 30,
        cornerWeight: _unit(rng),
        noise: 0.02 + _unit(rng) * 0.13,
      );
}

double _unit(Mulberry32 rng) => rng.next() / 0x100000000;

/// [puzzle]'ı [strategy] ile sonuna kadar oynar, son skoru döner.
int playBot(Puzzle puzzle, BotStrategy strategy, Mulberry32 rng) {
  var game = Game.start(puzzle);
  while (!game.isOver) {
    final options = [
      for (final d in Direction.values)
        if (game.canMove(d)) d,
    ];
    if (options.isEmpty) break;
    Direction pick;
    if (_unit(rng) < strategy.noise) {
      pick = options[rng.next() % options.length];
    } else {
      pick = options.first;
      var best = double.negativeInfinity;
      for (final d in options) {
        // Eşitlikte küçük bir rastgelelik: aynı strateji hep aynı yönü seçmez.
        final v = _search(game.move(d).game, strategy.depth - 1, strategy) +
            _unit(rng) * 0.01;
        if (v > best) {
          best = v;
          pick = d;
        }
      }
    }
    game = game.move(pick).game;
  }
  return game.score;
}

double _search(Game game, int depth, BotStrategy s) {
  if (depth <= 0 || game.isOver) return _evaluate(game, s);
  var best = double.negativeInfinity;
  for (final d in Direction.values) {
    final out = game.move(d);
    if (!out.valid) continue;
    final v = _search(out.game, depth - 1, s);
    if (v > best) best = v;
  }
  return best == double.negativeInfinity ? _evaluate(game, s) : best;
}

double _evaluate(Game game, BotStrategy s) {
  final board = game.board;
  final n = board.size - 1;
  final max = board.maxTile;
  var corner = 0.0;
  for (final Pos p in [
    (row: 0, col: 0),
    (row: 0, col: n),
    (row: n, col: 0),
    (row: n, col: n),
  ]) {
    final c = board.at(p);
    if (c is Tile && c.value == max) corner = max * s.cornerWeight;
  }
  return game.score + s.emptyWeight * board.emptyCells.length + corner;
}

/// Botun bir bulmacadaki sonuçları.
class BotRating {
  const BotRating(this.scores);

  /// Sıralı skorlar.
  final List<int> scores;

  int get median {
    final n = scores.length;
    return n.isOdd
        ? scores[n ~/ 2]
        : (scores[n ~/ 2 - 1] + scores[n ~/ 2]) ~/ 2;
  }
}

/// Bulmacayı [runs] farklı stratejiyle oynar. Stratejiler bulmacanın
/// seed'inden türetilir: aynı bulmaca hep aynı puanı alır.
BotRating rate(Puzzle puzzle, {int runs = 50}) {
  final rng = Mulberry32(puzzle.seed ^ 0x5BD1E995);
  final scores = [
    for (var i = 0; i < runs; i++)
      playBot(puzzle, BotStrategy.random(rng), rng),
  ]..sort();
  return BotRating(scores);
}
