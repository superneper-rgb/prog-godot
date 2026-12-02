"""THE DOZING HILLS: the level's music loop and its sound effects, all synthesized here (nothing downloaded).

Makes:
  assets/music/dozing_hills/explore.ogg
      One seamless loop, 56 bars at 120 BPM (112.0 s), F major with a Lydian lift (G over F, B natural).
      Drum-led and light: a live-feeling kit (kick, snare, side-stick, ghost notes, tom fills, hats,
      shaker, tambourine, congas) with a light 16th swing, a round bouncing bass, floating pads,
      short marimba hooks answered by a breathy flute, kalimba and vibraphone colour, and a music-box
      lullaby wink at the top and tail (the giant is asleep). Sections, in bars:
        0  intro      groove builds under the music-box lullaby
        4  A1         marimba hook, flute answers, side-stick backbeat
        12 A2         hook doubled by kalimba, new flute answers, full snare, kalimba arps
        20 B          vibraphone tune over a new progression, low flute doubling, tambourine
        28 breakdown  drums (hand percussion) + pad only, snare build in the last two bars
        36 C          flute-led tune over the Lydian float, half-time feel for four bars
        44 A3         hook on marimba + vibraphone, flute answer climbs at the end
        52 tag        lullaby again, small fill back into the intro
  assets/sfx/dozing_hills/*.wav
      16-bit mono 44.1 kHz effects: bead, bead_big, glide_loop, hover, spin_dash, dream_pop,
      shell_ping_1, shell_ping_2, shell_crack, grumble_1, grumble_2, hop, bubble_pop, bells_loop,
      breath, snore, ambience_loop, tender_tower_hum. The *_loop files and tender_tower_hum loop
      seamlessly (built periodic, not cross-faded).

Reuses the shared synth library tools/palace_music/synth.py (oscillators, filters, envelopes,
placement, chorus, tape delay, _wrap_effect). The voices, the kit, a fast block-recursive hall
reverb and a clean warm master are this file's own. The Ogg goes through Blender's `aud` module
headless, as tools/swamp_music/build.py does, and is decoded back once to check its length and seam.

Run:
    python -I tools/dozing_music/build.py              everything
    python -I tools/dozing_music/build.py music        only the loop
    python -I tools/dozing_music/build.py sfx          only the effects
    python -I tools/dozing_music/build.py bead hop     named effects
    --keep-wav keeps the loop's scratch .wav in F:/prog-godot-cache/dozing-music
"""
import math
import os
import subprocess
import sys

import numpy as np
from scipy.io import wavfile
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import lfilter

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(PROJECT, "tools", "palace_music"))

import synth as S  # noqa: E402
from synth import SR  # noqa: E402

MUSIC_DIR = os.path.join(PROJECT, "assets", "music", "dozing_hills")
SFX_DIR = os.path.join(PROJECT, "assets", "sfx", "dozing_hills")
SCRATCH = os.environ.get("PROG_SCRATCH", "F:/prog-godot-cache/dozing-music")
BLENDER = os.environ.get("PROG_BLENDER", "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe")


# =========================================================================== shared DSP helpers

def _t(n: int) -> np.ndarray:
    return np.arange(n, dtype=np.float64) / SR


def _db(v: float) -> float:
    return 20.0 * math.log10(max(v, 1e-12))


def _phase(freq: np.ndarray) -> np.ndarray:
    """Running phase in radians for a per-sample frequency curve."""
    return 2.0 * np.pi * np.cumsum(freq) / SR


def _comb_fb(x: np.ndarray, d: int, fb: float, damp: float) -> np.ndarray:
    """Freeverb comb (y[n] = x[n-d] + fb * lowpass(y)[n-d]), run in blocks of d samples so a long
    delay line costs N/d numpy steps rather than lfilter's N*d."""
    n = len(x)
    y = np.zeros(n, dtype=np.float64)
    xd = np.zeros(n, dtype=np.float64)
    if n > d:
        xd[d:] = x[:n - d]
    b, a = [1.0 - damp], [1.0, -damp]
    zi = np.zeros(1, dtype=np.float64)
    prev = np.zeros(d, dtype=np.float64)
    for s in range(0, n, d):
        e = min(n, s + d)
        yk = xd[s:e] + fb * prev[:e - s]
        y[s:e] = yk
        prev, zi = lfilter(b, a, yk, zi=zi)
    return y


def _allpass_fb(x: np.ndarray, d: int, g: float) -> np.ndarray:
    """Schroeder allpass (y[n] = -g x[n] + x[n-d] + g y[n-d]), block-recursive like _comb_fb."""
    n = len(x)
    y = np.zeros(n, dtype=np.float64)
    xd = np.zeros(n, dtype=np.float64)
    if n > d:
        xd[d:] = x[:n - d]
    prev = np.zeros(d, dtype=np.float64)
    for s in range(0, n, d):
        e = min(n, s + d)
        yk = -g * x[s:e] + xd[s:e] + g * prev[:e - s]
        y[s:e] = yk
        prev = yk
    return y


def hall(x: np.ndarray, rt60: float = 2.2, damp: float = 0.3, lp_hz: float = 7000.0,
         hp_hz: float = 220.0, predelay: float = 0.018) -> np.ndarray:
    """Wet-only warm hall (Freeverb topology, decay set by rt60). Takes (n,) or (n,2); returns the
    same shape. Not circular by itself: wrap it (S._wrap_effect or _periodic) for loops."""
    mono = x.ndim == 1
    src = x[:, None] if mono else x
    src = S.lp_static(S.hp_static(src, hp_hz, 2), lp_hz, 2)
    combs = (1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617)
    aps = (556, 441, 341, 225)
    outs = []
    for ch in range(2):
        s = src[:, 0 if mono else ch]
        spread = 0 if ch == 0 else 23
        acc = np.zeros(len(s), dtype=np.float64)
        for d in combs:
            dd = d + spread
            acc += _comb_fb(s, dd, 10.0 ** (-3.0 * dd / (SR * rt60)), damp)
        acc *= 0.36 / len(combs)
        for d in aps:
            acc = _allpass_fb(acc, d + spread, 0.5)
        outs.append(acc)
    wet = np.column_stack(outs)
    pd = int(predelay * SR)
    if 0 < pd < len(wet):
        wet = np.vstack((np.zeros((pd, 2)), wet[:-pd]))
    return wet.mean(axis=1) if mono else wet


def _periodic(fn, *bases: np.ndarray, reps: int = 3) -> np.ndarray:
    """Run fn on each base signal tiled `reps` times and keep the last period: every filter and
    reverb has settled into the cycle, so the result loops with no seam and no cross-fade."""
    n = len(bases[0])
    tiled = [np.concatenate([b] * reps, axis=0) for b in bases]
    return fn(*tiled)[(reps - 1) * n: reps * n]


def fx_pump(x: np.ndarray, kick_times: list[float], depth: float = 0.2, attack_s: float = 0.006,
            release_s: float = 0.22) -> np.ndarray:
    """Circular kick-keyed ducking (from tools/swamp_music/build.py), gentle here: a bounce, not a pump."""
    n = len(x)
    env = np.zeros(n, dtype=np.float64)
    n_a = max(1, int(attack_s * SR))
    n_r = max(1, int(release_s * SR))
    shape = np.concatenate((np.linspace(0.0, 1.0, n_a, endpoint=False),
                            np.exp(-(np.arange(n_r) / SR) / max(0.02, release_s * 0.36))))
    m = len(shape)
    for kt in kick_times:
        idx, pos = 0, int(round(kt * SR)) % n
        while idx < m:
            ch = min(m - idx, n - pos)
            env[pos:pos + ch] = np.maximum(env[pos:pos + ch], shape[idx:idx + ch])
            idx += ch
            pos = (pos + ch) % n
    return x * (1.0 - depth * np.clip(env, 0.0, 1.0))[:, None]


def limiter(y: np.ndarray, ceil: float, win_ms: float = 5.0) -> np.ndarray:
    """Look-ahead brickwall: min-filter the needed gain over 2w, then box-smooth over w, so the
    smoothed gain never exceeds what any sample needs. Circular (mode='wrap'), loop-safe."""
    pk = np.max(np.abs(y), axis=1) if y.ndim == 2 else np.abs(y)
    g = np.minimum(1.0, ceil / (pk + 1e-12))
    w = max(3, int(win_ms * 0.001 * SR)) | 1
    g = minimum_filter1d(g, size=2 * w + 1, mode="wrap")
    g = uniform_filter1d(g, size=w, mode="wrap")
    return y * (g[:, None] if y.ndim == 2 else g)


def glue(x: np.ndarray, thresh_db: float = -15.0, ratio: float = 1.8) -> np.ndarray:
    """Gentle RMS bus compressor (30 ms detector, 120 ms gain smoothing). Wrapped for loops by the caller."""
    p = np.mean(x * x, axis=1)
    a = math.exp(-1.0 / (0.030 * SR))
    lvl = np.sqrt(np.maximum(lfilter([1.0 - a], [1.0, -a], p), 1e-12))
    thr = 10.0 ** (thresh_db / 20.0)
    gr = np.maximum(lvl / thr, 1.0) ** (1.0 / ratio - 1.0)
    a2 = math.exp(-1.0 / (0.120 * SR))
    gr = lfilter([1.0 - a2], [1.0, -a2], gr - 1.0) + 1.0
    return x * gr[:, None]


def master_warm(x: np.ndarray, target_rms_db: float = -14.0, ceil_db: float = -1.0) -> np.ndarray:
    """Clean, warm master (no tape grit, no hiss): tidy EQ, gentle glue, RMS to target, brickwall to
    ceil. Every stage is circular, so the loop seam survives. RMS is measured on the mono sum, as
    the swamp script measures it."""
    def _eq(sig: np.ndarray) -> np.ndarray:
        z = S.hp_static(sig, 30.0, 2)
        z = S.peak_eq(z, 300.0, -1.5, q=0.8)
        z = S.shelf_low(z, 90.0, 1.0)
        z = S.shelf_high(z, 6000.0, 2.5)
        return S.lp_static(z, 17500.0, 2)

    y = S._wrap_effect(x, _eq, pad_sec=0.4)
    m = y.mean(1)
    y = y * (10.0 ** (-18.0 / 20.0) / (math.sqrt(float(np.mean(m * m))) + 1e-12))
    y = S._wrap_effect(y, lambda s: glue(s, thresh_db=-16.0, ratio=1.8), pad_sec=1.0)
    want = 10.0 ** (target_rms_db / 20.0)
    ceil = 10.0 ** (ceil_db / 20.0)
    first = None
    for _ in range(4):
        m = y.mean(1)
        y = y * (want / (math.sqrt(float(np.mean(m * m))) + 1e-12))
        if first is None:
            first = pre = y
        y = limiter(y, ceil)
    over = np.max(np.abs(pre), axis=1) > ceil
    print(f"[master] limiter: max reduction {_db(float(np.max(np.abs(pre))) / ceil):.1f} dB, "
          f"{100.0 * float(np.mean(over)):.2f}% of samples over the ceiling before it", flush=True)
    return np.clip(y, -ceil, ceil)


# =========================================================================== music: timing and harmony

