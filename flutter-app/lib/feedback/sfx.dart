import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'melody.dart';

/// Ses efektleri (GDD 04 §4). Şimdilik yalnızca birleşme sesi; kayma,
/// taş, oyun sonu ve buton sesleri v1.1'de.
///
/// Birleşme: neşeli bir odun "tok-tık"ı. Hangi notanın çalacağına [Melody]
/// karar verir: akor ilerleyişi üstünde, oynadıkça kendiliğinden bir ezgi.
/// Notalar `assets/sfx/note_<midi>.wav` (`tools/sfx/synth_merge.py` üretir).
/// Müzik oyun ilerledikçe (hamle bütçesi ya da süre) heyecanlanır.
abstract final class Sfx {
  /// Ses açık mı. Kullanıcı ayarı; cihazda saklanır.
  static final enabled = ValueNotifier<bool>(true);

  static const _prefsKey = 'settings.sound';

  static final _melody = Melody();

  static final Map<int, AudioSource> _notes = {};
  static SharedPreferences? _prefs;

  /// Ayarı okur, ses motorunu açar ve notaları yükler. Başarısız olursa
  /// (testler, desteklenmeyen platform) oyun sessiz devam eder.
  static Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      enabled.value = _prefs!.getBool(_prefsKey) ?? true;
      final soloud = SoLoud.instance;
      await soloud.init(sampleRate: 48000, bufferSize: 512);
      for (final m in Melody.bank) {
        _notes[m] = await soloud.loadAsset('assets/sfx/note_$m.wav');
      }
    } catch (e) {
      debugPrint('Ses açılamadı: $e');
    }
  }

  static void setEnabled(bool value) {
    enabled.value = value;
    _prefs?.setBool(_prefsKey, value);
  }

  /// Geçerli hamle. [progress]: oyunun ne kadarı geçti (0–1); [finale]:
  /// son düzlük (son 3 hamle ya da son 10 sn). Oyun bu hamleyle bittiyse
  /// notaların ardından kapanış çalar.
  static void onMove(
    MoveOutcome outcome, {
    required double progress,
    required bool finale,
  }) {
    if (!outcome.valid) return;
    final notes = _melody.onMove(
      valuesOf(outcome),
      progress: progress,
      finale: finale,
    );
    _schedule(notes);
    if (outcome.game.isOver) {
      final after = notes.isEmpty
          ? Duration.zero
          : notes.last.at + const Duration(milliseconds: 250);
      _schedule([
        for (final n in _melody.ending()) (at: n.at + after, midi: n.midi),
      ]);
    }
  }

  /// Süre doldu: kapanış.
  static void ending() => _schedule(_melody.ending());

  /// Yeni oyun: ezgi baştan, sakin kademeden.
  static void newGame() => _melody.reset();

  static void _schedule(List<MelodyNote> notes) {
    if (!enabled.value || _notes.isEmpty) return;
    for (final n in notes) {
      final source = _notes[n.midi];
      if (source == null) continue;
      if (n.at == Duration.zero) {
        _play(source);
      } else {
        Timer(n.at, () => _play(source));
      }
    }
  }

  /// Hamledeki birleşmelerin kare değerleri.
  @visibleForTesting
  static List<int> valuesOf(MoveOutcome outcome) => [
    for (final m in outcome.merges) m.result.value,
  ];

  static void _play(AudioSource source) {
    if (!enabled.value) return;
    try {
      SoLoud.instance.play(source, volume: 0.85);
    } catch (e) {
      debugPrint('Ses çalınamadı: $e');
    }
  }
}
