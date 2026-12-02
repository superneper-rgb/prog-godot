"""Compose, synthesize & encode the dark, raw, lo-fi FILMMAKER-inspired nocturnal swamp soundtrack
for THE MOONLIT SWAMP (levels/swamp/sw_music.gd -> assets/music/swamp/*.ogg).

Calibrated directly against Filmmaker's actual sound (assets/music/death-lessons.ogg) and the mood
of a vast, foggy, bioluminescent night swamp:
  - NO cheesy melodies, NO arcade arpeggios, NO bright keytar leads, NO cartoon 303 noodling.
  - Heavy, murky, hypnotic 100 BPM dark industrial/electro-noir grooves anchored on a dark D#1 drone.
  - Real sidechain bus pumping, 12-bit hardware sampler grit, overdriven Mackie-style saturation,
    cavernous dark room percussion, haunted formant/tape-wow swamp mist drones, and hollow wet wood/metal echoes.

Two beat-locked 100 BPM tracks (D# Phrygian / D# dark drone):
  explore   32 bars (76.80 s) — stalking, minimal, fog-choked nocturnal FILMMAKER swamp groove
  dervish   16 bars (38.40 s) — Briar Dervish ambush (exact 100 BPM beat-lock; crushing raw death-lessons industrial stomp)

Run:
    python -I tools/swamp_music/build.py [track_name ...] [--keep-wav]
"""
import math
import os
import sys
import subprocess
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, lfilter

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(PROJECT, "tools", "palace_music"))

import synth as S  # noqa: E402
from synth import SR  # noqa: E402

OUT_DIR = os.path.join(PROJECT, "assets", "music", "swamp")
SCRATCH = os.environ.get("PROG_SCRATCH", "F:/prog-godot-cache/swamp-music")
BLENDER = os.environ.get("PROG_BLENDER", "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe")


def _new_buf(bpm: float, bars: int) -> tuple[np.ndarray, float, float]:
    step = S.step_sec(bpm)
    dur = bars * S.bar_sec(bpm)
    n = int(round(dur * SR))
    return np.zeros((n, 2), dtype=np.float64), step, dur


# --------------------------------------------------------------------------- lo-fi hardware grit, bus compression & pumping

def fx_sampler_grit(x: np.ndarray, downsample: int = 2, bits: float = 11.5, lp_hz: float = 8200.0) -> np.ndarray:
    """90s hardware sampler / cassette degradation (kills sterile digital sheen)."""
    y = x.copy()
    if downsample > 1:
        y = np.repeat(y[::downsample], downsample, axis=0)[: len(x)]
    levels = 2.0 ** (bits - 1.0)
    y = np.round(y * levels) / levels
    return S.lp_static(y, lp_hz, 2)


def fx_sidechain_pump(x: np.ndarray, kick_times: list[float], depth: float = 0.58,
                      attack_s: float = 0.008, release_s: float = 0.24) -> np.ndarray:
    """Smooth analog bus sidechain ducking driven by kick triggers (gives that breathing Filmmaker weight)."""
    n = len(x)
    env = np.zeros(n, dtype=np.float64)
    n_a = max(1, int(attack_s * SR))
    n_r = max(1, int(release_s * SR))
    t_r = np.arange(n_r, dtype=np.float64) / SR
    shape = np.concatenate((np.linspace(0.0, 1.0, n_a, endpoint=False), np.exp(-t_r / max(0.02, release_s * 0.36))))
    m = len(shape)
    for kt in kick_times:
        s0 = int(round(kt * SR)) % n
        idx, pos = 0, s0
        while idx < m:
            ch = min(m - idx, n - pos)
            env[pos:pos + ch] = np.maximum(env[pos:pos + ch], shape[idx:idx + ch])
            idx += ch
            pos = (pos + ch) % n
    gain = 1.0 - depth * np.clip(env, 0.0, 1.0)
    return x * gain[:, None]


def fx_dirty_comp(x: np.ndarray, thresh: float = 0.28, ratio: float = 4.0,
                  attack_ms: float = 8.0, release_ms: float = 140.0, makeup: float = 1.35) -> np.ndarray:
    """Fast block-envelope gritty analog bus compressor (glues drums + murky textures together)."""
    mono = np.max(np.abs(x), axis=1)
    # Vectorized RMS/peak follower via 1-pole IIR on rectified signal
    a_rel = math.exp(-1.0 / (release_ms * 0.001 * SR))
    env = lfilter([1.0 - a_rel], [1.0, -a_rel], mono)
    env = np.maximum(env, S.lp_static(mono, 1000.0 / max(2.0, attack_ms), 1))
    over = np.maximum(env / max(thresh, 1e-4), 1.0)
    gr = over ** (1.0 / ratio - 1.0)
    return x * (gr * makeup)[:, None]


# --------------------------------------------------------------------------- dark Filmmaker swamp voices & dirty percussion

