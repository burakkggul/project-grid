import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';

import '../online/api.dart';
import '../practice/practice_controller.dart';
import 'daily_store.dart';

/// Günlük modun durumu.
enum DailyPhase {
  /// Sunucudan bugünün bilgisi bekleniyor.
  loading,

  /// Bugünün bulmacası belli, resmî deneme başlamadı.
  ready,

  /// Oyun sürüyor (ya da bitti, gönderim bekliyor).
  playing,

  /// Gönderildi, sonuç elde.
  done,

  /// Sunucuya ulaşılamadı ve oynanacak yerel oyun yok.
  offline,

  /// Beklenmeyen sunucu hatası.
  error,
}

/// Gönderimin durumu (oyun bittikten sonra).
enum SubmitState { idle, sending, pending }

/// Günlük bulmaca: başlatma, yerelde devam, gönderim ve yeniden deneme
/// (GDD 02 §1, 05 §7). Ekranlar bunu dinler.
class DailySession extends ChangeNotifier {
  DailySession({
    required this.api,
    required this.store,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Api api;
  final DailyStore store;
  final DateTime Function() _now;

  DailyPhase _phase = DailyPhase.loading;
  DailyPhase get phase => _phase;

  SubmitState _submit = SubmitState.idle;
  SubmitState get submitState => _submit;

  /// Sunucunun `today` yanıtı (çevrimdışıysa `null`).
  Map<String, Object?>? _today;

  /// Bugünün (ya da gönderilmeyi bekleyen dünün) yerel kaydı.
  DailyEntry? _entry;
  DailyEntry? get entry => _entry;

  PracticeController? _controller;

  /// Oyunun denetleyicisi ([DailyPhase.playing] ve sonrasında).
  PracticeController? get controller => _controller;

  /// `today` yanıtının geldiği an; geri sayım için.
  DateTime _todayFetched = DateTime.now();

  int get puzzleNo =>
      _entry?.puzzleNo ?? (_today?['puzzleNo'] as num?)?.toInt() ?? 0;

  DailyRule get rule => DailyRule.fromName(
    _entry?.rule ?? _today?['rule'] as String? ?? 'classic',
  );

  /// Bugünün UTC günü (`YYYY-MM-DD`).
  String get todayDate => _today?['date'] as String? ?? _utcDate(_now());

  Map<String, Object?>? get result => _entry?.result;

  /// Sonraki bulmacaya kalan süre (sunucunun saatine göre).
  Duration get timeToNext {
    final secs = (_today?['secondsLeft'] as num?)?.toInt();
    if (secs == null) {
      final now = _now().toUtc();
      return DateTime.utc(now.year, now.month, now.day + 1).difference(now);
    }
    final left = Duration(seconds: secs) - _now().difference(_todayFetched);
    return left.isNegative ? Duration.zero : left;
  }

  /// Bugünün bilgisini alır, yerel kaydı yükler, bekleyen gönderimi dener.
  Future<void> load() async {
    _setPhase(DailyPhase.loading);
    _entry = store.read();
    try {
      _today = await api.today();
      _todayFetched = _now();
    } on OfflineException {
      _today = null;
    } on ApiException {
      _today = null;
    }
    // Dünden kalan, gönderilmemiş oyun: o ana kadarki hamlelerle gönderilir
    // (GDD 02 §1).
    final e = _entry;
    if (e != null && !e.submitted && e.date != todayDate) {
      await _send(e);
    }
    _resume();
  }

  void _resume() {
    final e = _entry;
    if (e != null && e.date == todayDate) {
      if (e.submitted) {
        _ensureController(e);
        _setPhase(DailyPhase.done);
        return;
      }
      _ensureController(e);
      _setPhase(DailyPhase.playing);
      if (_controller!.isOver) unawaited(submit());
      return;
    }
    _setPhase(_today == null ? DailyPhase.offline : DailyPhase.ready);
  }

  /// Resmî denemeyi başlatır: seed sunucudan gelir (internet gerekir).
  Future<void> start() async {
    try {
      final s = await api.start(todayDate);
      final e = DailyEntry(
        date: s['date']! as String,
        puzzleNo: (s['puzzleNo']! as num).toInt(),
        rule: s['rule']! as String,
        puzzle: (s['puzzle']! as Map).cast<String, Object?>(),
        // Başka bir kurulumda zaten gönderilmiş olabilir.
        result: (s['result'] as Map?)?.cast<String, Object?>(),
      );
      _entry = e;
      await store.write(e);
      _resume();
    } on OfflineException {
      _setPhase(DailyPhase.offline);
    } on ApiException {
      _setPhase(DailyPhase.error);
    }
  }

  void _ensureController(DailyEntry e) {
    if (_controller != null) return;
    final c = PracticeController.fixed(
      puzzle: Puzzle.fromJson(e.puzzle),
      rule: DailyRule.fromName(e.rule),
      // Gönderilmiş oyunda sunucunun kaydı esas (başka cihazda oynanmış
      // olabilir); hamleler yerelde yoksa tahta başlangıçta kalır.
      moves: e.moves,
    );
    c.addListener(_onController);
    _controller = c;
  }

  int _savedMoves = -1;
  Duration _savedElapsed = Duration.zero;

  /// Her hamle kaydedilir; oyun bitince gönderilir.
  void _onController() {
    final c = _controller!;
    final e = _entry;
    if (e == null || e.submitted) return;
    if (c.moves.length != _savedMoves) {
      _savedMoves = c.moves.length;
      final elapsed = c.elapsed;
      final duration = e.durationMs + (elapsed - _savedElapsed).inMilliseconds;
      _savedElapsed = elapsed;
      _entry = e.copyWith(moves: c.moves, durationMs: duration);
      unawaited(store.write(_entry!));
    }
    if (c.isOver && _submit == SubmitState.idle) unawaited(submit());
  }

  /// Oyunu gönderir. Çevrimdışıysa bekler; [retry] ya da sonraki açılış
  /// yeniden dener.
  Future<void> submit() async {
    final e = _entry;
    if (e == null || e.submitted || _submit == SubmitState.sending) return;
    _submit = SubmitState.sending;
    notifyListeners();
    final ok = await _send(e);
    _submit = ok ? SubmitState.idle : SubmitState.pending;
    if (ok && e.date == todayDate) {
      _setPhase(DailyPhase.done);
    } else {
      notifyListeners();
    }
  }

  Future<void> retry() => _phase == DailyPhase.playing ? submit() : load();

  Future<bool> _send(DailyEntry e) async {
    try {
      final r = await api.submit(e.date, e.moves, durationMs: e.durationMs);
      _entry = e.copyWith(result: r);
      await store.write(_entry!);
      return true;
    } on OfflineException {
      return false;
    } on ApiException catch (err) {
      // 409: bu gün başka bir diziyle zaten gönderilmiş (başka cihaz),
      // 410: süre geçti. İkisinde de yeniden denemenin anlamı yok; start
      // sunucudaki sonucu getirir.
      if (err.status == 409 || err.status == 410) {
        if (e.date == todayDate) {
          try {
            final s = await api.start(e.date);
            final r = (s['result'] as Map?)?.cast<String, Object?>();
            if (r != null) {
              _entry = e.copyWith(result: r);
              await store.write(_entry!);
              return true;
            }
          } on Object {
            // Aşağıda kayıt kapanır.
          }
        }
        if (e.date == todayDate) return false;
        // Geçmiş günün kaydı kapatılır: bir daha denenmez.
        _entry = e.copyWith(result: const {'lost': true});
        await store.write(_entry!);
        return true;
      }
      return false;
    }
  }

  Future<Map<String, Object?>> leaderboard({String scope = 'global'}) =>
      api.leaderboard(todayDate, scope: scope);

  void _setPhase(DailyPhase p) {
    _phase = p;
    notifyListeners();
  }

  @override
  void dispose() {
    _controller?.removeListener(_onController);
    _controller?.dispose();
    super.dispose();
  }

  static String _utcDate(DateTime t) {
    final u = t.toUtc();
    return '${u.year.toString().padLeft(4, '0')}-'
        '${u.month.toString().padLeft(2, '0')}-'
        '${u.day.toString().padLeft(2, '0')}';
  }
}
