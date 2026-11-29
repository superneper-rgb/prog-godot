"""Dark analog synth, industrial/vintage drum machine & tape-mastering DSP engine for Pervert Palace.
Tuned specifically for PROG's dark nocturnal industrial atmosphere (heavy sub-bass weight,
carved-out breathing midrange for gunfire/dialogue, crisp metallic/tape grit) inspired by
Filmmaker (raw minimal-wave / EBM / industrial darkwave) and dark nocturnal Com Truise
(heavy rubbery analog bass, punchy DMX/Linn drums, moody BBD-chorus dark pads).
"""
import math
import numpy as np
from scipy.signal import butter, sosfilt, lfilter

SR = 44100


# --------------------------------------------------------------------------- pitch / timing

def mtof(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def bar_sec(bpm: float) -> float:
    return 240.0 / bpm


def step_sec(bpm: float) -> float:
    return 15.0 / bpm


# --------------------------------------------------------------------------- PolyBLEP oscillators

def _polyblep(t: np.ndarray, dt: np.ndarray) -> np.ndarray:
    out = np.zeros_like(t)
    m1 = t < dt
    if np.any(m1):
        x = t[m1] / dt[m1]
        out[m1] = x + x - x * x - 1.0
    m2 = t > (1.0 - dt)
    if np.any(m2):
        x = (t[m2] - 1.0) / dt[m2]
        out[m2] = x * x + x + x + 1.0
    return out


def osc_saw(freq, n: int, phase0: float = 0.0) -> np.ndarray:
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,))
    dt = np.clip(f / SR, 1e-6, 0.45)
    ph = (phase0 + np.cumsum(dt)) % 1.0
    return (2.0 * ph - 1.0) - _polyblep(ph, dt)


def osc_pulse(freq, n: int, pw=0.5, phase0: float = 0.0) -> np.ndarray:
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,))
    p = np.clip(np.broadcast_to(np.asarray(pw, dtype=np.float64), (n,)), 0.06, 0.94)
    dt = np.clip(f / SR, 1e-6, 0.45)
    ph = (phase0 + np.cumsum(dt)) % 1.0
    y = np.where(ph < p, 1.0, -1.0)
    y += _polyblep(ph, dt)
    y -= _polyblep((ph - p) % 1.0, dt)
    return y


def osc_tri(freq, n: int, phase0: float = 0.0) -> np.ndarray:
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,))
    dt = np.clip(f / SR, 1e-6, 0.45)
    ph = (phase0 + np.cumsum(dt)) % 1.0
    return 1.0 - 4.0 * np.abs(ph - 0.5)


def osc_sine(freq, n: int, phase0: float = 0.0) -> np.ndarray:
    f = np.broadcast_to(np.asarray(freq, dtype=np.float64), (n,))
    ph = phase0 + np.cumsum(f / SR)
    return np.sin(2.0 * np.pi * ph)


def smooth_drift(n: int, rate_hz: float, amount: float, rng: np.random.Generator) -> np.ndarray:
    k = max(4, int(n / SR * rate_hz) + 4)
    pts = rng.standard_normal(k)
    pts[-1] = pts[0]
    x = np.linspace(0.0, k - 1.0, n, endpoint=False)
    i = x.astype(np.int64)
    f = x - i
    f = f * f * (3.0 - 2.0 * f)
    return (pts[i] * (1.0 - f) + pts[(i + 1) % k] * f) * amount


# --------------------------------------------------------------------------- filters & EQ

def lp_static(x: np.ndarray, fc: float, order: int = 2) -> np.ndarray:
    fc = float(np.clip(fc, 25.0, SR * 0.47))
    sos = butter(order, fc / (SR * 0.5), btype="lowpass", output="sos")
    return sosfilt(sos, x, axis=0)


def hp_static(x: np.ndarray, fc: float, order: int = 2) -> np.ndarray:
    fc = float(np.clip(fc, 15.0, SR * 0.47))
    sos = butter(order, fc / (SR * 0.5), btype="highpass", output="sos")
    return sosfilt(sos, x, axis=0)


def bp_static(x: np.ndarray, lo: float, hi: float, order: int = 2) -> np.ndarray:
    lo = float(np.clip(lo, 20.0, SR * 0.44))
    hi = float(np.clip(hi, lo + 20.0, SR * 0.47))
    sos = butter(order, [lo / (SR * 0.5), hi / (SR * 0.5)], btype="bandpass", output="sos")
    return sosfilt(sos, x, axis=0)


