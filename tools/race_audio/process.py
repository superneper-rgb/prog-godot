# The SkySphere race's sounds, from the generated takes and a little synthesis: python -I tools/race_audio/process.py [name ...]
# Sources: the ElevenLabs takes build.mjs fetched into the scratch folder (F:/prog-godot-cache/race-audio/raw, RACE_AUDIO_SCRATCH), decoded here with PyAV; the turbine whine, the
# countdown beep, the roulette tick and the crack at the front of a boost are synthesized here. Writes 16-bit 44.1 kHz WAVs to assets/sfx/race/ (loops carry a 'smpl' chunk, so Godot
# loops them with no setting to remember) and prints every file's measurements. A name given on the command line builds only the files whose name starts with it.
# What the takes needed (measured, since nobody hears them here): many came nearly out of phase between the ears in the bass (mono() and wide() rebuild a stereo that sums safely), and many
# were all sub-bass (excite() adds the harmonics a small speaker can play). The engine: "a science-fiction engine, steady" came back as hums that drifted in pitch, but real engines asked
# for by name and held at a constant RPM came back with a pitch that does not move at all, so the engine's five bands are those (a race car low and high, a rotary, a superbike), each
# cut to a loop here and its pitch measured and printed: sky_drive_fx.gd's ENGINE_F must hold those numbers.
import os
import sys
import warnings
import numpy as np
import av
from scipy.io import wavfile
from scipy.signal import resample_poly

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True      # (no __pycache__ left in the project)
sys.path.insert(0, os.path.join(HERE, '..', 'underfoint_audio'))      # (run with -I: the shared helpers live with the first audio tool)
import dsp  # noqa: E402
from dsp import SR  # noqa: E402

warnings.filterwarnings('ignore', category=wavfile.WavFileWarning)      # (it does not know the loop chunk it is reading back)
PROJECT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(PROJECT, 'assets', 'sfx', 'race')
SCRATCH = os.environ.get('RACE_AUDIO_SCRATCH', 'F:/prog-godot-cache/race-audio')
RAW = os.path.join(SCRATCH, 'raw')
WHINE_F = 1000.0                                  # the turbine whine's pitch as rendered
ONLY = [a for a in sys.argv[1:] if not a.startswith('-')]
REPORT = []


# ---------------------------------------------------------------- basics ----

def rms(x):
    return float(np.sqrt(np.mean(np.square(x))) + 1e-12)


def db(v):
    return 20.0 * np.log10(v + 1e-12)


def each(fn, x, *a, **k):
    """run a mono helper on a mono take or on both sides of a stereo one"""
    if x.ndim == 1:
        return fn(x, *a, **k)
    return np.vstack([fn(c, *a, **k) for c in x])


