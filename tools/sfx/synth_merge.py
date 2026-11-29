"""Birleşme seslerinin nota bankasını sentezler (GDD 04 §4).

Ses: neşeli bir "tok-tık". Önce odun üstüne yumuşak bir "tok" (uyumsuz
kipli odun gövdesi, çok hafif lif çatlaması), 35 ms sonra bir beşli üstte
küçük bir tahta blok "tık"ı.

Banka (`note_<midi>.wav`, 48 kHz, 16 bit, mono): müzik La majörde başlar,
coşku kademesinde Si majöre çıkar; iki tonun da akor sesleri E3–B5
arasında. Kural `flutter-app/lib/feedback/melody.dart` ile aynı: Do'ya göre
55–86 arası, Do majör + Re majör perde sınıfları, sonra 3 yarım ses aşağı.
Hangi birleşmede hangi notanın çalacağına oyun karar verir.

Tık sesi olmaması için (kulaklıkta duyuluyordu):
  * vuruş yumuşak bir darbeyle başlar (gürültü değil),
  * çatlama gürültüsü 0,6 ms'de yükselir ve iki kez süzülür,
  * kuyruk kesilmez; son 150 ms'de sıfıra yumuşak iner,
  * 20 Hz altı (DC) atılır, 16 bit'e TPDF titreşimiyle yuvarlanır,
  * her dosya yazılmadan önce `_check` ile denetlenir.

Yalnızca Python standart kütüphanesi. Çıktı deterministik (sabit tohum):

    python3 tools/sfx/synth_merge.py
"""

import math
import random
import struct
import wave
from pathlib import Path

SR = 48000
OUT = Path(__file__).resolve().parents[2] / "flutter-app" / "assets" / "sfx"

CRACK = 0.05  # lif çatlamasının payı
PEAK = 0.5  # kombo notaları üst üste binince taşmasın diye pay
LENGTH = 0.4  # sn
FADE = 0.15  # sn


def _lowpass(x: list[float], a: float) -> list[float]:
    y, out = 0.0, []
    for v in x:
        y += a * (v - y)
        out.append(y)
    return out


def _resonate(x: list[float], f: float, tau: float, amp: float) -> list[float]:
    """İki kutuplu rezonatör: f frekansında çınlar, tau sürede söner."""
    r = math.exp(-1 / (tau * SR))
    c = 2 * r * math.cos(2 * math.pi * f / SR)
    y1 = y2 = 0.0
    out = []
    for v in x:
        y = c * y1 - r * r * y2 + v
        out.append(amp * y)
        y2, y1 = y1, y
    return out


# Melody ile aynı (flutter-app/lib/feedback/melody.dart).
REF_LOW, REF_HIGH = 55, 86
TRANSPOSE = -3
_CLASSES = {0, 1, 2, 4, 5, 6, 7, 9, 11}  # Do majör ∪ Re majör

# Odun gövdesinin kipleri (oran, güç, sönüş sn): uyumsuz, üsttekiler kısa.
WOOD = [(1, 1, 0.07), (1.83, 0.6, 0.05), (2.9, 0.4, 0.035), (4.4, 0.25, 0.02),
        (6.7, 0.12, 0.012)]
# Küçük "tık": perdesi daha belirgin tahta blok (1× ve 3× baskın).
BLOCK = [(1, 1, 0.09), (3.0, 0.35, 0.04), (4.4, 0.12, 0.02), (6.7, 0.05, 0.01)]

TICK_DELAY = 0.035  # sn: "tık" "tok"tan bu kadar sonra
TICK_GAIN = 0.45


def notes() -> list[int]:
    """Bankadaki notalar (MIDI)."""
    return [
        m + TRANSPOSE for m in range(REF_LOW, REF_HIGH + 1) if m % 12 in _CLASSES
    ]


def _hz(midi: int) -> float:
    return 440.0 * 2 ** ((midi - 69) / 12)


def _body(f: float, n: int, modes) -> list[float]:
    """Yumuşak darbeyle (1,2 ms yarım sinüs) uyarılan rezonatörler."""
    exc = [0.0] * n
    width = SR * 0.0012
    for i in range(int(width)):
        exc[i] = math.sin(math.pi * i / width)
    out = [0.0] * n
    for ratio, amp, tau in modes:
        for i, v in enumerate(_resonate(exc, f * ratio, tau, amp / ratio**0.5)):
            out[i] += v
    m = max(abs(v) for v in out)
    return [v / m for v in out]


def synth(midi: int) -> list[float]:
    rng = random.Random(midi)
    f = _hz(midi)
    n = int(SR * LENGTH)

    # "tok" ve 35 ms sonra bir beşli üstte küçük "tık".
    tok = _body(f, n, WOOD)
    tick = _body(f * 1.5, n, BLOCK)
    off = int(SR * TICK_DELAY)
    out = [tok[i] + (TICK_GAIN * tick[i - off] if i >= off else 0.0) for i in range(n)]

    # Lif çatlaması: yumuşak başlayan, bant geçiren süzgeçten geçmiş gürültü.
    c = [
        rng.uniform(-1, 1)
        * min(1.0, i / (SR * 0.0006))
        * math.exp(-i / (SR * 0.0025))
        for i in range(int(SR * 0.016))
    ]
    c = _lowpass(_lowpass(c, 0.37), 0.37)
    low = _lowpass(c, 0.14)
    for i in range(len(c)):
        out[i] += CRACK * 3 * (c[i] - low[i])

    # DC at (20 Hz yüksek geçiren).
    a = 1 - 2 * math.pi * 20 / SR
    y = prev = 0.0
    for i, v in enumerate(out):
        y = a * (y + v - prev)
        prev = v
        out[i] = y

    # Kuyruk sıfıra yumuşak iner (smoothstep).
    r = int(SR * FADE)
    for i in range(r):
        x = i / r
        out[n - 1 - i] *= x * x * (3 - 2 * x)

    m = max(abs(v) for v in out)
    return [v * PEAK / m for v in out]


def _check(name: str, s: list[float]) -> None:
    """Tık ve taşma denetimi."""
    assert max(abs(v) for v in s) <= PEAK + 1e-9, f"{name}: taşma"
    assert abs(s[0]) < 1e-3 and abs(s[-1]) < 1e-6, f"{name}: uçta kesilme"
    tail = s[-int(SR * 0.05):]
    step = max(abs(tail[i] - tail[i - 1]) for i in range(1, len(tail)))
    assert step < 1e-3, f"{name}: kuyrukta sıçrama {step}"


def write(path: Path, samples: list[float]) -> None:
    rng = random.Random(1)
    frames = b"".join(
        struct.pack(
            "<h",
            max(-32767, min(32767, round(s * 32767 + rng.random() - rng.random()))),
        )
        for s in samples
    )
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(frames)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("*.wav"):
        old.unlink()
    for m in notes():
        name = f"note_{m}.wav"
        s = synth(m)
        _check(name, s)
        write(OUT / name, s)
    print(f"{len(notes())} nota: {OUT}")


if __name__ == "__main__":
    main()