BPM = 120.0
BARS = 56
STEP = S.step_sec(BPM)          # 0.125 s per 16th
BAR = 16 * STEP                 # 2.0 s per bar
SWING = 0.11                    # odd 16ths lag by this fraction of a step (a light lope)
LOOP_N = int(round(BARS * BAR * SR))

SECTIONS = [("intro", 0, 4), ("a1", 4, 8), ("a2", 12, 8), ("b", 20, 8),
            ("bd", 28, 8), ("c", 36, 8), ("a3", 44, 8), ("tag", 52, 4)]


def section(bar: int) -> tuple[str, int, int]:
    bar %= BARS
    for name, start, length in SECTIONS:
        if start <= bar < start + length:
            return name, bar - start, length
    raise ValueError(bar)


def at(bar: int, step: float) -> float:
    s = bar * BAR + step * STEP
    if float(step).is_integer() and int(step) % 2 == 1:
        s += SWING * STEP
    return s


class Chord:
    """Root and alternate tone for the bass (MIDI, around F2), and a pad voicing."""
    __slots__ = ("root", "alt", "pad")

    def __init__(self, root: int, alt: int, pad: list[int]) -> None:
        self.root = root
        self.alt = alt
        self.pad = pad


CHORDS = {
    "F": Chord(41, 48, [53, 60, 64, 69]),        # Fmaj7
    "F#11": Chord(41, 48, [53, 60, 64, 71]),     # Fmaj7#11, the Lydian float
    "G/F": Chord(41, 43, [55, 59, 62, 67]),      # G triad over F: the Lydian II
    "Em": Chord(40, 47, [52, 59, 62, 67]),       # Em7
    "Am": Chord(45, 40, [57, 60, 64, 67]),       # Am7
    "Dm": Chord(38, 45, [53, 57, 60, 64]),       # Dm9-ish
    "G": Chord(43, 38, [55, 59, 62, 64]),        # G6
    "Bb": Chord(46, 41, [58, 62, 65, 69]),       # Bbmaj7
    "Csus": Chord(36, 43, [55, 60, 65, 67]),     # Csus4
    "C": Chord(36, 43, [55, 60, 64, 67]),        # C
    "Gm": Chord(43, 38, [55, 58, 62, 65]),       # Gm7
    "F/A": Chord(45, 41, [57, 60, 65, 69]),      # F over A
}

PROG = {
    "intro": ["F", "G/F", "F", "G/F"],
    "a": ["F", "G/F", "Em", "Am", "Dm", "G", "Bb", "Csus|C"],
    "b": ["Dm", "Am", "Bb", "F/A", "Gm", "Am", "Bb", "C"],
    "bd": ["F#11", "F#11", "G/F", "G/F", "F#11", "F#11", "G/F", "Csus|C"],
    "c": ["F", "G/F", "F", "G/F", "Em", "Am", "Dm", "Csus|C"],
    "tag": ["F", "G/F", "Bb", "Csus|C"],
}
SCALE_PCS = {5, 7, 9, 10, 11, 0, 2, 4}   # F major plus the Lydian B natural


def chords_of(bar: int) -> list[tuple[int, Chord, str]]:
    name, local, _ = section(bar)
    key = "a" if name in ("a1", "a2", "a3") else name
    entry = PROG[key][local]
    if "|" in entry:
        x, y = entry.split("|")
        return [(0, CHORDS[x], x), (8, CHORDS[y], y)]
    return [(0, CHORDS[entry], entry)]


def chord_at(bar: int, step: int) -> Chord:
    cur = None
    for s0, ch, _ in chords_of(bar):
        if step >= s0:
            cur = ch
    return cur


# =========================================================================== music: the kit (live-feeling, warm)

def drum_kick(rng: np.random.Generator) -> np.ndarray:
    n = int(0.45 * SR)
    t = _t(n)
    f = 52.0 + 75.0 * np.exp(-t / 0.028) + 60.0 * np.exp(-t / 0.004)
    body = np.sin(_phase(f)) * np.exp(-t / rng.uniform(0.18, 0.23))
    beater = S.bp_static(rng.standard_normal(n), 1500.0, 5000.0, 2) * np.exp(-t / 0.0025) * 0.22
    thump = S.lp_static(rng.standard_normal(n), 250.0, 2) * np.exp(-t / 0.015) * 0.9
    y = np.tanh(1.25 * (body + beater + thump))
    y = S.peak_eq(y, 320.0, -3.0, q=1.0)
    y[:40] *= np.linspace(0.0, 1.0, 40)
    return y / (np.abs(y).max() + 1e-9)


def drum_snare(ghost: bool, rng: np.random.Generator) -> np.ndarray:
    n = int(0.35 * SR)
    t = _t(n)
    f = 188.0 + 30.0 * np.exp(-t / 0.01)
    body = np.sin(_phase(f)) * np.exp(-t / 0.06) + 0.5 * np.sin(2 * np.pi * 336.0 * t) * np.exp(-t / 0.035)
    nz = rng.standard_normal(n)
    wires = S.bp_static(nz, 1800.0, 9000.0, 2) * np.exp(-t / (0.06 if ghost else rng.uniform(0.10, 0.13)))
    stick = S.hp_static(rng.standard_normal(n), 3000.0, 2) * np.exp(-t / 0.002)
    if ghost:
        y = S.lp_static(0.5 * body + 0.9 * wires + 0.2 * stick, 6000.0, 2)
    else:
        y = 0.8 * body + 0.8 * wires + 0.5 * stick
        y = S.lp_static(y, 11000.0, 2)
    y[:30] *= np.linspace(0.0, 1.0, 30)
    return y / (np.abs(y).max() + 1e-9)


def drum_sidestick(rng: np.random.Generator) -> np.ndarray:
    n = int(0.12 * SR)
    t = _t(n)
    y = (np.sin(2 * np.pi * rng.uniform(460, 480) * t) * np.exp(-t / 0.03)
         + 0.6 * np.sin(2 * np.pi * 1080.0 * t) * np.exp(-t / 0.02)
         + 0.4 * np.sin(2 * np.pi * 1730.0 * t) * np.exp(-t / 0.012))
    y += S.bp_static(rng.standard_normal(n), 1200.0, 6000.0, 2) * np.exp(-t / 0.0025) * 2.0
    y[:20] *= np.linspace(0.0, 1.0, 20)
    return y / (np.abs(y).max() + 1e-9)


def drum_hat(open_hat: bool, rng: np.random.Generator) -> np.ndarray:
    n = int((0.30 if open_hat else 0.09) * SR)
    t = _t(n)
    metal = np.zeros(n)
    for f in (318.0, 445.0, 581.0, 812.0, 914.0, 1290.0):
        metal += np.sign(np.sin(2 * np.pi * f * 1.6 * t + rng.uniform(0, 6.28)))
    raw = 0.35 * metal / 6.0 + 0.65 * rng.standard_normal(n)
    y = S.lp_static(S.bp_static(raw, 7000.0, 14000.0, 2), 12000.0, 2)
    y *= S.exp_decay(n, 0.15 if open_hat else rng.uniform(0.018, 0.028), attack=0.0006)
    return y / (np.abs(y).max() + 1e-9)


def drum_shaker(rng: np.random.Generator) -> np.ndarray:
    n = int(0.09 * SR)
    t = _t(n)
    env = np.where(t < 0.012, (t / 0.012) ** 1.5, np.exp(-(t - 0.012) / rng.uniform(0.025, 0.035)))
    y = S.bp_static(rng.standard_normal(n), 3000.0, 9500.0, 2) * env
    return y / (np.abs(y).max() + 1e-9)


def drum_tamb(rng: np.random.Generator) -> np.ndarray:
    n = int(0.25 * SR)
    t = _t(n)
    y = np.zeros(n)
    for _ in range(6):
        y += np.sin(2 * np.pi * rng.uniform(5000, 9000) * t + rng.uniform(0, 6.28)) * np.exp(-t / rng.uniform(0.05, 0.11))
    y += S.bp_static(rng.standard_normal(n), 5000.0, 12000.0, 2) * np.exp(-t / 0.05) * 2.0
    y[:20] *= np.linspace(0.0, 1.0, 20)
    return y / (np.abs(y).max() + 1e-9)


def drum_conga(kind: str, rng: np.random.Generator) -> np.ndarray:
    f0, tau, slap = {"lo": (196.0, 0.16, False), "hi": (277.0, 0.12, False), "slap": (300.0, 0.05, True)}[kind]
    n = int(0.35 * SR)
    t = _t(n)
    f = f0 * rng.uniform(0.99, 1.01) * (1.0 + 0.10 * np.exp(-t / 0.008))
    ph = _phase(f)
    body = np.sin(ph) * np.exp(-t / tau) + 0.3 * np.sin(1.52 * ph) * np.exp(-t / (tau * 0.5))
    skin = S.bp_static(rng.standard_normal(n), 800.0, 5000.0, 2) * np.exp(-t / (0.012 if slap else 0.004)) * (2.5 if slap else 0.9)
    y = np.tanh((body + skin) * 1.2)
    y[:20] *= np.linspace(0.0, 1.0, 20)
    return y / (np.abs(y).max() + 1e-9)


def drum_tom(f0: float, rng: np.random.Generator) -> np.ndarray:
    n = int(0.5 * SR)
    t = _t(n)
    f = f0 * (1.0 + 0.35 * np.exp(-t / 0.04))
    ph = _phase(f)
    tau = 0.22 * (180.0 / f0) ** 0.5
    y = np.sin(ph) * np.exp(-t / tau) + 0.25 * np.sin(1.6 * ph) * np.exp(-t / (tau * 0.4))
    y += S.bp_static(rng.standard_normal(n), 1000.0, 5000.0, 2) * np.exp(-t / 0.005) * 0.8
    y = np.tanh(y * 1.15)
    y[:20] *= np.linspace(0.0, 1.0, 20)
    return y / (np.abs(y).max() + 1e-9)


def drum_crash(rng: np.random.Generator) -> np.ndarray:
    n = int(2.4 * SR)
    t = _t(n)
    metal = np.zeros(n)
    for f in rng.uniform(400.0, 1700.0, 8):
        metal += np.sign(np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)))
    raw = 0.4 * metal / 8.0 + 0.6 * rng.standard_normal(n)
    y = S.lp_static(S.bp_static(raw, 3000.0, 14000.0, 2), 10000.0, 2)
    y *= np.exp(-t / 0.75) * 0.75 + np.exp(-t / 0.04) * 0.5
    y[:60] *= np.linspace(0.0, 1.0, 60)
    return y / (np.abs(y).max() + 1e-9)


# =========================================================================== music: pitched voices

def v_marimba(midi: float, rng: np.random.Generator) -> np.ndarray:
    f = S.mtof(midi)
    tau = float(np.clip(0.5 * (261.6 / f) ** 0.6, 0.16, 0.8))
    n = int((tau * 5.0 + 0.05) * SR)
    t = _t(n)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t / tau)
    for r, a, k in ((3.93, 0.22, 0.16), (9.2, 0.05, 0.05)):
        if f * r < 16000.0:
            y += a * np.sin(2 * np.pi * f * r * t + rng.uniform(0, 6.28)) * np.exp(-t / (tau * k))
    y += S.bp_static(rng.standard_normal(n), f * 1.5, min(f * 8.0, 12000.0), 2) * np.exp(-t / 0.002) * 0.5
    y[:60] *= np.linspace(0.0, 1.0, 60)
    return y