def take(name):
    """a generated take as stereo float at 44.1 kHz: (2, n)"""
    c = av.open(os.path.join(RAW, name + '.mp3'))
    rate = c.streams.audio[0].rate
    x = np.concatenate([f.to_ndarray() for f in c.decode(audio=0)], axis=1).astype(np.float64)
    c.close()
    if x.shape[0] == 1:
        x = np.vstack([x, x])
    x = x[:2]
    if rate != SR:
        g = np.gcd(rate, SR)
        x = resample_poly(x, SR // g, rate // g, axis=1)
    return x


def mono(x):
    """one channel that keeps the take's weight: the sum where the sides agree, the louder side where they fight"""
    if x.ndim == 1:
        return x
    if np.corrcoef(x[0], x[1])[0, 1] > 0.3:
        return x.mean(0)
    return x[0] if rms(x[0]) >= rms(x[1]) else x[1]


def wide(x, width=0.35):
    """a stereo that loses nothing summed to mono: the mono take in both ears, plus the take's own difference above 200 Hz at `width` of its level"""
    m = mono(x)
    d = dsp.hp((x[0] - x[1]) * 0.5, 200.0)
    k = width * rms(m) / rms(d) if rms(d) > 1e-6 else 0.0
    return np.vstack([m + k * d, m - k * d])


def excite(x, split=150.0, amount=0.6, drive=3.0):
    """bass a small speaker can play: the band under `split` is driven into a lopsided soft clip, and the harmonics that makes are mixed back in"""
    def one(m):
        low = dsp.lp(m, split, 4)
        lvl = rms(low)
        h = np.tanh(low / lvl * drive / 3.0 + 0.3) - np.tanh(0.3)
        h = dsp.lp(dsp.hp(h, split * 1.3, 2), 2400.0, 2)
        return m + amount * h * lvl / rms(h)
    return each(one, x)


def presence(x, f=1400.0, gain_db=6.0, q=0.8):
    return each(dsp.peak_eq, x, f, gain_db, q)


def to_peak(x, peak_db=-1.0):
    return x / (np.abs(x).max() + 1e-12) * 10 ** (peak_db / 20)


def to_rms(x, rms_db=-18.0, ceiling_db=-1.0):
    """level by loudness, and bend what then pokes over the ceiling"""
    y = x * (10 ** (rms_db / 20) / rms(x))
    c = 10 ** (ceiling_db / 20)
    if np.abs(y).max() > c:
        y = each(dsp.knee, y, c, 0.7)
    return y


def punch(x, rms_db=-12.0, ceiling_db=-1.0):
    """a hit made dense: driven into the limiter so its body is loud, not only its first millisecond"""
    y = x * (10 ** (rms_db / 20) / active_rms(x))
    y = each(dsp.limiter, y, ceiling_db, 0.05)
    return y


def active_rms(x, floor_db=-25.0):
    """RMS over the 10 ms frames within floor_db of the loudest (a hit's body, not its silence)"""
    m = x if x.ndim == 1 else x.mean(0)
    h = int(0.01 * SR)
    n = len(m) // h
    if n < 2:
        return rms(m)
    r = np.sqrt((m[: n * h].reshape(n, h) ** 2).mean(1)) + 1e-12
    keep = db(r) > db(r.max()) + floor_db
    return float(np.sqrt(np.mean(r[keep] ** 2)))


def envelope(m, hop=0.005):
    h = int(hop * SR)
    n = len(m) // h
    return np.sqrt((m[: n * h].reshape(n, h) ** 2).mean(1)) + 1e-12, h


def cut(x, lead=0.004, tail_db=-48.0, fade_in=0.002, fade_out=0.04, start_db=-30.0, peak_at=None):
    """a one-shot trimmed to its sound: from `lead` s before it first passes start_db (under its loudest 5 ms) to where it last passes tail_db.
    peak_at: instead, start so that its loudest moment comes this many seconds in (a whoosh is fired to peak as the thing goes by)."""
    m = x if x.ndim == 1 else np.abs(x).max(0)
    e, h = envelope(m)
    d = db(e / e.max())
    on = np.where(d > start_db)[0]
    a = max(0, on[0] * h - int(lead * SR))
    if peak_at is not None:
        a = max(0, int(np.argmax(e)) * h - int(peak_at * SR))
    last = np.where(d > tail_db)[0]
    b = min(len(m), (last[-1] + 1) * h + int(fade_out * SR))
    y = (x[a:b] if x.ndim == 1 else x[:, a:b]).copy()
    n = y.shape[-1]
    fi = min(int(fade_in * SR), n // 4)
    fo = min(int(fade_out * SR), n // 2)
    if fi > 0:
        y[..., :fi] *= np.linspace(0.0, 1.0, fi)
    if fo > 0:
        y[..., -fo:] *= np.linspace(1.0, 0.0, fo) ** 2
    return y


def shape(x, hold=0.07, floor=0.4, tau=0.35):
    """front-load a hit: full for `hold` s, then sinking to `floor` of itself with time constant tau"""
    n = x.shape[-1]
    t = np.arange(n) / SR
    g = np.where(t < hold, 1.0, floor + (1.0 - floor) * np.exp(-(t - hold) / tau))
    return x * g


def repitch(x, semitones):
    """pitch and length together, the tape way (up is shorter)"""
    return each(dsp.shift, x, semitones)


def mix(*parts):
    """layers summed: (take, gain, delay s) each; the longest sets the length"""
    stereo = any(p[0].ndim == 2 for p in parts)
    n = max(p[0].shape[-1] + int((p[2] if len(p) > 2 else 0.0) * SR) for p in parts)
    out = np.zeros((2, n)) if stereo else np.zeros(n)
    for p in parts:
        y, g = p[0], p[1]
        at = int((p[2] if len(p) > 2 else 0.0) * SR)
        if stereo and y.ndim == 1:
            y = np.vstack([y, y])
        out[..., at:at + y.shape[-1]] += g * y
    return out


def air(x, lo, hi, amount, rng, tilt=-3.0):
    """a band of noise (falling `tilt` dB an octave) riding the take's own loudness, mixed in at `amount` of its level: the rush a take that came as all rumble lacks"""
    m = mono(x)
    n = len(m)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    mag = np.where((f > lo) & (f < hi), np.power(np.maximum(f, 1.0) / lo, tilt / 6.02), 0.0)
    out = []
    for _side in range(2):
        nz = np.fft.irfft(mag * np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))), n)
        nz = nz / rms(nz) * dsp.env(m, 0.004, 0.04)
        out.append(nz)
    nz = np.vstack(out)
    y = x if x.ndim == 2 else np.vstack([x, x])
    return y + amount * nz * rms(m) / rms(nz)


