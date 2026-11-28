import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

import 'score_records.dart';

/// Skorun nereden geldiği (oyun sonu dökümü). Toplamı her zaman
/// [Game.score]'a eşittir.
class ScoreBreakdown {
  const ScoreBreakdown({
    this.merges = 0,
    this.marks = 0,
    this.combo = 0,
    this.stones = 0,
  });

  /// Birleşim karelerinin değerleri.
  final int merges;

  /// ×2 işaretlerinin eklediği.
  final int marks;

  /// Kombo çarpanının eklediği.
  final int combo;

  /// Kırılan taşlar.
  final int stones;

  int get total => merges + marks + combo + stones;

  ScoreBreakdown add(MoveOutcome o) {
    final values = o.merges.fold(0, (s, m) => s + m.result.value);
    final raw = o.merges.fold(0, (s, m) => s + m.points);
    return ScoreBreakdown(
      merges: merges + values,
      marks: marks + raw - values,
      combo: combo + o.mergeScore - raw,
      stones: stones + o.stoneBonus,
    );
  }
}

/// Pratik modunun durumu: rastgele seed, seçilen günün kuralı, geri alma,
/// kural başına rekor.
///
/// Oyun kuralları tamamen `core` içinde. Bu sınıf yalnızca hangi oyunun
/// oynandığını ve geçmişini tutar.
class PracticeController extends ChangeNotifier {
  PracticeController({
    Random? random,
    DailyRule rule = DailyRule.classic,
    ScoreRecords? records,
  }) : _random = random ?? Random(),
       _records = records ?? MemoryScoreRecords() {
    _start(rule);
  }

  final Random _random;
  final ScoreRecords _records;
  final List<({Game game, ScoreBreakdown breakdown})> _history = [];

  late DailyRule _rule;
  late int _seed;
  late Game _game;
  late ScoreBreakdown _breakdown;
  late int _bestBefore;
  int _generation = 0;

  DailyRule get rule => _rule;
  int get seed => _seed;
  Game get game => _game;
  ScoreBreakdown get breakdown => _breakdown;
  bool get canUndo => _history.isNotEmpty;

  /// Bu oyun başlamadan önceki rekor (bu kural için). 0: henüz rekor yok.
  int get bestBefore => _bestBefore;

  /// Bu oyun önceki rekoru geçti mi? İlk oyunda rekor olmadığı için `false`.
  bool get isNewRecord => _bestBefore > 0 && _game.score > _bestBefore;

  /// Tahta hamle dışında bir yolla (yeni oyun, geri alma) değiştiğinde artar.
  /// Tahta görünümü bunu görünce animasyonsuz yeniden kurulur.
  int get generation => _generation;

  void newGame([DailyRule? rule]) {
    _start(rule ?? _rule);
    notifyListeners();
  }

  /// Hamleyi uygular. Geçersiz hamlede durum değişmez.
  MoveOutcome move(Direction direction) {
    final outcome = _game.move(direction);
    if (outcome.valid) {
      _history.add((game: _game, breakdown: _breakdown));
      _game = outcome.game;
      _breakdown = _breakdown.add(outcome);
      if (_game.isOver) _records.submit(_rule, _game.score);
      notifyListeners();
    }
    return outcome;
  }

  void undo() {
    if (_history.isEmpty) return;
    final last = _history.removeLast();
    _game = last.game;
    _breakdown = last.breakdown;
    _generation++;
    notifyListeners();
  }

  void _start(DailyRule rule) {
    _rule = rule;
    // uint32 seed. `1 << 32` web'de taşabileceği için sabit yazıldı.
    _seed = _random.nextInt(0x100000000);
    _game = Game.start(buildPuzzle(_seed, rule));
    _breakdown = const ScoreBreakdown();
    _bestBefore = _records.best(rule);
    _history.clear();
    _generation++;
  }
}
