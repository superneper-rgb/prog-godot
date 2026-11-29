"""Compose, synthesize & encode the 6 dark Filmmaker x Com Truise tracks for
THE FOINT PERVERT PALACE (levels/palace/palace_level.gd -> assets/music/palace/*.ogg).

No music plays during the crane ascent / suicide finale cutscene (dry deadpan comedy) or during
the ending's begging dialogue (off_air swells in only as Prog walks away).

Run:
    python -I tools/palace_music/build.py [track_name ...]
"""
import math
import os
import sys
import subprocess
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)

import synth as S  # noqa: E402
from synth import SR  # noqa: E402

PROJECT = os.path.dirname(os.path.dirname(HERE))
OUT_DIR = os.path.join(PROJECT, "assets", "music", "palace")
SCRATCH = os.environ.get("PROG_SCRATCH", "F:/prog-godot-cache/palace-music")
BLENDER = os.environ.get("PROG_BLENDER", "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe")


def _new_buf(bpm: float, bars: int) -> tuple[np.ndarray, float, float]:
    step = S.step_sec(bpm)
    dur = bars * S.bar_sec(bpm)
    n = int(round(dur * SR))
    return np.zeros((n, 2), dtype=np.float64), step, dur


def _swing_t(step_idx: int, step: float, swing: float = 0.0) -> float:
    return step_idx * step + (swing * step if (step_idx % 2 == 1) else 0.0)


# =========================================================================== 1. QUAY (gate arrival + foreman talk)
# Ultra-minimal brooding nocturnal harbor sub-pulse: 96 BPM, 16 bars (40.0 s), C minor.
# No drums, no busy melody — sits seamlessly inside FOINT City's rain & night ambience.

def build_quay() -> np.ndarray:
    bpm, bars = 96.0, 16
    rng = np.random.default_rng(1101)
    _, step, dur = _new_buf(bpm, bars)
    n = int(round(dur * SR))
    bar_len = 16 * step

    sub_bed = np.zeros((n, 2), dtype=np.float64)
    pads = np.zeros((n, 2), dtype=np.float64)
    tex = np.zeros((n, 2), dtype=np.float64)

    # Dark moody minor/suspended drone harmony (no cheerful maj7!)
    chords = [
        [48, 55, 58, 63],  # Cm7
        [48, 55, 58, 63],
        [48, 55, 58, 62],  # Cm(add9)
        [43, 50, 55, 58],  # Gm7
        [48, 55, 58, 63],
        [48, 55, 58, 63],
        [44, 51, 55, 60],  # Ab(no7) dark
        [43, 50, 55, 59],  # G
    ] * 2
    roots = [36, 36, 36, 31, 36, 36, 32, 31, 36, 36, 34, 31, 29, 29, 32, 31]

    for b in range(bars):
        # Deep warm sub-bass swell (pure nocturnal harbor weight)
        bv = S.voice_ebm_bass(roots[b], bar_len * 0.90, vel=0.78, cutoff=175.0, env_amt=380.0,
                              f_decay=0.45, q=1.6, drive=1.35, sub_weight=0.38, bite_weight=0.65,
                              release=0.45, rng=rng)
        S.place_mono(sub_bed, bv, b * bar_len, gain=0.72)

        # Distant dark Juno mist pad (very restrained, mid-scooped)
        if b % 2 == 0:
            p = S.voice_dark_pad(chords[b], bar_len * 1.92, vel=0.58, cutoff=820.0, env_amt=380.0,
                                 attack=0.8, release=1.6, detune_cents=12.0, q=1.1, rng=rng)
            S.place_stereo(pads, p, b * bar_len, gain=0.95)

        # Sparse cold rebar tick echoing far across the dark lot every 4 bars
        if b % 4 == 2:
            S.place_mono(tex, S.drum_rebar(580.0 if b < 8 else 690.0, 0.45, rng), (b * 16 + 12) * step, gain=0.30, pan=-0.45 if b < 8 else 0.45)

    pads = S.fx_bbd_chorus(pads, rate_hz=0.38, depth_ms=5.0, mix=0.60)
    pads = S.fx_tape_wow(pads, depth_ms=1.1, rate_hz=0.25)
    pads = S.fx_cavern_reverb(pads, rt60=2.8, mix=0.36, lp_hz=2800.0)
    tex = S.fx_tape_delay(tex, 3.0 * step, 5.0 * step, feedback=0.48, mix=0.45, lp_hz=2400.0)
    tex = S.fx_cavern_reverb(tex, rt60=3.2, mix=0.42, lp_hz=3000.0)

    mix = sub_bed * 0.72 + pads * 1.05 + tex * 0.75
    return S.master_dark_tape(mix, target_rms_db=-17.5, sat=1.20, sub_boost_db=0.5, mid_scoop_db=-1.5,
                              air_boost_db=1.0, air_cut_hz=13500.0, tape_hiss_db=-54.0, rng=rng)


# =========================================================================== 2. CLIMB (scaffold -> steel -> bundle)
# Dark Com Truise x Filmmaker nocturnal construction shootout: 114 BPM, 16 bars (33.6842 s), C minor.
# Heavy sub-bass groove, punchy DMX/Linn drums + steel rebar hits, scooped mids, sparse icy 3-note motif.

