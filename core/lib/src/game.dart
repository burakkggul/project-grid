/// Oyun durumu ve hamle akışı (GDD 01 §3 adım 7, §5–7, §9).
library;

import 'board.dart';
import 'cell.dart';
import 'puzzle.dart';
import 'rng.dart';
import 'slide.dart';

/// Taş kırma bonusu (GDD 01 §6, `v0`).
const int stoneBreakBonus = 32;

/// Bir taşın bu hamlede aldığı hasar.
class StoneHit {
  const StoneHit(this.at, {required this.broken});

  final Pos at;

  /// Taş kırılıp tahtadan kalktıysa `true`.
  final bool broken;
}

/// Yeni üretilen kare.
class Spawn {
  const Spawn(this.index, this.at, this.cell);

  /// Üretim sırası `j` (GDD 01 §7.2).
  final int index;
  final Pos at;
  final Cell cell;
}

/// [Game.move] sonucu. Arayüz animasyonları, ses ve titreşim için ihtiyaç
/// duyduğu her şeyi buradan okur.
class MoveOutcome {
  const MoveOutcome.invalid(this.game, this.direction)
      : valid = false,
        steps = const [],
        merges = const [],
        mergeScore = 0,
        stoneHits = const [],
        stoneBonus = 0,
        spawn = null;

  const MoveOutcome._valid(
    this.game,
    this.direction, {
    required this.steps,
    required this.merges,
    required this.mergeScore,
    required this.stoneHits,
    required this.stoneBonus,
    required this.spawn,
  }) : valid = true;

  /// Hamleden sonraki durum. Geçersiz hamlede önceki durumun aynısıdır.
  final Game game;
  final Direction direction;
  final bool valid;
  final List<SlideStep> steps;
  final List<Merge> merges;

  /// Birleşmelerden gelen, kombo çarpanı uygulanmış puan.
  final int mergeScore;
  final List<StoneHit> stoneHits;

  /// Kırılan taşlardan gelen puan (kombo çarpanına girmez).
  final int stoneBonus;
  final Spawn? spawn;

  int get moveScore => mergeScore + stoneBonus;

  /// Hamledeki birleşme sayısı `k`.
  int get combo => merges.length;
}

/// Bir oyunun anlık durumu. Değiştirilemez: [move] yeni bir [Game] döner.
class Game {
  const Game._({
    required this.board,
    required this.moveBudget,
    required this.rules,
    required int qState,
    required int pState,
    required this.spawnIndex,
    required this.score,
    required this.movesUsed,
    required this.stonesBroken,
    required this.isOver,
  })  : _qState = qState,
        _pState = pState;

  /// Bulmaca tanımından oyunu başlatır (GDD 01 §7.4).
  factory Game.start(Puzzle puzzle) {
    final board = Board.empty(puzzle.size).withCells({
      for (final p in puzzle.walls) p: wall,
      for (final p in puzzle.stones) p: const Stone(),
    });
    var game = Game.fromBoard(
      board,
      seed: puzzle.seed,
      moveBudget: puzzle.moveBudget,
      rules: puzzle.rules,
    );
    for (var i = 0; i < 2; i++) {
      game = game._spawn().game;
    }
    return game._checkOver();
  }

  /// Hazır bir tahtayla, başlangıç üretimi yapmadan oyun kurar.
  /// Testler ve tutorial tahtaları içindir.
  factory Game.fromBoard(
    Board board, {
    required int seed,
    int moveBudget = 60,
    Set<Rule> rules = const {},
  }) =>
      Game._(
        board: board,
        moveBudget: moveBudget,
        rules: rules,
        qState: seed & 0xFFFFFFFF,
        pState: (seed ^ positionStreamSalt) & 0xFFFFFFFF,
        spawnIndex: 0,
        score: 0,
        movesUsed: 0,
        stonesBroken: 0,
        isOver: false,
      );

  final Board board;
  final int moveBudget;
  final Set<Rule> rules;
  final int _qState;
  final int _pState;

  /// Sıradaki üretimin sırası `j`.
  final int spawnIndex;
  final int score;
  final int movesUsed;
  final int stonesBroken;
  final bool isOver;

  int get movesLeft => moveBudget - movesUsed;
  int get maxTile => board.maxTile;

  /// Sıradaki üretimde gelecek kare (önizleme, GDD 01 §7.2).
  Cell get nextCell =>
      spawnContent(spawnIndex, Mulberry32(_qState).next(), rules);

  /// [dir] yönünde geçerli hamle var mı?
  bool canMove(Direction dir) => !isOver && slide(board, dir).changed;