def shelf_low(x: np.ndarray, fc: float, gain_db: float) -> np.ndarray:
    A = 10.0 ** (gain_db / 40.0)
    w0 = 2.0 * np.pi * fc / SR
    cw = np.cos(w0)
    sw = np.sin(w0)
    alpha = sw / 2.0 * np.sqrt(2.0)
    t = 2.0 * np.sqrt(A) * alpha
    b0 = A * ((A + 1) - (A - 1) * cw + t)
    b1 = 2 * A * ((A - 1) - (A + 1) * cw)
    b2 = A * ((A + 1) - (A - 1) * cw - t)
    a0 = (A + 1) + (A - 1) * cw + t
    a1 = -2 * ((A - 1) + (A + 1) * cw)
    a2 = (A + 1) + (A - 1) * cw - t
    return lfilter([b0 / a0, b1 / a0, b2 / a0], [1.0, a1 / a0, a2 / a0], x, axis=0)


def shelf_high(x: np.ndarray, fc: float, gain_db: float) -> np.ndarray:
    A = 10.0 ** (gain_db / 40.0)
    w0 = 2.0 * np.pi * fc / SR
    cw = np.cos(w0)
    sw = np.sin(w0)
    alpha = sw / 2.0 * np.sqrt(2.0)
    t = 2.0 * np.sqrt(A) * alpha
    b0 = A * ((A + 1) + (A - 1) * cw + t)
    b1 = -2 * A * ((A - 1) + (A + 1) * cw)
    b2 = A * ((A + 1) + (A - 1) * cw - t)
    a0 = (A + 1) - (A - 1) * cw + t
    a1 = 2 * ((A - 1) - (A + 1) * cw)
    a2 = (A + 1) - (A - 1) * cw - t
    return lfilter([b0 / a0, b1 / a0, b2 / a0], [1.0, a1 / a0, a2 / a0], x, axis=0)


def peak_eq(x: np.ndarray, fc: float, gain_db: float, q: float = 1.0) -> np.ndarray:
    A = 10.0 ** (gain_db / 40.0)
    w0 = 2.0 * np.pi * fc / SR
    cw = np.cos(w0)
    al = np.sin(w0) / (2.0 * q)
    b = [1.0 + al * A, -2.0 * cw, 1.0 - al * A]
    a = [1.0 + al / A, -2.0 * cw, 1.0 - al / A]
    return lfilter([v / a[0] for v in b], [v / a[0] for v in a], x, axis=0)


def analog_lp(x: np.ndarray, cutoff_arr, q: float = 1.4, drive: float = 1.0, poles: int = 4, block: int = 128) -> np.ndarray:
    n = len(x)
    sig = np.tanh(x * drive) / np.tanh(drive) if drive != 1.0 else x
    fc = np.clip(np.broadcast_to(np.asarray(cutoff_arr, dtype=np.float64), (n,)), 35.0, SR * 0.45)
    q1 = max(0.55, q * (0.72 if poles == 4 else 1.0))
    q2 = max(0.55, q * 0.95)
    out = np.empty(n, dtype=np.float64)
    zi1 = np.zeros(2, dtype=np.float64)
    zi2 = np.zeros(2, dtype=np.float64)
    two_pi_sr = 2.0 * np.pi / SR

    for i0 in range(0, n, block):
        i1 = min(n, i0 + block)
        f = float(fc[(i0 + i1) >> 1])
        w0 = two_pi_sr * f
        cw = math.cos(w0)
        sw = math.sin(w0)
        al1 = sw / (2.0 * q1)
        a0 = 1.0 + al1
        b1 = (1.0 - cw) / a0
        b0 = b1 * 0.5
        a1 = (-2.0 * cw) / a0
        a2 = (1.0 - al1) / a0
        y, zi1 = lfilter((b0, b1, b0), (1.0, a1, a2), sig[i0:i1], zi=zi1)
        if poles == 4:
            if drive > 1.25:
                y = np.tanh(y * 1.18) * 0.90
            al2 = sw / (2.0 * q2)
            a0 = 1.0 + al2
            b1 = (1.0 - cw) / a0
            b0 = b1 * 0.5
            a1 = (-2.0 * cw) / a0
            a2 = (1.0 - al2) / a0
            y, zi2 = lfilter((b0, b1, b0), (1.0, a1, a2), y, zi=zi2)
        out[i0:i1] = y
    return out


# --------------------------------------------------------------------------- envelopes