def build_climb() -> np.ndarray:
    bpm, bars = 114.0, 16
    rng = np.random.default_rng(1202)
    _, step, dur = _new_buf(bpm, bars)
    n = int(round(dur * SR))
    bar_len = 16 * step
    swing = 0.06

    bass = np.zeros((n, 2), dtype=np.float64)
    drums = np.zeros((n, 2), dtype=np.float64)
    stabs = np.zeros((n, 2), dtype=np.float64)
    pads = np.zeros((n, 2), dtype=np.float64)
    motif = np.zeros((n, 2), dtype=np.float64)

    # Dark, gritty minor/Phrygian progression (no upbeat pop chords!)
    roots = [36, 36, 36, 34, 32, 32, 29, 31, 36, 36, 37, 36, 32, 29, 31, 31]
    chords = [
        [48, 55, 60, 63],  # Cm
        [48, 55, 60, 63],
        [48, 55, 60, 62],  # Cm(add9)
        [46, 53, 58, 62],  # Bb5/sus
        [44, 51, 56, 60],  # Ab5/dark
        [44, 51, 56, 60],
        [41, 48, 53, 56],  # Fm
        [43, 50, 55, 58],  # Gm
        [48, 55, 60, 63],
        [48, 55, 60, 63],
        [49, 56, 61, 65],  # Db (Phrygian edge!)
        [48, 55, 60, 63],
        [44, 51, 56, 60],
        [41, 48, 53, 56],
        [43, 50, 55, 59],  # G
        [43, 50, 55, 58],
    ]

    # Pre-render 4 micro-varied drum takes for crisp authentic machine punch & fast rendering
    kicks = [S.drum_kick("dmx", 1.0, rng) for _ in range(4)]
    snares_g = [S.drum_snare("gated", 1.0, rng) for _ in range(4)]
    snares_i = [S.drum_snare("industrial", 1.0, rng) for _ in range(4)]
    hats_c = [S.drum_hat(False, 1.0, 1.0 + rng.uniform(-0.03, 0.03), rng) for _ in range(4)]
    hats_o = [S.drum_hat(True, 1.0, 1.0, rng) for _ in range(2)]
    rebars = [S.drum_rebar(hz, 1.0, rng) for hz in (610.0, 740.0, 520.0)]

    for b in range(bars):
        r = roots[b]
        # Heavy, slinky dark Com Truise x Filmmaker bass groove (deep sub + gritty filter snap)
        pat = [
            (0, 0, 1.6, 1.00, None),
            (3, 0, 0.9, 0.72, None),
            (4, 12, 1.1, 0.82, 0),
            (6, 0, 1.4, 0.90, None),
            (8, 0, 1.5, 0.98, None),
            (10, 7, 1.2, 0.82, None),
            (12, 0, 1.3, 0.92, None),
            (14, 10 if b % 2 == 0 else 3, 1.4, 0.84, 7),
        ]
        if b in (7, 15):
            pat[-2:] = [(12, 0, 1.0, 0.90, None), (14, 5, 0.9, 0.85, 0), (15, 7, 0.9, 0.88, 5)]
        for st, off, d_st, v, gl in pat:
            bv = S.voice_ebm_bass(r + off, d_st * step, vel=v, cutoff=240.0 + (60.0 if b >= 8 else 0.0),
                                  env_amt=2100.0, f_decay=0.11, q=2.6, drive=2.2, pw=0.30,
                                  sub_weight=0.34, bite_weight=1.15,
                                  glide_from=(r + gl) if gl is not None else None,
                                  release=0.055, rng=rng)
            S.place_mono(bass, bv, _swing_t(b * 16 + st, step, swing), gain=0.82)

        # Moody dark pad wash (only every 2 bars, super low & cavernous)
        if b % 2 == 0:
            p = S.voice_dark_pad(chords[b], bar_len * 1.85, vel=0.52, cutoff=820.0, env_amt=340.0,
                                 attack=0.4, release=0.9, detune_cents=11.0, rng=rng)
            S.place_stereo(pads, p, b * bar_len, gain=0.68)

        # Cold, sparse analog chord stabs on off-beat pockets (bars 0, 2, 4, 6, 8, 10, 12, 14)
        if b % 2 == 0:
            for st, v in [(0, 0.80), (10, 0.64)]:
                sb = S.voice_dark_stab(chords[b], 1.4 * step, vel=v, cutoff=360.0, env_amt=2600.0,
                                       f_decay=0.15, q=1.8, drive=2.0, release=0.18, rng=rng)
                S.place_stereo(stabs, sb, _swing_t(b * 16 + st, step, swing), gain=0.62)

        # Crisp, heavy DMX/LinnDrum electro-punk shootout groove + steel rebar ticks
        for s_i in range(16):
            idx = b * 16 + s_i
            t = _swing_t(idx, step, swing)
            if s_i in (0, 6, 8) or (s_i == 14 and b % 2 == 1) or (s_i == 10 and b >= 8 and b % 2 == 0):
                S.place_mono(drums, kicks[idx % 4], t, gain=0.86 if s_i in (0, 8) else 0.66)
            if s_i == 4 or (s_i == 12 and b not in (7, 15)):
                S.place_mono(drums, snares_g[idx % 4], t, gain=0.86, pan=0.03)
                S.place_mono(drums, snares_i[idx % 4], t, gain=0.54, pan=-0.03)
            # Crisp 16th hats (sizzling top sheen)
            if s_i % 2 == 0:
                is_open = (s_i == 14 and b % 2 == 0)
                S.place_mono(drums, hats_o[b % 2] if is_open else hats_c[idx % 4], t,
                             gain=0.58 if s_i % 4 == 0 else 0.38, pan=0.26)
            elif s_i in (3, 7, 11, 15) and b >= 4:
                S.place_mono(drums, hats_c[idx % 4], t, gain=0.24, pan=-0.24)
            # Subtle rhythmic construction rebar clink
            if (s_i == 15 and b % 2 == 0) or (s_i == 2 and b in (2, 6, 10, 14)):
                S.place_mono(drums, rebars[(b + s_i) % 3], t, gain=0.40, pan=-0.38 if s_i == 2 else 0.38)

        if b in (7, 15):
            for st, hz, pn in [(12, 150, -0.3), (13, 122, -0.08), (14, 96, 0.16), (15, 76, 0.36)]:
                S.place_mono(drums, S.drum_tom(hz, 0.90, rng), _swing_t(b * 16 + st, step, swing), gain=0.72, pan=pn)

    # ULTRA-SPARSE hypnotic dark 3-note Filmmaker/Com Truise motif (lots of space — NOT a busy solo!)
    sparse_motif = [
        (4 * 16 + 0, 67, 2.0, 0.78, None),  # G4
        (4 * 16 + 3, 72, 1.5, 0.82, 67),    # C5
        (4 * 16 + 6, 70, 3.0, 0.74, 72),    # Bb4
        (6 * 16 + 0, 65, 2.0, 0.76, None),  # F4
        (6 * 16 + 3, 68, 1.8, 0.80, 65),    # Ab4
        (6 * 16 + 6, 67, 3.2, 0.78, 68),    # G4
        (10 * 16 + 0, 73, 2.5, 0.86, 72),   # Db5 Phrygian bite
        (10 * 16 + 4, 72, 3.5, 0.82, 73),   # C5
        (12 * 16 + 0, 67, 2.0, 0.80, None),
        (12 * 16 + 3, 72, 1.5, 0.86, 67),
        (12 * 16 + 6, 75, 3.0, 0.84, 72),   # Eb5
        (14 * 16 + 0, 74, 2.2, 0.82, 75),   # D5
        (14 * 16 + 4, 71, 3.8, 0.84, 74),   # B4
    ]
    for st, nm, d_st, v, gl in sparse_motif:
        mv = S.voice_cold_motif(nm, d_st * step, vel=v, cutoff=860.0, env_amt=2200.0,
                                f_decay=0.14, q=2.4, drive=2.0, pw=0.20, glide_from=gl,
                                release=0.20, rng=rng)
        S.place_mono(motif, mv, _swing_t(st, step, swing), gain=0.58, pan=-0.16)

    pads = S.fx_bbd_chorus(pads, rate_hz=0.48, depth_ms=4.8, mix=0.55)
    stabs = S.fx_bbd_chorus(stabs, rate_hz=0.62, depth_ms=3.8, mix=0.45)
    stabs = S.fx_cavern_reverb(stabs, rt60=1.6, mix=0.28, lp_hz=3600.0)
    motif = S.fx_tape_delay(motif, 3.0 * step, 6.0 * step, feedback=0.42, mix=0.38, lp_hz=2600.0)
    motif = S.fx_cavern_reverb(motif, rt60=2.0, mix=0.30, lp_hz=3400.0)
    drums = S.fx_cavern_reverb(drums, rt60=1.15, mix=0.18, lp_hz=3800.0)

    mix = bass * 0.96 + drums * 1.15 + stabs * 0.88 + pads * 0.72 + motif * 0.78
    return S.master_dark_tape(mix, target_rms_db=-14.0, sat=1.42, sub_boost_db=0.5, mid_scoop_db=-1.6,
                              air_boost_db=1.8, air_cut_hz=16500.0, tape_hiss_db=-55.0, rng=rng)