# ----------------------------------------------------------------- loops ----

def steadiest(m, length):
    """where the `length`-sample stretch whose loudness and brightness move least begins"""
    h = int(0.05 * SR)
    frames = (len(m) - h) // h
    lv = np.empty(frames)
    ct = np.empty(frames)
    f = np.fft.rfftfreq(h, 1.0 / SR)
    w = np.hanning(h)
    for i in range(frames):
        s = m[i * h:(i + 1) * h]
        lv[i] = db(rms(s))
        F = np.abs(np.fft.rfft(s * w))
        ct[i] = np.log2((F * f).sum() / (F.sum() + 1e-12) + 1.0)
    k = max(2, length // h)
    best, best_i = 1e9, 0
    for i in range(0, max(1, frames - k)):
        score = lv[i:i + k].std() + 6.0 * ct[i:i + k].std() + 0.5 * abs(lv[i:i + k].mean() - np.median(lv))
        if score < best:
            best, best_i = score, i
    return best_i * h


def flatten(x, tau=0.3, limit_db=5.0):
    """slow swells ridden out: divided by its own smoothed loudness, within limit_db either way"""
    m = x if x.ndim == 1 else x.mean(0)
    e = dsp.env(m, attack=tau, release=tau, hop=0.01)
    g = np.clip(np.median(e) / (e + 1e-9), 10 ** (-limit_db / 20), 10 ** (limit_db / 20))
    return x * g


def loop_from(x, seconds, xf=0.25, flat=0.12, search=0.03):
    """a seamless loop cut from a take: its steadiest `seconds`, the end slid (within `search` s) to where the tail best continues the head, and the tail crossfaded over the head
    (plain crossfade where the two agree, equal power where they do not). flat: the time constant its slow swells are ridden out with, or None to leave them.
    Filter BEFORE this, never after: a filter's start-up reopens the seam."""
    m = mono(x)
    xf_n = int(xf * SR)
    search = int(search * SR)
    want = int(seconds * SR)
    room = len(m) - xf_n - search - 1
    want = min(want, room - 1)
    s = steadiest(m[: len(m) - xf_n - search], want) if len(m) - xf_n - search > want else 0
    s = min(s, max(0, len(m) - want - xf_n - search - 1))
    seg = x[..., s:]
    mm = m[s:]
    if flat:
        seg = flatten(seg, flat)
        mm = seg if seg.ndim == 1 else mono(seg)
    head = mm[:xf_n]
    best, e = -2.0, want
    for cand in range(want - search, want + search, 4):
        tail = mm[cand:cand + xf_n]
        if len(tail) < xf_n:
            break
        c = float(np.dot(head, tail) / (np.linalg.norm(head) * np.linalg.norm(tail) + 1e-12))
        if c > best:
            best, e = c, cand
    ph = np.linspace(0.0, 1.0, xf_n)
    fi, fo = (ph, 1.0 - ph) if best > 0.6 else (np.sin(ph * np.pi / 2), np.cos(ph * np.pi / 2))
    y = seg[..., :e].copy()
    y[..., :xf_n] = seg[..., :xf_n] * fi + seg[..., e:e + xf_n] * fo
    return y


def seam(y):
    """the loop's wrap against its own ordinary motion: (the step across the seam / its 99.9th percentile step, the slope change at the seam / its 99.9th percentile slope change).
    Under 1: the wrap is no rougher than a thousandth of the loop's own samples already are, so there is no click."""
    worst = (0.0, 0.0)
    for m in (y if y.ndim == 2 else [y]):
        d = np.abs(np.diff(m))
        dd = np.abs(np.diff(m, 2))
        step = abs(m[0] - m[-1]) / (np.percentile(d, 99.9) + 1e-9)
        slope = max(abs((m[1] - m[0]) - (m[0] - m[-1])), abs((m[0] - m[-1]) - (m[-1] - m[-2]))) / (np.percentile(dd, 99.9) + 1e-9)
        worst = (max(worst[0], step), max(worst[1], slope))
    return worst


# ---------------------------------------------------------------- output ----

def centroid(m):
    F = np.abs(np.fft.rfft(m * np.hanning(len(m))))
    f = np.fft.rfftfreq(len(m), 1.0 / SR)
    return float((F * f).sum() / (F.sum() + 1e-12))


def shares(m):
    """energy under 150 Hz, 150 Hz to 2 kHz, above 2 kHz, in dB of the whole"""
    F = np.abs(np.fft.rfft(m)) ** 2
    f = np.fft.rfftfreq(len(m), 1.0 / SR)
    tot = F.sum() + 1e-20
    return [10 * np.log10(F[(f >= a) & (f < b)].sum() / tot + 1e-12) for a, b in ((0, 150), (150, 2000), (2000, SR))]


def write(name, x, loop=False, uneven=False):
    """assets/sfx/race/<name>.wav, mono or stereo as given, and its line in the report (read back from the file, so the 16-bit rounding is in the seam check).
    uneven: a loop that is meant to pulse or stutter (a throb, a scrape, a ratchet), so its changing loudness is not a fault."""
    if ONLY and not any(name.startswith(o) for o in ONLY):
        return
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + '.wav')
    pcm = np.clip(np.round(x * 32767.0), -32768, 32767).astype(np.int16)
    wavfile.write(path, SR, pcm if pcm.ndim == 1 else pcm.T)
    if loop:
        dsp.mark_loop(path, pcm.shape[-1])
    _, back = wavfile.read(path)
    y = back.astype(np.float64) / 32768.0
    y = y if y.ndim == 1 else y.T
    m = y if y.ndim == 1 else y.mean(0)
    lo, mid, hi = shares(m)
    e, h = envelope(m)
    onset = float(np.argmax(e > e.max() * 0.5)) * h / SR
    row = "%-18s %-4s %s %5.2fs peak %5.1f rms %5.1f bright %5.0f Hz  low/mid/high %4.0f %4.0f %4.0f dB" % (
        name, 'loop' if loop else 'shot', 'st' if y.ndim == 2 else 'mo', len(m) / SR, db(np.abs(y).max()), db(rms(m)), centroid(m), lo, mid, hi)
    bad = []
    if np.abs(y).max() >= 0.999:
        bad.append('CLIPS')
    if rms(m) < 10 ** (-45 / 20):
        bad.append('SILENT')
    if y.ndim == 2 and rms(y[0] + y[1]) < 0.6 * (rms(y[0]) + rms(y[1])):
        bad.append('THIN IN MONO')
    if loop:
        step, slope = seam(y)
        q = [db(rms(c)) for c in np.array_split(m, 4)]
        row += "  seam step %.2f slope %.2f  quarters spread %.1f dB" % (step, slope, max(q) - min(q))
        if step > 1.0 or slope > 1.0:
            bad.append('SEAM CLICK')
        if max(q) - min(q) > 2.0 and not uneven:
            bad.append('UNSTEADY')
    else:
        row += "  half-loud at %.3f s" % onset
    if bad:
        row += "   <-- " + ', '.join(bad)
    REPORT.append(row)
    print(row)