def v_kalimba(midi: float, rng: np.random.Generator) -> np.ndarray:
    f = S.mtof(midi)
    tau = float(np.clip(0.9 * (523.0 / f) ** 0.5, 0.35, 1.3))
    n = int((tau * 4.0 + 0.05) * SR)
    t = _t(n)
    ph = _phase(f * (1.0 + 0.006 * np.exp(-t / 0.015)))
    y = np.sin(ph) * np.exp(-t / tau) + 0.12 * np.sin(2.0 * ph) * np.exp(-t / (tau * 0.4))
    if f * 5.92 < 16000.0:
        y += 0.25 * np.sin(5.92 * ph) * np.exp(-t / 0.06)
    y += S.hp_static(rng.standard_normal(n), 3000.0, 2) * np.exp(-t / 0.0015) * 0.25
    y[:40] *= np.linspace(0.0, 1.0, 40)
    return y


def v_vibe(midi: float, dur: float, rng: np.random.Generator) -> np.ndarray:
    f = S.mtof(midi)
    n = int((dur + 0.6) * SR)
    t = _t(n)
    y = (np.sin(2 * np.pi * f * t)
         + 0.12 * np.sin(2 * np.pi * 4.0 * f * t + rng.uniform(0, 6.28)) * np.exp(-t / 0.3)
         + (0.03 * np.sin(2 * np.pi * 10.0 * f * t) * np.exp(-t / 0.05) if f * 10 < 16000 else 0.0))
    env = np.exp(-t / 1.6) * np.where(t > dur, np.exp(-(t - dur) / 0.15), 1.0)
    trem = 1.0 - 0.25 * (0.5 + 0.5 * np.sin(2 * np.pi * 5.2 * t + rng.uniform(0, 6.28)))
    y = y * env * trem
    y += S.bp_static(rng.standard_normal(n), 1500.0, 6000.0, 2) * np.exp(-t / 0.002) * 0.2
    y[:60] *= np.linspace(0.0, 1.0, 60)
    return y


def v_musicbox(midi: float, rng: np.random.Generator) -> np.ndarray:
    f = S.mtof(midi)
    n = int(2.2 * SR)
    t = _t(n)
    y = (np.sin(2 * np.pi * f * t) * np.exp(-t / 0.9)
         + 0.35 * np.sin(2 * np.pi * f * 1.0018 * t + 1.0) * np.exp(-t / 0.7)
         + 0.12 * np.sin(2 * np.pi * 2.0 * f * t) * np.exp(-t / 0.4))
    if f * 4.2 < 16000:
        y += 0.15 * np.sin(2 * np.pi * 4.2 * f * t) * np.exp(-t / 0.08)
    y += S.hp_static(rng.standard_normal(n), 4000.0, 2) * np.exp(-t / 0.001) * 0.2
    y[:30] *= np.linspace(0.0, 1.0, 30)
    return y


def v_flute(midi: float, dur: float, glide_from: float | None, release: float,
            rng: np.random.Generator) -> np.ndarray:
    """Soft breathy flute-ish lead: a near-sine tone with a little 2nd/3rd harmonic, breath noise
    around the note, a chiff on detached notes, late gentle vibrato, legato glides."""
    gate = max(64, int(dur * SR))
    n = gate + int((release + 0.02) * SR)
    t = _t(n)
    f_tgt = S.mtof(midi)
    if glide_from is not None:
        f = f_tgt + (S.mtof(glide_from) - f_tgt) * np.exp(-t / 0.035)
    else:
        f = f_tgt * (1.0 - 0.012 * np.exp(-t / 0.04))
    depth = 0.0042 * np.clip((t - 0.22) / 0.3, 0.0, 1.0)
    f = f * (1.0 + depth * np.sin(2 * np.pi * 5.0 * t + rng.uniform(0, 6.28)))
    ph = _phase(f)
    tone = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.07 * np.sin(3 * ph) + 0.03 * np.sin(4 * ph)
    nz = rng.standard_normal(n)
    breath = S.bp_static(nz, f_tgt * 0.9, min(f_tgt * 3.5, 9000.0), 2)
    breath = breath / (np.sqrt(np.mean(breath ** 2)) + 1e-9) * 0.10
    breath += S.hp_static(nz, 3000.0, 2) * 0.012
    env = S.adsr(n, gate, a=0.015 if glide_from is not None else 0.06, d=0.25, s=0.85, r=release)
    y = tone * env + breath * env * (0.8 + 0.8 * np.exp(-t / 0.08))
    if glide_from is None:
        chiff = S.bp_static(rng.standard_normal(n), f_tgt * 2.0, min(f_tgt * 6.0, 12000.0), 2)
        y += chiff / (np.abs(chiff).max() + 1e-9) * np.exp(-t / 0.02) * 0.10
    return S.lp_static(y, 6500.0, 2)


def v_bass(midi: float, dur: float, glide_from: float | None, rng: np.random.Generator) -> np.ndarray:
    """Warm round bouncing bass: sine body with soft 2nd/3rd harmonics, a short filtered-saw pluck,
    a tiny pitch blip on the attack, and a quick glide up on octave hops."""
    gate = max(64, int(dur * SR))
    n = gate + int(0.08 * SR)
    t = _t(n)
    f_tgt = S.mtof(midi)
    if glide_from is not None:
        f = f_tgt + (S.mtof(glide_from) - f_tgt) * np.exp(-t / 0.022)
    else:
        f = f_tgt * (1.0 + 0.03 * np.exp(-t / 0.012))
    ph = _phase(f)
    body = np.sin(ph) + 0.28 * np.sin(2 * ph) + 0.10 * np.sin(3 * ph) * np.exp(-t / 0.25)
    pluck = S.lp_static(S.osc_saw(f, n, rng.uniform(0, 1)), min(1800.0, f_tgt * 10.0), 2) * np.exp(-t / 0.05) * 0.35
    env = S.adsr(n, gate, a=0.003, d=0.18, s=0.72, r=0.05)
    return np.tanh((body + pluck) * env * 1.25)


def v_pad(midis: list[int], dur: float, bright: float, rng: np.random.Generator) -> np.ndarray:
    """Floating warm pad: two detuned saws per note low-passed soft, a quiet sine shimmer an octave
    up, slow drift, spread across the stereo field."""
    gate = max(256, int(dur * SR))
    rel = 1.4
    n = gate + int((rel + 0.1) * SR)
    left = np.zeros(n)
    right = np.zeros(n)
    sc = 1.0 / math.sqrt(len(midis))
    dt = 2.0 ** (7.0 / 1200.0)
    for i, m in enumerate(midis):
        f = S.mtof(m)
        drift = S.smooth_drift(n, 0.3, 0.0025, rng)
        v = (0.5 * S.osc_saw(f * (1.0 + drift) * dt, n, rng.uniform(0, 1))
             + 0.5 * S.osc_saw(f * (1.0 - drift) / dt, n, rng.uniform(0, 1))
             + 0.10 * S.osc_sine(2.0 * f, n, rng.uniform(0, 1))) * sc
        pan = -0.6 + 1.2 * i / max(1, len(midis) - 1)
        left += v * math.cos((pan + 1.0) * math.pi * 0.25)
        right += v * math.sin((pan + 1.0) * math.pi * 0.25)
    out = np.column_stack((left, right))
    out = S.lp_static(out, 1100.0 + 1300.0 * bright, 4)
    out = S.hp_static(out, 120.0, 2)
    env = S.adsr(n, gate, a=0.45, d=0.6, s=0.85, r=rel)[:, None]
    return out * env


# =========================================================================== music: the tune (all original)

# (step, midi, length in 16ths) per bar of the section
HOOK_A = {
    0: [(0, 72, 2), (2, 77, 2), (4, 76, 1), (6, 72, 2), (9, 69, 2), (12, 72, 1), (14, 74, 2)],
    1: [(0, 76, 2), (3, 74, 1), (4, 71, 3), (8, 79, 2), (11, 76, 1), (12, 74, 4)],
    4: [(0, 74, 2), (2, 77, 2), (4, 81, 1), (6, 79, 2), (9, 77, 2), (12, 76, 1), (14, 77, 2)],
    5: [(0, 79, 2), (3, 74, 1), (4, 71, 3), (8, 74, 2), (11, 79, 1), (12, 83, 4)],
}
HOOK_A_ALT5 = [(0, 79, 2), (2, 81, 2), (4, 83, 2), (6, 84, 2), (8, 83, 1), (10, 79, 2), (12, 74, 4)]
ANSWER_A = {
    2: [(2, 79, 4), (6, 77, 2), (8, 76, 6), (14, 74, 2)],
    3: [(0, 72, 6), (6, 74, 2), (8, 76, 8)],
    6: [(0, 81, 4), (4, 79, 2), (6, 77, 2), (8, 74, 4), (12, 77, 4)],
    7: [(0, 79, 6), (6, 77, 2), (8, 76, 8)],
}
ANSWER_A2 = {
    2: [(2, 79, 2), (4, 81, 2), (6, 79, 2), (8, 76, 6), (14, 74, 2)],
    3: [(0, 72, 4), (4, 74, 2), (6, 76, 2), (8, 79, 8)],
    6: [(0, 81, 3), (3, 82, 1), (4, 81, 2), (6, 77, 2), (8, 74, 4), (12, 77, 4)],
    7: [(0, 79, 4), (4, 81, 2), (6, 79, 2), (8, 76, 8)],
}
ANSWER_A3 = dict(ANSWER_A)
ANSWER_A3[7] = [(0, 79, 6), (6, 81, 2), (8, 84, 8)]
VIBE_B = {
    0: [(0, 77, 3), (3, 76, 3), (6, 74, 2), (8, 69, 4), (12, 72, 4)],
    1: [(0, 76, 6), (6, 74, 2), (8, 72, 2), (10, 69, 6)],
    2: [(0, 74, 3), (3, 77, 3), (6, 81, 2), (8, 79, 4), (12, 77, 4)],
    3: [(0, 76, 4), (4, 77, 2), (6, 79, 10)],
    4: [(0, 82, 3), (3, 81, 3), (6, 79, 2), (8, 74, 4), (12, 77, 4)],
    5: [(0, 76, 6), (6, 77, 2), (8, 79, 2), (10, 81, 6)],
    6: [(0, 81, 3), (3, 79, 3), (6, 77, 2), (8, 74, 4), (12, 81, 4)],
    7: [(0, 79, 8), (8, 76, 4), (12, 79, 4)],
}
FLUTE_C = {
    0: [(0, 81, 6), (6, 79, 2), (8, 77, 4), (12, 76, 2), (14, 77, 2)],
    1: [(0, 79, 8), (8, 83, 4), (12, 81, 4)],
    2: [(0, 81, 4), (4, 84, 4), (8, 81, 2), (10, 79, 2), (12, 77, 4)],
    3: [(0, 79, 12), (12, 76, 2), (14, 79, 2)],
    4: [(0, 79, 4), (4, 76, 2), (6, 74, 2), (8, 76, 8)],
    5: [(0, 72, 4), (4, 76, 4), (8, 81, 8)],
    6: [(0, 81, 3), (3, 79, 3), (6, 77, 2), (8, 74, 4), (12, 77, 4)],
    7: [(0, 79, 6), (6, 77, 2), (8, 76, 4), (12, 72, 4)],
}
LULLABY = {   # music box: the giant's lullaby wink
    0: [(0, 84, 3), (3, 81, 1), (4, 79, 4), (8, 81, 3), (11, 79, 1), (12, 77, 4)],
    1: [(0, 79, 3), (3, 76, 1), (4, 74, 4), (8, 71, 4), (12, 72, 4)],
    2: [(0, 84, 3), (3, 81, 1), (4, 79, 4), (8, 77, 2), (10, 76, 2), (12, 77, 4)],
    3: [(0, 79, 4), (4, 74, 4), (8, 71, 4), (12, 74, 4)],
}
LULLABY_TAG = {0: LULLABY[0], 1: LULLABY[1],
               2: [(0, 81, 4), (4, 77, 4), (8, 74, 8)],
               3: [(0, 79, 8), (8, 76, 8)]}