# =========================================================================== 3. SIEGE (slab -> hoist -> top)
# Pure Filmmaker raw industrial EBM / minimal-wave shootout: 114 BPM (BEAT-LOCKED to climb!), 16 bars (33.6842 s).

def build_siege() -> np.ndarray:
    bpm, bars = 114.0, 16
    rng = np.random.default_rng(1303)
    _, step, dur = _new_buf(bpm, bars)
    n = int(round(dur * SR))
    bar_len = 16 * step

    bass = np.zeros((n, 2), dtype=np.float64)
    drums = np.zeros((n, 2), dtype=np.float64)
    drone = np.zeros((n, 2), dtype=np.float64)
    stabs = np.zeros((n, 2), dtype=np.float64)
    motif = np.zeros((n, 2), dtype=np.float64)

    # Relentless hypnotic Filmmaker Phrygian bass roots
    roots = [36, 36, 37, 36, 36, 36, 37, 31, 32, 32, 29, 29, 37, 36, 37, 31]
    chords = [
        [48, 55, 60, 63], [48, 55, 60, 63], [49, 56, 61, 64], [48, 55, 60, 63],
        [48, 55, 60, 63], [48, 55, 60, 63], [49, 56, 61, 65], [43, 50, 56, 59],
        [44, 51, 56, 60], [44, 51, 56, 59], [41, 48, 53, 56], [41, 48, 53, 56],
        [49, 56, 61, 65], [48, 55, 60, 63], [49, 56, 61, 65], [43, 50, 56, 59],
    ]
    ebm_seq = [0, 12, 0, 0, 12, 0, 7, 0, 0, 12, 0, 1, 12, 0, 7, 10]
    ebm_vel = [1.0, 0.74, 0.80, 0.68, 0.88, 0.72, 0.90, 0.66, 1.0, 0.76, 0.82, 0.86, 0.88, 0.70, 0.92, 0.78]

    kicks = [S.drum_kick("industrial", 1.0, rng) for _ in range(4)]
    snares = [S.drum_snare("industrial", 1.0, rng) for _ in range(4)]
    claps = [S.drum_clap(1.0, rng) for _ in range(3)]
    hats_c = [S.drum_hat(False, 1.0, 1.08 + rng.uniform(-0.03, 0.03), rng) for _ in range(4)]
    hats_o = [S.drum_hat(True, 1.0, 1.08, rng) for _ in range(2)]
    rebars = [S.drum_rebar(hz, 1.0, rng) for hz in (490.0, 670.0, 820.0)]

    for b in range(bars):
        r = roots[b]
        f_open = 1.0 + 0.45 * (b / 15.0)
        # Snarling 16th-note Filmmaker EBM rolling bass (massive clean sub + raw MS-20 acid growl)
        for s_i in range(16):
            off = ebm_seq[s_i]
            bv = S.voice_ebm_bass(r + off, 0.74 * step, vel=ebm_vel[s_i],
                                  cutoff=260.0 * f_open, env_amt=2450.0 * f_open,
                                  f_decay=0.085, q=3.2, drive=2.85, pw=0.22,
                                  sub_weight=0.35, bite_weight=1.22, release=0.04, rng=rng)
            S.place_mono(bass, bv, (b * 16 + s_i) * step, gain=0.82)

        # Cold cavernous darkwave drone underneath (bars 0, 4, 8, 12)
        if b % 4 == 0:
            p = S.voice_dark_pad(chords[b], bar_len * 3.8, vel=0.52, cutoff=860.0, env_amt=380.0,
                                 attack=0.6, release=1.2, detune_cents=15.0, q=1.4, rng=rng)
            S.place_stereo(drone, p, b * bar_len, gain=0.68)

        # Menacing cold darkwave chord punch on bar 0, 2, 6, 8, 10, 12, 14
        if b in (0, 2, 6, 8, 10, 12, 14):
            sb = S.voice_dark_stab(chords[b], 2.0 * step, vel=0.86, cutoff=420.0, env_amt=2900.0,
                                   f_decay=0.16, q=2.1, drive=2.4, release=0.22, rng=rng)
            S.place_stereo(stabs, sb, b * bar_len, gain=0.65)

        # Raw Filmmaker industrial drums + construction steel clangs
        for s_i in range(16):
            idx = b * 16 + s_i
            t = idx * step
            if s_i in (0, 6, 8, 10) or (s_i == 14 and b % 2 == 1):
                S.place_mono(drums, kicks[idx % 4], t, gain=0.88 if s_i in (0, 8) else 0.68)
            if s_i == 4 or (s_i == 12 and b not in (7, 15)):
                S.place_mono(drums, snares[idx % 4], t, gain=0.96)
                S.place_mono(drums, claps[idx % 3], t + 0.004, gain=0.45, pan=0.12 if s_i == 4 else -0.12)
            # Relentless crisp 16th industrial hats
            is_open = (s_i == 14 and b % 2 == 0)
            S.place_mono(drums, hats_o[b % 2] if is_open else hats_c[idx % 4], t,
                         gain=0.58 if s_i % 4 == 0 else (0.38 if s_i % 2 == 0 else 0.24), pan=0.24 if s_i % 2 == 0 else -0.24)
            # Heavy steel girder clangs on ominous accents
            if (s_i == 14 and b % 2 == 1) or (s_i == 2 and b in (2, 6, 10, 14)):
                S.place_mono(drums, rebars[(b + s_i) % 3], t, gain=0.54, pan=-0.42 if s_i == 2 else 0.42)

        if b in (7, 15):
            for st, hz, pn in [(12, 145, -0.32), (13, 118, -0.10), (14, 92, 0.14), (15, 72, 0.36)]:
                S.place_mono(drums, S.drum_tom(hz, 0.94, rng), (b * 16 + st) * step, gain=0.76, pan=pn)

    # Ice-cold minimal 2-to-3 note Filmmaker darkwave pulse (hypnotic & menacing, NOT a busy solo!)
    cold_hits = [
        (2 * 16 + 0, 73, 2.2, 0.84, None),  # Db5
        (2 * 16 + 6, 72, 3.0, 0.78, 73),    # C5
        (6 * 16 + 0, 73, 2.2, 0.86, None),
        (6 * 16 + 6, 71, 3.5, 0.82, 73),    # B4
        (8 * 16 + 0, 75, 2.5, 0.84, None),  # Eb5
        (9 * 16 + 0, 76, 3.0, 0.86, 75),    # E5 eerie chromatic chill
        (12 * 16 + 0, 73, 2.2, 0.88, None),
        (12 * 16 + 4, 72, 2.2, 0.84, 73),
        (14 * 16 + 0, 73, 2.5, 0.88, None),
        (15 * 16 + 0, 71, 4.5, 0.88, 73),
    ]
    for st, nm, d_st, v, gl in cold_hits:
        mv = S.voice_cold_motif(nm, d_st * step, vel=v, cutoff=920.0, env_amt=2600.0,
                                f_decay=0.14, q=2.8, drive=2.5, pw=0.15, glide_from=gl,
                                release=0.22, rng=rng)
        S.place_mono(motif, mv, st * step, gain=0.58, pan=0.18)

    drone = S.fx_bbd_chorus(drone, rate_hz=0.55, depth_ms=5.2, mix=0.55)
    stabs = S.fx_cavern_reverb(stabs, rt60=1.9, mix=0.30, lp_hz=3800.0)
    motif = S.fx_tape_delay(motif, 3.0 * step, 6.0 * step, feedback=0.46, mix=0.42, lp_hz=2600.0)
    motif = S.fx_cavern_reverb(motif, rt60=2.2, mix=0.32, lp_hz=3400.0)
    drums = S.fx_cavern_reverb(drums, rt60=1.25, mix=0.20, lp_hz=4000.0)

    mix = bass * 0.98 + drums * 1.18 + drone * 0.68 + stabs * 0.85 + motif * 0.78
    return S.master_dark_tape(mix, target_rms_db=-13.5, sat=1.52, sub_boost_db=0.6, mid_scoop_db=-1.8,
                              air_boost_db=2.0, air_cut_hz=16800.0, tape_hiss_db=-54.0, rng=rng)


