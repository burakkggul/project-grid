import 'package:core/core.dart';
import 'package:test/test.dart';

/// Tek satırlık 4×4 tahta: verilen satır en üstte, geri kalanı boş.
Board _row(String row) => Board.parse('$row / _ _ _ _ / _ _ _ _ / _ _ _ _');

String _firstRow(Board b) => b.rows.first.map((c) => c.notation).join(' ');

/// GDD 01 §5'teki hamle skoru formülü.
int _moveScore(SlideResult r) {
  final sum = r.merges.fold(0, (s, m) => s + m.points);
  return sum * (r.merges.length + 1) ~/ 2;
}

void main() {
  group('GDD 01 §10 örnekleri', () {
    final examples = [
      // (no, satır, yön, sonuç, hamle skoru; null = geçersiz hamle)
      (1, '2 2 4 4', Direction.left, '4 8 _ _', 18),
      (2, '2 2 2 _', Direction.left, '4 2 _ _', 4),
      (3, '2 2 2 _', Direction.right, '_ _ 2 4', 4),
      (4, '2 W 2 2', Direction.left, '2 W 4 _', 4),
      (5, '* 8 _ _', Direction.right, '_ _ _ 16', 16),
      (6, '4x 4 _ _', Direction.left, '8x _ _ _', 16),
      (10, '8x 8x 4 4x', Direction.left, '16x 8x _ _', 120),
      (7, '2 S 2 _', Direction.left, '2 S 2 _', null),
      (8, '_ 2 S 2', Direction.left, '2 S 2 _', 0),
      (9, '2 2 2 2', Direction.left, '4 4 _ _', 12),
    ];
    for (final (no, row, dir, expected, score) in examples) {
      test('örnek $no: $row ${dir.code} → $expected', () {
        final r = slide(_row(row), dir);
        expect(_firstRow(r.board), expected);
        expect(r.changed, score != null);
        if (score != null) expect(_moveScore(r), score);
      });
    }
  });

  group('birleşme tablosu (§4)', () {
    Tile? merge(String a, String b) =>
        mergeCells(parseCell(a), parseCell(b))?.tile;

    test('aynı değerler', () => expect(merge('8', '8'), const Tile(16)));
    test('farklı değerler birleşmez', () => expect(merge('8', '4'), isNull));
    test('kare + joker', () => expect(merge('8', '*'), const Tile(16)));
    test('joker + kare', () => expect(merge('*', '32'), const Tile(64)));
    test('joker + joker = 4', () => expect(merge('*', '*'), const Tile(4)));
    test('taş hiçbir şeyle birleşmez', () {
      expect(merge('S', 'S'), isNull);
      expect(merge('S', '*'), isNull);
      expect(merge('2', 'S'), isNull);
    });
    test('işaret puanı çarpar ve birleşim karesine geçer', () {
      expect(mergeCells(parseCell('4x'), parseCell('4'))!.points, 16);
      expect(mergeCells(parseCell('4x'), parseCell('4x'))!.points, 32);
      expect(mergeCells(parseCell('4x'), parseCell('*'))!.points, 16);
      expect(merge('4x', '4'), const Tile(8, marked: true));
      expect(merge('4', '*'), const Tile(8));
      // İki işaret tek işarete iner.
      expect(merge('4x', '4x'), const Tile(8, marked: true));
      expect(merge('*', '16x'), const Tile(32, marked: true));
    });
    test('işaretli kare büyüdükçe her birleşmede puanı katlar', () {
      var b = _row('2x 2 4 8');
      final scores = <int>[];
      for (var i = 0; i < 3; i++) {
        final r = slide(b, Direction.left);
        scores.add(_moveScore(r));
        b = r.board;
      }
      expect(_firstRow(b), '16x _ _ _');
      expect(scores, [8, 16, 32]);
    });
  });

  group('yönler', () {
    final board = Board.parse('2 _ _ _ / 2 _ _ _ / 4 _ _ _ / 4 _ _ 8');

    test('yukarı', () {
      expect(slide(board, Direction.up).board,
          Board.parse('4 _ _ 8 / 8 _ _ _ / _ _ _ _ / _ _ _ _'));
    });
    test('aşağı', () {
      expect(slide(board, Direction.down).board,
          Board.parse('_ _ _ _ / _ _ _ _ / 4 _ _ _ / 8 _ _ 8'));
    });
    test('sağ', () {
      expect(slide(board, Direction.right).board,
          Board.parse('_ _ _ 2 / _ _ _ 2 / _ _ _ 4 / _ _ 4 8'));
    });
    test('aşağıda üç aynı kare: alttaki ikisi birleşir', () {
      final b = Board.parse('2 _ _ _ / 2 _ _ _ / 2 _ _ _ / _ _ _ _');
      expect(slide(b, Direction.down).board,
          Board.parse('_ _ _ _ / _ _ _ _ / 2 _ _ _ / 4 _ _ _'));
    });
  });

  group('duvarlar', () {
    test('duvar hareket etmez, iki yanı ayrı segmenttir', () {
      final r = slide(_row('_ 2 W 2'), Direction.left);
      expect(_firstRow(r.board), '2 _ W 2');
    });
    test('duvarın iki yanındaki kareler birleşmez', () {
      final r = slide(_row('_ 2 W 2'), Direction.right);
      expect(_firstRow(r.board), '_ 2 W 2');
      expect(r.changed, isFalse);
    });
    test('sütunda duvar', () {
      final b = Board.parse('2 _ _ _ / W _ _ _ / 2 _ _ _ / 2 _ _ _');
      expect(slide(b, Direction.up).board,
          Board.parse('2 _ _ _ / W _ _ _ / 4 _ _ _ / _ _ _ _'));
    });
  });

  group('animasyon bilgisi', () {
    test('kayan öğeler ve birleşmeler kaydedilir', () {
      final r = slide(_row('_ 2 _ 2'), Direction.left);
      expect(r.steps, isEmpty);
      expect(r.merges, hasLength(1));
      final m = r.merges.single;
      expect(m.first, (row: 0, col: 1));
      expect(m.second, (row: 0, col: 3));
      expect(m.at, (row: 0, col: 0));
      expect(m.result, const Tile(4));
    });
    test('birleşmeyen kayma bir adım olarak kaydedilir', () {
      final r = slide(_row('_ _ 2 4'), Direction.left);
      expect(r.steps.map((s) => (s.from, s.to)), [
        ((row: 0, col: 2), (row: 0, col: 0)),
        ((row: 0, col: 3), (row: 0, col: 1)),
      ]);
    });
  });
}