BASS_MAIN = [(0, "R", 2, 1.0), (3, "R", 1, 0.62), (6, "O", 1, 0.78), (8, "T", 2, 0.86), (10, "R", 1, 0.6),
             (11, "O", 1, 0.72), (14, "A", 2, 0.8)]
BASS_ALT = [(0, "R", 3, 1.0), (4, "O", 1, 0.66), (6, "R", 2, 0.8), (9, "T", 1, 0.7), (10, "O", 2, 0.8),
            (12, "R", 2, 0.76), (14, "T", 1, 0.6), (15, "A", 1, 0.72)]
BASS_FILL = [(0, "R", 2, 1.0), (2, "O", 1, 0.7), (4, "R", 2, 0.82), (6, "T", 2, 0.8), (8, "R", 1, 0.8),
             (10, "O", 1, 0.74), (12, "T", 1, 0.7), (13, "R", 1, 0.66), (14, "A", 2, 0.8)]
BASS_WALK = [(0, "R", 2, 1.0), (2, "R", 1, 0.6), (4, "O", 1, 0.75), (6, "R", 2, 0.8), (8, "T", 2, 0.85),
             (10, "R", 1, 0.6), (12, "O", 2, 0.8), (14, "A", 2, 0.75)]
BASS_HALF = [(0, "R", 4, 1.0), (6, "O", 1, 0.7), (8, "T", 4, 0.85), (14, "A", 2, 0.75)]
BASS_LIGHT = [(0, "R", 6, 0.9), (10, "R", 4, 0.72)]


def bass_pattern(name: str, local: int, length: int):
    if name == "bd":
        return []
    if name == "intro":
        return BASS_LIGHT if local < 2 else (BASS_MAIN if local == 2 else BASS_FILL)
    if local == length - 1:
        return BASS_FILL
    if name == "b":
        return BASS_WALK
    if name == "c" and local < 4:
        return BASS_HALF
    return BASS_MAIN if local % 2 == 0 else BASS_ALT


def bass_tone(kind: str, bar: int, step: int) -> int:
    ch = chord_at(bar, step)
    if kind == "R":
        return ch.root
    if kind == "O":
        return ch.root + 12
    if kind == "T":
        return ch.alt
    nr = chord_at((bar + 1) % BARS, 0).root
    a = nr - 2 if (nr - 2) % 12 in SCALE_PCS else nr - 1
    while a > ch.root + 12:
        a -= 12
    while a < ch.root - 9:
        a += 12
    return a


def comp_notes(ch: Chord, rng: np.random.Generator) -> list[tuple[int, int, float]]:
    """Marimba offbeat double-stops from the chord's upper tones (steps 2, 6, 11, 14)."""
    tones = sorted({p + 12 * max(0, math.ceil((62 - p) / 12)) for p in ch.pad})
    pair = tones[-2:] if rng.random() < 0.5 else tones[1:3]
    out = []
    for s in (2, 6, 11, 14):
        for m in pair:
            out.append((s, m, 0.42 if s in (6, 14) else 0.34))
    return out


def arp_notes(ch: Chord, local: int) -> list[tuple[int, int, float]]:
    """Kalimba arpeggio over the chord in the C5..G6 range."""
    tones = sorted({m for p in ch.pad for m in (p + 12, p + 24) if 72 <= m <= 91})
    steps = (0, 3, 6, 8, 10, 13)
    idx = (0, 2, 1, 3, 2, 4) if local % 2 == 0 else (1, 3, 2, 4, 3, 5)
    return [(s, tones[i % len(tones)], 0.6 if s in (0, 8) else 0.45) for s, i in zip(steps, idx)]


# =========================================================================== music: arrangement

