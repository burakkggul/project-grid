import 'dart:convert';

import 'package:app/daily/daily_session.dart';
import 'package:app/daily/daily_store.dart';
import 'package:app/daily/format.dart';
import 'package:app/online/api.dart';
import 'package:app/online/auth_store.dart';
import 'package:app/practice/practice_controller.dart';
import 'package:core/core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sunucunun küçük bir taklidi: skoru gerçek motorla hesaplar.
class FakeServer {
  FakeServer() : puzzle = buildPuzzle(1234, DailyRule.walls);

  final Puzzle puzzle;
  bool offline = false;
  int signIns = 0;
  String? submitted;
  final List<String> calls = [];

  /// Bu erişim token'ı bir kez 401 alır (süresi dolmuş/geçersiz).
  String? rejectOnce;

  late final client = MockClient((req) async {
    calls.add('${req.method} ${req.url.path}');
    if (offline) throw http.ClientException('ağ yok');
    final path = req.url.path;
    if (path == '/api/v1/auth/anonymous') {
      signIns++;
      return _json({
        'accessToken': 'a$signIns',
        'refreshToken': 'r$signIns',
        'expiresIn': 3600,
        'user': {'id': 'u', 'displayName': 'Mavi Kaplumbağa 42'},
      });
    }
    if (path == '/api/v1/daily/today') {
      return _json({
        'date': '2026-12-01',
        'puzzleNo': 1,
        'rule': 'walls',
        'size': 4,
        'moveBudget': 60,
        'secondsLeft': 3600,
      });
    }
    if (rejectOnce != null &&
        req.headers['Authorization'] == 'Bearer $rejectOnce') {
      rejectOnce = null;
      return http.Response('', 401);
    }
    expect(req.headers['Authorization'], startsWith('Bearer a'));
    if (path == '/api/v1/daily/2026-12-01/start') {
      return _json({
        'date': '2026-12-01',
        'puzzleNo': 1,
        'rule': 'walls',
        'puzzle': puzzle.toJson(),
        'result': submitted == null ? null : _result(submitted!),
      });
    }
    if (path == '/api/v1/daily/2026-12-01/submit') {
      final moves =
          (jsonDecode(req.body) as Map<String, Object?>)['moves']! as String;
      submitted = moves;
      return _json(_result(moves));
    }
    return http.Response('yok', 404);
  });

  Map<String, Object?> _result(String moves) {
    final g = replay(puzzle, moves).game!;
    return {
      'score': g.score,
      'maxTile': g.maxTile,
      'movesUsed': g.movesUsed,
      'stonesBroken': g.stonesBroken,
      'finished': g.isOver,
      'rank': 1,
      'players': 3,
      'betterThan': 50,
      'streak': {'current': 4, 'best': 4, 'freezes': 0},
    };
  }

  static http.Response _json(Object body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

/// Oyun bitene kadar oynar.
void playOut(PracticeController c) {
  var i = 0;
  while (!c.isOver) {
    c.move(Direction.values[i++ % 4]);
  }
}

void main() {
  late FakeServer server;
  late SharedPreferences prefs;

  Future<DailySession> session() async => DailySession(
    api: Api(
      auth: AuthStore(prefs),
      client: server.client,
      baseUrl: 'http://test',
    ),
    store: DailyStore(prefs),
    now: () => DateTime.utc(2026, 12, 1, 12),
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    server = FakeServer();
  });

  test('yüzde ekleri (Türkçe)', () {
    const tr = Locale('tr');
    expect(percentText(tr, 88), "%88'inden");
    expect(percentText(tr, 50), "%50'sinden");
    expect(percentText(tr, 10), "%10'undan");
    expect(percentText(tr, 40), "%40'ından");
    expect(percentText(tr, 6), "%6'sından");
    expect(percentText(tr, 100), "%100'ünden");
    expect(percentText(tr, 0), "%0'ından");
    expect(percentText(const Locale('en'), 88), '88%');
  });

  test('sabit bulmaca: hamlelerden devam, geri alma yok', () {
    final puzzle = buildPuzzle(7, DailyRule.classic);
    final a = PracticeController.fixed(puzzle: puzzle, rule: DailyRule.classic);
    for (final d in Direction.values) {
      a.move(d);
    }
    expect(a.canUndo, isFalse);
    final b = PracticeController.fixed(
      puzzle: puzzle,
      rule: DailyRule.classic,
      moves: a.moves,
    );
    expect(b.moves, a.moves);
    expect(b.game.score, a.game.score);
    expect(b.game.board, a.game.board);
  });

  test('başlat, oyna, gönder: sonuç ve seri', () async {
    final s = await session();
    await s.load();
    expect(s.phase, DailyPhase.ready);
    expect(s.puzzleNo, 1);
    await s.start();
    expect(s.phase, DailyPhase.playing);
    playOut(s.controller!);
    await pumpEventQueue();
    expect(s.phase, DailyPhase.done);
    expect(server.submitted, s.controller!.moves);
    expect(s.result!['score'], s.controller!.game.score);
    expect(server.signIns, 1);
  });

  test('yarıda kalan oyun yeniden açılınca devam eder', () async {
    final s1 = await session();
    await s1.load();
    await s1.start();
    final c = s1.controller!;
    for (var i = 0; i < 5; i++) {
      c.move(Direction.values[i % 4]);
    }
    final moves = c.moves;
    await pumpEventQueue();

    final s2 = await session();
    await s2.load();
    expect(s2.phase, DailyPhase.playing);
    expect(s2.controller!.moves, moves);
    // Başlatma tekrar istenmez: bulmaca cihazda.
    expect(server.calls.where((c) => c.endsWith('/start')).length, 1);
  });

  test('çevrimdışı gönderim bekler, yeniden denenir', () async {
    final s = await session();
    await s.load();
    await s.start();
    server.offline = true;
    playOut(s.controller!);
    await pumpEventQueue();
    expect(s.submitState, SubmitState.pending);
    expect(s.phase, DailyPhase.playing);

    server.offline = false;
    await s.submit();
    expect(s.phase, DailyPhase.done);
    expect(server.submitted, s.controller!.moves);
  });

  test('internet yoksa ve yerel oyun yoksa çevrimdışı', () async {
    server.offline = true;
    final s = await session();
    await s.load();
    expect(s.phase, DailyPhase.offline);
  });

  test('token süresi dolunca yeniden giriş', () async {
    final s = await session();
    await s.load();
    await s.start();
    // Sunucu token'ı tanımazsa (401) istemci yeniden girip tekrar dener.
    await AuthStore(prefs)
        .save(access: 'eski', refresh: 'eski', expires: DateTime.utc(2027));
    server.rejectOnce = 'eski';
    final before = server.signIns;
    await s.start();
    expect(server.rejectOnce, isNull);
    expect(server.signIns, before + 1);
    expect(s.phase, DailyPhase.playing);
  });
}
