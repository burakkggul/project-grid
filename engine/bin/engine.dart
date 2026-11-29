/// `engine`: core motorunu kullanan komut satırı programı (GDD 05 §1).
///
///   engine play   [--rule walls] [--seed 123]   Terminalde oyna (pratik)
///   engine verify < girdi.json                  Hamle dizisini doğrula (sunucu)
///   engine puzzle [--rule walls] [--seed 123]   Bulmaca tanımını JSON yaz
///   engine generate --date 2026-12-01 --seed 123   Günün bulmacası (sunucu)
///
/// `verify` girdisi:  {"puzzle": {...}, "moves": "LLUR..."}
/// `verify` çıktısı:  {"valid": true, "score": ..., ...} veya
///                    {"valid": false, "error": "..."}
/// Çıkış kodu: 0 geçerli, 1 geçersiz hamle dizisi, 2 hatalı girdi/kullanım.
library;

import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:core/core.dart';
import 'package:engine/generate.dart';
import 'package:engine/render.dart';
import 'package:engine/verify.dart';

Future<void> main(List<String> arguments) async {
  ArgParser puzzleOptions() => ArgParser()
    ..addOption('rule',
        help: 'Günün kuralı. Verilmezse bugünün (UTC) kuralı.',
        allowed: DailyRule.values.map((r) => r.name))
    ..addOption('seed', help: 'uint32 seed. Verilmezse rastgele.');

  final parser = ArgParser()
    ..addCommand(
        'play',
        puzzleOptions()
          ..addFlag('color', defaultsTo: true, help: 'ANSI renkleri'))
    ..addCommand('verify')
    ..addCommand('puzzle', puzzleOptions())
    ..addCommand(
        'generate',
        ArgParser()
          ..addOption('date', mandatory: true, help: 'UTC günü, YYYY-MM-DD')
          ..addOption('seed', mandatory: true, help: 'uint32 seed')
          ..addOption('runs',
              defaultsTo: '50', help: 'Bulmaca başına bot oyunu'))
    ..addFlag('help', abbr: 'h', negatable: false);

  final ArgResults args;
  try {
    args = parser.parse(arguments);
  } on FormatException catch (e) {
    _usage(parser, e.message);
  }
  final command = args.command;
  if (args.flag('help') || command == null) _usage(parser);

  switch (command.name) {
    case 'play':
      await _play(_puzzleFrom(command), color: command.flag('color'));
    case 'verify':
      exit(await _verify());
    case 'puzzle':
      stdout.writeln(jsonEncode(_puzzleFrom(command).toJson()));
    case 'generate':
      exit(_generate(command));
  }
}

Never _usage(ArgParser parser, [String? error]) {
  if (error != null) stderr.writeln('Hata: $error\n');
  stderr
    ..writeln('Kullanım: engine <play|verify|puzzle|generate> [seçenekler]\n')
    ..writeln('play / puzzle seçenekleri:')
    ..writeln(parser.commands['play']!.usage);
  exit(2);
}

Puzzle _puzzleFrom(ArgResults args) {
  final name = args.option('rule');
  final rule = name != null
      ? DailyRule.fromName(name)
      : DailyRule.forDate(DateTime.now().toUtc());
  final seedText = args.option('seed');
  final seed = seedText == null
      ? DateTime.now().microsecondsSinceEpoch & 0xFFFFFFFF
      : int.tryParse(seedText);
  if (seed == null || seed < 0 || seed > 0xFFFFFFFF) {
    stderr.writeln('Hata: --seed 0 ile 4294967295 arasında bir tamsayı olmalı');
    exit(2);
  }
  return buildPuzzle(seed, rule);
}

// ---------------------------------------------------------------- generate

int _generate(ArgResults args) {
  try {
    final seed = int.tryParse(args.option('seed')!);
    if (seed == null) throw FormatException('seed tamsayı olmalı');
    final runs = int.tryParse(args.option('runs')!);
    if (runs == null) throw FormatException('runs tamsayı olmalı');
    stdout.writeln(
      generateDaily(date: args.option('date')!, seed: seed, runs: runs),
    );
    return 0;
  } on FormatException catch (e) {
    stdout.writeln(jsonEncode({'error': 'Hatalı girdi: ${e.message}'}));
    return 2;
  } on ArgumentError catch (e) {
    // Eksik zorunlu seçenek (--date / --seed).
    stdout.writeln(jsonEncode({'error': 'Hatalı girdi: ${e.message}'}));
    return 2;
  }
}

// ---------------------------------------------------------------- verify

Future<int> _verify() async {
  final result = verifyInput(await stdin.transform(utf8.decoder).join());
  stdout.writeln(result.output);
  return result.exitCode;
}

// ---------------------------------------------------------------- play

Future<void> _play(Puzzle puzzle, {required bool color}) async {
  final session = _PlaySession(puzzle, color: color);
  if (stdin.hasTerminal) {
    await session.runInteractive();
  } else {
    // Boru ile gelen girdi (ör. `echo LLUR | engine play`): her harf bir hamle.
    session.runScripted(await stdin.transform(utf8.decoder).join());
  }
}

class _PlaySession {
  _PlaySession(this.puzzle, {required this.color}) : game = Game.start(puzzle) {
    _ansi = color;
  }