# =========================================================================== 4. BOSS A (Sambo 2.0 Act 1 Top Slab & Act 2 Floor 6)
# Heavy Filmmaker industrial EBM boss stomper: 124 BPM, 16 bars (30.9677 s), C Phrygian.

def build_boss_a() -> np.ndarray:
    bpm, bars = 124.0, 16
    rng = np.random.default_rng(1606)
    _, step, dur = _new_buf(bpm, bars)
    n = int(round(dur * SR))
    bar_len = 16 * step

    bass = np.zeros((n, 2), dtype=np.float64)
    drums = np.zeros((n, 2), dtype=np.float64)
    stabs = np.zeros((n, 2), dtype=np.float64)
    motif = np.zeros((n, 2), dtype=np.float64)

    roots = [36, 36, 37, 31, 36, 36, 32, 31, 29, 29, 37, 36, 32, 37, 31, 31]
    chords = [
        [48, 55, 60, 63], [48, 55, 60, 63], [49, 56, 61, 65], [43, 50, 56, 59],
        [48, 55, 60, 63], [48, 55, 60, 63], [44, 51, 56, 60], [43, 50, 56, 59],
        [41, 48, 53, 56], [41, 48, 53, 56], [49, 56, 61, 65], [48, 55, 60, 63],
        [44, 51, 56, 60], [49, 56, 61, 65], [43, 50, 55, 59], [43, 50, 56, 59],
    ]
    ebm_pat = [0, 0, 12, 0, 12, 0, 7, 0, 0, 12, 0, 1, 7, 0, 10, 12]
    ebm_vel = [1.0, 0.70, 0.90, 0.72, 0.90, 0.70, 0.94, 0.68, 1.0, 0.88, 0.74, 0.86, 0.92, 0.70, 0.90, 0.84]

    kicks = [S.drum_kick("industrial", 1.0, rng) for _ in range(4)]
    snares = [S.drum_snare("industrial", 1.0, rng) for _ in range(4)]
    claps = [S.drum_clap(1.0, rng) for _ in range(3)]
    hats_c = [S.drum_hat(False, 1.0, 1.10 + rng.uniform(-0.03, 0.03), rng) for _ in range(4)]
    hats_o = [S.drum_hat(True, 1.0, 1.10, rng) for _ in range(2)]
    rebars = [S.drum_rebar(hz, 1.0, rng) for hz in (440.0, 610.0, 780.0)]

    for b in range(bars):
        r = roots[b]
        # Colossal sub-heavy distorted EBM boss bassline
        for s_i in range(16):
            bv = S.voice_ebm_bass(r + ebm_pat[s_i], 0.72 * step, vel=ebm_vel[s_i],
                                  cutoff=290.0 + (75.0 if b >= 8 else 0.0), env_amt=2700.0,
                                  f_decay=0.08, q=3.3, drive=3.0, pw=0.22,
                                  sub_weight=0.36, bite_weight=1.28, release=0.038, rng=rng)
            S.place_mono(bass, bv, (b * 16 + s_i) * step, gain=0.84)

        # Heavy menacing industrial dark-synth chord punches (sparse & massive!)
        stab_hits = [(0, 0.96), (10, 0.78)] if b % 2 == 0 else [(6, 0.80)]
        for st, v in stab_hits:
            sb = S.voice_dark_stab(chords[b], 1.6 * step, vel=v, cutoff=460.0, env_amt=3100.0,
                                   f_decay=0.15, q=2.1, drive=2.5, release=0.18, rng=rng)
            S.place_stereo(stabs, sb, (b * 16 + st) * step, gain=0.72)

        # Thunderous industrial boss drums
        for s_i in range(16):
            idx = b * 16 + s_i
            t = idx * step
            if s_i in (0, 6, 8, 10) or (s_i == 14 and b % 2 == 1) or (s_i == 3 and b % 4 == 2):
                S.place_mono(drums, kicks[idx % 4], t, gain=0.90 if s_i in (0, 8) else 0.70)
            if s_i == 4 or (s_i == 12 and b not in (7, 15)):
                S.place_mono(drums, snares[idx % 4], t, gain=0.98)
                S.place_mono(drums, claps[idx % 3], t + 0.003, gain=0.48, pan=-0.10 if s_i == 4 else 0.10)
            is_open = (s_i in (6, 14) and b % 2 == 1)
            S.place_mono(drums, hats_o[b % 2] if is_open else hats_c[idx % 4], t,
                         gain=0.60 if s_i % 4 == 0 else (0.40 if s_i % 2 == 0 else 0.26), pan=-0.24 if s_i % 2 == 0 else 0.24)
            if (s_i == 0 and b in (0, 4, 8, 12)) or (s_i == 14 and b % 4 == 1):
                S.place_mono(drums, rebars[(b + s_i) % 3], t, gain=0.58, pan=0.38)

        if b in (7, 15):
            for st, hz, pn in [(11, 175, -0.4), (12, 146, -0.18), (13, 120, 0.04), (14, 96, 0.24), (15, 74, 0.44)]:
                S.place_mono(drums, S.drum_tom(hz, 0.96, rng), (b * 16 + st) * step, gain=0.80, pan=pn)

    # Raw, minimal, sinister Filmmaker Phrygian boss hook (spaced out, hypnotic — NOT arcade!)
    boss_hits = [
        (0 * 16 + 0, 72, 2.0, 0.88, None),
        (0 * 16 + 3, 73, 2.2, 0.90, 72),   # Db5 snarl
        (0 * 16 + 8, 72, 2.5, 0.84, 73),
        (2 * 16 + 0, 73, 2.5, 0.92, None),
        (2 * 16 + 6, 77, 2.5, 0.88, 73),   # F5
        (3 * 16 + 0, 71, 4.0, 0.90, 77),   # B4
        (8 * 16 + 0, 77, 2.5, 0.90, None),
        (8 * 16 + 6, 80, 2.5, 0.92, 77),   # Ab5
        (10 * 16 + 0, 73, 3.0, 0.92, 80),
        (11 * 16 + 0, 72, 3.5, 0.88, 73),
        (13 * 16 + 0, 73, 2.5, 0.92, None),
        (14 * 16 + 0, 74, 2.5, 0.90, 73),
        (15 * 16 + 0, 71, 4.5, 0.94, 74),
    ]
    for st, nm, d_st, v, gl in boss_hits:
        mv = S.voice_cold_motif(nm, d_st * step, vel=v, cutoff=980.0, env_amt=2850.0,
                                f_decay=0.14, q=2.8, drive=2.6, pw=0.16, glide_from=gl,
                                release=0.18, rng=rng)
        S.place_mono(motif, mv, st * step, gain=0.60, pan=-0.12)

    stabs = S.fx_bbd_chorus(stabs, rate_hz=0.7, depth_ms=3.6, mix=0.42)
    stabs = S.fx_cavern_reverb(stabs, rt60=1.5, mix=0.25, lp_hz=3800.0)
    motif = S.fx_tape_delay(motif, 3.0 * step, 2.0 * step, feedback=0.40, mix=0.34, lp_hz=2800.0)
    motif = S.fx_cavern_reverb(motif, rt60=1.8, mix=0.26, lp_hz=3400.0)
    drums = S.fx_cavern_reverb(drums, rt60=1.2, mix=0.19, lp_hz=4200.0)

    mix = bass * 1.00 + drums * 1.20 + stabs * 0.88 + motif * 0.78
    return S.master_dark_tape(mix, target_rms_db=-13.0, sat=1.58, sub_boost_db=0.6, mid_scoop_db=-1.8,
                              air_boost_db=2.2, air_cut_hz=17000.0, tape_hiss_db=-54.0, rng=rng)


