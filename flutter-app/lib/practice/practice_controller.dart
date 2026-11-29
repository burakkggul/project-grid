import 'dart:async';
import 'dart:math';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

import '../analytics/analytics.dart';
import 'score_records.dart';

/// Skorun nereden geldiği (oyun sonu dökümü). Toplamı her zaman
/// [Game.score]'a eşittir.
class ScoreBreakdown {
  const ScoreBreakdown({
    this.merges = 0,
    this.marks = 0,
    this.combo = 0,
    this.stones = 0,
  });

  /// Birleşim karelerinin değerleri.
  final int merges;

  /// ×2 işaretlerinin eklediği.
  final int marks;

  /// Kombo çarpanının eklediği.
  final int combo;

  /// Kırılan taşlar.
  final int stones;

  int get total => merges + marks + combo + stones;

  ScoreBreakdown add(MoveOutcome o) {
    final values = o.merges.fold(0, (s, m) => s + m.result.value);
    final raw = o.merges.fold(0, (s, m) => s + m.points);
    return ScoreBreakdown(
      merges: merges + values,
      marks: marks + raw - values,
      combo: combo + o.mergeScore - raw,
      stones: stones + o.stoneBonus,
    );
  }
}

/// Zamana karşı modunun süresi.
const Duration timedLimit = Duration(seconds: 90);

/// Zamana karşı modunda hamle sınırı yok; motor bir bütçe istediği için
/// pratikte ulaşılamayacak kadar büyük bir değer verilir.
const int timedMoveBudget = 9999;

/// Zamana karşı ek süreleri: 128+ birleşme ve kombo.
const Duration bigMergeBonus = Duration(seconds: 2);
const Duration comboBonus = Duration(seconds: 1);

/// Monoton saat: başlangıçtan bu yana geçen süre. Testlerde sahtesi verilir.
typedef Elapsed = Duration Function();

Elapsed _stopwatchClock() {
  final watch = Stopwatch()..start();
  return () => watch.elapsed;
}

/// Pratik modunun durumu: rastgele seed, seçilen günün kuralı ya da zamana
/// karşı modu, geri alma, mod başına rekor.
///
/// Oyun kuralları tamamen `core` içinde. Bu sınıf yalnızca hangi oyunun
/// oynandığını, geçmişini ve (zamana karşı modda) saati tutar.
class PracticeController extends ChangeNotifier {
  PracticeController({
    Random? random,
    DailyRule rule = DailyRule.classic,
    bool timed = false,
    ScoreRecords? records,
    Elapsed? clock,
  }) : _random = random ?? Random(),
       _records = records ?? MemoryScoreRecords(),
       _clock = clock ?? _stopwatchClock(),
       _fixed = null,
       analyticsCategory = 'practice' {
    _start(rule, timed: timed);
  }

  /// Günlük bulmaca: sunucudan gelen sabit [puzzle], geri alma ve yeni oyun
  /// yok. [moves] verilirse oyun o hamlelerden devam eder (yarıda kalan
  /// resmî deneme). Hamle bütçeli; süreli günlük yok.
  PracticeController.fixed({
    required Puzzle puzzle,
    required DailyRule rule,
    String moves = '',
  }) : _random = Random(),
       _records = MemoryScoreRecords(),
       _clock = _stopwatchClock(),
       _fixed = puzzle,
       analyticsCategory = 'daily' {
    _start(rule, timed: false);
    for (final code in moves.split('')) {
      final out = _game.move(Direction.fromCode(code));
      if (!out.valid) break;
      _game = out.game;
      _breakdown = _breakdown.add(out);
      _moves.write(code);
    }
    if (_game.isOver) _finish();
  }

  /// Sabit bulmaca (günlük). `null`: pratik, seed rastgele.
  final Puzzle? _fixed;

  /// Analitik olaylarının kategorisi: `practice` ya da `daily`.
  final String analyticsCategory;

  /// Bu oyunda oynanan hamleler (`L`, `R`, `U`, `D`). Sunucuya gönderilen
  /// dizi budur.
  final StringBuffer _moves = StringBuffer();

  final Random _random;
  final ScoreRecords _records;
  final Elapsed _clock;
  final List<({Game game, ScoreBreakdown breakdown})> _history = [];