def build_explore() -> tuple[np.ndarray, dict]:
    rng = np.random.default_rng(20261130)
    n = LOOP_N
    buses = {k: np.zeros((n, 2)) for k in ("drums", "bass", "mel", "flute", "pad")}
    kick_times: list[float] = []

    kit = {
        "kick": [drum_kick(rng) for _ in range(4)],
        "snare": [drum_snare(False, rng) for _ in range(4)],
        "ghost": [drum_snare(True, rng) for _ in range(4)],
        "stick": [drum_sidestick(rng) for _ in range(3)],
        "hat": [drum_hat(False, rng) for _ in range(5)],
        "hato": [drum_hat(True, rng) for _ in range(2)],
        "shaker": [drum_shaker(rng) for _ in range(5)],
        "tamb": [drum_tamb(rng) for _ in range(2)],
        "lo": [drum_conga("lo", rng) for _ in range(2)],
        "hi": [drum_conga("hi", rng) for _ in range(2)],
        "slap": [drum_conga("slap", rng) for _ in range(2)],
        "tom_hi": [drum_tom(182.0, rng) for _ in range(2)],
        "tom_mid": [drum_tom(138.0, rng) for _ in range(2)],
        "tom_lo": [drum_tom(102.0, rng) for _ in range(2)],
        "crash": [drum_crash(rng)],
    }
    level = {"kick": (1.0, 0.0), "snare": (0.62, 0.05), "ghost": (0.62, 0.05), "stick": (0.42, 0.10),
             "hat": (0.36, 0.30), "hato": (0.32, 0.30), "shaker": (0.24, -0.38), "tamb": (0.24, 0.42),
             "lo": (0.36, -0.28), "hi": (0.32, -0.42), "slap": (0.34, -0.42),
             "tom_hi": (0.52, 0.30), "tom_mid": (0.55, 0.0), "tom_lo": (0.58, -0.30), "crash": (0.30, -0.22)}

    def hit(inst: str, bar: int, step: float, vel: float) -> None:
        jitter = 0.0012 if inst == "kick" else 0.003
        tt = at(bar, step) + rng.normal(0.0, jitter)
        g, pan = level[inst]
        pool = kit[inst]
        S.place_mono(buses["drums"], pool[int(rng.integers(len(pool)))], tt,
                     gain=g * vel * rng.uniform(0.92, 1.04), pan=pan)
        if inst == "kick":
            kick_times.append(tt)

    SMALL_FILLS = [
        [(12, "snare", 0.7), (13, "ghost", 0.3), (14, "tom_hi", 0.7), (15, "tom_mid", 0.75)],
        [(12, "tom_hi", 0.7), (13, "tom_hi", 0.5), (14, "tom_mid", 0.72), (15, "tom_lo", 0.82)],
        [(12, "snare", 0.6), (14, "snare", 0.5), (15, "snare", 0.75), (14, "kick", 0.7)],
    ]
    BIG_FILL = [(8, "snare", 0.8), (9, "ghost", 0.35), (10, "tom_hi", 0.75), (11, "tom_hi", 0.6),
                (12, "tom_mid", 0.8), (13, "tom_mid", 0.6), (14, "tom_lo", 0.85), (15, "tom_lo", 0.7),
                (14, "kick", 0.8)]
    CONGA_1 = [(3, "lo", 0.5), (6, "hi", 0.55), (8, "lo", 0.35), (11, "slap", 0.62), (14, "hi", 0.5)]
    CONGA_2 = [(2, "hi", 0.45), (3, "hi", 0.35), (6, "lo", 0.55), (10, "slap", 0.6), (13, "hi", 0.42), (14, "lo", 0.5)]

    for bar in range(BARS):
        name, local, length = section(bar)
        last8 = local == length - 1
        last4 = local % 4 == 3
        fill = None
        if name == "tag" and last8:
            fill = SMALL_FILLS[0]
        elif last8 and name != "bd":
            fill = BIG_FILL
        elif last4 and name != "bd":
            fill = SMALL_FILLS[int(rng.integers(len(SMALL_FILLS)))]
        f0 = min(s for s, _, _ in fill) if fill else 16

        if name == "bd":
            kicks = [0, 10] if local < 6 else ([0, 4, 8, 12] if local == 6 else [0, 4, 8, 12, 14])
            for s in kicks:
                hit("kick", bar, s, 0.62 if local < 6 else 0.8)
            if local < 6:
                hit("stick", bar, 12, 0.5)
                if local >= 2:
                    hit("stick", bar, 4, 0.36)
            if local >= 4:
                for s in range(0, 16, 2):
                    hit("hat", bar, s, 0.34 if s % 4 == 2 else 0.24)
            if local == 6:
                for s in range(0, 16, 2):
                    hit("snare" if s % 4 == 0 else "ghost", bar, s, 0.25 + 0.3 * s / 14.0)
            if local == 7:
                for s in range(12):
                    hit("snare" if s % 2 == 0 else "ghost", bar, s, 0.3 + 0.55 * s / 11.0)
                for s, inst in ((12, "tom_hi"), (13, "tom_mid"), (14, "tom_lo"), (15, "tom_lo")):
                    hit(inst, bar, s, 0.8)
            if local == 0:
                hit("crash", bar, 0, 0.45)
            for s, inst, v in (CONGA_1 if local % 2 == 0 else CONGA_2):
                hit(inst, bar, s, v * 1.1)
            for s in range(16):
                hit("shaker", bar, s, (0.38, 0.22, 0.55, 0.26)[s % 4])
            continue

        # kick
        if name == "intro":
            kicks = [0, 10] if local < 2 else [0, 3, 10]
        elif name == "c" and local < 4:
            kicks = [0, 3, 11]
        elif name == "b":
            kicks = [0, 6, 10] if local % 2 == 0 else [0, 3, 10, 14]
        else:
            kicks = [0, 3, 10] if local % 2 == 0 else [0, 6, 10, 13]
        for s in kicks:
            if s < f0:
                hit("kick", bar, s, 1.0 if s == 0 else 0.78)

        # backbeat
        if name == "intro":
            backs = [(12, "stick", 0.6)] if local < 2 else [(4, "stick", 0.55), (12, "stick", 0.62)]
        elif name == "a1":
            backs = [(4, "stick", 0.62), (12, "snare", 0.85)]
        elif name == "c" and local < 4:
            backs = [(8, "snare", 0.9), (14, "stick", 0.4)]
        else:
            backs = [(4, "snare", 0.85), (12, "snare", 0.9)]
        for s, inst, v in backs:
            if s < f0:
                hit(inst, bar, s, v)

        # ghost notes
        if name != "intro":
            ghosts = [(7, 0.22), (9, 0.18)]
            if local % 2 == 1:
                ghosts.append((15, 0.26))
            if rng.random() < 0.4:
                ghosts.append((2, 0.15))
            if rng.random() < 0.3:
                ghosts.append((13, 0.17))
            for s, v in ghosts:
                if s < f0:
                    hit("ghost", bar, s, v)

        # hats
        if not (name == "intro" and local == 0):
            soft = 0.7 if (name == "c" and local < 4) or name == "intro" else 1.0
            for s in range(0, 16, 2):
                if s >= f0:
                    break
                if name == "b" and s % 4 == 2:
                    hit("hato", bar, s, 0.42 * soft)
                elif s == 14 and local % 2 == 1:
                    hit("hato", bar, s, 0.5 * soft)
                else:
                    hit("hat", bar, s, (0.62 if s % 4 == 2 else 0.45) * soft)
            for s in (7, 15):
                if s < f0 and rng.random() < 0.55:
                    hit("hat", bar, s, 0.24 * soft)

        # shaker, tambourine, congas
        for s in range(16):
            hit("shaker", bar, s, (0.38, 0.22, 0.55, 0.26)[s % 4] * (0.8 if name == "intro" else 1.0))
        if name in ("a2", "a3", "b", "tag"):
            for s in (4, 12):
                if s < f0:
                    hit("tamb", bar, s, 0.5)
            if name == "b" and local % 2 == 1:
                hit("tamb", bar, 14, 0.3)
        if not (name == "intro" and local == 0):
            pat = CONGA_1 if local % 2 == 0 else CONGA_2
            if name == "a1":
                pat = [p for p in pat if p[0] >= 10]
            for s, inst, v in pat:
                if s < f0:
                    hit(inst, bar, s, v)

        if local == 0 and name in ("a1", "a2", "b", "c", "a3"):
            hit("crash", bar, 0, 0.5 if name == "b" else 0.62)
        if fill:
            for s, inst, v in fill:
                hit(inst, bar, s, v)

    # ---- bass
    for bar in range(BARS):
        name, local, length = section(bar)
        for s, kind, ln, vel in bass_pattern(name, local, length):
            m = bass_tone(kind, bar, s)
            glide = chord_at(bar, s).root if kind == "O" else None
            sig = v_bass(m, ln * STEP * 0.9, glide, rng)
            S.place_mono(buses["bass"], sig, at(bar, s) + rng.normal(0.0, 0.0015), gain=0.55 * vel, pan=0.0)

    # ---- pads (identical neighbouring chords merge into one long pad)
    segs: list[list] = []
    for bar in range(BARS):
        for s0, ch, label in chords_of(bar):
            t0 = bar * BAR + s0 * STEP
            if segs and segs[-1][2] == label and section(bar)[0] == segs[-1][3]:
                segs[-1][1] = t0 + (BAR if s0 == 0 and len(chords_of(bar)) == 1 else 8 * STEP)
            else:
                end = t0 + (BAR if len(chords_of(bar)) == 1 else 8 * STEP)
                segs.append([t0, end, label, section(bar)[0], ch])
    for t0, t1, _, sec, ch in segs:
        bright = 0.55 if sec == "bd" else (0.15 if sec in ("intro", "tag") else 0.3)
        g = 0.55 if sec == "bd" else 0.36
        S.place_stereo(buses["pad"], v_pad(ch.pad, t1 - t0 + 0.05, bright, rng), t0 - 0.03, gain=g)

    # ---- melodic lines
    def mallet(voice, bar: int, notes, gain: float, pan: float, transpose: int = 0) -> None:
        for s, m, *rest in notes:
            v = rest[1] if len(rest) > 1 else (1.0 if s in (0, 8) else 0.85)
            tt = at(bar, s) + rng.normal(0.0, 0.002)
            S.place_mono(buses["mel"], voice(m + transpose, rng), tt, gain=gain * v * rng.uniform(0.9, 1.04), pan=pan)

    def vibe(bar: int, notes, gain: float, pan: float = 0.22) -> None:
        for s, m, ln in notes:
            tt = at(bar, s) + rng.normal(0.0, 0.002)
            S.place_mono(buses["mel"], v_vibe(m, ln * STEP * 0.95, rng), tt, gain=gain * rng.uniform(0.92, 1.03), pan=pan)

    flute_notes: list[tuple[int, int, int, float]] = []   # (absolute step, midi, length, gain)

    def flute(bar: int, notes, gain: float = 1.0, transpose: int = 0) -> None:
        for s, m, ln in notes:
            flute_notes.append((bar * 16 + s, m + transpose, ln, gain))

    for bar in range(BARS):
        name, local, length = section(bar)
        ch0 = chord_at(bar, 0)
        if name == "intro":
            mallet(v_musicbox, bar, LULLABY[local], 0.30, -0.25)
        elif name in ("a1", "a2", "a3"):
            if local in HOOK_A:
                notes = HOOK_A_ALT5 if (name == "a2" and local == 5) else HOOK_A[local]
                mallet(v_marimba, bar, notes, 0.62, -0.15)
                if name == "a2":
                    mallet(v_kalimba, bar, notes, 0.20, 0.38, transpose=12)
                if name == "a3":
                    vibe(bar, [(s, m, ln) for s, m, ln in notes], 0.30)
            else:
                ans = {"a1": ANSWER_A, "a2": ANSWER_A2, "a3": ANSWER_A3}[name][local]
                flute(bar, ans)
                for s0, ch, _ in chords_of(bar):
                    mallet(v_marimba, bar, [(s, m, 0, v) for s, m, v in comp_notes(ch, rng) if s0 <= s < s0 + (16 if s0 == 0 and len(chords_of(bar)) == 1 else 8)], 0.42, -0.2)
                if name in ("a2", "a3"):
                    mallet(v_kalimba, bar, [(s, m, 0, v) for s, m, v in arp_notes(ch0, local)], 0.30, 0.4)
            if name == "a3" and local in HOOK_A:
                mallet(v_kalimba, bar, [(s, m, 0, v) for s, m, v in arp_notes(ch0, local)], 0.18, 0.45)
        elif name == "b":
            vibe(bar, VIBE_B[local], 0.48)
            mallet(v_marimba, bar, [(s, m, 0, v) for s, m, v in comp_notes(ch0, rng)], 0.40, -0.25)
            if local >= 4:
                flute(bar, VIBE_B[local], gain=0.55, transpose=-12)
        elif name == "c":
            flute(bar, FLUTE_C[local])
            for s0, ch, _ in chords_of(bar):
                mallet(v_marimba, bar, [(s, m, 0, v) for s, m, v in comp_notes(ch, rng) if s0 <= s < s0 + (16 if len(chords_of(bar)) == 1 else 8)], 0.40, -0.2)
            mallet(v_kalimba, bar, [(s, m, 0, v) for s, m, v in arp_notes(ch0, local)], 0.26, 0.4)
        elif name == "tag":
            mallet(v_musicbox, bar, LULLABY_TAG[local], 0.30, -0.25)
            mallet(v_kalimba, bar, [(s, m, 0, v) for s, m, v in arp_notes(ch0, local)], 0.20, 0.4)

    flute_notes.sort()
    for i, (st, m, ln, g) in enumerate(flute_notes):
        prev = flute_notes[i - 1] if i > 0 else None
        nxt = flute_notes[i + 1] if i + 1 < len(flute_notes) else None
        legato_in = prev is not None and prev[0] + prev[2] == st
        legato_out = nxt is not None and st + ln == nxt[0]
        bar, s = divmod(st, 16)
        sig = v_flute(m, ln * STEP * (1.0 if legato_out else 0.92), prev[1] if legato_in else None,
                      0.05 if legato_out else 0.16, rng)
        S.place_mono(buses["flute"], sig, at(bar, s) + rng.normal(0.0, 0.002), gain=0.50 * g, pan=0.06)

    # ---- effects (all circular)
    d = buses["drums"]
    room = S._wrap_effect(d, lambda x: hall(x, rt60=0.8, damp=0.5, lp_hz=6000.0, hp_hz=300.0, predelay=0.008), pad_sec=2.0)
    mel = S.fx_tape_delay(buses["mel"], 3 * STEP, 6 * STEP, feedback=0.3, mix=0.16, lp_hz=4500.0, hp_hz=400.0, taps=4)
    fl = S.fx_tape_delay(buses["flute"], 3 * STEP, 4 * STEP, feedback=0.28, mix=0.18, lp_hz=4000.0, hp_hz=350.0, taps=4)
    pad = S.fx_bbd_chorus(buses["pad"], rate_hz=0.3, depth_ms=3.5, mix=0.4)
    pad = fx_pump(pad, kick_times, depth=0.2, release_s=0.22)
    bass = fx_pump(buses["bass"], kick_times, depth=0.10, release_s=0.12)
    send = mel * 0.30 + fl * 0.36 + pad * 0.50 + d * 0.05
    wet = S._wrap_effect(send, lambda x: hall(x, rt60=2.3, damp=0.35, lp_hz=7500.0, hp_hz=220.0, predelay=0.02), pad_sec=4.5)

    stems = {"drums": d + room * 1.2, "bass": bass, "mel": mel, "flute": fl, "pad": pad, "verb": wet * 4.5}
    mix = sum(stems.values())
    levels = {k: _db(float(np.sqrt(np.mean(v.mean(1) ** 2)))) for k, v in stems.items()}
    return master_warm(mix, target_rms_db=-14.0, ceil_db=-1.0), levels


# =========================================================================== sound effects

def _norm_peak(x: np.ndarray, db: float) -> np.ndarray:
    return x / (np.abs(x).max() + 1e-12) * 10.0 ** (db / 20.0)


def _norm_rms(x: np.ndarray, db: float) -> np.ndarray:
    return x / (math.sqrt(float(np.mean(x * x))) + 1e-12) * 10.0 ** (db / 20.0)


def _fade(x: np.ndarray, in_ms: float = 0.5, out_ms: float = 15.0) -> np.ndarray:
    y = x.copy()
    a = max(1, int(in_ms * 0.001 * SR))
    b = max(1, int(out_ms * 0.001 * SR))
    y[:a] *= np.linspace(0.0, 1.0, a)
    y[-b:] *= np.linspace(1.0, 0.0, b) ** 2
    return y


def _bump(t: np.ndarray, t0: float, tp: float, t1: float) -> np.ndarray:
    """Raised-cosine rise t0..tp, fall tp..t1, zero outside."""
    y = np.zeros_like(t)
    m1 = (t >= t0) & (t < tp)
    y[m1] = 0.5 - 0.5 * np.cos(np.pi * (t[m1] - t0) / (tp - t0))
    m2 = (t >= tp) & (t < t1)
    y[m2] = 0.5 + 0.5 * np.cos(np.pi * (t[m2] - tp) / (t1 - tp))
    return y


def _modal(n: int, f0: float, modes, rng: np.random.Generator) -> np.ndarray:
    t = _t(n)
    y = np.zeros(n)
    for r, a, tau in modes:
        if f0 * r < 0.45 * SR:
            y += a * np.sin(2 * np.pi * f0 * r * t + rng.uniform(0, 6.28)) * np.exp(-t / tau)
    return y


def _reson(x: np.ndarray, f: float, bw: float) -> np.ndarray:
    r = math.exp(-math.pi * bw / SR)
    w = 2 * math.pi * f / SR
    return lfilter([1.0 - r], [1.0, -2.0 * r * math.cos(w), r * r], x)