# =========================================================================== 5. BOSS B (Act 3 Bare Core Overdrive)
# Peak Filmmaker industrial synth-punk overdrive: 124 BPM (BEAT-LOCKED to boss_a!), 16 bars (30.9677 s).

def build_boss_b() -> np.ndarray:
    bpm, bars = 124.0, 16
    rng = np.random.default_rng(1707)
    _, step, dur = _new_buf(bpm, bars)
    n = int(round(dur * SR))

    bass = np.zeros((n, 2), dtype=np.float64)
    drums = np.zeros((n, 2), dtype=np.float64)
    stabs = np.zeros((n, 2), dtype=np.float64)
    acid = np.zeros((n, 2), dtype=np.float64)

    # Identical harmonic skeleton to boss_a so beat-locked transition on `jetfail` is seamless!
    roots = [36, 36, 37, 31, 36, 36, 32, 31, 29, 29, 37, 36, 32, 37, 31, 31]
    chords = [
        [48, 55, 60, 63], [48, 55, 60, 63], [49, 56, 61, 65], [43, 50, 56, 59],
        [48, 55, 60, 63], [48, 55, 60, 63], [44, 51, 56, 60], [43, 50, 56, 59],
        [41, 48, 53, 56], [41, 48, 53, 56], [49, 56, 61, 65], [48, 55, 60, 63],
        [44, 51, 56, 60], [49, 56, 61, 65], [43, 50, 55, 59], [43, 50, 56, 59],
    ]
    ebm_pat = [0, 12, 0, 12, 0, 7, 12, 0, 0, 12, 1, 12, 7, 10, 12, 7]

    kicks = [S.drum_kick("industrial", 1.0, rng) for _ in range(4)]
    snares = [S.drum_snare("industrial", 1.0, rng) for _ in range(4)]
    claps = [S.drum_clap(1.0, rng) for _ in range(3)]
    hats_c = [S.drum_hat(False, 1.0, 1.14 + rng.uniform(-0.03, 0.03), rng) for _ in range(4)]
    hats_o = [S.drum_hat(True, 1.0, 1.14, rng) for _ in range(2)]
    rebars = [S.drum_rebar(hz, 1.0, rng) for hz in (480.0, 660.0, 860.0)]

    for b in range(bars):
        r = roots[b]
        sweep = 0.5 - 0.5 * math.cos(2.0 * math.pi * b / 8.0)
        # Double-octave snarling overdriven EBM bass
        for s_i in range(16):
            bv = S.voice_ebm_bass(r + ebm_pat[s_i], 0.70 * step, vel=1.0 if s_i % 4 == 0 else 0.86,
                                  cutoff=350.0 + 200.0 * sweep, env_amt=3100.0,
                                  f_decay=0.075, q=3.6, drive=3.5, pw=0.20,
                                  sub_weight=0.36, bite_weight=1.32, release=0.035, rng=rng)
            S.place_mono(bass, bv, (b * 16 + s_i) * step, gain=0.84)

        # Urgent staccato industrial stabs
        for st in (0, 6, 10, 14):
            sb = S.voice_dark_stab(chords[b], 1.1 * step, vel=0.96 if st in (0, 10) else 0.76,
                                   cutoff=520.0 + 240.0 * sweep, env_amt=3300.0,
                                   f_decay=0.12, q=2.3, drive=2.8, release=0.14, rng=rng)
            S.place_stereo(stabs, sb, (b * 16 + st) * step, gain=0.66)

        # Hypnotic resonant acid/industrial pulse (cold, raw, NOT a cheesy melody!)
        acid_seq = [0, 12, 1, 12, 0, 7, 13, 12]
        for k, off in enumerate(acid_seq):
            av = S.voice_cold_motif(r + 24 + off, 0.85 * step, vel=0.82 if k % 2 == 0 else 0.62,
                                    cutoff=700.0 + 950.0 * sweep, env_amt=3200.0,
                                    f_decay=0.07, q=3.5, drive=2.9, pw=0.14, release=0.09, rng=rng)
            S.place_mono(acid, av, (b * 16 + k * 2) * step, gain=0.52, pan=-0.38 if (k % 2 == 0) else 0.38)

        # Peak industrial drums + relentless metallic clangs
        for s_i in range(16):
            idx = b * 16 + s_i
            t = idx * step
            if s_i in (0, 3, 6, 8, 10, 14):
                S.place_mono(drums, kicks[idx % 4], t, gain=0.90 if s_i in (0, 8) else 0.72)
            if s_i in (4, 12) or (s_i == 15 and b % 2 == 0 and b not in (7, 15)):
                S.place_mono(drums, snares[idx % 4], t, gain=1.00 if s_i in (4, 12) else 0.76)
                S.place_mono(drums, claps[idx % 3], t + 0.003, gain=0.50)
            is_open = s_i in (6, 14)
            S.place_mono(drums, hats_o[b % 2] if is_open else hats_c[idx % 4], t,
                         gain=0.62 if s_i % 2 == 0 else 0.34, pan=0.26 if s_i % 2 == 0 else -0.26)
            if (s_i in (2, 10) and b % 2 == 1) or (s_i == 0 and b % 4 == 0):
                S.place_mono(drums, rebars[(b + s_i) % 3], t, gain=0.60, pan=-0.38 if s_i == 2 else 0.38)

        if b in (3, 7, 11, 15):
            for st, hz, pn in [(12, 185, -0.36), (13, 148, -0.10), (14, 112, 0.18), (15, 76, 0.42)]:
                S.place_mono(drums, S.drum_tom(hz, 0.98, rng), (b * 16 + st) * step, gain=0.84, pan=pn)

    stabs = S.fx_bbd_chorus(stabs, rate_hz=0.8, depth_ms=3.4, mix=0.40)
    acid = S.fx_tape_delay(acid, 2.0 * step, 3.0 * step, feedback=0.40, mix=0.34, lp_hz=3000.0)
    drums = S.fx_cavern_reverb(drums, rt60=1.25, mix=0.20, lp_hz=4200.0)

    mix = bass * 1.00 + drums * 1.22 + stabs * 0.84 + acid * 0.76
    return S.master_dark_tape(mix, target_rms_db=-12.8, sat=1.68, sub_boost_db=0.6, mid_scoop_db=-1.8,
                              air_boost_db=2.4, air_cut_hz=17200.0, tape_hiss_db=-52.0, rng=rng)