  final Puzzle puzzle;
  final bool color;
  Game game;
  final List<Game> history = [];
  final StringBuffer moves = StringBuffer();
  String message = 'Yön tuşları veya WASD ile oyna.';

  Future<void> runInteractive() async {
    stdin
      ..echoMode = false
      ..lineMode = false;
    try {
      _draw();
      while (true) {
        final key = _readKey();
        if (key == null || key == 'q') break;
        switch (key) {
          case 'z':
            _undo();
          default:
            final dir = _keyToDirection[key];
            if (dir != null) _apply(dir);
        }
        _draw();
        if (game.isOver && key != 'z') {
          stdout.writeln('${_bold}Oyun bitti.$_reset  z: geri al  q: çık');
        }
      }
    } finally {
      stdin
        ..lineMode = true
        ..echoMode = true;
    }
    _summary();
  }

  void runScripted(String input) {
    for (final ch in input.toUpperCase().split('')) {
      if (!'UDLR'.contains(ch)) continue;
      if (game.isOver) break;
      _apply(Direction.fromCode(ch));
    }
    stdout.write(_screen());
    _summary();
  }

  void _apply(Direction dir) {
    final out = game.move(dir);
    if (!out.valid) {
      message =
          game.isOver ? 'Oyun bitti.' : 'Geçersiz hamle (bütçeden düşmedi).';
      return;
    }
    history.add(game);
    moves.write(dir.code);
    game = out.game;

    final parts = <String>[];
    if (out.combo > 0) {
      final combo = out.combo >= 2 ? '  kombo ×${_comboText(out.combo)}' : '';
      parts.add('+${out.mergeScore}$combo');
    }
    final broken = out.stoneHits.where((h) => h.broken).length;
    final cracked = out.stoneHits.length - broken;
    if (cracked > 0) parts.add('taş çatladı');
    if (broken > 0) parts.add('taş kırıldı +${out.stoneBonus}');
    message = parts.isEmpty ? '' : parts.join('  ·  ');
  }

  void _undo() {
    if (history.isEmpty) {
      message = 'Geri alınacak hamle yok.';
      return;
    }
    game = history.removeLast();
    final s = moves.toString();
    moves
      ..clear()
      ..write(s.substring(0, s.length - 1));
    message = 'Geri alındı (yalnızca pratik modunda).';
  }

  String _screen() {
    final rules = puzzle.rules.isEmpty
        ? 'klasik'
        : puzzle.rules.map((r) => r.name).join(' + ');
    final left = game.movesLeft;
    final movesText = left <= 10 && color
        ? '\x1B[33m${game.movesUsed}/${game.moveBudget}$_reset'
        : '${game.movesUsed}/${game.moveBudget}';
    return [
      '${_bold}Pratik$_reset · kural: $rules · ${puzzle.size}×${puzzle.size} · seed ${puzzle.seed}',
      '',
      'SKOR ${game.score}    HAMLE $movesText    Sıradaki: ${describeCell(game.nextCell)}',
      '',
      renderBoard(game.board, color: color),
      message,
      '',
    ].join('\n');
  }

  void _draw() {
    stdout
      ..write('\x1B[2J\x1B[H') // ekranı temizle
      ..write(_screen())
      ..writeln('$_dim←↑↓→ / WASD: hamle   z: geri al   q: çık$_reset');
  }

  void _summary() {
    stdout
      ..writeln('Skor: ${game.score} · En büyük: ${game.maxTile} · '
          'Hamle: ${game.movesUsed}/${game.moveBudget} · Kırılan taş: ${game.stonesBroken}'
          '${game.isOver ? '' : ' · (oyun bitmedi)'}')
      ..writeln()
      ..writeln('Doğrulamak için:')
      ..writeln("echo '${jsonEncode({
            'puzzle': puzzle.toJson(),
            'moves': moves.toString()
          })}' | engine verify");
  }

  /// Tek bir tuş okur. Yön tuşları `ESC [ A/B/C/D` dizisi olarak gelir.
  String? _readKey() {
    final b = stdin.readByteSync();
    if (b == -1 || b == 3 || b == 4) return null; // EOF, Ctrl-C, Ctrl-D
    if (b == 27) {
      if (stdin.readByteSync() != 91) return null; // tek başına ESC: çık
      return switch (stdin.readByteSync()) {
        65 => 'up',
        66 => 'down',
        67 => 'right',
        68 => 'left',
        _ => '',
      };
    }
    return String.fromCharCode(b).toLowerCase();
  }
}

const _keyToDirection = {
  'up': Direction.up,
  'down': Direction.down,
  'left': Direction.left,
  'right': Direction.right,
  'w': Direction.up,
  's': Direction.down,
  'a': Direction.left,
  'd': Direction.right,
};

String _comboText(int k) {
  final tenths = (k + 1) * 5; // (k+1)/2, onda bir hassasiyetle
  return tenths % 10 == 0
      ? '${tenths ~/ 10}'
      : '${tenths ~/ 10},${tenths % 10}';
}

bool _ansi = true;
String get _bold => _ansi ? '\x1B[1m' : '';
String get _dim => _ansi ? '\x1B[2m' : '';
String get _reset => _ansi ? '\x1B[0m' : '';
