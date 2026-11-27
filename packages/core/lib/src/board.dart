import 'cell.dart';

/// N×N tahta. Değiştirilemez (immutable): her değişiklik yeni bir [Board] döner.
/// Bu sayede geri alma (undo) için eski tahtaları saklamak yeterlidir.
class Board {
  Board._(this.size, List<Cell> cells) : _cells = List.unmodifiable(cells);

  /// Boş tahta.
  factory Board.empty(int size) {
    if (size < 2) throw ArgumentError.value(size, 'size', 'en az 2 olmalı');
    return Board._(size, List.filled(size * size, empty));
  }

  /// Satır listesinden tahta oluşturur. Bkz. [parse].
  factory Board.fromRows(List<List<Cell>> rows) {
    final size = rows.length;
    for (final row in rows) {
      if (row.length != size) {
        throw ArgumentError(
            'Tahta kare olmalı: $size satır, ${row.length} sütun');
      }
    }
    return Board._(size, [for (final row in rows) ...row]);
  }

  /// Metinden tahta okur. Testler ve tutorial tahtaları için.
  ///
  /// Satırlar `/` ya da satır sonu ile, hücreler boşlukla ayrılır:
  /// `_` boş, `W` duvar, `*` veya `★` joker, `S` taş (can 2), `S1` taş (can 1),
  /// `8` normal kare, `8x` ×2 işaretli kare.
  ///
  /// ```
  /// Board.parse('2 2 _ _ / _ W _ _ / _ _ * _ / S _ _ 4x')
  /// ```
  factory Board.parse(String text) {
    final rows = text
        .split(RegExp(r'[/\n]'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => line.split(RegExp(r'\s+')).map(parseCell).toList())
        .toList();
    return Board.fromRows(rows);
  }

  final int size;
  final List<Cell> _cells;

  Cell at(Pos p) => _cells[p.row * size + p.col];

  bool contains(Pos p) =>
      p.row >= 0 && p.row < size && p.col >= 0 && p.col < size;

  /// [changes] içindeki hücreleri değiştirilmiş yeni tahta.
  Board withCells(Map<Pos, Cell> changes) {
    final cells = List.of(_cells);
    changes.forEach((p, cell) => cells[p.row * size + p.col] = cell);
    return Board._(size, cells);
  }

  Board withCell(Pos p, Cell cell) => withCells({p: cell});

  /// Bütün konumlar, satır öncelikli sırayla (üst satır soldan sağa, …).
  Iterable<Pos> get positions sync* {
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        yield (row: r, col: c);
      }
    }
  }

  /// Boş hücreler, satır öncelikli sırayla (GDD 01 §7.3).
  List<Pos> get emptyCells => [
        for (final p in positions)
          if (at(p) is Empty) p,
      ];

  /// Tahtadaki en büyük normal kare değeri, hiç kare yoksa 0.
  int get maxTile {
    var max = 0;
    for (final cell in _cells) {
      if (cell is Tile && cell.value > max) max = cell.value;
    }
    return max;
  }

  List<List<Cell>> get rows => [
        for (var r = 0; r < size; r++) _cells.sublist(r * size, (r + 1) * size),
      ];

  /// [parse] ile geri okunabilen metin.
  String get notation =>
      rows.map((row) => row.map((c) => c.notation).join(' ')).join(' / ');

  @override
  String toString() => 'Board($notation)';

  @override
  bool operator ==(Object other) {
    if (other is! Board || other.size != size) return false;
    for (var i = 0; i < _cells.length; i++) {
      if (_cells[i] != other._cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_cells);
}

/// Tek bir hücre gösterimini okur. Bkz. [Board.parse].
Cell parseCell(String token) {
  switch (token) {
    case '_' || '.':
      return empty;
    case 'W':
      return wall;
    case '*' || '★':
      return joker;
    case 'S':
      return const Stone();
  }
  final stone = RegExp(r'^S(\d)$').firstMatch(token);
  if (stone != null) return Stone(int.parse(stone[1]!));

  final tile = RegExp(r'^(\d+)(x?)$').firstMatch(token);
  if (tile != null) {
    final value = int.parse(tile[1]!);
    if (value < 2 || value & (value - 1) != 0) {
      throw FormatException('Kare değeri 2nin kuvveti olmalı', token);
    }
    return Tile(value, marked: tile[2] == 'x');
  }
  throw FormatException('Bilinmeyen hücre', token);
}