def drum_filthy_kick(vel: float = 1.0, heavy: bool = False, rng: np.random.Generator | None = None) -> np.ndarray:
    """Heavy, murky, tape-driven underground hardware kick (death-lessons chest weight)."""
    rng = rng or np.random.default_rng(401)
    dur = 0.42 if heavy else 0.38
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f0 = 39.0 if heavy else 41.0
    f = f0 + (125.0 if heavy else 95.0) * np.exp(-t / 0.020) + 35.0 * np.exp(-t / 0.005)
    sub = np.sin(2.0 * np.pi * np.cumsum(f / SR)) * np.exp(-t / (0.165 if heavy else 0.145))
    thump = S.lp_static(rng.standard_normal(n), 950.0, 2) * np.exp(-t / 0.012) * 0.35
    grit = S.bp_static(rng.standard_normal(n), 900.0, 3200.0, 2) * np.exp(-t / 0.008) * (0.34 if heavy else 0.22)
    y = np.tanh((sub * (1.75 if heavy else 1.45) + thump + grit))
    y = S.peak_eq(y, 290.0, -4.5, q=1.0)
    y = S.lp_static(y, 4800.0 if heavy else 3600.0, 2)
    na = int(0.0014 * SR)
    y[:na] *= np.linspace(0.0, 1.0, na)
    return y / (np.abs(y).max() + 1e-9) * vel


def drum_crushed_snare(vel: float = 1.0, dark: bool = True, rng: np.random.Generator | None = None) -> np.ndarray:
    """Filthy, dark, cavernous lo-fi industrial snare/slap (not bright pop snare — gritty underground crunch)."""
    rng = rng or np.random.default_rng(402)
    dur = 0.44
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f_b = (158.0 if dark else 178.0) + 65.0 * np.exp(-t / 0.013)
    body = np.sin(2.0 * np.pi * np.cumsum(f_b / SR)) * np.exp(-t / 0.055)
    nz = rng.standard_normal(n)
    # Layered pre-smear clap-style transient + murky midrange noise tail
    env_c = np.zeros(n, dtype=np.float64)
    for off, g in ((0.0, 0.55), (0.011, 0.50), (0.021, 0.95)):
        m = t >= off
        env_c[m] += np.exp(-(t[m] - off) / 0.020) * g
    snap = S.bp_static(nz * env_c, 850.0, 4600.0 if dark else 6400.0, 2) * 1.1
    tail = S.bp_static(rng.standard_normal(n), 600.0, 3400.0 if dark else 5200.0, 2) * np.exp(-t / 0.145) * 0.65
    y = np.tanh((0.68 * body + snap + tail) * 1.85)
    # 12-bit crunch for hardware grit
    y = np.round(y * 1024.0) / 1024.0
    y = S.hp_static(y, 120.0, 2)
    y = S.lp_static(y, 6200.0 if dark else 8500.0, 2)
    na = int(0.001 * SR)
    y[:na] *= np.linspace(0.0, 1.0, na)
    return y / (np.abs(y).max() + 1e-9) * vel


def drum_swamp_perc(pitch_hz: float = 210.0, vel: float = 1.0, metallic: bool = False,
                    rng: np.random.Generator | None = None) -> np.ndarray:
    """Hollow wet wooden/submerged metallic knock (like something heavy striking under black swamp water)."""
    rng = rng or np.random.default_rng(403)
    dur = 0.28 if metallic else 0.18
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    if metallic:
        ratios = [1.0, 1.47, 2.13, 3.31]
        y = sum((0.65 ** k) * np.sin(2.0 * np.pi * pitch_hz * r * t + rng.uniform(0, 6.28)) * np.exp(-t / (0.11 / (1 + 0.4 * k)))
                for k, r in enumerate(ratios))
        y = S.bp_static(np.tanh(y * 1.8), 320.0, 3400.0, 2)
    else:
        f = pitch_hz * (0.72 + 0.55 * np.exp(-t / 0.018))
        y = np.sin(2.0 * np.pi * np.cumsum(f / SR)) * np.exp(-t / 0.052)
        y += S.bp_static(rng.standard_normal(n), 450.0, 2200.0, 2) * np.exp(-t / 0.010) * 0.40
        y = np.tanh(y * 1.7)
    na = int(0.001 * SR)
    y[:na] *= np.linspace(0.0, 1.0, na)
    return y / (np.abs(y).max() + 1e-9) * vel


