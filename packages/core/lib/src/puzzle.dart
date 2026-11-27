/// Bulmaca tanımı (GDD 01 §1) ve günün kuralları (GDD 01 §8).
library;

import 'cell.dart';
import 'rng.dart';

/// Bu motorun çalıştırabildiği kural sürümleri.
const Set<int> supportedRulesetVersions = {1};
const int currentRulesetVersion = 1;

/// Bulmacada etkin olabilen özel kurallar.
enum Rule {
  walls,
  multiplier,
  stones,
  joker;

  static Rule fromName(String name) => Rule.values.firstWhere(
        (r) => r.name == name,
        orElse: () => throw FormatException('Bilinmeyen kural', name),
      );
}

/// Bir bulmacayı tam olarak belirleyen veri. Sunucu bunu JSON olarak saklar
/// ve istemciye gönderir.
class Puzzle {
  Puzzle({
    required this.seed,
    this.size = 4,
    this.moveBudget = 60,
    Set<Rule> rules = const {},
    List<Pos> walls = const [],
    List<Pos> stones = const [],
    this.rulesetVersion = currentRulesetVersion,
  })  : rules = Set.unmodifiable(rules),
        walls = List.unmodifiable(walls),
        stones = List.unmodifiable(stones) {
    if (seed < 0 || seed > 0xFFFFFFFF) {
      throw ArgumentError.value(seed, 'seed', 'uint32 olmalı');
    }
    if (size < 3 || size > 8) throw ArgumentError.value(size, 'size');
    if (moveBudget < 1) throw ArgumentError.value(moveBudget, 'moveBudget');
    final seen = <Pos>{};
    for (final p in [...walls, ...stones]) {
      if (p.row < 0 || p.row >= size || p.col < 0 || p.col >= size) {
        throw ArgumentError('Hücre tahtanın dışında: $p');
      }
      if (!seen.add(p)) throw ArgumentError('Aynı hücre iki kez verilmiş: $p');
    }
    if (!supportedRulesetVersions.contains(rulesetVersion)) {
      throw UnsupportedError('Desteklenmeyen rulesetVersion: $rulesetVersion');
    }
  }

  factory Puzzle.fromJson(Map<String, Object?> json) {
    List<Pos> cells(String key) {
      final list = (json[key] as List<Object?>?) ?? const [];
      return [
        for (final item in list)
          switch (item) {
            [final int r, final int c] => (row: r, col: c),
            _ =>
              throw FormatException('$key öğesi [satır, sütun] olmalı', item),
          },
      ];
    }

    return Puzzle(
      seed: json['seed'] as int,
      size: (json['size'] as int?) ?? 4,
      moveBudget: (json['moveBudget'] as int?) ?? 60,
      rules: {
        for (final name in (json['rules'] as List<Object?>?) ?? const [])
          Rule.fromName(name as String),
      },
      walls: cells('walls'),
      stones: cells('stones'),
      rulesetVersion: json['rulesetVersion'] as int,
    );
  }

  final int seed;
  final int size;
  final int moveBudget;
  final Set<Rule> rules;
  final List<Pos> walls;
  final List<Pos> stones;
  final int rulesetVersion;

  Map<String, Object?> toJson() => {
        'seed': seed,
        'size': size,
        'moveBudget': moveBudget,
        'rules': [
          for (final r in Rule.values)
            if (rules.contains(r)) r.name
        ],
        'walls': [
          for (final p in walls) [p.row, p.col]
        ],
        'stones': [
          for (final p in stones) [p.row, p.col]
        ],
        'rulesetVersion': rulesetVersion,
      };
}

/// Haftanın günlerine göre günün kuralı (GDD 01 §8, UTC günü).
enum DailyRule {
  classic(size: 4, moveBudget: 60),
  walls(size: 4, moveBudget: 60),
  multiplier(size: 4, moveBudget: 60),
  stones(size: 4, moveBudget: 60),
  joker(size: 4, moveBudget: 60),
  bigBoard(size: 5, moveBudget: 90),
  mixed(size: 4, moveBudget: 70);

  const DailyRule({required this.size, required this.moveBudget});

  final int size;
  final int moveBudget;

  /// [utcDate] gününün kuralı. Pazartesi klasik, … Pazar karışık.
  static DailyRule forDate(DateTime utcDate) =>
      values[utcDate.toUtc().weekday - DateTime.monday];

  static DailyRule fromName(String name) => values.firstWhere(
        (r) => r.name == name,
        orElse: () => throw FormatException('Bilinmeyen günün kuralı', name),
      );
}

const int _initialStoneCount = 2;
const int _wallCount = 2;

/// [seed] ve [rule] ile bulmaca tanımı kurar.
///
/// Duvar ve taş yerleri ile karışık günün kuralları ayrı bir kurulum akışından
/// (`seed XOR setupStreamSalt`) seçilir. Böylece kare akışları (Q, P) etkilenmez.
///
/// Bu fonksiyon pratik modunda doğrudan kullanılır. Günlük bulmacada sunucu
/// aynı fonksiyonu çağırır, ardından zorluk botuyla eleme yapar (GDD 02 §2).
Puzzle buildPuzzle(int seed, DailyRule rule) {
  final rng = Mulberry32(seed ^ setupStreamSalt);

  final rules = switch (rule) {
    DailyRule.classic || DailyRule.bigBoard => <Rule>{},
    DailyRule.walls => {Rule.walls},
    DailyRule.multiplier => {Rule.multiplier},
    DailyRule.stones => {Rule.stones},
    DailyRule.joker => {Rule.joker},
    DailyRule.mixed => _pickTwo(rng),
  };

  final n = rule.size;
  final walls = <Pos>[];
  if (rules.contains(Rule.walls)) {
    // Merkezdeki 2×2 bölgeden (4×4'te satır/sütun 1–2) seçilir.
    final lo = (n - 2) ~/ 2;
    final center = [
      for (var r = lo; r < lo + 2; r++)
        for (var c = lo; c < lo + 2; c++) (row: r, col: c),
    ];
    walls.addAll(_pickDistinct(rng, center, _wallCount));
  }

  final stones = <Pos>[];
  if (rules.contains(Rule.stones)) {
    final free = [
      for (var r = 0; r < n; r++)
        for (var c = 0; c < n; c++)
          if (!walls.contains((row: r, col: c))) (row: r, col: c),
    ];
    stones.addAll(_pickDistinct(rng, free, _initialStoneCount));
  }

  return Puzzle(
    seed: seed,
    size: n,
    moveBudget: rule.moveBudget,
    rules: rules,
    walls: walls,
    stones: stones,
  );
}

/// Salı–Cuma kurallarından 2 tanesi.
Set<Rule> _pickTwo(Mulberry32 rng) =>
    _pickDistinct(rng, Rule.values, 2).toSet();

/// [items] içinden sırası belli, tekrarsız [count] öğe seçer.
List<T> _pickDistinct<T>(Mulberry32 rng, List<T> items, int count) {
  final pool = List.of(items);
  return [
    for (var i = 0; i < count; i++) pool.removeAt(rng.next() % pool.length)
  ];
}
