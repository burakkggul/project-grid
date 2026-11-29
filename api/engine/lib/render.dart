/// Tahtayı terminalde ANSI renkleriyle çizer.
library;

import 'package:core/core.dart';

const _reset = '\x1B[0m';
const _bold = '\x1B[1m';
const _dim = '\x1B[2m';

/// Değer seviyesine göre arka plan rengi (xterm 256 renk). Düşük değerler soğuk,
/// yüksek değerler sıcak (GDD 04 §1). Asıl palet Figma'da; bu yalnızca terminal.
const _tileColors = [
  153,
  117,
  81,
  44,
  43,
  78,
  113,
  149,
  185,
  221,
  215,
  209,
  170,
  135,
];

String _cell(Cell cell, {required bool color}) {
  const w = 6;
  String pad(String s) {
    final left = (w - s.length) ~/ 2;
    return ' ' * left + s + ' ' * (w - s.length - left);
  }

  final (text, bg) = switch (cell) {
    Empty() => ('·', null),
    Wall() => ('██', 238),
    Joker() => ('★', 213),
    Stone(hp: final hp) => (hp >= Stone.initialHp ? 'TAŞ' : 'taş', 245),
    Tile(value: final v, marked: final m) => (
        m ? '${v}x2' : '$v',
        _tileColors[(_log2(v) - 1).clamp(0, _tileColors.length - 1)],
      ),
  };
  if (!color) return pad(text);
  if (bg == null) return '$_dim${pad(text)}$_reset';
  return '\x1B[48;5;${bg}m\x1B[38;5;16m$_bold${pad(text)}$_reset';
}

int _log2(int v) {
  var n = 0;
  while (v > 1) {
    v >>= 1;
    n++;
  }
  return n;
}

String renderBoard(Board board, {bool color = true}) {
  final buf = StringBuffer();
  for (final row in board.rows) {
    buf
      ..write('  ')
      ..writeln(row.map((c) => _cell(c, color: color)).join(' '));
    if (color) buf.writeln();
  }
  return buf.toString();
}

String describeCell(Cell cell) => switch (cell) {
      Tile(value: final v, marked: true) => '$v (×2 işaretli)',
      Tile(value: final v) => '$v',
      Joker() => '★ joker',
      Stone() => 'taş',
      Empty() || Wall() => '-',
    };