def drum_murky_hat(open_hat: bool = False, vel: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Dark, dusty, low-passed vintage tape hi-hat/shaker (never harsh bright EDM hiss)."""
    rng = rng or np.random.default_rng(404)
    dur = 0.22 if open_hat else 0.055
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    nz = rng.standard_normal(n)
    metal = np.sign(np.sin(2 * np.pi * 342 * t)) * np.sign(np.sin(2 * np.pi * 518 * t)) * 0.30
    y = S.bp_static(nz * 0.75 + metal, 3400.0, 9200.0, 2)
    y *= S.exp_decay(n, 0.072 if open_hat else 0.017, attack=0.0012)
    y = np.tanh(y * 1.4)
    return y / (np.abs(y).max() + 1e-9) * vel


def voice_sub_grumble(midi: float, dur: float, vel: float = 1.0, grit: float = 1.8,
                      cutoff: float = 210.0, env_amt: float = 420.0, release: float = 0.08,
                      rng: np.random.Generator | None = None) -> np.ndarray:
    """Deep, brooding, hypnotic 1-note Filmmaker bass throb — pure dark sub pressure + murky low-passed growl."""
    rng = rng or np.random.default_rng(405)
    gate_n = max(32, int(dur * SR))
    n = gate_n + int((release + 0.05) * SR)
    f = S.mtof(midi) * (1.0 + rng.uniform(-0.0008, 0.0008))
    # Heavy chest sub fundamental
    sub = S.osc_sine(f, n, 0.0) * 0.72 + S.osc_tri(f, n, 0.0) * 0.22
    # Murky detuned analog growl (low-passed dark, zero nasal squelch)
    p0 = rng.uniform(0, 1)
    growl_raw = 0.55 * S.osc_saw(f * 1.004, n, p0) + 0.45 * S.osc_pulse(f * 0.996, n, pw=0.42, phase0=(p0 + 0.3) % 1.0)
    f_env = S.adsr(n, gate_n, a=0.004, d=0.14, s=0.22, r=release)
    growl = S.analog_lp(growl_raw, cutoff + env_amt * f_env, q=1.55, drive=grit, poles=4, block=256)
    growl = S.hp_static(growl, 75.0, 2)
    a_env = S.adsr(n, gate_n, a=0.003, d=0.10, s=0.84, r=release)
    return (sub * 0.62 + growl * 0.68) * a_env * vel


def voice_swamp_mist_drone(midis: list[float], dur: float, vel: float = 1.0,
                           formant_hz: tuple[float, float] = (380.0, 920.0),
                           attack: float = 1.8, release: float = 2.6,
                           rng: np.random.Generator | None = None) -> np.ndarray:
    """Eerie, fog-choked haunted nocturnal swamp drone: heavily detuned dark tape oscillators sculpted
    through hollow vowel/mist formant bands + slow pitch drift (zero bright synth cheese!)."""
    rng = rng or np.random.default_rng(406)
    gate_n = max(128, int(dur * SR))
    n = gate_n + int((release + 0.2) * SR)
    mix_l = np.zeros(n, dtype=np.float64)
    mix_r = np.zeros(n, dtype=np.float64)
    sc = 1.0 / max(1.0, math.sqrt(len(midis)))
    for idx, m in enumerate(midis):
        bf = S.mtof(m)
        dr1 = S.smooth_drift(n, 0.28, 0.006, rng)
        dr2 = S.smooth_drift(n, 0.19, 0.005, rng)
        dt = 2.0 ** (19.0 / 1200.0)
        v1 = S.osc_saw(bf * (1.0 + dr1) * dt, n, rng.uniform(0, 1))
        v2 = S.osc_tri(bf * (1.0 - dr2) / dt, n, rng.uniform(0, 1))
        v3 = S.osc_pulse(bf * 0.5 * (1.0 + dr2 * 0.5), n, pw=0.45, phase0=rng.uniform(0, 1)) * 0.45
        sig = (0.45 * v1 + 0.35 * v2 + v3) * sc
        pan = -0.65 + 1.3 * (idx / max(1, len(midis) - 1)) if len(midis) > 1 else 0.0
        mix_l += sig * math.cos((pan + 1.0) * math.pi * 0.25)
        mix_r += sig * math.sin((pan + 1.0) * math.pi * 0.25)

    out = np.column_stack((mix_l, mix_r))
    # Dark warm low-pass foundation + ghostly hollow formant resonance
    body = S.lp_static(out, 540.0, 2) * 0.72
    f1 = S.bp_static(out, formant_hz[0] * 0.75, formant_hz[0] * 1.35, 2) * 0.48
    f2 = S.bp_static(out, formant_hz[1] * 0.78, formant_hz[1] * 1.28, 2) * 0.28
    res = S.hp_static(body + f1 + f2, 110.0, 2)
    env = S.adsr(n, gate_n, a=attack, d=0.8, s=0.82, r=release)[:, None]
    return np.tanh(res * 1.25) * env * vel


def voice_bowed_iron(midi: float, dur: float, vel: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Distant eerie bowed metal / dark foghorn swell drifting across the moonlit water."""
    rng = rng or np.random.default_rng(407)
    n = int((dur + 1.8) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    bf = S.mtof(midi)
    drift = S.smooth_drift(n, 0.35, 0.008, rng)
    # Inharmonic eerie bowed overtone cluster (1.0, 1.5, 2.02, 2.98)
    y = (
        0.55 * S.osc_sine(bf * (1.0 + drift), n, 0.0)
        + 0.35 * S.osc_saw(bf * 1.003 * (1.0 + drift), n, rng.uniform(0, 1))
        + 0.25 * S.osc_sine(bf * 2.015 * (1.0 - drift * 0.5), n, rng.uniform(0, 1))
        + 0.16 * S.osc_sine(bf * 2.97 * (1.0 + drift * 0.8), n, rng.uniform(0, 1))
    )
    y = S.bp_static(np.tanh(y * 1.5), bf * 0.65, min(2600.0, bf * 4.5), 2)
    env = S.adsr(n, int(dur * SR), a=dur * 0.42, d=dur * 0.25, s=0.65, r=1.5)
    return y * env * vel


def voice_industrial_horn(midis: list[float], dur: float, vel: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Crushing, dark, heavily saturated brassy/industrial warning stab for Briar Dervish combat."""
    rng = rng or np.random.default_rng(408)
    gate_n = max(48, int(dur * SR))
    n = gate_n + int(0.45 * SR)
    mix_l = np.zeros(n, dtype=np.float64)
    mix_r = np.zeros(n, dtype=np.float64)
    for idx, m in enumerate(midis):
        f = S.mtof(m)
        dt = 2.0 ** (16.0 / 1200.0)
        s = 0.6 * S.osc_saw(f * dt, n, rng.uniform(0, 1)) + 0.5 * S.osc_saw(f / dt, n, rng.uniform(0, 1))
        pan = -0.5 + 1.0 * (idx / max(1, len(midis) - 1)) if len(midis) > 1 else 0.0
        mix_l += s * math.cos((pan + 1.0) * math.pi * 0.25)
        mix_r += s * math.sin((pan + 1.0) * math.pi * 0.25)
    out = np.column_stack((mix_l, mix_r)) / max(1.0, math.sqrt(len(midis)))
    f_env = S.exp_decay(n, 0.22, attack=0.012)
    out_l = S.analog_lp(out[:, 0], 260.0 + 1650.0 * f_env, q=1.8, drive=2.6, poles=4, block=256)
    out_r = S.analog_lp(out[:, 1], 270.0 + 1600.0 * f_env, q=1.8, drive=2.6, poles=4, block=256)
    res = S.hp_static(np.column_stack((out_l, out_r)), 140.0, 2)
    env = S.adsr(n, gate_n, a=0.012, d=0.18, s=0.55, r=0.40)[:, None]
    return np.tanh(res * 1.45) * env * vel


# --------------------------------------------------------------------------- 1. EXPLORE (100 BPM, 32 bars, 76.80 s)
# Stalking, hypnotic, lo-fi nocturnal FILMMAKER x Moonlit Swamp:
#   - Locked to dark D#1 (39 Hz sub) with eerie E1 (bII Phrygian) tension every 8 bars — NO pop chord changes, NO disco bass!
#   - Heavy, murky, off-kilter 100 BPM hardware percussion (kicks like slow stalking steps, dark cavernous snare slap,
#     hollow wet wood/metal swamp knocks, dusty rhythmic mud-shaker).
#   - Sidechain-pumped haunted formant mist pads + distant bowed-iron foghorn swells + subtle lo-fi rain/tape texture.
#   - Evolves hypnotically across 32 bars:
#       Bars  0.. 7: sparse dark mist + deep pulsing bass + stalking kick & distant knocks (pure swamp menace)
#       Bars  8..15: cavernous snare/slap + dusty hat-groove locks in; eerie bowed-iron harmonic drifts in fog
#       Bars 16..23: deep hypnotic breakdown — snare drops to eerie half-time, hollow swamp knocks echo across water, mist opens
#       Bars 24..31: full heavy dark FILMMAKER nocturnal lock — saturated kick/snare/sub pulse + dissonant Phrygian swell

def build_explore() -> np.ndarray:
    bpm, bars = 100.0, 32
    rng = np.random.default_rng(7100)
    _, step, dur = _new_buf(bpm, bars)
    n = int(round(dur * SR))
    bar_len = 16 * step

    drums = np.zeros((n, 2), dtype=np.float64)
    perc = np.zeros((n, 2), dtype=np.float64)
    bass = np.zeros((n, 2), dtype=np.float64)
    mist = np.zeros((n, 2), dtype=np.float64)
    iron = np.zeros((n, 2), dtype=np.float64)

    kick_times: list[float] = []

    # Pre-baked dirty kit hits
    k_main = drum_filthy_kick(1.0, heavy=False, rng=rng)
    k_hvy = drum_filthy_kick(1.0, heavy=True, rng=rng)
    sn_dark = drum_crushed_snare(0.95, dark=True, rng=rng)
    sn_ghst = drum_crushed_snare(0.45, dark=True, rng=rng)
    hat_c1 = drum_murky_hat(False, 0.72, rng)
    hat_c2 = drum_murky_hat(False, 0.42, rng)
    hat_o = drum_murky_hat(True, 0.58, rng)
    wood_lo = drum_swamp_perc(178.0, 0.85, metallic=False, rng=rng)
    wood_hi = drum_swamp_perc(252.0, 0.75, metallic=False, rng=rng)
    met_a = drum_swamp_perc(435.0, 0.65, metallic=True, rng=rng)
    met_b = drum_swamp_perc(311.0, 0.60, metallic=True, rng=rng)

    # Dark D# Phrygian drone roots (D#1=27 -> 38.9 Hz chest weight; occasional eerie E1=28 bII & B0/B1=35/23 dark drop)
    # Stays hypnotically anchored on D#1!
    roots_16 = [27, 27, 27, 27, 27, 27, 28, 27, 27, 27, 27, 27, 30, 28, 27, 27]
    # Sparse ghostly mist voicings (clusters of 5th, m2, m3 — dark dungeon/swamp noir, NEVER bright triads!)
    mist_chords = [
        [39, 46, 51, 54],  # D#m (open dark)
        [39, 46, 52, 54],  # D#m(b9) Phrygian tension!
        [39, 46, 51, 53],  # D#sus2/dark
        [40, 46, 51, 55],  # E/D# occult clash
    ]

    for b in range(bars):
        r = roots_16[b % 16]
        sec = b // 8  # 0: stalking intro, 1: full groove, 2: foggy half-time breakdown, 3: heavy hypnotic lock
        t0 = b * bar_len
        lfo = 0.5 + 0.5 * math.sin(2.0 * math.pi * (b / 16.0) - 0.5)

        # ---- 1. HEAVY STALKING FILMMAKER KICK (broken industrial rhythm, NOT bouncy 4/4 dance!) ----
        if sec == 0:
            k_steps = [0, 10] if (b % 2 == 0) else [0, 6, 10]
        elif sec == 2:
            k_steps = [0] if (b < 20) else [0, 10]
        elif sec == 3:
            k_steps = [0, 3, 10] if (b % 2 == 0) else [0, 6, 10, 14]
        else:
            k_steps = [0, 10] if (b % 2 == 0) else [0, 3, 10]

        for s_i in k_steps:
            kt = t0 + s_i * step
            kick_times.append(kt)
            ks = k_hvy if (sec == 3 or s_i == 0) else k_main
            vel = 1.0 if s_i == 0 else (0.82 if s_i == 10 else 0.68)
            S.place_mono(drums, ks, kt, gain=vel * 0.94, pan=0.0)

        # ---- 2. CRUSHED DARK CAVERNOUS SNARE/SLAP (enters bar 4, half-time in breakdown, full heavy in 1 & 3) ----
        if sec in (1, 3):
            for s_i in (4, 12):
                S.place_mono(drums, sn_dark, t0 + s_i * step, gain=0.76 if sec == 1 else 0.86, pan=0.04)
            if b % 4 == 3:
                S.place_mono(drums, sn_ghst, t0 + 15 * step, gain=0.45, pan=-0.12)
        elif sec == 0 and b >= 4:
            # Just beat 4 cavernous slap creeping in
            S.place_mono(drums, sn_dark, t0 + 12 * step, gain=0.58, pan=0.05)
        elif sec == 2 and b >= 18:
            # Sparse ghostly half-time snare on beat 3 (step 8)
            S.place_mono(drums, sn_dark, t0 + 8 * step, gain=0.52, pan=-0.06)

        # ---- 3. DUSTY MURKY HI-HAT / MUD SHAKER PULSE ----
        if sec in (1, 3) or (sec == 0 and b >= 2) or (sec == 2 and b >= 20):
            h_gain = 0.28 if sec == 3 else (0.22 if sec == 1 else 0.14)
            for s_i in range(0, 16, 2):
                if s_i == 14 and sec in (1, 3) and (b % 2 == 1):
                    S.place_mono(drums, hat_o, t0 + s_i * step, gain=h_gain * 1.15, pan=0.18)
                else:
                    h = hat_c1 if (s_i % 4 == 2) else hat_c2
                    S.place_mono(drums, h, t0 + s_i * step, gain=h_gain, pan=-0.14)

        # ---- 4. HOLLOW WET SWAMP KNOCKS & DISTANT METALLIC ECHOES (panned wide into dark delay) ----
        if b % 2 == 0:
            S.place_mono(perc, wood_lo, t0 + 7 * step, gain=0.38, pan=-0.46)
            S.place_mono(perc, wood_hi, t0 + 13 * step, gain=0.30, pan=0.42)
        else:
            S.place_mono(perc, wood_hi, t0 + 5 * step, gain=0.32, pan=0.48)
            if sec in (2, 3):
                S.place_mono(perc, met_a if (b % 4 == 1) else met_b, t0 + 11 * step, gain=0.28, pan=-0.52)
        if sec == 2 and b % 2 == 0:
            S.place_mono(perc, met_b, t0 + 2 * step, gain=0.30, pan=0.55)

        # ---- 5. HYPNOTIC ONE-NOTE DARK SUB-BASS PULSE (brooding pressure, zero disco leaps!) ----
        # Stays locked on root r (D#1 = 38.9 Hz), subtle 8th/dotted pulse breathing with the kick
        if sec == 2 and b < 20:
            b_steps = [(0, 6.0, 0.85), (10, 4.5, 0.72)]
        elif sec == 3:
            b_steps = [(0, 2.6, 0.96), (3, 1.8, 0.78), (6, 2.2, 0.74), (10, 2.8, 0.90), (14, 1.6, 0.76)]
        else:
            b_steps = [(0, 3.2, 0.94), (6, 2.4, 0.74), (10, 3.6, 0.86)]
        for s_i, s_len, vel in b_steps:
            # Occasional subtle dark minor-second grit dip/step on last beat of bar 6/14
            m_b = r + (1 if (b % 8 == 6 and s_i >= 10) else 0)
            bv = voice_sub_grumble(
                m_b, s_len * step, vel=vel,
                grit=1.65 + 0.55 * lfo + (0.35 if sec == 3 else 0.0),
                cutoff=155.0 + 95.0 * lfo + (45.0 if sec == 3 else 0.0),
                env_amt=260.0 + 180.0 * lfo,
                release=0.14, rng=rng,
            )
            S.place_mono(bass, bv, t0 + s_i * step, gain=0.86)

        # ---- 6. HAUNTED FORMANT SWAMP MIST DRONE (every 4 bars, wide & eerie) ----
        if b % 4 == 0:
            ch = mist_chords[(b // 4) % len(mist_chords)]
            f_pair = (360.0, 880.0) if (b % 8 == 0) else (420.0, 1020.0)
            mv = voice_swamp_mist_drone(
                ch, bar_len * 3.92, vel=0.72 if sec == 2 else 0.62,
                formant_hz=f_pair, attack=1.9, release=2.8, rng=rng,
            )
            S.place_stereo(mist, mv, t0, gain=0.85)

        # ---- 7. DISTANT BOWED-IRON / FOGHORN HARMONIC SWELLS (bars 8, 14, 18, 24, 28) ----
        if b in (8, 14, 18, 24, 28):
            m_iron = {8: 51, 14: 52, 18: 54, 24: 51, 28: 52}[b]  # D#3, E3 (Phrygian bII!), F#3
            iv = voice_bowed_iron(m_iron, bar_len * 2.4, vel=0.58 if b != 18 else 0.68, rng=rng)
            S.place_mono(iron, iv, t0 + 2 * step, gain=0.48, pan=-0.38 if (b % 4 == 0) else 0.38)

    # ---- Subtle nocturnal murky vinyl/swamp-air noise bed (pumps gently with the kick!) ----
    air = rng.standard_normal((n, 2))
    air = S._wrap_effect(air, lambda s: S.bp_static(s, 180.0, 2600.0, 2), pad_sec=0.25)
    air = air / (np.sqrt(np.mean(air * air)) + 1e-12) * 0.022

    # ---- Gritty lo-fi hardware processing + cavernous swamp space + sidechain pumping ----
    drums = fx_sampler_grit(drums, downsample=2, bits=11.5, lp_hz=7600.0)
    drums = S.fx_cavern_reverb(drums, rt60=1.65, mix=0.24, lp_hz=3200.0, hp_hz=260.0)
    perc = fx_sampler_grit(perc, downsample=2, bits=11.0, lp_hz=5800.0)
    perc = S.fx_tape_delay(perc, 3.0 * step, 5.0 * step, feedback=0.46, mix=0.44, lp_hz=2200.0)
    perc = S.fx_cavern_reverb(perc, rt60=2.8, mix=0.38, lp_hz=2800.0)

    mist = S.fx_bbd_chorus(mist, rate_hz=0.26, depth_ms=6.2, mix=0.65)
    mist = S.fx_tape_wow(mist, depth_ms=1.6, rate_hz=0.18)
    mist = S.fx_cavern_reverb(mist, rt60=3.4, mix=0.42, lp_hz=2200.0)
    iron = S.fx_tape_wow(iron, depth_ms=1.4, rate_hz=0.24)
    iron = S.fx_cavern_reverb(iron, rt60=3.8, mix=0.48, lp_hz=2400.0)

    # Sidechain pump the mist, iron, and noise bed against the stalking kicks!
    atmo = fx_sidechain_pump(mist * 0.85 + iron * 0.72 + air, kick_times, depth=0.52, release_s=0.30)
    bass_pumped = fx_sidechain_pump(bass, kick_times, depth=0.38, release_s=0.16)

    mix = drums * 0.96 + perc * 0.78 + bass_pumped * 0.98 + atmo
    mix = fx_dirty_comp(mix, thresh=0.26, ratio=3.5, attack_ms=10.0, release_ms=160.0, makeup=1.28)
    return S.master_dark_tape(
        mix, target_rms_db=-14.2, sat=1.52, sub_boost_db=2.5, mid_scoop_db=-3.2,
        air_boost_db=0.5, air_cut_hz=11500.0, tape_hiss_db=-48.0, rng=rng,
    )


# --------------------------------------------------------------------------- 2. DERVISH (100 BPM, 16 bars, 38.40 s)
# Briar Dervish bramble-ring ambush — EXACT 100 BPM beat-lock to explore!
# Raw, crushing, filthy death-lessons-style FILMMAKER industrial EBM stomp:
#   - Massive overdriven 100 BPM stomping kick + slamming crushed industrial snare + rebar clangs
#   - Filthy distorted pulsing D#1/E1 sub-bass grumble
#   - Dark, menacing low industrial horn stabs + eerie bowed metallic tension (NO cheesy synth lead!)

def build_dervish() -> np.ndarray:
    bpm, bars = 100.0, 16
    rng = np.random.default_rng(7200)
    _, step, dur = _new_buf(bpm, bars)
    n = int(round(dur * SR))
    bar_len = 16 * step

    drums = np.zeros((n, 2), dtype=np.float64)
    metal = np.zeros((n, 2), dtype=np.float64)
    bass = np.zeros((n, 2), dtype=np.float64)
    stabs = np.zeros((n, 2), dtype=np.float64)
    mist = np.zeros((n, 2), dtype=np.float64)

    kick_times: list[float] = []

    k_hvy = drum_filthy_kick(1.0, heavy=True, rng=rng)
    sn_hvy = drum_crushed_snare(1.0, dark=False, rng=rng)
    clap_h = S.drum_clap(0.95, rng)
    hat_c = drum_murky_hat(False, 0.85, rng)
    hat_o = drum_murky_hat(True, 0.80, rng)
    wood_h = drum_swamp_perc(215.0, 0.90, metallic=False, rng=rng)

    roots_16 = [27, 27, 27, 27, 27, 27, 28, 27, 27, 27, 27, 27, 30, 28, 27, 27]
    stab_chords = [
        [39, 46, 51],      # D#5 dark power
        [40, 46, 52],      # E / D# tritone-Phrygian clash
        [42, 49, 54],      # F#5
        [40, 47, 51],      # Emaj7 dark tension
    ]

    for b in range(bars):
        r = roots_16[b % 16]
        t0 = b * bar_len
        lfo = 0.5 + 0.5 * math.sin(2.0 * math.pi * (b / 4.0))

        # Crushing death-lessons style stomping kick (heavy 4/4 with nasty syncopated double-kicks)
        k_steps = [0, 4, 8, 10, 12] if (b % 2 == 0) else [0, 3, 4, 8, 12, 14]
        for s_i in k_steps:
            kt = t0 + s_i * step
            kick_times.append(kt)
            S.place_mono(drums, k_hvy, kt, gain=1.0 if s_i % 4 == 0 else 0.82)

        # Brutal layered crushed snare + 808 clap + industrial steel rebar slam on 2 & 4
        for s_i in (4, 12):
            S.place_mono(drums, sn_hvy, t0 + s_i * step, gain=0.98, pan=0.04)
            S.place_mono(drums, clap_h, t0 + s_i * step + 0.004, gain=0.58, pan=-0.08)
            S.place_mono(metal, S.drum_rebar(480.0 if s_i == 4 else 570.0, 0.90, rng), t0 + s_i * step, gain=0.40, pan=-0.34 if s_i == 4 else 0.34)

        # Dirty driving 16th/8th murky hats + hollow syncopated percussion hits
        for s_i in range(16):
            if s_i in (2, 6, 10, 14):
                S.place_mono(drums, hat_o, t0 + s_i * step, gain=0.38, pan=0.20)
            elif s_i % 2 == 0:
                S.place_mono(drums, hat_c, t0 + s_i * step, gain=0.30, pan=-0.18)
        S.place_mono(metal, wood_h, t0 + 7 * step, gain=0.42, pan=-0.42)
        if b % 2 == 1:
            S.place_mono(metal, drum_swamp_perc(380.0, 0.85, metallic=True, rng=rng), t0 + 11 * step, gain=0.38, pan=0.44)

        # Filthy distorted 8th-note industrial sub-bass drive (locked tight on root + grinding m2 accents)
        b_steps = [0, 2, 4, 6, 8, 10, 12, 14]
        for s_i in b_steps:
            m_b = r + (1 if (b % 4 == 3 and s_i in (10, 14)) else 0)
            bv = voice_sub_grumble(
                m_b, step * 1.65, vel=0.96 if (s_i % 4 == 0) else 0.80,
                grit=2.6 + 0.6 * lfo, cutoff=220.0 + 160.0 * lfo, env_amt=620.0,
                release=0.06, rng=rng,
            )
            S.place_mono(bass, bv, t0 + s_i * step, gain=0.88)

        # Menacing dark industrial warning horn stabs (sparse, heavy, brutal — bars 0, 2, 4, 6... + bar 8..15 hits)
        if b % 2 == 0 or b >= 8:
            ch = stab_chords[(b // 2) % len(stab_chords)]
            S.place_stereo(stabs, voice_industrial_horn(ch, step * 2.8, vel=0.84, rng=rng), t0 + (0 if b % 2 == 0 else 6) * step, gain=0.62)
        if b % 4 == 0:
            mv = voice_swamp_mist_drone([39, 46, 52], bar_len * 3.9, vel=0.58, formant_hz=(400.0, 960.0), attack=1.2, release=2.0, rng=rng)
            S.place_stereo(mist, mv, t0, gain=0.65)

    # Gritty noise bed for industrial pressure
    air = rng.standard_normal((n, 2))
    air = S._wrap_effect(air, lambda s: S.bp_static(s, 220.0, 3400.0, 2), pad_sec=0.2)
    air = air / (np.sqrt(np.mean(air * air)) + 1e-12) * 0.032

    drums = fx_sampler_grit(drums, downsample=2, bits=11.0, lp_hz=8400.0)
    drums = S.fx_cavern_reverb(drums, rt60=1.25, mix=0.18, lp_hz=3800.0, hp_hz=300.0)
    metal = fx_sampler_grit(metal, downsample=2, bits=10.5, lp_hz=6800.0)
    metal = S.fx_tape_delay(metal, 3.0 * step, 4.0 * step, feedback=0.36, mix=0.34, lp_hz=2800.0)
    stabs = S.fx_cavern_reverb(stabs, rt60=2.1, mix=0.30, lp_hz=3000.0)
    mist = S.fx_bbd_chorus(mist, rate_hz=0.32, depth_ms=5.5, mix=0.55)
    mist = S.fx_cavern_reverb(mist, rt60=2.8, mix=0.36, lp_hz=2400.0)

    pumped = fx_sidechain_pump(stabs * 0.85 + mist * 0.65 + air, kick_times, depth=0.62, release_s=0.22)
    bass_p = fx_sidechain_pump(bass, kick_times, depth=0.45, release_s=0.14)

    mix = drums * 1.02 + metal * 0.78 + bass_p * 0.96 + pumped
    mix = fx_dirty_comp(mix, thresh=0.24, ratio=4.5, attack_ms=6.0, release_ms=130.0, makeup=1.35)
    return S.master_dark_tape(
        mix, target_rms_db=-12.8, sat=1.68, sub_boost_db=3.0, mid_scoop_db=-3.4,
        air_boost_db=0.8, air_cut_hz=12200.0, tape_hiss_db=-46.0, rng=rng,
    )


# --------------------------------------------------------------------------- build + encode

TRACKS = {
    "explore": build_explore,
    "dervish": build_dervish,
}


def encode_ogg_batch(pairs: list[tuple[str, str]], keep_wav: bool = False) -> None:
    os.makedirs(SCRATCH, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    py_path = os.path.join(SCRATCH, "encode_ogg.py")
    lines = ["import aud"]
    for wav_p, ogg_p in pairs:
        w = wav_p.replace("\\", "/")
        o = ogg_p.replace("\\", "/")
        lines.append(
            f"aud.Sound.file(r'{w}').write(r'{o}', rate={SR}, channels=aud.CHANNELS_STEREO, "
            f"format=aud.FORMAT_S16, container=aud.CONTAINER_OGG, codec=aud.CODEC_VORBIS, bitrate=160000)"
        )
    with open(py_path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    res = subprocess.run(
        [BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "--python", py_path],
        capture_output=True, text=True,
    )
    if res.returncode != 0:
        print(res.stdout[-1200:])
        print(res.stderr[-1200:])
        raise RuntimeError(f"Blender Ogg Vorbis encode failed (exit {res.returncode})")
    if not keep_wav:
        for wav_p, _ in pairs:
            if os.path.exists(wav_p):
                os.remove(wav_p)
    if os.path.exists(py_path):
        os.remove(py_path)


def _render_one(name: str) -> tuple[str, str, str]:
    audio = TRACKS[name]()
    m = audio.mean(1)
    rms_db = 20.0 * np.log10(float(np.sqrt(np.mean(m * m))) + 1e-12)
    peak_db = 20.0 * np.log10(float(np.max(np.abs(audio))) + 1e-12)
    seam_diff = float(np.max(np.abs(audio[0] - audio[-1])))
    spec = np.abs(np.fft.rfft(m[: min(len(m), SR * 15)]))
    freqs = np.fft.rfftfreq(min(len(m), SR * 15), 1.0 / SR)
    tot = float(np.sum(spec ** 2)) + 1e-12
    sub_p = 100.0 * float(np.sum(spec[(freqs >= 20) & (freqs < 80)] ** 2)) / tot
    mid_p = 100.0 * float(np.sum(spec[(freqs >= 250) & (freqs < 1500)] ** 2)) / tot
    hi_p = 100.0 * float(np.sum(spec[(freqs >= 1500)] ** 2)) / tot
    dur = len(audio) / SR
    msg = f"[render] {name:8s} {dur:5.2f}s rms={rms_db:5.1f} peak={peak_db:5.1f} sub={sub_p:4.1f}% mid={mid_p:4.1f}% hi={hi_p:4.1f}% seam={seam_diff:.5f}"
    pcm = np.clip(np.round(audio * 32767.0), -32768, 32767).astype(np.int16)
    wav_p = os.path.join(SCRATCH, f"{name}.wav")
    ogg_p = os.path.join(OUT_DIR, f"{name}.ogg")
    wavfile.write(wav_p, SR, pcm)
    return wav_p, ogg_p, msg


def main() -> None:
    os.makedirs(SCRATCH, exist_ok=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    keep_wav = "--keep-wav" in sys.argv[1:]
    want = args if args else list(TRACKS.keys())
    for name in want:
        if name not in TRACKS:
            raise SystemExit(f"Unknown track: {name}")
    pairs: list[tuple[str, str]] = []
    workers = min(len(want), max(1, (os.cpu_count() or 4)))
    if workers > 1:
        with ProcessPoolExecutor(max_workers=workers) as ex:
            for wav_p, ogg_p, msg in ex.map(_render_one, want):
                print(msg, flush=True)
                pairs.append((wav_p, ogg_p))
    else:
        for name in want:
            wav_p, ogg_p, msg = _render_one(name)
            print(msg, flush=True)
            pairs.append((wav_p, ogg_p))
    print(f"[encode] encoding {len(pairs)} tracks to Ogg Vorbis 160 kbps via Blender...", flush=True)
    encode_ogg_batch(pairs, keep_wav=keep_wav)
    for _, ogg_p in pairs:
        sz = os.path.getsize(ogg_p) / 1024.0
        print(f"[done]   {os.path.relpath(ogg_p, PROJECT)} ({sz:.1f} KB)", flush=True)


if __name__ == "__main__":
    main()
