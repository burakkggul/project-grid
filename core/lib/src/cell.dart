/// Tahtadaki bir hücrenin içeriği (GDD 01 §2).
///
/// `sealed` sınıf: bütün alt türler bu dosyada tanımlıdır. Bu yüzden
/// `switch (cell) { case Tile(): … }` yazıldığında derleyici bütün durumların
/// ele alındığını kontrol edebilir.
library;

/// Tahta koordinatı. `(0, 0)` sol üst köşedir.
typedef Pos = ({int row, int col});

sealed class Cell {
  const Cell();

  /// Kısa gösterim. [Board.parse] ile aynı biçimi kullanır.
  String get notation;
}

final class Empty extends Cell {
  const Empty();

  @override
  String get notation => '_';

  @override
  bool operator ==(Object other) => other is Empty;

  @override
  int get hashCode => 0;
}

/// Hareket etmeyen ve hattı bölen blok.
final class Wall extends Cell {
  const Wall();

  @override
  String get notation => 'W';

  @override
  bool operator ==(Object other) => other is Wall;

  @override
  int get hashCode => 1;
}

/// Normal sayı karesi. [marked] ise üzerinde ×2 işareti vardır.
final class Tile extends Cell {
  const Tile(this.value, {this.marked = false});

  final int value;
  final bool marked;

  @override
  String get notation => marked ? '${value}x' : '$value';

  @override
  bool operator ==(Object other) =>
      other is Tile && other.value == value && other.marked == marked;

  @override
  int get hashCode => Object.hash(value, marked);
}

/// Değeri olmayan, tek bir normal kareyle birleşen joker (★).
final class Joker extends Cell {
  const Joker();

  @override
  String get notation => '*';

  @override
  bool operator ==(Object other) => other is Joker;

  @override
  int get hashCode => 2;
}

/// Kayan ama hiçbir şeyle birleşmeyen taş. Canı 0'a inince kırılır.
final class Stone extends Cell {
  const Stone([this.hp = initialHp]);

  static const int initialHp = 2;

  final int hp;

  @override
  String get notation => hp == initialHp ? 'S' : 'S$hp';

  @override
  bool operator ==(Object other) => other is Stone && other.hp == hp;

  @override
  int get hashCode => Object.hash(3, hp);
}

const Cell empty = Empty();
const Cell wall = Wall();
const Cell joker = Joker();

/// Hareket eden öğe mi? (Boş hücre ve duvar hareket etmez.)
bool isMovable(Cell cell) => switch (cell) {
      Empty() || Wall() => false,
      Tile() || Joker() || Stone() => true,
    };