# ---------------------------------------------------------------- engine ----

def pitch_of(x, lo=60.0, hi=300.0):
    """the pitch a loop is heard at: its strongest partial between lo and hi Hz, to a tenth of a hertz (the engine takes hold one pitch, so one long spectrum finds it)"""
    m = x if x.ndim == 1 else x.mean(0)
    n = 1 << 19
    F = np.abs(np.fft.rfft(m * np.hanning(len(m)), n))
    f = np.fft.rfftfreq(n, 1.0 / SR)
    band = (f >= lo) & (f < hi)
    return float(f[band][int(np.argmax(F[band]))])


def whine(n=2 * SR, f=WHINE_F, seed=31):
    """The turbine: a clean tone near f Hz with its octave, twelfth and a hollow fifth, wandering a few hertz (never the same in both ears), over a thin band of air. Exactly n samples
    and exactly periodic over them: every tone a whole number of cycles, every wander a whole number of turns."""
    rng = np.random.default_rng(seed)
    dur = n / SR
    t = np.arange(n) / SR
    f = 2.0 * round(f * dur / 2.0) / dur
    out = []
    for _side in range(2):
        def wander(depth):
            y = np.zeros(n)
            for _ in range(5):
                y += np.sin(2 * np.pi * rng.integers(1, 9) / dur * t + rng.uniform(0, 2 * np.pi)) * rng.uniform(0.4, 1.0)
            return depth * y / 2.0
        y = np.zeros(n)
        pm = wander(1.4)
        for ratio, g in ((1.0, 1.0), (2.0, 0.3), (3.0, 0.13), (1.5, 0.2), (0.5, 0.1)):
            y += g * np.sin(2 * np.pi * f * ratio * t + ratio * pm + rng.uniform(0, 2 * np.pi)) * (1.0 + 0.05 * wander(1.0))
        fr = np.fft.rfftfreq(n, 1.0 / SR)
        band = np.exp(-0.5 * ((fr - f) / 90.0) ** 2) + 0.5 * np.exp(-0.5 * ((fr - 2 * f) / 160.0) ** 2) + 0.02 * (fr > 1500) * (fr < 9000)
        air = np.fft.irfft(band * np.exp(1j * rng.uniform(0, 2 * np.pi, len(fr))), n)
        out.append(y / rms(y) + 0.3 * air / rms(air))
    return to_rms(np.vstack(out), -20.0, -3.0)