# =========================================================================== 6. OFF AIR (end — ONLY during Prog's walk-off!)
# Dark, hazy, warm Com Truise midnight cool-down: 86 BPM, 12 bars (33.4884 s), C minor9.
# No drums, no busy melody — pure glowing skyline exit as Prog walks away into the fade-to-black.

def build_off_air() -> np.ndarray:
    bpm, bars = 86.0, 12
    rng = np.random.default_rng(1808)
    _, step, dur = _new_buf(bpm, bars)
    n = int(round(dur * SR))
    bar_len = 16 * step

    pads = np.zeros((n, 2), dtype=np.float64)
    bass = np.zeros((n, 2), dtype=np.float64)

    chords = [
        [48, 55, 58, 62, 63],  # Cm9
        [48, 55, 58, 62, 63],
        [44, 51, 55, 58, 60],  # Abmaj7 (soft midnight warmth)
        [44, 51, 55, 58, 60],
        [41, 48, 51, 55, 58],  # Fm9
        [43, 50, 55, 58, 62],  # Gm7/sus
        [48, 55, 58, 62, 63],  # Cm9
        [48, 55, 58, 62, 63],
        [44, 51, 55, 58, 62],  # Ab
        [41, 48, 51, 55, 58],  # Fm9
        [48, 55, 58, 62, 63],  # Cm9
        [48, 55, 58, 62, 63],
    ]
    roots = [36, 36, 32, 32, 29, 31, 36, 36, 32, 29, 36, 36]

    for b in range(bars):
        p = S.voice_dark_pad(chords[b], bar_len * 0.98, vel=0.78, cutoff=920.0 + 160.0 * math.sin(b * 0.5),
                             env_amt=480.0, attack=0.55, release=1.5, detune_cents=11.0, q=1.05, rng=rng)
        S.place_stereo(pads, p, b * bar_len, gain=1.05)
        bv = S.voice_ebm_bass(roots[b], bar_len * 0.90, vel=0.74, cutoff=185.0, env_amt=360.0,
                              f_decay=0.50, q=1.5, drive=1.25, sub_weight=0.38, bite_weight=0.68,
                              release=0.55, rng=rng)
        S.place_mono(bass, bv, b * bar_len, gain=0.72)

    pads = S.fx_bbd_chorus(pads, rate_hz=0.40, depth_ms=5.2, mix=0.60)
    pads = S.fx_tape_wow(pads, depth_ms=1.25, rate_hz=0.30)
    pads = S.fx_cavern_reverb(pads, rt60=3.0, mix=0.38, lp_hz=3000.0)

    mix = bass * 0.72 + pads * 1.12
    return S.master_dark_tape(mix, target_rms_db=-16.5, sat=1.18, sub_boost_db=0.5, mid_scoop_db=-1.5,
                              air_boost_db=1.0, air_cut_hz=13500.0, tape_hiss_db=-52.0, rng=rng)


# =========================================================================== build + encode

TRACKS = {
    "quay": build_quay,
    "climb": build_climb,
    "siege": build_siege,
    "boss_a": build_boss_a,
    "boss_b": build_boss_b,
    "off_air": build_off_air,
}


def encode_ogg_batch(pairs: list[tuple[str, str]]) -> None:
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
    # Quick spectral sanity check right in the render log!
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
    want = sys.argv[1:] if len(sys.argv) > 1 else list(TRACKS.keys())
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
    encode_ogg_batch(pairs)
    for _, ogg_p in pairs:
        sz = os.path.getsize(ogg_p) / 1024.0
        print(f"[done]   {os.path.relpath(ogg_p, PROJECT)} ({sz:.1f} KB)", flush=True)


if __name__ == "__main__":
    main()
