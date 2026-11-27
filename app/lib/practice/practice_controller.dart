import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

/// Pratik modunun durumu: rastgele seed, seçilen günün kuralı, geri alma.
///
/// Oyun kuralları tamamen `core` içinde. Bu sınıf yalnızca hangi oyunun
/// oynandığını ve geçmişini tutar.
class PracticeController extends ChangeNotifier {
  PracticeController({Random? random, DailyRule rule = DailyRule.classic})
    : _random = random ?? Random() {
    _start(rule);
  }

  final Random _random;
  final List<Game> _history = [];

  late DailyRule _rule;
  late int _seed;
  late Game _game;
  int _generation = 0;

  DailyRule get rule => _rule;
  int get seed => _seed;
  Game get game => _game;
  bool get canUndo => _history.isNotEmpty;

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
      _history.add(_game);
      _game = outcome.game;
      notifyListeners();
    }
    return outcome;
  }

  void undo() {
    if (_history.isEmpty) return;
    _game = _history.removeLast();
    _generation++;
    notifyListeners();
  }

  void _start(DailyRule rule) {
    _rule = rule;
    // uint32 seed. `1 << 32` web'de taşabileceği için sabit yazıldı.
    _seed = _random.nextInt(0x100000000);
    _game = Game.start(buildPuzzle(_seed, rule));
    _history.clear();
    _generation++;
  }
}