def beep(f=440.0, dur=0.26):
    """The countdown lamp: a low square-ish CRT beep with a click at its front"""
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = sum(np.sin(2 * np.pi * f * k * t) / k for k in (1, 3, 5, 7)) + 0.5 * np.sin(2 * np.pi * f * 2 * t)
    y = dsp.lp(y, 3200.0)
    e = np.minimum(1.0, t / 0.004) * np.exp(-np.maximum(t - 0.12, 0.0) / 0.045)
    click = dsp.bp(np.random.default_rng(3).standard_normal(n), 1800.0, 5200.0) * np.exp(-t / 0.004)
    return to_peak(y * e / np.abs(y).max() + 0.4 * click / np.abs(click).max(), -3.0)


def tick():
    """The item roulette's tick: a tiny resonant click"""
    n = int(0.05 * SR)
    t = np.arange(n) / SR
    y = np.sin(2 * np.pi * 2300.0 * t) * np.exp(-t / 0.006) + 0.5 * np.sin(2 * np.pi * 4100.0 * t) * np.exp(-t / 0.004)
    y[: int(0.0005 * SR)] *= np.linspace(0, 1, int(0.0005 * SR))
    return to_peak(y, -6.0)


def crack():
    """The front of a boost: a 3 ms burst of bright noise and a kick drum's thump falling from 150 to 42 Hz"""
    rng = np.random.default_rng(11)
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    snap = dsp.hp(rng.standard_normal(n), 1500.0) * np.exp(-t / 0.0035)
    f = 42.0 + 108.0 * np.exp(-t / 0.035)
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12) * np.minimum(1.0, t / 0.002)
    return snap / np.abs(snap).max() * 0.8 + thump * 1.0


# ------------------------------------------------------------- the files ----