def _place1(buf: np.ndarray, sig: np.ndarray, t_sec: float, gain: float = 1.0, wrap: bool = True) -> None:
    n = len(buf)
    s0 = int(round(t_sec * SR))
    if wrap:
        s0 %= n
        idx, pos = 0, s0
        while idx < len(sig):
            ch = min(len(sig) - idx, n - pos)
            buf[pos:pos + ch] += sig[idx:idx + ch] * gain
            idx += ch
            pos = (pos + ch) % n
    else:
        e = min(n, s0 + len(sig))
        if e > s0 >= 0:
            buf[s0:e] += sig[:e - s0] * gain


def _ping(f: float, tau: float, rng: np.random.Generator, n_sec: float = 0.4) -> np.ndarray:
    n = int(n_sec * SR)
    y = _modal(n, f, ((1.0, 1.0, tau), (2.76, 0.25, tau * 0.4)), rng)
    y[:20] *= np.linspace(0.0, 1.0, 20)
    return y


def sfx_bead(rng: np.random.Generator) -> np.ndarray:
    n = int(0.42 * SR)
    t = _t(n)
    f0 = 523.25   # C5
    y = _modal(n, f0, ((1.0, 1.0, 0.14), (1.0, 0.25, 0.35), (2.0, 0.45, 0.10), (3.01, 0.22, 0.06),
                       (4.16, 0.18, 0.035), (5.43, 0.10, 0.02)), rng)
    y += 0.3 * np.sin(2 * np.pi * f0 * 1.003 * t) * np.exp(-t / 0.2)
    y += S.hp_static(rng.standard_normal(n), 6000.0, 2) * np.exp(-t / 0.004) * 0.15
    return _norm_peak(_fade(y, 1.0, 40.0), -3.0)


def sfx_bead_big(rng: np.random.Generator) -> np.ndarray:
    n = int(0.8 * SR)
    t = _t(n)
    y = np.zeros(n)
    for i, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        note = _modal(n, f, ((1.0, 1.0, 0.24), (2.0, 0.4, 0.15), (3.01, 0.2, 0.09), (4.16, 0.15, 0.05)), rng)
        _place1(y, note * (0.9 + 0.1 * i), 0.03 * i, wrap=False)
    y += 0.35 * np.sin(2 * np.pi * 261.63 * t) * np.exp(-t / 0.3) * (1 - np.exp(-t / 0.005))
    for _ in range(14):
        tp = 0.05 + 0.5 * rng.random() ** 1.5
        _place1(y, _ping(rng.uniform(2500, 7000), rng.uniform(0.04, 0.1), rng), tp,
                gain=0.22 * (1.0 - tp / 0.7), wrap=False)
    y += S.hp_static(rng.standard_normal(n), 7000.0, 2) * np.exp(-t / 0.25) * 0.04
    return _norm_peak(_fade(y, 1.0, 60.0), -2.0)


def sfx_glide_loop(rng: np.random.Generator) -> np.ndarray:
    n = int(2.0 * SR)

    def proc(nz1: np.ndarray, nz2: np.ndarray) -> np.ndarray:
        t = _t(len(nz1))
        am = 0.6 + 0.4 * (0.5 + 0.5 * np.sin(2 * np.pi * 36.0 * t)) ** 2     # two blades at 18 rev/s
        whirr = S.bp_static(nz1, 350.0, 1600.0, 2) * am
        wind = S.bp_static(nz2, 150.0, 2500.0, 2) * (0.8 + 0.2 * np.sin(2 * np.pi * 0.5 * t))
        tone = (0.5 * np.sin(2 * np.pi * 144.0 * t) + 0.2 * np.sin(2 * np.pi * 216.0 * t)) * am
        return whirr * 0.6 + wind * 0.5 + tone * 0.05

    y = _periodic(proc, rng.standard_normal(n), rng.standard_normal(n))
    return _norm_peak(y, -6.0)


def sfx_hover(rng: np.random.Generator) -> np.ndarray:
    n = int(0.4 * SR)
    t = _t(n)
    prog = t / 0.4
    am = (0.5 + 0.5 * np.sin(_phase(22.0 + 18.0 * prog))) ** 2
    nz = rng.standard_normal(n)
    carrier = S.bp_static(nz, 400.0, 1200.0, 2) * (1 - prog) + S.bp_static(nz, 1000.0, 2600.0, 2) * prog
    env = (1 - np.exp(-t / 0.012)) * np.exp(-t / 0.14)
    tone = np.sin(_phase(420.0 + 460.0 * (1 - np.exp(-t / 0.08)))) * np.exp(-t / 0.08) * 0.18
    puff = S.lp_static(rng.standard_normal(n), 600.0, 2) * np.exp(-t / 0.03) * 0.4
    y = carrier * (0.35 + 0.65 * am) * env + tone + puff
    return _norm_peak(_fade(y, 0.5, 30.0), -3.0)


def sfx_spin_dash(rng: np.random.Generator) -> np.ndarray:
    n = int(0.5 * SR)
    t = _t(n)
    prog = t / 0.5
    rate = 10.0 * 5.5 ** (prog ** 0.7)
    am = (0.5 + 0.5 * np.sin(_phase(rate))) ** 3
    nz = rng.standard_normal(n)
    lo = S.bp_static(nz, 300.0, 900.0, 2)
    mid = S.bp_static(nz, 700.0, 2000.0, 2)
    hi = S.bp_static(nz, 1500.0, 4500.0, 2)
    w_lo = np.clip(1 - 2 * prog, 0, 1)
    w_hi = np.clip(2 * prog - 1, 0, 1)
    carrier = lo * w_lo + mid * (1 - w_lo - w_hi) + hi * w_hi
    tone = np.sin(_phase(160.0 + 460.0 * prog ** 1.3)) * (0.4 + 0.6 * am) * 0.25
    env = np.clip(t / 0.3, 0, 1) ** 1.5 * np.where(t > 0.42, np.clip((0.5 - t) / 0.08, 0, 1), 1.0)
    whoosh = S.bp_static(rng.standard_normal(n), 800.0, 5000.0, 2) * _bump(t, 0.25, 0.38, 0.5) * 0.5
    y = (carrier * (0.3 + 0.7 * am) + tone) * env + whoosh
    return _norm_peak(_fade(y, 0.5, 15.0), -2.0)


def sfx_dream_pop(rng: np.random.Generator) -> np.ndarray:
    n = int(0.6 * SR)
    t = _t(n)
    thump = np.sin(_phase(70.0 + 120.0 * np.exp(-t / 0.02))) * np.exp(-t / 0.07) * 0.8
    puff = S.lp_static(rng.standard_normal(n), 1300.0, 2) * np.clip(t / 0.003, 0, 1) * np.exp(-t / 0.06) * 0.7
    plip = np.sin(_phase(380.0 + 380.0 * np.clip(t / 0.04, 0, 1))) * np.exp(-t / 0.04) * 0.4
    y = thump + puff + plip
    for _ in range(22):
        tp = 0.04 + 0.5 * rng.random() ** 1.6
        _place1(y, _ping(rng.uniform(2500, 7500), rng.uniform(0.04, 0.12), rng), tp,
                gain=0.16 * (1.0 - tp / 0.6), wrap=False)
    y += S.hp_static(rng.standard_normal(n), 6000.0, 2) * np.exp(-np.maximum(t - 0.03, 0) / 0.18) * (t > 0.03) * 0.05
    return _norm_peak(_fade(y, 0.5, 40.0), -2.0)


def sfx_shell_ping(variant: int):
    def make(rng: np.random.Generator) -> np.ndarray:
        n = int(0.25 * SR)
        t = _t(n)
        if variant == 1:
            f0 = 2650.0 * (1.0 - 0.02 * (1 - np.exp(-t / 0.05)))
            ph = _phase(f0)
            y = (np.sin(ph) * np.exp(-t / 0.11) + 0.5 * np.sin(2.32 * ph) * np.exp(-t / 0.06)
                 + 0.3 * np.sin(4.25 * ph) * np.exp(-t / 0.03) + 0.15 * np.sin(6.1 * ph) * np.exp(-t / 0.015))
        else:
            y = _modal(n, 3150.0, ((1.0, 1.0, 0.09), (2.71, 0.45, 0.05), (5.05, 0.2, 0.02)), rng)
            _place1(y, _modal(n, 3150.0 * 1.04, ((1.0, 1.0, 0.05), (2.71, 0.4, 0.03)), rng), 0.065, gain=0.25, wrap=False)
        y += S.hp_static(rng.standard_normal(n), 4000.0, 2) * np.exp(-t / 0.0012) * 0.6
        y += np.sin(2 * np.pi * 900.0 * t) * np.exp(-t / 0.01) * 0.3
        return _norm_peak(_fade(y, 0.2, 25.0), -3.0)
    return make