  MoveOutcome move(Direction dir) {
    if (isOver) return MoveOutcome.invalid(this, dir);
    final slid = slide(board, dir);
    if (!slid.changed) return MoveOutcome.invalid(this, dir);

    // Skor (§5).
    final k = slid.merges.length;
    final sum = slid.merges.fold(0, (s, m) => s + m.points);
    final mergeScore = sum * (k + 1) ~/ 2;

    // Taş hasarı (§6).
    final damage = _stoneDamage(slid.board, slid.merges);

    final afterMove = _copy(
      board: damage.board,
      score: score + mergeScore + damage.bonus,
      movesUsed: movesUsed + 1,
      stonesBroken: stonesBroken + damage.broken,
    );

    // Yeni kare (§7) ve oyun sonu (§9).
    final spawned = afterMove._spawn();
    return MoveOutcome._valid(
      spawned.game._checkOver(),
      dir,
      steps: slid.steps,
      merges: slid.merges,
      mergeScore: mergeScore,
      stoneHits: damage.hits,
      stoneBonus: damage.bonus,
      spawn: spawned.spawn,
    );
  }

  ({Board board, List<StoneHit> hits, int bonus, int broken}) _stoneDamage(
    Board board,
    List<Merge> merges,
  ) {
    // Set: bir taş birden çok birleşmeye komşu olsa da tek can kaybeder.
    final hit = <Pos>{};
    for (final m in merges) {
      for (final p in _neighbors(m.at)) {
        if (board.contains(p) && board.at(p) is Stone) hit.add(p);
      }
    }
    final changes = <Pos, Cell>{};
    final hits = <StoneHit>[];
    var broken = 0;
    for (final p in board.positions.where(hit.contains)) {
      final hp = (board.at(p) as Stone).hp - 1;
      changes[p] = hp <= 0 ? empty : Stone(hp);
      hits.add(StoneHit(p, broken: hp <= 0));
      if (hp <= 0) broken++;
    }
    return (
      board: board.withCells(changes),
      hits: hits,
      bonus: broken * stoneBreakBonus,
      broken: broken,
    );
  }

  ({Game game, Spawn spawn}) _spawn() {
    final q = Mulberry32(_qState);
    final p = Mulberry32(_pState);
    final cell = spawnContent(spawnIndex, q.next(), rules);
    final free = board.emptyCells;
    if (free.isEmpty) {
      throw StateError('Üretim için boş hücre yok (j=$spawnIndex)');
    }
    final at = free[p.next() % free.length];
    return (
      game: _copy(
        board: board.withCell(at, cell),
        qState: q.state,
        pState: p.state,
        spawnIndex: spawnIndex + 1,
      ),
      spawn: Spawn(spawnIndex, at, cell),
    );
  }

  Game _checkOver() {
    final over = movesUsed >= moveBudget ||
        !Direction.values.any((d) => slide(board, d).changed);
    return over ? _copy(isOver: true) : this;
  }

  Game _copy({
    Board? board,
    int? qState,
    int? pState,
    int? spawnIndex,
    int? score,
    int? movesUsed,
    int? stonesBroken,
    bool? isOver,
  }) =>
      Game._(
        board: board ?? this.board,
        moveBudget: moveBudget,
        rules: rules,
        qState: qState ?? _qState,
        pState: pState ?? _pState,
        spawnIndex: spawnIndex ?? this.spawnIndex,
        score: score ?? this.score,
        movesUsed: movesUsed ?? this.movesUsed,
        stonesBroken: stonesBroken ?? this.stonesBroken,
        isOver: isOver ?? this.isOver,
      );
}

Iterable<Pos> _neighbors(Pos p) => [
      (row: p.row - 1, col: p.col),
      (row: p.row + 1, col: p.col),
      (row: p.row, col: p.col - 1),
      (row: p.row, col: p.col + 1),
    ];

/// `j`'inci üretimin içeriği (GDD 01 §7.2). [u], o üretim için çekilmiş
/// `Q.next()` değeridir; özel yuvada da çekilir ki akış kaymasın.
///
/// Özel yuvalar çakışırsa öncelik: Taş > Joker > Çarpan (GDD 01 §8).
Cell spawnContent(int j, int u, Set<Rule> rules) {
  if (rules.contains(Rule.stones) && j % 15 == 14) return const Stone();
  if (rules.contains(Rule.joker) && j % 12 == 11) return joker;
  final value = u % 100 < 10 ? 4 : 2;
  final marked = rules.contains(Rule.multiplier) && j % 8 == 7;
  return Tile(value, marked: marked);
}