def build():
    rng = np.random.default_rng(2611)
    # --- the player's engine: five real engines held at one pitch each, lowest to highest (every loop here and below: filter the take first, cut the loop last)
    bands = [
        wide(presence(excite(take('band-0'), 260.0, 1.2, 5.0), 1500.0, 7.0, 0.7), 0.35),      # a race car low in its revs: all under 320 Hz as it came, so it is given a top
        wide(take('band-1'), 0.35),                                                            # a rotary: raspy, full
        wide(presence(excite(take('band-2'), 330.0, 0.9, 4.0), 1800.0, 5.0, 0.7), 0.35),      # a race car in the middle of its revs
        wide(presence(take('band-3'), 3000.0, 3.0, 0.7), 0.35),                                # the same flat out: a clean scream
        wide(take('band-4'), 0.35),                                                            # a superbike's howl, for the boost
    ]
    # Each band's note: its strongest low partial, or half of it where that partial is the note's octave (the low race car fires at 41 Hz and is loudest at four times that; the rotary
    # is loudest at twice its 100 Hz). With these, any two neighbours pitched to the same note have their partials on one grid, so a crossfade between them stays in tune.
    octave = [2.0, 2.0, 1.0, 1.0, 1.0]
    pitches = []
    for i, b in enumerate(bands):
        loop = to_rms(loop_from(each(dsp.hp, b, 35.0), 2.8, xf=0.3), -18.0, -1.5)
        pitches.append(pitch_of(loop) / octave[i])
        write('eng-%d' % i, loop, loop=True)
    print('ENGINE_F (sky_drive_fx.gd): [' + ', '.join('%.1f' % f for f in pitches) + ']')
    write('eng-whine', whine(), loop=True)
    write('eng-thrust', to_rms(loop_from(wide(each(dsp.hp, take('turbine'), 60.0), 0.4), 2.8, xf=0.3), -18.0, -1.5), loop=True)
    idle_take = take('engine-idle')[:, : int(2.7 * SR)]      # (its pitch sags after that; it throbs 8.4 times a second, so the cut may slide most of a throb to land on one)
    idle = wide(presence(excite(each(dsp.hp, idle_take, 45.0), 120.0, 1.6, 5.0), 700.0, 5.0), 0.3)
    write('eng-idle', to_rms(loop_from(idle, 1.9, xf=0.2, flat=None, search=0.065), -18.0, -1.5), loop=True, uneven=True)
    # the rivals: the race car flat out, mono, for a placed voice each (a clean note carries a doppler shift best)
    rival = to_rms(loop_from(mono(each(dsp.hp, take('band-3'), 35.0)), 2.4, xf=0.3), -18.0, -1.5)
    print('RIVAL_F (sky_drive_fx.gd): %.1f' % pitch_of(rival))
    write('rival', rival, loop=True)
    # --- air
    write('wind', to_rms(loop_from(wide(presence(each(dsp.hp, take('wind-rush'), 90.0), 3200.0, 6.0, 0.6), 0.5), 3.2, xf=0.4), -18.0, -1.5), loop=True)
    hum = each(dsp.lp, presence(excite(take('mag-hum'), 300.0, 1.2, 5.0), 420.0, 6.0, 1.0), 6500.0)
    write('mag-hum', to_rms(loop_from(wide(hum, 0.35), 2.2), -18.0, -1.5), loop=True)
    # --- boost
    spark = crack()
    a = cut(take('boost-ignite-a'))
    b = cut(take('boost-ignite-b'))
    ig1 = mix((shape(wide(a, 0.4), 0.08, 0.32, 0.3), 1.0), (spark, 0.9))
    ig2 = mix((shape(wide(presence(excite(b, 120.0, 1.0, 4.0), 1800.0, 6.0), 0.3), 0.08, 0.3, 0.28), 1.0), (spark, 0.9))
    ig3 = mix((shape(wide(repitch(a, -3.0), 0.4), 0.09, 0.3, 0.32), 0.8), (shape(wide(excite(b, 120.0, 1.0, 4.0), 0.3), 0.08, 0.3, 0.3), 0.6), (spark, 0.9))
    for i, y in enumerate((ig1, ig2, ig3)):
        write('boost-ignite-%d' % (i + 1), punch(cut(y, tail_db=-42.0, fade_out=0.08), -11.0, -1.0))
    burn = air(wide(presence(excite(take('boost-burn'), 170.0, 0.9, 4.0), 2400.0, 7.0, 0.7), 0.45), 250.0, 7000.0, 0.9, rng, -2.5)
    write('boost-burn', to_rms(loop_from(burn, 2.3), -16.0, -1.5), loop=True)
    write('boost-tail', to_peak(wide(cut(take('boost-tail'), fade_out=0.1), 0.45), -4.0))
    # --- sliding and grinding
    skid = repitch(take('skid'), -11.0)      # (it came as pure hiss above 4 kHz: nearly an octave down it tears instead)
    write('skid', to_rms(loop_from(wide(presence(skid, 1150.0, 8.0, 2.2), 0.4), 2.6, xf=0.3), -18.0, -1.5), loop=True)
    scrape = wide(each(dsp.lp, presence(take('scrape'), 450.0, 5.0, 0.9), 9500.0), 0.4)
    write('scrape', to_rms(loop_from(scrape, 2.4, xf=0.3, flat=None), -17.0, -1.5), loop=True, uneven=True)      # (its stops and starts are the scrape: not flattened)
    # --- hits: two takes each, and a third made of both
    def trio(name, a_name, b_name, level, bass=0.0, third=(-2.5, 0.8, 0.5)):
        a1 = mono(cut(take(a_name)))
        b1 = mono(cut(take(b_name)))
        if bass > 0.0:
            a1 = excite(a1, 140.0, bass, 4.0)
            b1 = excite(b1, 140.0, bass, 4.0)
        c1 = mix((dsp.shift(a1, third[0]), third[1]), (b1, third[2], 0.012))
        for i, y in enumerate((a1, b1, c1)):
            write('%s-%d' % (name, i + 1), punch(cut(y, tail_db=-45.0), level, -1.0))
    trio('hit-light', 'hit-wall-light-a', 'hit-wall-light-b', -15.0, 0.5)
    trio('hit-heavy', 'hit-wall-heavy-a', 'hit-wall-heavy-b', -11.0, 0.6)
    trio('hit-craft', 'hit-craft-a', 'hit-craft-b', -11.0, 0.5)
    trio('land', 'land-a', 'land-b', -11.0, 1.2, (2.0, 0.7, 0.7))
    trio('smash', 'smash-a', 'smash-b', -12.0, 0.0, (-3.0, 0.8, 0.6))
    trio('explode', 'explode-a', 'explode-b', -9.0, 0.8, (-4.0, 0.9, 0.5))
    # --- things going by: cut so the loudest moment is a tenth of a second in
    pa = mono(cut(take('whoosh-pylon-a'), peak_at=0.09, fade_in=0.01))
    pb = mono(cut(take('whoosh-pylon-b'), peak_at=0.07, fade_in=0.01))
    write('whoosh-pylon-1', to_peak(presence(pa, 2200.0, 5.0), -3.0))
    write('whoosh-pylon-2', to_peak(excite(pb, 120.0, 0.8), -3.0))
    write('whoosh-pylon-3', to_peak(cut(mix((dsp.shift(pa, 4.0), 0.8), (dsp.shift(pb, -3.0), 0.6)), peak_at=0.08, fade_in=0.01), -3.0))
    write('whoosh-gantry', to_peak(presence(excite(mono(cut(take('whoosh-gantry'), peak_at=0.08, fade_in=0.008)), 200.0, 1.2, 4.0), 900.0, 5.0), -2.0))
    write('whoosh-tunnel', to_peak(presence(excite(mono(cut(take('whoosh-tunnel'), peak_at=0.08, fade_in=0.008)), 200.0, 0.8), 1500.0, 4.0), -2.0))
    write('whoosh-craft', to_peak(mono(cut(take('whoosh-craft'), peak_at=0.16, fade_in=0.03)), -3.0))
    write('near-miss', to_peak(mono(cut(take('near-miss'), peak_at=0.06, fade_in=0.006)), -3.0))
    write('ball-swoosh', to_peak(presence(excite(mono(cut(take('ball-swoosh'), peak_at=0.2, fade_in=0.04)), 160.0, 1.3, 4.0), 700.0, 5.0), -2.0))
    # --- the race's signals
    write('beep', beep())
    write('tick', tick())
    write('go', to_peak(wide(cut(take('count-go')), 0.3), -2.0))
    write('checkpoint', to_peak(wide(cut(take('checkpoint')), 0.4), -3.0))
    icon = mono(cut(take('icon')))
    write('icon', to_peak(dsp.shift(icon, -4.0), -5.0))
    write('icon-red', to_peak(mix((dsp.shift(icon, -9.0), 1.0), (dsp.shift(icon, -2.0), 0.6, 0.05)), -3.0))
    write('item-box', to_peak(dsp.lp(dsp.shift(mono(cut(take('item-box'))), -7.0), 9000.0), -4.0))
    write('roulette-set', to_peak(dsp.shift(mono(cut(take('roulette-set'))), -5.0), -4.0))
    td = take('takedown')      # (it came as a slam, a long swell and a bass drop that the take's end cut off: the slam, then the drop, with a tail of its own)
    slam = td[:, : int(0.34 * SR)].copy()
    slam[:, -int(0.12 * SR):] *= np.linspace(1.0, 0.0, int(0.12 * SR))
    drop = td[:, int(0.98 * SR): int(1.46 * SR)].copy()
    drop[:, : int(0.06 * SR)] *= np.linspace(0.0, 1.0, int(0.06 * SR))
    drop *= np.exp(-np.arange(drop.shape[1]) / (0.16 * SR))
    rumble = dsp.lp(mono(cut(take('explode-a'))), 420.0)      # (and under it the low end of an explosion, rolling off, so the stinger has somewhere to go)
    rumble = rumble[: int(1.1 * SR)]
    rumble = rumble * np.exp(-np.arange(len(rumble)) / (0.35 * SR))
    write('takedown', punch(wide(excite(mix((slam, 1.0), (drop, 1.3, 0.2), (rumble, 0.7 * rms(drop) / rms(rumble), 0.24)), 130.0, 0.8, 4.0), 0.35), -10.0, -1.0))
    charge = mono(cut(take('mini-charge')))[: int(0.34 * SR)]
    charge = charge * np.minimum(1.0, np.arange(len(charge))[::-1] / (0.08 * SR))
    for i, semis in enumerate((-9.0, -5.0, -1.0)):
        write('mini-%d' % (i + 1), to_peak(dsp.shift(charge, semis), -6.0))
    write('mini-fire', to_peak(presence(excite(mono(cut(take('mini-fire'))), 150.0, 0.9, 4.0), 1900.0, 5.0), -3.0))
    write('finish', to_peak(wide(cut(take('finish'), fade_out=0.3), 0.45), -2.0))
    # --- the pickups
    write('mine-drop', to_peak(mono(cut(take('mine-drop'))), -4.0))
    write('mine-zap', punch(mono(cut(take('mine-zap'))), -11.0, -1.0))
    write('harpoon-fire', punch(presence(excite(mono(cut(take('harpoon-fire'))), 160.0, 0.8, 4.0), 2600.0, 5.0), -13.0, -1.0))
    latch = dsp.shift(mono(cut(take('harpoon-latch'), start_db=-12.0, lead=0.006)), -6.0)      # (all above 4 kHz as it came: a hollow steel knock goes under it)
    knock = mono(cut(take('hit-wall-light-b')))
    write('harpoon-latch', to_peak(mix((latch, 1.0), (knock, 0.8 * np.abs(latch).max() / np.abs(knock).max())), -3.0))
    write('reel', to_rms(loop_from(mono(take('harpoon-reel')), 1.5, xf=0.2), -18.0, -1.5), loop=True, uneven=True)
    up = mono(cut(take('shell-up')))
    rise = mono(cut(take('overcharge')))[: int(0.95 * SR)]      # (the take is one low hum: the overcharge's rising whine lends it a top)
    rise = rise * np.minimum(1.0, np.arange(len(rise))[::-1] / (0.2 * SR))
    up = presence(excite(up, 260.0, 1.6, 5.0), 900.0, 6.0)
    write('shell-up', punch(mix((up, 1.0), (rise, 0.22 * rms(up) / rms(rise))), -12.0, -1.0))
    sh = wide(presence(excite(take('shell-hum'), 260.0, 1.6, 5.0), 800.0, 6.0), 0.3)
    write('shell-hum', to_rms(loop_from(sh, 1.8, xf=0.25, flat=0.2), -18.0, -1.5), loop=True, uneven=True)
    write('shell-hit', punch(presence(excite(mono(cut(take('shell-hit'))), 150.0, 1.3, 5.0), 1500.0, 5.0), -11.0, -1.0))
    pl = mono(cut(take('pulse'), fade_out=0.2))
    ripple = dsp.bp(rng.standard_normal(len(pl)), 300.0, 2400.0) * dsp.env(pl, 0.005, 0.12)
    write('pulse', punch(excite(pl, 130.0, 1.6, 5.0) + 0.5 * ripple * rms(pl) / rms(ripple), -9.0, -1.0))
    write('overcharge', to_peak(mono(cut(take('overcharge'), fade_out=0.06)), -3.0))
    # --- the set pieces
    ca = mono(cut(take('crusher-a')))
    cb = mono(cut(take('crusher-b')))
    write('crusher-1', punch(excite(ca, 150.0, 0.8, 4.0), -11.0, -1.0))
    write('crusher-2', punch(mix((dsp.shift(excite(ca, 150.0, 0.8, 4.0), -3.0), 1.0), (dsp.lp(cb, 5000.0), 0.45, 0.02)), -11.0, -1.0))
    write('collapse', punch(mono(cut(take('collapse'), start_db=-24.0, lead=0.05, fade_in=0.04, fade_out=0.15)), -13.0, -1.0))


if __name__ == '__main__':
    build()
    os.makedirs(SCRATCH, exist_ok=True)
    with open(os.path.join(SCRATCH, 'report.txt'), 'w') as f:
        f.write('\n'.join(REPORT) + '\n')
    flagged = [r for r in REPORT if '<--' in r]
    print('%d files, %d flagged' % (len(REPORT), len(flagged)))