def sfx_shell_crack(rng: np.random.Generator) -> np.ndarray:
    n = int(0.5 * SR)
    t = _t(n)
    y = (np.sin(2 * np.pi * 420.0 * t) * 0.7 + np.sin(2 * np.pi * 690.0 * t) * 0.4) * np.exp(-t / 0.035)
    y += S.lp_static(rng.standard_normal(n), 1500.0, 2) * np.exp(-t / 0.01) * 0.5
    for _ in range(32):
        tp = 0.004 + min(0.4, rng.exponential(0.05))
        m = int(0.008 * SR)
        lo = rng.uniform(800, 2500)
        burst = S.bp_static(rng.standard_normal(m), lo, lo * 3.0, 2) * np.exp(-_t(m) / rng.uniform(0.0006, 0.002))
        _place1(y, burst, tp, gain=1.2 * math.exp(-tp / 0.12) * rng.uniform(0.4, 1.0), wrap=False)
    steps = int(0.0025 * SR)
    sh = np.repeat(rng.random(n // steps + 1) ** 2, steps)[:n]
    y += S.bp_static(rng.standard_normal(n), 600.0, 4000.0, 2) * sh * np.exp(-t / 0.07) * 0.6
    for tp, f in ((0.2, 1800.0), (0.31, 2100.0)):
        _place1(y, _ping(f, 0.03, rng, 0.15), tp, gain=0.15, wrap=False)
    return _norm_peak(_fade(y, 0.2, 40.0), -2.0)


def _voice(f0: np.ndarray, formants, rng: np.random.Generator, breath: float = 0.08) -> np.ndarray:
    n = len(f0)
    src = S.lp_static(S.osc_saw(f0, n, rng.uniform(0, 1)), 1800.0, 2) + breath * rng.standard_normal(n)
    y = np.zeros(n)
    for f, bw, g in formants:
        y += _reson(src, f, bw) * g
    return y


def sfx_grumble(variant: int):
    """A tiny grumpy creature: a voiced glottal source through small-creature formants (scaled
    up ~1.25x), a rolled 'rr' flutter, closing to a nasal 'm' and a little huff."""
    UH = ((800.0, 110.0, 1.0), (1490.0, 140.0, 0.55), (2990.0, 200.0, 0.25))
    AH = ((1060.0, 120.0, 1.0), (2010.0, 160.0, 0.5), (3120.0, 220.0, 0.22))
    MM = ((340.0, 90.0, 1.0), (1250.0, 250.0, 0.12), (2700.0, 300.0, 0.05))

    def make(rng: np.random.Generator) -> np.ndarray:
        n = int(0.42 * SR)
        t = _t(n)
        if variant == 1:   # "hrrrmf!"
            f0 = np.interp(t, [0.0, 0.08, 0.32, 0.42], [240.0, 320.0, 205.0, 190.0])
            uh, mm = _voice(f0, UH, rng), _voice(f0, MM, rng)
            x = np.clip((t - 0.2) / 0.1, 0, 1)
            y = uh * (1 - x) + mm * x * 1.6
            y *= 1.0 - 0.38 * (0.5 + 0.5 * np.sin(2 * np.pi * 38.0 * t)) * np.clip(1 - t / 0.16, 0, 1)
            y *= _bump(t, 0.0, 0.03, 0.34) ** 0.5
            huff = S.bp_static(rng.standard_normal(n), 1500.0, 5000.0, 2) * _bump(t, 0.29, 0.32, 0.41)
            y = y / (np.abs(y).max() + 1e-9) + huff * 0.35
        else:              # "hn-HUH!"
            f0 = np.where(t < 0.12, 230.0, np.interp(t, [0.12, 0.17, 0.36, 0.42], [330.0, 360.0, 250.0, 240.0]))
            s1 = _voice(f0, MM, rng) * _bump(t, 0.0, 0.03, 0.11)
            ah, uh = _voice(f0, AH, rng), _voice(f0, UH, rng)
            x = np.clip((t - 0.2) / 0.12, 0, 1)
            s2 = (ah * (1 - x) + uh * x) * _bump(t, 0.145, 0.18, 0.37) ** 0.6
            s2 *= 1.0 - 0.25 * (0.5 + 0.5 * np.sin(2 * np.pi * 34.0 * t))
            aspir = S.bp_static(rng.standard_normal(n), 800.0, 3000.0, 2) * _bump(t, 0.125, 0.145, 0.17)
            huff = S.bp_static(rng.standard_normal(n), 1200.0, 4500.0, 2) * _bump(t, 0.33, 0.36, 0.42)
            s1 = s1 / (np.abs(s1).max() + 1e-9) * 0.45
            s2 = s2 / (np.abs(s2).max() + 1e-9)
            y = s1 + s2 + aspir * 0.3 + huff * 0.3
        y = S.hp_static(y, 120.0, 2)
        return _norm_peak(_fade(y, 1.0, 20.0), -3.0)
    return make


def sfx_hop(rng: np.random.Generator) -> np.ndarray:
    n = int(0.2 * SR)
    t = _t(n)
    f = (240.0 + 300.0 * (1 - np.exp(-t / 0.035))) * (1.0 + 0.05 * np.sin(2 * np.pi * 30.0 * t) * np.exp(-t / 0.05))
    ph = _phase(f)
    boing = (np.sin(ph) + 0.2 * np.sin(2 * ph)) * (1 - np.exp(-t / 0.004)) * np.exp(-t / 0.07)
    plop = np.sin(_phase(90.0 + 110.0 * np.exp(-t / 0.012))) * np.exp(-t / 0.04) * 0.8
    plop += S.lp_static(rng.standard_normal(n), 700.0, 2) * np.exp(-t / 0.008) * 0.3
    return _norm_peak(_fade(boing * 0.5 + plop, 0.5, 20.0), -4.0)


def sfx_bubble_pop(rng: np.random.Generator) -> np.ndarray:
    n = int(0.7 * SR)
    t = _t(n)
    y = S.hp_static(rng.standard_normal(n), 2500.0, 2) * np.exp(-t / 0.0008) * 0.35
    y += np.sin(_phase(650.0 * (1500.0 / 650.0) ** np.clip(t / 0.03, 0, 1))) * np.exp(-t / 0.035) * 0.5
    y += S.lp_static(rng.standard_normal(n), 500.0, 2) * np.clip(t / 0.002, 0, 1) * np.exp(-t / 0.03) * 0.5
    y += S.bp_static(rng.standard_normal(n), 3500.0, 11000.0, 2) * np.exp(-t / 0.05) * 0.25
    for _ in range(14):
        tp = 0.01 + 0.2 * rng.random()
        m = int(0.5 * SR)
        tm = _t(m)
        f = math.exp(rng.uniform(math.log(2800.0), math.log(8000.0)))
        s = (np.sin(2 * np.pi * f * tm) * np.exp(-tm / rng.uniform(0.1, 0.35))
             * (1.0 - 0.5 * (0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(9, 15) * tm))))
        s[:30] *= np.linspace(0, 1, 30)
        _place1(y, s, tp, gain=rng.uniform(0.06, 0.12), wrap=False)
    return _norm_peak(_fade(y, 0.2, 60.0), -3.0)


def sfx_bells_loop(rng: np.random.Generator) -> np.ndarray:
    n = int(1.5 * SR)
    y = np.zeros(n)
    for i, tf in enumerate((0.0, 0.375, 0.75, 1.125)):
        acc = 1.0 if i % 2 == 0 else 0.75
        k = int(rng.integers(4, 8))
        offs = np.sort(np.concatenate(([0.0], rng.uniform(0.008, 0.09, k - 1))))
        for j, o in enumerate(offs):
            m = int(0.3 * SR)
            jingle = _modal(m, rng.uniform(3000, 4300), ((1.0, 1.0, 0.09), (1.5, 0.6, 0.06), (2.23, 0.4, 0.04), (2.86, 0.25, 0.03)), rng)
            jingle *= rng.uniform(0.7, 1.3)
            jingle += S.bp_static(rng.standard_normal(m), 4000.0, 12000.0, 2) * np.exp(-_t(m) / 0.0015) * 0.5
            jingle[:10] *= np.linspace(0, 1, 10)
            _place1(y, jingle, tf + o, gain=acc * (1.0 - 0.5 * j / max(1, k - 1)) * 0.5)
    for tb, f, g in ((0.0, 1046.5, 0.35), (0.75, 1318.5, 0.3)):
        bell = _modal(int(1.5 * SR), f, ((1.0, 1.0, 0.5), (2.0, 0.25, 0.25), (3.0, 0.15, 0.12), (4.2, 0.08, 0.06)), rng)
        bell[:20] *= np.linspace(0, 1, 20)
        _place1(y, bell, tb + 0.01, gain=g)
    return _norm_peak(y, -6.0)


def sfx_breath(rng: np.random.Generator) -> np.ndarray:
    n = int(5.0 * SR)
    t = _t(n)
    n1 = rng.standard_normal(n)
    n2 = rng.standard_normal(n)
    e_in = _bump(t, 0.05, 1.6, 2.15)
    e_ex = _bump(t, 2.35, 2.9, 4.95) ** 1.2
    rumble = S.lp_static(n1, 90.0, 4)
    rumble /= np.sqrt(np.mean(rumble ** 2)) + 1e-9
    body = S.bp_static(n1, 120.0, 450.0, 2)
    body /= np.sqrt(np.mean(body ** 2)) + 1e-9
    air_in = S.bp_static(n2, 600.0, 2600.0, 2)
    air_in /= np.sqrt(np.mean(air_in ** 2)) + 1e-9
    air = S.bp_static(n2, 400.0, 1800.0, 2)
    air /= np.sqrt(np.mean(air ** 2)) + 1e-9
    inhale = (rumble * 0.7 + body * 0.6 + air_in * 0.22) * e_in * 0.8
    exhale = (rumble * 1.0 + body * 0.7 + air * 0.2) * e_ex
    y = inhale + exhale
    y += _reson(y, 180.0, 80.0) * 0.3
    y += np.sin(2 * np.pi * 38.0 * t) * (e_in + e_ex) * 0.25
    y = S.lp_static(y, 2500.0, 2)
    return _norm_peak(_fade(y, 5.0, 50.0), -4.0)


def sfx_snore(rng: np.random.Generator) -> np.ndarray:
    n = int(3.0 * SR)
    t = _t(n)
    rate = np.interp(t, [0.0, 1.7], [26.0, 32.0])
    frac = (np.cumsum(rate) / SR) % 1.0
    pulses = np.exp(-frac / 0.18)
    rattle = (S.lp_static(rng.standard_normal(n), 700.0, 2) * 3.0 + 0.6 * np.sin(2 * np.pi * 95.0 * t)) * pulses
    snore = _reson(rattle, 300.0, 150.0) + _reson(rattle, 750.0, 200.0) * 0.5 + rattle * 0.02
    snore = snore / (np.abs(snore).max() + 1e-9) * _bump(t, 0.1, 1.25, 1.75)
    ex_noise = S.bp_static(rng.standard_normal(n), 300.0, 1200.0, 2)
    ex_noise /= np.abs(ex_noise).max() + 1e-9
    flutter = 1.0 - 0.6 * (0.5 + 0.5 * np.sin(2 * np.pi * 18.0 * t)) * np.clip((t - 2.5) / 0.1, 0, 1)
    exhale = ex_noise * _bump(t, 1.95, 2.25, 2.95) * flutter * 0.35
    whistle = np.sin(_phase(np.interp(t, [2.05, 2.85], [1250.0, 980.0]) * (1 + 0.01 * np.sin(2 * np.pi * 6.0 * t))))
    whistle *= _bump(t, 2.05, 2.35, 2.85) * 0.12
    y = S.lp_static(snore + exhale + whistle, 1800.0, 2)
    y = y + hall(y, rt60=1.4, damp=0.5, lp_hz=2500.0, hp_hz=120.0) * 0.6
    return _norm_peak(_fade(y, 5.0, 80.0), -4.0)


def _chirp(carrier: float, pulses: int, rng: np.random.Generator) -> np.ndarray:
    m = int((pulses * 0.021 + 0.02) * SR)
    y = np.zeros(m)
    pl = int(0.014 * SR)
    win = np.hanning(pl)
    tp = _t(pl)
    for k in range(pulses):
        s = int(k * 0.021 * SR)
        f = carrier * (1 + 0.004 * rng.standard_normal())
        y[s:s + pl] += (np.sin(2 * np.pi * f * tp) + 0.1 * np.sin(4 * np.pi * f * tp)) * win * (1 - 0.12 * k)
    return y


def _bird(kind: int, rng: np.random.Generator) -> np.ndarray:
    def seg(dur: float, f_a: float, f_b: float, trill: float = 0.0) -> np.ndarray:
        m = int(dur * SR)
        tm = _t(m)
        f = np.linspace(f_a, f_b, m) * (1 + 0.03 * np.sin(2 * np.pi * 28.0 * tm) * (trill > 0))
        ph = _phase(f)
        s = (np.sin(ph) + 0.12 * np.sin(2 * ph)) * np.hanning(m)
        if trill:
            s *= 0.6 + 0.4 * np.sin(2 * np.pi * trill * tm)
        return s

    out = np.zeros(int(0.8 * SR))
    if kind == 0:
        _place1(out, seg(0.12, 2700.0, 3300.0), 0.0, wrap=False)
        _place1(out, seg(0.2, 3150.0, 2350.0, trill=1.0), 0.16, wrap=False)
    else:
        for k in range(3):
            f = 3500.0 + rng.uniform(-80, 80)
            _place1(out, seg(0.045, f, f * 1.02), 0.11 * k, wrap=False)
        _place1(out, seg(0.22, 3300.0, 2600.0, trill=22.0), 0.36, wrap=False)
    return out


def sfx_ambience_loop(rng: np.random.Generator) -> np.ndarray:
    dur = 20.0
    n = int(dur * SR)

    def wind_proc(nz1: np.ndarray, nz2: np.ndarray) -> np.ndarray:
        t = _t(len(nz1))
        g = (0.55 + 0.25 * np.sin(2 * np.pi * t / dur + 0.3) + 0.12 * np.sin(2 * np.pi * 3 * t / dur + 1.7)
             + 0.08 * np.sin(2 * np.pi * 7 * t / dur + 4.0))
        wind = S.bp_static(nz1, 150.0, 1100.0, 2) * g
        rustle = S.bp_static(nz2, 2000.0, 7000.0, 2) * g ** 3 * 0.25
        return wind + rustle

    y = _periodic(wind_proc, rng.standard_normal(n), rng.standard_normal(n))
    y = y / (np.sqrt(np.mean(y * y)) + 1e-9) * 0.05

    crickets = np.zeros(n)
    for carrier, period, pulses, lvl, off in ((4400.0, 0.62, 3, 0.10, 0.1), (4850.0, 0.81, 4, 0.07, 0.33),
                                              (5200.0, 0.53, 3, 0.05, 0.21)):
        k = 0
        while off + k * period < dur - period * 0.5:
            if rng.random() > 0.15:
                _place1(crickets, _chirp(carrier, pulses, rng), off + k * period + rng.normal(0, 0.006), gain=lvl)
            k += 1
    crickets = S.lp_static(crickets, 7000.0, 2)

    birds = np.zeros(n)
    _place1(birds, _bird(0, rng), 6.2, gain=0.06)
    _place1(birds, _bird(1, rng), 14.7, gain=0.05)
    birds = S.lp_static(birds, 5000.0, 2)
    birds = birds + _periodic(lambda x: hall(x, rt60=1.6, damp=0.4, lp_hz=5000.0, hp_hz=500.0), birds) * 1.2

    y = y + crickets + birds
    return _norm_rms(y, -28.0)


def sfx_tender_tower_hum(rng: np.random.Generator) -> np.ndarray:
    """A lullaby hummed behind a wall: one 6 s phrase, breath gaps mid-way and at the seam."""
    dur = 6.0
    n = int(dur * SR)
    t = _t(n)
    notes = [(0.12, 72, 0.9), (1.02, 69, 0.48), (1.5, 65, 1.2), (2.95, 67, 0.5), (3.45, 69, 0.5),
             (3.95, 67, 1.0), (4.95, 64, 0.45), (5.4, 65, 0.48)]
    midi = np.full(n, float(notes[0][1]))
    gate = np.zeros(n)
    for st, m, d in notes:
        a, b = int(st * SR), int((st + d) * SR)
        midi[a:] = m
        gate[a:b] = 1.0
    ag = math.exp(-1.0 / (0.045 * SR))
    midi = lfilter([1 - ag], [1, -ag], midi - midi[0]) + midi[0]
    ae = math.exp(-1.0 / (0.06 * SR))
    gate = lfilter([1 - ae], [1, -ae], gate)
    gate = lfilter([1 - ae], [1, -ae], gate[::-1])[::-1]
    f0 = 440.0 * 2.0 ** ((midi - 69.0) / 12.0) * (1 + 0.007 * np.sin(2 * np.pi * 5.2 * t) * np.clip(gate, 0, 1))
    ph = _phase(f0)
    src = sum(np.sin(k * ph) / k ** 1.8 for k in range(1, 15))
    y = _reson(src, 260.0, 100.0) + _reson(src, 1000.0, 250.0) * 0.15 + _reson(src, 2300.0, 300.0) * 0.05
    y = y / (np.abs(y).max() + 1e-9) + S.lp_static(src, 600.0, 2) * 0.5
    y = S.lp_static(y * gate, 1800.0, 2)
    y = y + _periodic(lambda x: hall(x, rt60=0.9, damp=0.5, lp_hz=2500.0, hp_hz=150.0), y) * 0.8
    return _norm_peak(y, -8.0)


SFX = {
    "bead": sfx_bead,
    "bead_big": sfx_bead_big,
    "glide_loop": sfx_glide_loop,
    "hover": sfx_hover,
    "spin_dash": sfx_spin_dash,
    "dream_pop": sfx_dream_pop,
    "shell_ping_1": sfx_shell_ping(1),
    "shell_ping_2": sfx_shell_ping(2),
    "shell_crack": sfx_shell_crack,
    "grumble_1": sfx_grumble(1),
    "grumble_2": sfx_grumble(2),
    "hop": sfx_hop,
    "bubble_pop": sfx_bubble_pop,
    "bells_loop": sfx_bells_loop,
    "breath": sfx_breath,
    "snore": sfx_snore,
    "ambience_loop": sfx_ambience_loop,
    "tender_tower_hum": sfx_tender_tower_hum,
}
LOOPS = {"glide_loop", "bells_loop", "ambience_loop", "tender_tower_hum"}


# =========================================================================== checks, writing, encoding

def seam_stats(y: np.ndarray) -> tuple[float, float]:
    """Jump across the loop point, and that jump over the 99.9th percentile of the loop's own
    sample-to-sample steps (under ~1 means the seam is no bigger than an ordinary step)."""
    a = y if y.ndim == 1 else y
    jump = float(np.max(np.abs(a[0] - a[-1])))
    steps = np.abs(np.diff(a, axis=0))
    typ = float(np.percentile(steps, 99.9)) + 1e-12
    return jump, jump / typ


def _write_wav(path: str, y: np.ndarray) -> None:
    pcm = np.clip(np.round(y * 32767.0), -32768, 32767).astype(np.int16)
    wavfile.write(path, SR, pcm)
    sr2, back = wavfile.read(path)   # F: is a USB drive that drops: read it straight back
    if sr2 != SR or back.shape != pcm.shape or not np.array_equal(back, pcm):
        raise RuntimeError(f"write check failed for {path}")


def build_sfx(names: list[str]) -> None:
    os.makedirs(SFX_DIR, exist_ok=True)
    for i, name in enumerate(names):
        rng = np.random.default_rng(9000 + list(SFX).index(name))
        y = SFX[name](rng)
        rms = _db(math.sqrt(float(np.mean(y * y))))
        peak = _db(float(np.max(np.abs(y))))
        extra = ""
        if name in LOOPS:
            jump, ratio = seam_stats(y)
            extra = f" seam={jump:.5f} ({ratio:.2f}x a 99.9% step)"
        path = os.path.join(SFX_DIR, f"{name}.wav")
        _write_wav(path, y)
        print(f"[sfx]    {name:17s} {len(y) / SR:5.2f}s rms={rms:6.1f} peak={peak:5.1f}{extra}  "
              f"({os.path.getsize(path) / 1024:.0f} KB, verified)", flush=True)


def _blender(script: str) -> None:
    py_path = os.path.join(SCRATCH, "aud_job.py")
    with open(py_path, "w", encoding="utf-8") as f:
        f.write(script)
    res = subprocess.run([BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "--python", py_path],
                         capture_output=True, text=True)
    os.remove(py_path)
    if res.returncode != 0:
        print(res.stdout[-1200:])
        print(res.stderr[-1200:])
        raise RuntimeError(f"Blender aud job failed (exit {res.returncode})")


def build_music(keep_wav: bool) -> None:
    os.makedirs(SCRATCH, exist_ok=True)
    os.makedirs(MUSIC_DIR, exist_ok=True)
    audio, levels = build_explore()
    m = audio.mean(1)
    rms = _db(math.sqrt(float(np.mean(m * m))))
    peak = _db(float(np.max(np.abs(audio))))
    jump, ratio = seam_stats(audio)
    win = int(0.25 * SR)
    head = _db(math.sqrt(float(np.mean(audio[:win] ** 2))))
    tail = _db(math.sqrt(float(np.mean(audio[-win:] ** 2))))
    print("[music]  stem rms (pre-master, dB): " + "  ".join(f"{k}={v:.1f}" for k, v in levels.items()), flush=True)
    print(f"[music]  explore {len(audio) / SR:.2f}s ({BARS} bars @ {BPM:.0f} BPM) rms={rms:.1f} peak={peak:.1f} "
          f"seam={jump:.5f} ({ratio:.2f}x a 99.9% step) last/first 250 ms rms={tail:.1f}/{head:.1f}", flush=True)

    wav_p = os.path.join(SCRATCH, "explore.wav").replace("\\", "/")
    back_p = os.path.join(SCRATCH, "explore_decoded.wav").replace("\\", "/")
    ogg_p = os.path.join(MUSIC_DIR, "explore.ogg").replace("\\", "/")
    _write_wav(wav_p, audio)
    _blender(
        "import aud\n"
        f"aud.Sound.file(r'{wav_p}').write(r'{ogg_p}', rate={SR}, channels=aud.CHANNELS_STEREO, "
        "format=aud.FORMAT_S16, container=aud.CONTAINER_OGG, codec=aud.CODEC_VORBIS, bitrate=160000)\n"
        f"aud.Sound.file(r'{ogg_p}').write(r'{back_p}', rate={SR}, channels=aud.CHANNELS_STEREO, "
        "format=aud.FORMAT_S16, container=aud.CONTAINER_WAV, codec=aud.CODEC_PCM)\n"
    )
    with open(ogg_p, "rb") as f:
        if f.read(4) != b"OggS":
            raise RuntimeError("explore.ogg does not start with OggS")
    sr2, back = wavfile.read(back_p)
    back = back.astype(np.float64) / 32768.0
    with open(ogg_p, "rb") as f:
        data = f.read()
    last = data.rfind(b"OggS")
    granule = int.from_bytes(data[last + 6:last + 14], "little", signed=True)
    # The final granule is the length a player loops on (Godot honours it); the ffmpeg decoder in
    # aud ignores the end trim and pads a few hundred samples, so compare only the first `granule`.
    back = back[:granule]
    err = float(np.mean((back[:len(audio)] - audio[:len(back)]) ** 2) / (np.mean(audio ** 2) + 1e-12))
    bj, br = seam_stats(back)
    print(f"[music]  explore.ogg {os.path.getsize(ogg_p) / 1024:.0f} KB, final granule {granule} (written {len(audio)}), "
          f"{sr2} Hz, decoded vs source err={_db(math.sqrt(err)):.1f} dB, peak={_db(float(np.max(np.abs(back)))):.1f} "
          f"seam={bj:.5f} ({br:.2f}x)", flush=True)
    if granule != len(audio):
        raise RuntimeError("explore.ogg length does not match the loop")
    os.remove(back_p)
    if not keep_wav:
        os.remove(wav_p)


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    keep_wav = "--keep-wav" in sys.argv[1:]
    want_music = not args or "music" in args
    sfx_names = list(SFX) if (not args or "sfx" in args) else [a for a in args if a in SFX]
    unknown = [a for a in args if a not in SFX and a not in ("music", "sfx")]
    if unknown:
        raise SystemExit(f"unknown: {', '.join(unknown)} (known: music, sfx, {', '.join(SFX)})")
    if sfx_names:
        build_sfx(sfx_names)
    if want_music:
        build_music(keep_wav)


if __name__ == "__main__":
    main()