  late DailyRule _rule;
  late bool _timed;
  late int _seed;
  late Game _game;
  late ScoreBreakdown _breakdown;
  late int _bestBefore;
  int _generation = 0;
  bool _hasGame = false;

  /// Oyunun başından beri geçen gerçek süre ve geri alma sayısı (analitik).
  final Stopwatch _watch = Stopwatch();
  int _undos = 0;

  // --- Saat (zamana karşı) ---
  /// Saat son başladığında kalan süre.
  Duration _left = timedLimit;

  /// Saat çalışıyorsa başladığı an ([_clock] cinsinden).
  Duration? _runningSince;
  bool _started = false;
  bool _timeUp = false;
  Timer? _ticker;
  int _lastSecond = -1;
  Duration _lastBonus = Duration.zero;
  int _bonusCount = 0;

  DailyRule get rule => _rule;

  /// Oynanan hamle dizisi, ör. `LURD`.
  String get moves => _moves.toString();

  /// Günlük bulmaca mı?
  bool get isFixed => _fixed != null;

  /// Bu oyunda geçen süre (uygulama açıkken).
  Duration get elapsed => _watch.elapsed;

  /// Süreli mi? Süreli oyunda hamle sınırı yok; kural yine seçilen kuraldır.
  bool get timed => _timed;
  int get seed => _seed;
  Game get game => _game;
  ScoreBreakdown get breakdown => _breakdown;

  /// Zamana karşı modda geri alma yok: süreyle birlikte istismar edilir.
  bool get canUndo => !_timed && _fixed == null && _history.isNotEmpty;

  /// Oyun bitti mi: tahta tıkandı, hamle bitti ya da süre doldu.
  bool get isOver => _game.isOver || _timeUp;

  /// Süre doldu mu (yalnızca zamana karşı).
  bool get timeUp => _timeUp;

  /// Saat çalışıyor mu? İlk hamlede başlar; duraklatılabilir.
  bool get clockRunning => _runningSince != null;

  /// Kalan süre. Zamana karşı modda değilse [timedLimit].
  Duration get timeLeft {
    final since = _runningSince;
    if (since == null) return _left;
    final left = _left - (_clock() - since);
    return left.isNegative ? Duration.zero : left;
  }

  /// Son kazanılan ek süre ve kaç kez kazanıldığı (arayüz efekti için).
  Duration get lastBonus => _lastBonus;
  int get bonusCount => _bonusCount;

  /// Rekorların tutulduğu anahtar: kuralın adı, süreliyse `.timed` ekli
  /// (ör. `stones`, `stones.timed`).
  String get recordKey => _timed ? '${_rule.name}.timed' : _rule.name;

  /// Bu oyun başlamadan önceki rekor (bu mod için). 0: henüz rekor yok.
  int get bestBefore => _bestBefore;

  /// Bu oyun önceki rekoru geçti mi? İlk oyunda rekor olmadığı için `false`.
  bool get isNewRecord => _bestBefore > 0 && _game.score > _bestBefore;

  /// Tahta hamle dışında bir yolla (yeni oyun, geri alma) değiştiğinde artar.
  /// Tahta görünümü bunu görünce animasyonsuz yeniden kurulur.
  int get generation => _generation;

  /// Yeni oyun. Verilmeyen [rule] ve [timed] mevcut oyundaki gibi kalır.
  void newGame([DailyRule? rule, bool? timed]) {
    assert(_fixed == null, 'Günlük bulmacada yeni oyun yok');
    _start(rule ?? _rule, timed: timed ?? _timed);
    notifyListeners();
  }

  /// Hamleyi uygular. Geçersiz hamlede ya da oyun bittiyse durum değişmez.
  MoveOutcome move(Direction direction) {
    if (isOver) return MoveOutcome.invalid(_game, direction);
    final outcome = _game.move(direction);
    if (outcome.valid) {
      _history.add((game: _game, breakdown: _breakdown));
      _game = outcome.game;
      _breakdown = _breakdown.add(outcome);
      _moves.write(direction.code);
      if (_timed) _afterTimedMove(outcome);
      if (isOver) _finish();
      notifyListeners();
    }
    return outcome;
  }

