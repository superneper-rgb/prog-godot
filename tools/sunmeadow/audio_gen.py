## Sunmeadow Keep music & whimsical SFX synthesizer (Stewart-Copeland-inspired upbeat marimba,
## harpsichord/lute arpeggios, bouncy pizzicato bass, hand-drums/woodblocks, and cheerful chimes).
import os
import math
import wave
import numpy as np
from scipy.signal import butter, sosfilt

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sunmeadow", "audio")
os.makedirs(OUT, exist_ok=True)

SR = 44100


def mtof(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def write_wav(name: str, audio: np.ndarray, stereo: bool = False) -> None:
    peak = float(np.max(np.abs(audio)))
    if peak > 0.94:
        audio = audio * (0.92 / peak)
    pcm = np.clip(audio * 32767.0, -32767.0, 32767.0).astype(np.int16)
    p = os.path.join(OUT, f"{name}.wav")
    with wave.open(p, "wb") as wf:
        wf.setnchannels(2 if stereo else 1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"wrote {name}.wav ({len(audio) / SR:.2f}s)")


def marimba_note(freq: float, dur: float, amp: float = 0.5) -> np.ndarray:
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 9.5) * (1.0 - np.exp(-t * 280.0))
    # Marimba woody harmonics (1x, 4x transient knock, soft 2x)
    y = (
        np.sin(2.0 * np.pi * freq * t) * 0.80
        + np.sin(2.0 * np.pi * freq * 4.0 * t) * np.exp(-t * 36.0) * 0.24
        + np.sin(2.0 * np.pi * freq * 2.0 * t) * np.exp(-t * 18.0) * 0.10
    )
    return y * env * amp


def harpsichord_note(freq: float, dur: float, amp: float = 0.25) -> np.ndarray:
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 7.5) * (1.0 - np.exp(-t * 350.0))
    ph = (t * freq) % 1.0
    saw = 2.0 * ph - 1.0
    pulse = np.where(ph < 0.22, 1.0, -1.0)
    raw = saw * 0.55 + pulse * 0.45
    sos = butter(2, min(4200.0, freq * 6.5) / (SR * 0.5), btype="low", output="sos")
    return sosfilt(sos, raw) * env * amp


def pizz_bass(freq: float, dur: float, amp: float = 0.45) -> np.ndarray:
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 8.0) * (1.0 - np.exp(-t * 200.0))
    y = np.sin(2.0 * np.pi * freq * t) * 0.78 + np.sin(2.0 * np.pi * freq * 2.0 * t) * np.exp(-t * 14.0) * 0.26
    return y * env * amp


def flute_note(freq: float, dur: float, amp: float = 0.28) -> np.ndarray:
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    att = np.minimum(1.0, t / 0.045)
    rel = np.minimum(1.0, np.maximum(0.0, (dur - t) / 0.06))
    vib = 1.0 + 0.004 * np.sin(2.0 * np.pi * 5.2 * t)
    ph = np.cumsum(freq * vib / SR) * 2.0 * np.pi
    y = np.sin(ph) * 0.85 + np.sin(2.0 * ph) * 0.14
    return y * att * rel * amp


def woodblock(freq: float, amp: float = 0.28) -> np.ndarray:
    n = int(SR * 0.09)
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 48.0)
    return (np.sin(2.0 * np.pi * freq * t) + 0.35 * np.sin(2.0 * np.pi * freq * 1.52 * t)) * env * amp


def bongo(freq: float, amp: float = 0.34) -> np.ndarray:
    n = int(SR * 0.18)
    t = np.arange(n, dtype=np.float64) / SR
    f = freq * (1.0 + 0.42 * np.exp(-t * 45.0))
    ph = np.cumsum(f / SR) * 2.0 * np.pi
    return np.sin(ph) * np.exp(-t * 16.0) * amp


def shaker(rng: np.random.Generator, amp: float = 0.10) -> np.ndarray:
    n = int(SR * 0.06)
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)
    sos = butter(2, [4500.0 / (SR * 0.5), 11000.0 / (SR * 0.5)], btype="band", output="sos")
    return sosfilt(sos, noise) * np.exp(-t * 52.0) * amp


