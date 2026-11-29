import 'package:core/core.dart';
import 'package:test/test.dart';

void main() {
  test('parse ve notation birbirinin tersi', () {
    const text = '2 _ W * / S S1 4x _ / _ _ _ _ / 8 16 32 64';
    expect(Board.parse(text).notation, text);
  });

  test('★ joker olarak okunur', () {
    expect(Board.parse('★ _ / _ _').at((row: 0, col: 0)), joker);
  });

  test('kare olmayan tahta reddedilir', () {
    expect(() => Board.parse('2 2 / 2'), throwsArgumentError);
  });

  test('geçersiz hücreler reddedilir', () {
    expect(() => parseCell('3'), throwsFormatException);
    expect(() => parseCell('X'), throwsFormatException);
  });

  test('boş hücreler satır öncelikli sırayla', () {
    final b = Board.parse('2 _ / _ 2');
    expect(b.emptyCells, [(row: 0, col: 1), (row: 1, col: 0)]);
  });

  test('en büyük kare', () {
    expect(Board.parse('2 * / S 16x').maxTile, 16);
    expect(Board.empty(3).maxTile, 0);
  });

  test('withCell yeni tahta döner, eskisi değişmez', () {
    final a = Board.empty(2);
    final b = a.withCell((row: 1, col: 1), const Tile(2));
    expect(a.at((row: 1, col: 1)), empty);
    expect(b.at((row: 1, col: 1)), const Tile(2));
  });
}
