/// Kaydırma ve birleştirme (GDD 01 §3–4). Skor, taş hasarı ve yeni kare
/// burada yoktur; onlar [Game] içinde, kaydırmanın ardından uygulanır.
library;

import 'board.dart';
import 'cell.dart';

enum Direction {
  up('U'),
  down('D'),
  left('L'),
  right('R');

  const Direction(this.code);

  /// Hamle listesinde kullanılan tek harf: `U`, `D`, `L`, `R`.
  final String code;

  static Direction fromCode(String code) => switch (code) {
        'U' => up,
        'D' => down,
        'L' => left,
        'R' => right,
        _ => throw FormatException('Bilinmeyen yön', code),
      };
}

/// Birleşmeden yer değiştiren öğe. Animasyon için.
class SlideStep {
  const SlideStep(this.from, this.to, this.cell);

  final Pos from;
  final Pos to;
  final Cell cell;

  @override
  String toString() => 'Slide($from → $to, ${cell.notation})';
}

/// Bir birleşme. [first], hareket yönünde öndeki öğenin eski konumudur.
class Merge {
  const Merge({
    required this.first,
    required this.second,
    required this.at,
    required this.result,
    required this.points,
  });

  final Pos first;
  final Pos second;

  /// Birleşim karesinin yeni konumu.
  final Pos at;
  final Tile result;

  /// Ham puan: birleşim karesinin değeri × işaret çarpanı (GDD 01 §5 adım 1).
  final int points;

  @override
  String toString() =>
      'Merge($first + $second → $at = ${result.value}, $points)';
}

class SlideResult {
  const SlideResult(this.board, this.steps, this.merges,
      {required this.changed});

  final Board board;
  final List<SlideStep> steps;
  final List<Merge> merges;

  /// En az bir öğenin konumu veya içeriği değiştiyse `true` (geçerli hamle).
  final bool changed;
}

/// [board] üzerinde [dir] yönünde kaydırma yapar.
SlideResult slide(Board board, Direction dir) {
  final n = board.size;
  final changes = <Pos, Cell>{};
  final steps = <SlideStep>[];
  final merges = <Merge>[];

  for (var line = 0; line < n; line++) {
    for (final segment in _segments(board, _linePositions(n, dir, line))) {
      _slideSegment(board, segment, changes, steps, merges);
    }
  }

  final next = board.withCells(changes);
  return SlideResult(next, steps, merges, changed: next != board);
}

/// Bir hattın konumları, hareket yönünün önündeki uçtan başlayarak.
List<Pos> _linePositions(int n, Direction dir, int line) => switch (dir) {
      Direction.left => [for (var c = 0; c < n; c++) (row: line, col: c)],
      Direction.right => [for (var c = n - 1; c >= 0; c--) (row: line, col: c)],
      Direction.up => [for (var r = 0; r < n; r++) (row: r, col: line)],
      Direction.down => [for (var r = n - 1; r >= 0; r--) (row: r, col: line)],
    };

/// Hattı duvarlardan bölerek segmentlere ayırır. Duvarlar segmentlere girmez.
List<List<Pos>> _segments(Board board, List<Pos> line) {
  final result = <List<Pos>>[];
  var current = <Pos>[];
  for (final p in line) {
    if (board.at(p) is Wall) {
      if (current.isNotEmpty) result.add(current);
      current = <Pos>[];
    } else {
      current.add(p);
    }
  }
  if (current.isNotEmpty) result.add(current);
  return result;
}

void _slideSegment(
  Board board,
  List<Pos> segment,
  Map<Pos, Cell> changes,
  List<SlideStep> steps,
  List<Merge> merges,
) {
  // 3. adım: öğeleri önden arkaya listele.
  final items = [
    for (final p in segment)
      if (isMovable(board.at(p))) (pos: p, cell: board.at(p)),
  ];

  // 4–5. adım: tara, birleştir, segmentin önüne boşluksuz diz.
  var target = 0;
  var i = 0;
  while (i < items.length) {
    final to = segment[target];
    final a = items[i];
    final b = i + 1 < items.length ? items[i + 1] : null;
    final merged = b == null ? null : mergeCells(a.cell, b.cell);

    if (merged != null) {
      changes[to] = merged.tile;
      merges.add(Merge(
        first: a.pos,
        second: b!.pos,
        at: to,
        result: merged.tile,
        points: merged.points,
      ));
      i += 2;
    } else {
      changes[to] = a.cell;
      if (a.pos != to) steps.add(SlideStep(a.pos, to, a.cell));
      i += 1;
    }
    target++;
  }

  for (var t = target; t < segment.length; t++) {
    changes[segment[t]] = empty;
  }
}

/// İki öğenin birleşme sonucu (GDD 01 §4). Birleşemiyorlarsa `null`.
///
/// ×2 işareti birleşim karesine geçer: çiftte en az bir işaretli kare varsa
/// sonuç da işaretlidir (iki işaret tek işarete iner). Puanı her işaret
/// ikiye katlar.
({Tile tile, int points})? mergeCells(Cell a, Cell b) {
  final int value;
  switch ((a, b)) {
    case (Tile(value: final v), Tile(value: final w)) when v == w:
      value = 2 * v;
    case (Tile(value: final v), Joker()) || (Joker(), Tile(value: final v)):
      value = 2 * v;
    case (Joker(), Joker()):
      value = 4;
    default:
      return null;
  }
  final marks = _isMarked(a) + _isMarked(b);
  return (
    tile: Tile(value, marked: marks > 0),
    points: value * (1 << marks),
  );
}

int _isMarked(Cell cell) => cell is Tile && cell.marked ? 1 : 0;