  void undo() {
    if (!canUndo) return;
    final last = _history.removeLast();
    _game = last.game;
    _breakdown = last.breakdown;
    final m = moves;
    _moves
      ..clear()
      ..write(m.substring(0, m.length - 1));
    _generation++;
    _undos++;
    Analytics.event(analyticsCategory, 'undo', name: recordKey);
    notifyListeners();
  }

  /// Uygulama arka plana geçince saati durdur.
  void pause() {
    if (_runningSince == null) return;
    _left = timeLeft;
    _runningSince = null;
    _ticker?.cancel();
    _ticker = null;
    notifyListeners();
  }

  /// Uygulama öne gelince saati sürdür (oyun başlamışsa ve bitmemişse).
  void resume() {
    if (!_timed || !_started || isOver || _runningSince != null) return;
    _runClock();
    notifyListeners();
  }

  /// Saati kontrol eder: süre dolduysa oyunu bitirir, saniye değiştiyse
  /// dinleyicilere haber verir. Saat çalışırken kendiliğinden çağrılır.
  void tick() {
    if (_runningSince == null) return;
    final left = timeLeft;
    if (left == Duration.zero) {
      _left = Duration.zero;
      _runningSince = null;
      _ticker?.cancel();
      _ticker = null;
      _timeUp = true;
      _finish();
      notifyListeners();
      return;
    }
    final second = left.inMilliseconds ~/ 1000;
    if (second != _lastSecond) {
      _lastSecond = second;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _afterTimedMove(MoveOutcome outcome) {
    if (!_started) {
      _started = true;
      _runClock();
    }
    final best = outcome.merges.fold(
      0,
      (m, e) => e.result.value > m ? e.result.value : m,
    );
    final bonus = best >= 128
        ? bigMergeBonus
        : outcome.combo >= 2
        ? comboBonus
        : Duration.zero;
    if (bonus > Duration.zero && _runningSince != null) {
      _left = timeLeft + bonus;
      _runningSince = _clock();
      _lastBonus = bonus;
      _bonusCount++;
    }
  }

  void _runClock() {
    _runningSince = _clock();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), (_) => tick());
  }

  void _finish() {
    if (_runningSince != null) pause();
    _records.submit(recordKey, _game.score);
    _watch.stop();
    final key = recordKey;
    final reason = _timeUp
        ? 'time'
        : _game.movesLeft <= 0
        ? 'budget'
        : 'stuck';
    void e(String action, num value) =>
        Analytics.event(analyticsCategory, action, name: key, value: value);
    e('complete', _game.score);
    e('max_tile', _game.maxTile);
    e('moves', _game.movesUsed);
    e('seconds', _watch.elapsed.inSeconds);
    e('undos', _undos);
    Analytics.event(analyticsCategory, 'end_reason', name: '$key.$reason');
    if (isNewRecord) e('record', _game.score);
  }

  void _start(DailyRule rule, {required bool timed}) {
    // Bitmeden bırakılan oyun (yeni oyun ya da kural değişikliği).
    if (_hasGame && !isOver && _game.movesUsed > 0) {
      Analytics.event(
        analyticsCategory,
        'abandon',
        name: recordKey,
        value: _game.movesUsed,
      );
    }
    _hasGame = true;
    _ticker?.cancel();
    _ticker = null;
    _rule = rule;
    _timed = timed;
    // uint32 seed. `1 << 32` web'de taşabileceği için sabit yazıldı.
    final fixed = _fixed;
    _seed = fixed?.seed ?? _random.nextInt(0x100000000);
    final puzzle = fixed ?? buildPuzzle(_seed, _rule);
    _game = Game.start(
      timed
          ? Puzzle(
              seed: puzzle.seed,
              size: puzzle.size,
              moveBudget: timedMoveBudget,
              rules: puzzle.rules,
              walls: puzzle.walls,
              stones: puzzle.stones,
            )
          : puzzle,
    );
    _breakdown = const ScoreBreakdown();
    _bestBefore = _records.best(recordKey);
    _history.clear();
    _moves.clear();
    _left = timedLimit;
    _runningSince = null;
    _started = false;
    _timeUp = false;
    _lastSecond = -1;
    _lastBonus = Duration.zero;
    _bonusCount = 0;
    _generation++;
    _undos = 0;
    _watch
      ..reset()
      ..start();
    Analytics.event(analyticsCategory, 'start', name: recordKey);
  }
}
