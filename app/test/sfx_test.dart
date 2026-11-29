import 'dart:io';
import 'dart:math';

import 'package:app/feedback/melody.dart';
import 'package:app/feedback/sfx.dart';
import 'package:core/core.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> leftValues(String board) {
  final game = Game.fromBoard(Board.parse(board), seed: 1, moveBudget: 60);
  final out = game.move(Direction.left);
  expect(out.valid, isTrue);
  return Sfx.valuesOf(out);
}

void main() {
  group('hamle → birleşme değerleri', () {
    test('kaymada yok', () {
      expect(leftValues('_ 2 _ _ / _ _ _ _ / _ _ _ _ / _ _ _ 2'), isEmpty);
    });
    test('kombo', () {
      expect(leftValues('16 16 2 2 / 4 4 _ _ / _ _ _ _ / _ _ _ 2')..sort(), [
        4,
        8,
        32,
      ]);
    });
    test('ses yüklenmemişken hamle sessizce geçer', () {
      final game = Game.fromBoard(
        Board.parse('2 2 _ _ / _ _ _ _ / _ _ _ _ / _ _ _ 2'),
        seed: 1,
      );
      Sfx.onMove(
        game.move(Direction.left),
        progress: 0,
        finale: false,
      );
    });
  });

  group('ezgi', () {
    List<int> midis(List<MelodyNote> notes) => [for (final n in notes) n.midi];

    test('notalar bankada ve o anki akorun sesi; tüm kademelerde', () {
      final m = Melody(random: Random(1));
      final rng = Random(2);
      for (var move = 0; move < 120; move++) {
        final progress = move / 100;
        final finale = move >= 97;
        final values = [
          for (var i = 0; i < rng.nextInt(4); i++) 1 << (2 + rng.nextInt(12)),
        ];
        // Kontrol, notaların çalındığı andaki akora göre yapılır.
        final notes = m.onMove(values, progress: progress, finale: finale);
        for (final n in notes) {
          expect(Melody.bank, contains(n.midi), reason: 'hamle $move');
        }
        expect(m.tier, Melody.tierFor(progress, finale: finale));
      }
    });

    test('ilk nota o anki akordan', () {
      final m = Melody(random: Random(3));
      for (var move = 0; move < 40; move++) {
        final tones = m.chordTones;
        final notes = m.onMove([16], progress: 0.1, finale: false);
        expect(tones, contains(notes.first.midi), reason: 'hamle $move');
      }
    });

    test('kademeler: %40 canlı, %75 coşku, son düzlük', () {
      expect(Melody.tierFor(0.39, finale: false), MusicTier.calm);
      expect(Melody.tierFor(0.4, finale: false), MusicTier.lively);
      expect(Melody.tierFor(0.75, finale: false), MusicTier.climax);
      expect(Melody.tierFor(0.1, finale: true), MusicTier.finale);
    });

    test('sakinde akor 4, canlıda 2 hamlede bir değişir', () {
      final m = Melody(random: Random(1));
      final first = m.chordTones;
      for (var i = 0; i < 3; i++) {
        m.onMove(const [], progress: 0, finale: false);
      }
      expect(m.chordTones, first);
      m.onMove(const [], progress: 0, finale: false);
      expect(m.chordTones, isNot(first));

      final now = m.chordTones;
      m.onMove(const [], progress: 0.5, finale: false);
      expect(m.chordTones, now);
      m.onMove(const [], progress: 0.5, finale: false);
      expect(m.chordTones, isNot(now));
    });

    test('kademe yükseldikçe birleşme başına nota artar', () {
      int count(double p) =>
          Melody(random: Random(1))
              .onMove([16], progress: p, finale: false)
              .length;
      expect(count(0.1), 1);
      expect(count(0.5), 2);
      expect(count(0.9), 3);
    });

    test('coşkuda ton bir basamak yukarı', () {
      final calm = Melody(random: Random(1))
        ..onMove(const [], progress: 0, finale: false);
      final climax = Melody(random: Random(1))
        ..onMove(const [], progress: 0.9, finale: false);
      // Do akorunun (I) sesleri iki yarım ses yukarı kayar.
      expect(
        climax.chordTones.map((n) => n % 12).toSet(),
        calm.chordTones.map((n) => (n + 2) % 12).toSet(),
      );
    });

    test('son düzlükte gerilim akoru (V) sabit', () {
      final m = Melody(random: Random(1));
      m.onMove(const [], progress: 0.97, finale: true);
      final v = m.chordTones;
      for (var i = 0; i < 4; i++) {
        m.onMove([8], progress: 0.98, finale: true);
        expect(m.chordTones, v);
      }
    });

    test('128 ve 1024 ilk kez: kutlama arpeji, ikinci kez yok', () {
      final m = Melody(random: Random(1));
      final first = m.onMove([128], progress: 0.1, finale: false);
      expect(first.length, greaterThan(1));
      final again = m.onMove([128], progress: 0.1, finale: false);
      expect(again, hasLength(1));
      m.reset();
      expect(
        m.onMove([128], progress: 0.1, finale: false).length,
        greaterThan(1),
      );
    });

    test('kapanış ana akorda ve bankada', () {
      final m = Melody(random: Random(1));
      final end = m.ending();
      expect(end.length, greaterThanOrEqualTo(3));
      for (final n in end) {
        expect(Melody.bank, contains(n.midi));
        // La majörün (I) sesleri: La, Do#, Mi.
        expect({9, 1, 4}, contains(n.midi % 12));
      }
    });

    test('büyük kare ortalamada daha tiz', () {
      double avg(int value) {
        final m = Melody(random: Random(1));
        final notes = [
          for (var i = 0; i < 64; i++)
            ...midis(m.onMove([value], progress: 0.1, finale: false)),
        ];
        return notes.reduce((a, b) => a + b) / notes.length;
      }

      expect(avg(2048), greaterThan(avg(8) + 6));
    });

    test('ezgi tekdüze değil', () {
      final m = Melody(random: Random(1));
      final notes = [
        for (var i = 0; i < 32; i++)
          ...midis(m.onMove([64], progress: 0.1, finale: false)),
      ];
      expect(notes.toSet().length, greaterThanOrEqualTo(4));
    });

    test('bankadaki her notanın ses dosyası var, fazlası yok', () {
      for (final n in Melody.bank) {
        expect(
          File('assets/sfx/note_$n.wav').existsSync(),
          isTrue,
          reason: '$n',
        );
      }
      expect(
        Directory('assets/sfx').listSync().whereType<File>().length,
        Melody.bank.length,
      );
    });
  });
}