def adsr(n: int, gate_n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    env = np.zeros(n, dtype=np.float64)
    na = max(1, int(a * SR))
    nd = max(1, int(d * SR))
    nr = max(1, int(r * SR))
    gate_n = min(n, max(1, gate_n))

    a_end = min(na, gate_n)
    env[:a_end] = np.linspace(0.0, 1.0, a_end, endpoint=False)
    if gate_n > a_end:
        d_end = min(gate_n, a_end + nd)
        m = d_end - a_end
        t_d = np.arange(m, dtype=np.float64) / max(1, nd)
        env[a_end:d_end] = s + (1.0 - s) * np.exp(-4.5 * t_d)
        if gate_n > d_end:
            env[d_end:gate_n] = s
    if n > gate_n:
        start_v = env[gate_n - 1]
        m = min(n - gate_n, nr)
        t_r = np.arange(m, dtype=np.float64) / max(1, nr)
        env[gate_n:gate_n + m] = start_v * np.exp(-5.0 * t_r)
    return env


def exp_decay(n: int, tau: float, attack: float = 0.002) -> np.ndarray:
    t = np.arange(n, dtype=np.float64) / SR
    e = np.exp(-t / max(tau, 1e-4))
    na = max(1, int(attack * SR))
    if na < n:
        e[:na] *= np.linspace(0.0, 1.0, na)
    return e


# --------------------------------------------------------------------------- dark analog synth voices (split-sub & mid-scooped!)

def voice_ebm_bass(midi: float, dur: float, vel: float = 1.0, cutoff: float = 240.0,
                   env_amt: float = 2100.0, f_decay: float = 0.095, q: float = 2.8,
                   drive: float = 2.4, pw: float = 0.28, sub_weight: float = 0.36,
                   bite_weight: float = 1.05, glide_from: float | None = None,
                   glide_t: float = 0.035, release: float = 0.055,
                   rng: np.random.Generator | None = None) -> np.ndarray:
    """Split-band analog EBM / dark-funk bass:
      - Clean, chest-thumping fundamental sub-sine (<110 Hz) so low-end hits HUGE with zero mud
      - Separate gritty overdriven SH-101/MS-20 saw+pulse bite high-passed above 95 Hz & gently sculpted around 420 Hz
    """
    rng = rng or np.random.default_rng(1)
    gate_n = max(16, int(dur * SR))
    n = gate_n + int((release + 0.04) * SR)
    f_tgt = mtof(midi)
    if glide_from is not None:
        f0 = mtof(glide_from)
        t = np.arange(n, dtype=np.float64) / SR
        freq = f_tgt + (f0 - f_tgt) * np.exp(-t / max(glide_t, 0.005))
    else:
        freq = f_tgt * (1.0 + rng.uniform(-0.0006, 0.0006))

    # 1. Clean heavy sub fundamental (keep fundamental in 32-85 Hz chest range)
    sub_f = freq * (0.5 if f_tgt > 85.0 else 1.0)
    sub_osc = osc_sine(sub_f, n, 0.0) + 0.16 * osc_tri(sub_f, n, 0.0)
    sub_env = adsr(n, gate_n, a=0.002, d=0.07, s=0.85, r=release)
    sub_sig = sub_osc * sub_env * sub_weight

    # 2. Gritty resonant analog top/growl layer
    p0 = rng.uniform(0.0, 1.0)
    saw = osc_saw(freq, n, p0)
    pls = osc_pulse(freq * 1.003, n, pw=pw, phase0=(p0 + 0.31) % 1.0)
    oct_saw = osc_saw(freq * 2.0, n, (p0 + 0.17) % 1.0) * 0.32
    raw_top = 0.55 * saw + 0.45 * pls + oct_saw
    f_env = adsr(n, gate_n, a=0.0015, d=f_decay, s=0.10, r=release * 0.7)
    fc = cutoff + env_amt * (0.45 + 0.55 * vel) * f_env
    bite = analog_lp(raw_top, fc, q=q, drive=drive, poles=4)
    bite = hp_static(bite, 95.0, 2)
    bite = peak_eq(bite, 420.0, -2.0, q=0.9)
    a_env = adsr(n, gate_n, a=0.0015, d=0.08, s=0.78, r=release)
    return (sub_sig + bite * a_env * bite_weight) * vel


def voice_dark_pad(midis: list[float], dur: float, vel: float = 1.0, cutoff: float = 820.0,
                   env_amt: float = 420.0, attack: float = 0.45, release: float = 1.2,
                   detune_cents: float = 12.0, pwm_rate: float = 0.38, q: float = 1.15,
                   rng: np.random.Generator | None = None) -> np.ndarray:
    """Cold, cavernous dark Juno-60 / Solina nocturnal pad (mid-scooped, wide stereo, no cheese)."""
    rng = rng or np.random.default_rng(2)
    gate_n = max(64, int(dur * SR))
    n = gate_n + int((release + 0.12) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    mix_l = np.zeros(n, dtype=np.float64)
    mix_r = np.zeros(n, dtype=np.float64)
    scale = 1.0 / max(1.0, math.sqrt(len(midis)))

    for idx, m in enumerate(midis):
        base_f = mtof(m)
        drift = smooth_drift(n, 0.45, 0.0035, rng)
        dt_ratio = 2.0 ** (detune_cents / 1200.0)
        pw = 0.5 + 0.26 * np.sin(2.0 * np.pi * pwm_rate * t + idx * 1.4)
        o1 = osc_saw(base_f * (1.0 + drift) * dt_ratio, n, rng.uniform(0, 1))
        o2 = osc_pulse(base_f * (1.0 - drift * 0.7) / dt_ratio, n, pw=pw, phase0=rng.uniform(0, 1))
        pan = -0.7 + 1.4 * (idx / max(1, len(midis) - 1)) if len(midis) > 1 else 0.0
        v = (0.5 * o1 + 0.5 * o2) * scale
        mix_l += v * math.cos((pan + 1.0) * math.pi * 0.25)
        mix_r += v * math.sin((pan + 1.0) * math.pi * 0.25)

    f_env = adsr(n, gate_n, a=attack * 1.2, d=max(0.4, dur * 0.5), s=0.42, r=release)
    fc = cutoff + env_amt * f_env
    out_l = analog_lp(mix_l, fc, q=q, drive=1.18, poles=4)
    out_r = analog_lp(mix_r, fc * 1.05, q=q, drive=1.18, poles=4)
    out = np.column_stack((out_l, out_r))
    out = hp_static(out, 140.0, 2)
    out = peak_eq(out, 480.0, -2.5, q=0.8)
    a_env = adsr(n, gate_n, a=attack, d=0.25, s=0.82, r=release)[:, None]
    return out * a_env * vel


def voice_dark_stab(midis: list[float], dur: float, vel: float = 1.0, cutoff: float = 360.0,
                    env_amt: float = 2800.0, f_decay: float = 0.16, q: float = 1.9,
                    drive: float = 2.0, release: float = 0.20,
                    rng: np.random.Generator | None = None) -> np.ndarray:
    """Cold, menacing analog chord stab (Filmmaker / dark Com Truise — crisp & carved, never cheesy)."""
    rng = rng or np.random.default_rng(3)
    gate_n = max(32, int(dur * SR))
    n = gate_n + int((release + 0.05) * SR)
    mix_l = np.zeros(n, dtype=np.float64)
    mix_r = np.zeros(n, dtype=np.float64)
    scale = 1.0 / max(1.0, math.sqrt(len(midis)))
    dt = 2.0 ** (13.0 / 1200.0)
    for idx, m in enumerate(midis):
        f = mtof(m)
        v = (0.55 * osc_saw(f * dt, n, rng.uniform(0, 1)) + 0.45 * osc_pulse(f / dt, n, pw=0.24, phase0=rng.uniform(0, 1))) * scale
        pan = -0.6 + 1.2 * (idx / max(1, len(midis) - 1)) if len(midis) > 1 else 0.0
        mix_l += v * math.cos((pan + 1.0) * math.pi * 0.25)
        mix_r += v * math.sin((pan + 1.0) * math.pi * 0.25)
    f_env = exp_decay(n, f_decay, attack=0.004)
    fc = cutoff + env_amt * f_env
    out = np.column_stack((
        analog_lp(mix_l, fc, q=q, drive=drive, poles=4),
        analog_lp(mix_r, fc * 1.04, q=q, drive=drive, poles=4),
    ))
    out = hp_static(out, 190.0, 2)
    out = peak_eq(out, 550.0, -2.2, q=0.9)
    a_env = adsr(n, gate_n, a=0.004, d=f_decay * 1.3, s=0.25, r=release)[:, None]
    return out * a_env * vel


def voice_cold_motif(midi: float, dur: float, vel: float = 1.0, cutoff: float = 900.0,
                     env_amt: float = 2200.0, f_decay: float = 0.14, q: float = 2.6,
                     drive: float = 2.2, pw: float = 0.16, glide_from: float | None = None,
                     release: float = 0.18, rng: np.random.Generator | None = None) -> np.ndarray:
    """Ice-cold, minimal, biting analog synth motif (Filmmaker darkwave / raw electro-punk;
    short, eerie, high-passed so it floats over gunfire without ever sounding like an arcade lead)."""
    rng = rng or np.random.default_rng(4)
    gate_n = max(24, int(dur * SR))
    n = gate_n + int((release + 0.05) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f_tgt = mtof(midi)
    if glide_from is not None:
        freq = f_tgt + (mtof(glide_from) - f_tgt) * np.exp(-t / 0.035)
    else:
        freq = np.full(n, f_tgt, dtype=np.float64)
    vib = 2.0 ** ((12.0 / 1200.0) * np.clip((t - 0.12) / 0.18, 0.0, 1.0) * np.sin(2.0 * np.pi * 5.6 * t))
    f = freq * vib
    dt = 2.0 ** (14.0 / 1200.0)
    raw = 0.65 * osc_pulse(f * dt, n, pw=pw, phase0=rng.uniform(0, 1)) + 0.45 * osc_saw(f / dt, n, rng.uniform(0, 1))
    f_env = exp_decay(n, f_decay, attack=0.003)
    y = analog_lp(raw, cutoff + env_amt * f_env, q=q, drive=drive, poles=4)
    y = hp_static(y, 260.0, 2)
    a_env = adsr(n, gate_n, a=0.003, d=0.10, s=0.62, r=release)
    return y * a_env * vel


# --------------------------------------------------------------------------- heavy industrial / DMX / construction drum kit

def _crush12(x: np.ndarray, factor: int = 1) -> np.ndarray:
    y = np.repeat(x[::factor], factor)[:len(x)] if factor > 1 else x
    return np.round(y * 2048.0) / 2048.0


def drum_kick(style: str = "dmx", vel: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Deep, chest-thumping analog/industrial kick (50-65% sub weight, tight punch, zero boxy mud)."""
    rng = rng or np.random.default_rng(10)
    dur = 0.36
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    if style == "industrial":
        f = 42.0 + 130.0 * np.exp(-t / 0.019)
        sub = np.sin(2.0 * np.pi * np.cumsum(f / SR)) * np.exp(-t / 0.155)
        punch = bp_static(rng.standard_normal(n), 1400.0, 5200.0, 2) * np.exp(-t / 0.007) * 0.42
        y = np.tanh(sub * 1.45) * 0.92 + punch
        y = peak_eq(y, 280.0, -5.0, q=1.0)
    else:  # heavy Com Truise DMX / Linn punch
        f = 45.0 + 115.0 * np.exp(-t / 0.021)
        sub = np.sin(2.0 * np.pi * np.cumsum(f / SR)) * np.exp(-t / 0.145)
        punch = bp_static(rng.standard_normal(n), 1200.0, 4800.0, 2) * np.exp(-t / 0.006) * 0.28
        y = np.tanh(sub * 1.28) * 0.94 + punch
        y = peak_eq(y, 260.0, -4.5, q=1.0)
    na = int(0.0012 * SR)
    y[:na] *= np.linspace(0.0, 1.0, na)
    return y * vel


def drum_snare(style: str = "industrial", vel: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Hard-cracking vintage DMX/Linn/industrial snare: crisp bright snap + dark room/gated tail (never dull)."""
    rng = rng or np.random.default_rng(11)
    dur = 0.40
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f_body = (182.0 if style == "industrial" else 198.0) + 75.0 * np.exp(-t / 0.012)
    body = np.sin(2.0 * np.pi * np.cumsum(f_body / SR)) * np.exp(-t / 0.048)
    nz = rng.standard_normal(n)
    crack = bp_static(nz, 1800.0, 9500.0, 2) * np.exp(-t / 0.085) * 1.15
    sizzle = hp_static(nz, 6500.0, 2) * np.exp(-t / 0.065) * 0.55
    if style == "gated":
        gate_env = np.where(t < 0.19, np.exp(-t / 0.30), np.exp(-(t - 0.19) / 0.022) * math.exp(-0.19 / 0.30))
        tail = bp_static(rng.standard_normal(n), 900.0, 6200.0, 2) * gate_env * 0.48
        y = 0.62 * body + crack + sizzle + tail
    else:  # raw Filmmaker industrial slam
        metal = (np.sin(2 * np.pi * 535 * t) * 0.26 + np.sin(2 * np.pi * 912 * t) * 0.22) * np.exp(-t / 0.038)
        tail = bp_static(rng.standard_normal(n), 1100.0, 7400.0, 2) * np.exp(-t / 0.14) * 0.52
        y = np.tanh((0.58 * body + crack + sizzle + metal + tail) * 1.55)
    y = peak_eq(y, 450.0, -4.5, q=1.0)
    na = int(0.001 * SR)
    y[:na] *= np.linspace(0.0, 1.0, na)
    return y / (np.abs(y).max() + 1e-9) * vel


def drum_clap(vel: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Raw 707/808 layered industrial handclap for Filmmaker snare accents."""
    rng = rng or np.random.default_rng(16)
    n = int(0.28 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    env = np.zeros(n, dtype=np.float64)
    for off in (0.0, 0.011, 0.022):
        m = t >= off
        env[m] += np.exp(-(t[m] - off) / 0.009) * 0.6
    m = t >= 0.031
    env[m] += np.exp(-(t[m] - 0.031) / 0.075) * 0.85
    y = bp_static(rng.standard_normal(n) * env, 1200.0, 7800.0, 2)
    return y / (np.abs(y).max() + 1e-9) * vel


def drum_hat(open_hat: bool = False, vel: float = 1.0, bright: float = 1.0,
             rng: np.random.Generator | None = None) -> np.ndarray:
    """Crisp, dirty metallic vintage 707/DMX hi-hat with true air sheen (6-15 kHz)."""
    rng = rng or np.random.default_rng(13)
    dur = 0.26 if open_hat else 0.062
    n = int(dur * SR)
    t = np.arange(n, dtype=np.float64) / SR
    freqs = [318.0, 445.0, 581.0, 812.0, 914.0, 1290.0]
    metal = np.zeros(n, dtype=np.float64)
    for f in freqs:
        metal += np.sign(np.sin(2.0 * np.pi * f * bright * t + rng.uniform(0, 6.28)))
    metal /= len(freqs)
    raw = 0.42 * metal + 0.58 * rng.standard_normal(n)
    filt = bp_static(raw, 5800.0, 15500.0, 2)
    tau = 0.088 if open_hat else 0.019
    y = filt * exp_decay(n, tau, attack=0.0008)
    return y / (np.abs(y).max() + 1e-9) * vel


def drum_rebar(pitch_hz: float = 640.0, vel: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Sharp construction-site steel rebar / girder metallic strike (crisp industrial EBM percussion!)."""
    rng = rng or np.random.default_rng(15)
    n = int(0.38 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    ratios = [1.0, 1.58, 2.31, 3.19, 4.42, 5.87]
    y = np.zeros(n, dtype=np.float64)
    for k, r in enumerate(ratios):
        y += (0.72 ** k) * np.sin(2.0 * np.pi * pitch_hz * r * t + rng.uniform(0, 6.28)) * np.exp(-t / (0.14 / (1.0 + 0.35 * k)))
    strike = bp_static(rng.standard_normal(n), 2400.0, 9500.0, 2) * np.exp(-t / 0.008) * 0.65
    y = hp_static(np.tanh((y + strike) * 1.45), 450.0, 2)
    na = int(0.0008 * SR)
    y[:na] *= np.linspace(0.0, 1.0, na)
    return y / (np.abs(y).max() + 1e-9) * vel


def drum_tom(pitch_hz: float = 110.0, vel: float = 1.0, rng: np.random.Generator | None = None) -> np.ndarray:
    rng = rng or np.random.default_rng(14)
    n = int(0.28 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f = pitch_hz * (0.58 + 0.85 * np.exp(-t / 0.042))
    body = np.sin(2.0 * np.pi * np.cumsum(f / SR)) * np.exp(-t / 0.125)
    slap = bp_static(rng.standard_normal(n), 1400.0, 5200.0, 2) * np.exp(-t / 0.006) * 0.30
    y = np.tanh((body + slap) * 1.45)
    na = int(0.0012 * SR)
    y[:na] *= np.linspace(0.0, 1.0, na)
    return y / (np.abs(y).max() + 1e-9) * vel


# --------------------------------------------------------------------------- stereo placement

def place_mono(buf: np.ndarray, sig: np.ndarray, t_sec: float, gain: float = 1.0, pan: float = 0.0, wrap: bool = True) -> None:
    n_buf = len(buf)
    s0 = int(round(t_sec * SR)) % n_buf if wrap else int(round(t_sec * SR))
    th = (np.clip(pan, -1.0, 1.0) + 1.0) * math.pi * 0.25
    gl = gain * math.cos(th)
    gr = gain * math.sin(th)
    m = len(sig)
    idx, pos = 0, s0
    while idx < m:
        chunk = min(m - idx, n_buf - pos)
        buf[pos:pos + chunk, 0] += sig[idx:idx + chunk] * gl
        buf[pos:pos + chunk, 1] += sig[idx:idx + chunk] * gr
        idx += chunk
        pos = (pos + chunk) % n_buf


def place_stereo(buf: np.ndarray, sig: np.ndarray, t_sec: float, gain: float = 1.0, wrap: bool = True) -> None:
    n_buf = len(buf)
    s0 = int(round(t_sec * SR)) % n_buf if wrap else int(round(t_sec * SR))
    m = len(sig)
    idx, pos = 0, s0
    while idx < m:
        chunk = min(m - idx, n_buf - pos)
        buf[pos:pos + chunk] += sig[idx:idx + chunk] * gain
        idx += chunk
        pos = (pos + chunk) % n_buf


# --------------------------------------------------------------------------- seamless analog FX

def _wrap_effect(x: np.ndarray, fn, pad_sec: float = 3.0) -> np.ndarray:
    n = len(x)
    pad = min(n, int(pad_sec * SR))
    ext = np.vstack((x[-pad:], x))
    return fn(ext)[pad:pad + n]


def fx_bbd_chorus(x: np.ndarray, rate_hz: float = 0.50, depth_ms: float = 4.6,
                  base_ms: float = 8.5, mix: float = 0.55) -> np.ndarray:
    def _run(sig: np.ndarray) -> np.ndarray:
        n = len(sig)
        t = np.arange(n, dtype=np.float64) / SR
        idx = np.arange(n, dtype=np.float64)
        dl = (base_ms + depth_ms * np.sin(2.0 * np.pi * rate_hz * t)) * 0.001 * SR
        dr = (base_ms + depth_ms * np.cos(2.0 * np.pi * rate_hz * t)) * 0.001 * SR
        p_l = np.clip(idx - dl, 0.0, n - 1.001)
        p_r = np.clip(idx - dr, 0.0, n - 1.001)
        i_l, i_r = p_l.astype(np.int64), p_r.astype(np.int64)
        f_l, f_r = p_l - i_l, p_r - i_r
        wet_l = sig[i_l, 0] * (1.0 - f_l) + sig[i_l + 1, 0] * f_l
        wet_r = sig[i_r, 1] * (1.0 - f_r) + sig[i_r + 1, 1] * f_r
        wet = lp_static(np.column_stack((wet_l, wet_r)), 8000.0, 2)
        return sig * (1.0 - mix * 0.32) + wet * mix
    return _wrap_effect(x, _run, pad_sec=0.5)


def fx_tape_delay(x: np.ndarray, delay_l_sec: float, delay_r_sec: float, feedback: float = 0.38,
                  mix: float = 0.30, lp_hz: float = 2800.0, hp_hz: float = 300.0, taps: int = 6) -> np.ndarray:
    def _run(sig: np.ndarray) -> np.ndarray:
        n = len(sig)
        wet = np.zeros_like(sig)
        src = hp_static(sig, hp_hz, 2)
        cur_l, cur_r = src[:, 0].copy(), src[:, 1].copy()
        dl = max(1, int(round(delay_l_sec * SR)))
        dr = max(1, int(round(delay_r_sec * SR)))
        g = feedback
        for k in range(taps):
            nxt_l = np.zeros(n, dtype=np.float64)
            nxt_r = np.zeros(n, dtype=np.float64)
            if dl < n:
                nxt_l[dl:] = cur_r[:-dl]
            if dr < n:
                nxt_r[dr:] = cur_l[:-dr]
            nxt_l = lp_static(np.tanh(nxt_l * 1.2), lp_hz * (0.88 ** k), 2)
            nxt_r = lp_static(np.tanh(nxt_r * 1.2), lp_hz * (0.88 ** k), 2)
            wet[:, 0] += nxt_l * g
            wet[:, 1] += nxt_r * g
            cur_l, cur_r = nxt_l, nxt_r
            g *= feedback
        return sig + wet * mix
    return _wrap_effect(x, _run, pad_sec=min(4.0, max(delay_l_sec, delay_r_sec) * taps))


def _comb(x: np.ndarray, d: int, fb: float) -> np.ndarray:
    b = np.zeros(d + 1, dtype=np.float64)
    b[d] = 1.0
    a = np.zeros(d + 1, dtype=np.float64)
    a[0] = 1.0
    a[d] = -fb
    return lfilter(b, a, x)


def _allpass(x: np.ndarray, d: int, g: float = 0.5) -> np.ndarray:
    b = np.zeros(d + 1, dtype=np.float64)
    b[0] = -g
    b[d] = 1.0
    a = np.zeros(d + 1, dtype=np.float64)
    a[0] = 1.0
    a[d] = -g
    return lfilter(b, a, x)


def fx_cavern_reverb(x: np.ndarray, rt60: float = 1.9, mix: float = 0.24,
                     lp_hz: float = 4200.0, hp_hz: float = 280.0) -> np.ndarray:
    """Dark industrial concrete-hall reverb (wide stereo, mid-scooped so it never gets boxy)."""
    def _run(sig: np.ndarray) -> np.ndarray:
        src = peak_eq(lp_static(hp_static(sig, hp_hz, 2), lp_hz, 2), 550.0, -4.0, q=0.9)
        combs_l = [1557, 1617, 1491, 1422, 1277, 1356]
        combs_r = [1591, 1663, 1529, 1459, 1319, 1399]
        acc_l = np.zeros(len(sig), dtype=np.float64)
        acc_r = np.zeros(len(sig), dtype=np.float64)
        for d in combs_l:
            acc_l += _comb(src[:, 0], d, min(0.92, 10.0 ** (-3.0 * (d / SR) / max(0.2, rt60))))
        for d in combs_r:
            acc_r += _comb(src[:, 1], d, min(0.92, 10.0 ** (-3.0 * (d / SR) / max(0.2, rt60))))
        acc_l /= len(combs_l)
        acc_r /= len(combs_r)
        for d in (225, 556, 441):
            acc_l = _allpass(acc_l, d, 0.52)
            acc_r = _allpass(acc_r, d + 29, 0.52)
        wet = lp_static(np.column_stack((acc_l, acc_r)), lp_hz * 0.9, 2)
        return sig + np.column_stack((wet[:, 0] * 0.8 + wet[:, 1] * 0.2, wet[:, 1] * 0.8 + wet[:, 0] * 0.2)) * mix
    return _wrap_effect(x, _run, pad_sec=min(4.2, rt60 * 1.8))


def fx_tape_wow(x: np.ndarray, depth_ms: float = 0.9, rate_hz: float = 0.35) -> np.ndarray:
    n = len(x)
    dur = n / SR
    cycles = max(1, int(round(rate_hz * dur)))
    t = np.arange(n, dtype=np.float64) / SR
    d_samp = (depth_ms * (1.0 + np.sin(2.0 * np.pi * cycles * t / dur))) * 0.001 * SR
    idx = (np.arange(n, dtype=np.float64) - d_samp) % n
    i0 = idx.astype(np.int64)
    i1 = (i0 + 1) % n
    f = (idx - i0)[:, None]
    return x[i0] * (1.0 - f) + x[i1] * f


# --------------------------------------------------------------------------- PROG-calibrated dark analog tape mastering

def master_dark_tape(x: np.ndarray, target_rms_db: float = -14.0, sat: float = 1.38,
                     sub_boost_db: float = 3.5, mid_scoop_db: float = -4.0,
                     air_boost_db: float = 2.0, air_cut_hz: float = 16500.0,
                     tape_hiss_db: float = -54.0, rng: np.random.Generator | None = None) -> np.ndarray:
    """Master bus matched to PROG's nocturnal dark-industrial sonic footprint:
    deep chest-thumping sub (55-70%), carved breathing midrange (6-14% for gunfire/voices),
    crisp gritty top-end, warm analog tape crunch, and zero-click circular loop seam."""
    rng = rng or np.random.default_rng(99)

    def _eq(sig: np.ndarray) -> np.ndarray:
        z = hp_static(sig, 26.0, 2)
        if sub_boost_db != 0.0:
            z = shelf_low(z, 82.0, sub_boost_db)
        if mid_scoop_db != 0.0:
            z = peak_eq(z, 520.0, mid_scoop_db, q=0.75)
        if air_boost_db != 0.0:
            z = shelf_high(z, 5200.0, air_boost_db)
        return lp_static(z, air_cut_hz, 2)

    y = _wrap_effect(x, _eq, pad_sec=0.35)

    rms = float(np.sqrt(np.mean(y * y)) + 1e-12)
    want_rms = 10.0 ** (target_rms_db / 20.0)
    y = y * (want_rms / rms)

    if sat > 1.0:
        y = (np.tanh((y + 0.02) * sat) - math.tanh(0.02 * sat)) / sat

    if tape_hiss_db > -70.0:
        hiss = _wrap_effect(rng.standard_normal(y.shape), lambda s: bp_static(s, 900.0, 9500.0, 2), pad_sec=0.15)
        hiss = hiss / (np.sqrt(np.mean(hiss * hiss)) + 1e-12) * (10.0 ** (tape_hiss_db / 20.0))
        y = y + hiss

    rms2 = float(np.sqrt(np.mean(y * y)) + 1e-12)
    y = y * (want_rms / rms2)
    ceil = 10.0 ** (-1.0 / 20.0)
    if float(np.max(np.abs(y))) > ceil:
        y = ceil * np.tanh(y / ceil)

    # 2 ms circular seam polish
    m = min(88, len(y) // 16)
    if m > 4:
        alpha = np.linspace(0.0, 1.0, m, dtype=np.float64)[:, None]
        edge = 0.5 * (y[0] + y[-1])
        y[:m] = y[:m] * alpha + edge * (1.0 - alpha)
        y[-m:] = y[-m:] * (1.0 - alpha) + edge * alpha
    return y