def add_at(buf: np.ndarray, sig: np.ndarray, idx: int, total: int) -> None:
    if idx < 0:
        return
    m = len(sig)
    if idx + m <= total:
        buf[idx:idx + m] += sig
    else:
        k = total - idx
        buf[idx:total] += sig[:k]
        # Wrap tail seamlessly for clean loop!
        buf[:m - k] += sig[k:]


def build_theme() -> None:
    # 16 bars at 116 BPM in F Lydian / G Mixolydian bright fairytale bounce (seamless wrap)
    bpm = 116.0
    step = 15.0 / bpm  # 16th note
    total_steps = 16 * 16  # 256 16th notes (~33.1s seamless loop)
    total_n = int(round(total_steps * step * SR))
    left = np.zeros(total_n, dtype=np.float64)
    right = np.zeros(total_n, dtype=np.float64)
    rng = np.random.default_rng(777)

    # Chord progression per bar (Fmaj7 - G/F - Em7 - Am7 | Dm7 - G7 - Cmaj7 - C6 | Fmaj7 - G - Em7 - A7 | Dm7 - G13 - Cmaj7 - G/B)
    chords = [
        [65, 69, 72, 76], [67, 71, 74, 77], [64, 67, 71, 74], [69, 72, 76, 79],
        [62, 65, 69, 72], [67, 71, 74, 77], [60, 64, 67, 71], [60, 64, 69, 72],
        [65, 69, 72, 76], [67, 71, 74, 79], [64, 67, 71, 76], [69, 73, 76, 79],
        [62, 65, 69, 74], [67, 71, 74, 76], [60, 64, 67, 71], [67, 71, 74, 77],
    ]
    basses = [41, 43, 40, 45, 38, 43, 36, 36, 41, 43, 40, 45, 38, 43, 36, 47]
    # Playful Spyro-like marimba ostinato pattern over chord tones (indices into chord)
    mar_pat = [0, 2, 1, 3, 2, 0, 3, 1, 0, 2, 3, 1, 2, 3, 1, 2]
    # Cheerful flute melody (bar, step_in_bar, midi, dur_steps)
    melody = [
        (0, 0, 81, 3), (0, 4, 79, 2), (0, 6, 76, 4), (0, 12, 77, 3),
        (1, 0, 79, 4), (1, 6, 74, 4), (1, 12, 76, 3),
        (2, 0, 79, 3), (2, 4, 76, 3), (2, 8, 74, 4), (2, 12, 72, 3),
        (3, 0, 76, 6), (3, 8, 72, 4),
        (4, 0, 77, 3), (4, 4, 76, 2), (4, 6, 74, 4), (4, 12, 72, 3),
        (5, 0, 74, 4), (5, 6, 79, 4), (5, 12, 77, 3),
        (6, 0, 76, 6), (6, 8, 74, 3), (6, 12, 72, 3),
        (7, 0, 72, 8),
        (8, 0, 81, 3), (8, 4, 83, 2), (8, 6, 84, 4), (8, 12, 81, 3),
        (9, 0, 79, 4), (9, 6, 83, 4), (9, 12, 81, 3),
        (10, 0, 79, 3), (10, 4, 76, 3), (10, 8, 74, 4), (10, 12, 76, 3),
        (11, 0, 79, 6), (11, 8, 76, 4),
        (12, 0, 77, 3), (12, 4, 79, 2), (12, 6, 81, 4), (12, 12, 77, 3),
        (13, 0, 79, 4), (13, 6, 76, 4), (13, 12, 74, 3),
        (14, 0, 72, 6), (14, 8, 76, 4), (14, 12, 79, 3),
        (15, 0, 77, 5), (15, 8, 74, 5),
    ]

    for bar in range(16):
        ch = chords[bar]
        bass_m = basses[bar]
        for s in range(16):
            idx = int(round((bar * 16 + s) * step * SR))
            # Marimba bouncy ostinato (stereo spread slightly left)
            m_note = ch[mar_pat[s]]
            mn = marimba_note(mtof(m_note), 0.34, 0.28 if s % 2 == 0 else 0.21)
            add_at(left, mn * 0.85, idx, total_n)
            add_at(right, mn * 0.65, idx, total_n)

            # Harpsichord sparkle arpeggio on off-beats & 8ths (spread right)
            if s % 2 == 0:
                hn = harpsichord_note(mtof(ch[(s // 2) % 4] + 12), 0.38, 0.14)
                add_at(left, hn * 0.62, idx, total_n)
                add_at(right, hn * 0.88, idx, total_n)

            # Bouncy pizzicato bass (syncopated Copeland groove)
            if s in (0, 3, 6, 8, 10, 14):
                bn = pizz_bass(mtof(bass_m + (12 if s in (6, 14) else 0)), 0.35, 0.36)
                add_at(left, bn * 0.8, idx, total_n)
                add_at(right, bn * 0.8, idx, total_n)

            # Playful hand percussion: bongos, woodblocks, shakers
            if s in (0, 6, 8, 11, 14):
                bg = bongo(175.0 if s in (0, 8) else 255.0, 0.24)
                add_at(left, bg * 0.78, idx, total_n)
                add_at(right, bg * 0.78, idx, total_n)
            if s in (3, 7, 13):
                wb = woodblock(880.0 if s == 7 else 1120.0, 0.15)
                add_at(left, wb * 0.55, idx, total_n)
                add_at(right, wb * 0.90, idx, total_n)
            if s % 2 == 1:
                sh = shaker(rng, 0.06)
                add_at(left, sh * 0.82, idx, total_n)
                add_at(right, sh * 0.65, idx, total_n)

    for bar, s, midi, ds in melody:
        idx = int(round((bar * 16 + s) * step * SR))
        fl = flute_note(mtof(midi), ds * step * 1.15, 0.22)
        add_at(left, fl * 0.75, idx, total_n)
        add_at(right, fl * 0.82, idx, total_n)

    stereo = np.stack([left, right], axis=-1)
    # Soft warm stereo master limit
    stereo = np.tanh(stereo * 0.95) * 0.78
    write_wav("sunmeadow_theme", stereo, stereo=True)


def build_sfx() -> None:
    rng = np.random.default_rng(42)

    # 1. Gem chime (sparkling bright crystal marimba-bell)
    y = marimba_note(mtof(84), 0.32, 0.55) + flute_note(mtof(96), 0.32, 0.22)
    write_wav("gem_chime", y)

    # 1b. Cute whimsical Glimmer-Toad & Thief warble fallback chimes (used when Gemini TTS quota is reached)
    n_tw = int(SR * 0.85)
    tw = np.zeros(n_tw, dtype=np.float64)
    for idx_i, (st_s, m, d) in enumerate([(0.0, 67, 0.14), (0.13, 72, 0.14), (0.26, 76, 0.16), (0.42, 79, 0.28)]):
        add_at(tw, flute_note(mtof(m), d, 0.28) + marimba_note(mtof(m), d, 0.32), int(st_s * SR), n_tw)
    write_wav("toad_warble", tw)

    # 2. Crystal friend free (crystal shatter + ascending major 9th harp flourish)
    n = int(SR * 1.45)
    t = np.arange(n, dtype=np.float64) / SR
    cf = np.zeros(n, dtype=np.float64)
    # Sparkle noise burst at 0s
    burst = sosfilt(butter(2, 3200.0 / (SR * 0.5), btype="high", output="sos"), rng.standard_normal(int(SR * 0.25)))
    cf[:len(burst)] += burst * np.exp(-np.arange(len(burst)) / (SR * 0.045)) * 0.28
    harp_notes = [65, 69, 72, 76, 79, 81, 84, 88]
    for i, m in enumerate(harp_notes):
        idx = int(i * 0.065 * SR)
        hn = marimba_note(mtof(m), 0.65, 0.34) + harpsichord_note(mtof(m), 0.65, 0.22)
        add_at(cf, hn, idx, n)
    write_wav("crystal_free", cf)

    # 3. Thief taunt ("na-na-na-na-na!" playful melody)
    n = int(SR * 0.95)
    tt = np.zeros(n, dtype=np.float64)
    riff = [(0.00, 79, 0.14), (0.14, 79, 0.12), (0.26, 76, 0.14), (0.40, 81, 0.14), (0.54, 79, 0.28)]
    for st_s, m, d in riff:
        idx = int(st_s * SR)
        add_at(tt, flute_note(mtof(m), d, 0.42) + marimba_note(mtof(m), d, 0.24), idx, n)
    write_wav("thief_taunt", tt)

    # 4. Whirlwind whoosh (airy shimmering wind chime)
    n = int(SR * 1.2)
    t = np.arange(n, dtype=np.float64) / SR
    noise = rng.standard_normal(n)
    sos = butter(2, [400.0 / (SR * 0.5), 1800.0 / (SR * 0.5)], btype="band", output="sos")
    ww = sosfilt(sos, noise) * np.sin(np.pi * t / 1.2) * 0.32
    for i, m in enumerate([72, 76, 79, 84, 88]):
        add_at(ww, flute_note(mtof(m), 0.45, 0.14), int(i * 0.16 * SR), n)
    write_wav("whirlwind_whoosh", ww)

    # 5. Supercharge burst
    n = int(SR * 0.85)
    t = np.arange(n, dtype=np.float64) / SR
    sc = np.zeros(n, dtype=np.float64)
    for m in [60, 67, 72, 76, 84]:
        add_at(sc, harpsichord_note(mtof(m), 0.70, 0.24), 0, n)
    sweep = np.sin(2.0 * np.pi * np.cumsum((220.0 + 900.0 * t) / SR)) * np.exp(-t * 3.8) * 0.32
    sc += sweep
    write_wav("supercharge_burst", sc)

    # 6. Firework fuse & pop
    n_f = int(SR * 1.05)
    tf = np.arange(n_f, dtype=np.float64) / SR
    fz = sosfilt(butter(2, 2600.0 / (SR * 0.5), btype="high", output="sos"), rng.standard_normal(n_f))
    fz = fz * (0.35 + 0.4 * np.sin(tf * 42.0)) * 0.25
    write_wav("firework_fuse", fz)

    n_p = int(SR * 0.70)
    tp = np.arange(n_p, dtype=np.float64) / SR
    pop = np.sin(2.0 * np.pi * np.cumsum((220.0 * np.exp(-tp * 22.0) + 55.0) / SR)) * np.exp(-tp * 9.0) * 0.65
    crackle = sosfilt(butter(2, 2400.0 / (SR * 0.5), btype="high", output="sos"), rng.standard_normal(n_p))
    crackle *= np.exp(-tp * 6.5) * (0.5 + 0.5 * (rng.random(n_p) > 0.85)) * 0.45
    write_wav("firework_pop", pop + crackle)

    # 7. Sheep pop -> butterfly heal chime
    n_s = int(SR * 0.55)
    ts = np.arange(n_s, dtype=np.float64) / SR
    boing = np.sin(2.0 * np.pi * np.cumsum((280.0 + 360.0 * (1.0 - np.exp(-ts * 18.0))) / SR)) * np.exp(-ts * 11.0) * 0.36
    sp = boing.copy()
    add_at(sp, marimba_note(mtof(84), 0.30, 0.32), int(0.06 * SR), n_s)
    add_at(sp, marimba_note(mtof(88), 0.35, 0.32), int(0.14 * SR), n_s)
    write_wav("sheep_pop", sp)

    # 8. Talisman / Realm Clear Fanfare
    n_t = int(SR * 2.2)
    tfan = np.zeros(n_t, dtype=np.float64)
    fan_notes = [
        (0.00, 65, 0.22), (0.14, 69, 0.22), (0.28, 72, 0.22), (0.42, 77, 0.45),
        (0.75, 76, 0.22), (0.90, 79, 0.25), (1.08, 84, 0.95),
    ]
    for st_s, m, d in fan_notes:
        idx = int(st_s * SR)
        add_at(tfan, marimba_note(mtof(m), d, 0.38) + flute_note(mtof(m), d, 0.30) + harpsichord_note(mtof(m - 12), d, 0.20), idx, n_t)
    write_wav("talisman_fanfare", tfan)


if __name__ == "__main__":
    build_theme()
    build_sfx()
    print("Sunmeadow music & SFX generated cleanly.")
