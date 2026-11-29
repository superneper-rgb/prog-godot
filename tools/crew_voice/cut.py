# Cuts the FOINT site crew's voice takes into one .wav per line and measures each (python -I tools/crew_voice/cut.py <manifest.json> <results.json>), called by tools/crew_voice/build.mjs.
# The cutting is tools/sambo_voice/cut.py's: faster-whisper (the cached "small" model) times every word of a take, the script's words are lined up with the heard ones (difflib),
# each line runs from its first heard word to its last, and the cut between two lines goes at the quietest 40 ms of the gap, so a grunt or a gasp stays with its own line;
# each line is trimmed to 60 ms of silence either side and faded over 15 ms. Added for the barks (short shouts whisper sometimes misses):
#   the trim keeps only the sound within 0.7 s of the line's heard words (a breath or the neighbour's onset at the edge of a two-second gap no longer stretches it);
#   a line with no heard word takes the sound between its neighbours' words, if there is any (its score says 0 words, so the build leaves it out unless it has none to hear);
#   one gain per take (its loudest peak to -1 dB, never more than x2.5), so a take's shouts and mutters keep their balance, except that a line quieter than FLOOR
#   (a dying whisper) is trimmed against its own level and lifted toward FLOOR, so it is heard across a fight;
#   env: the line's loudness, 25 frames a second (Barks.ENV_RATE), against the take's loudest speech (its 99th percentile frame), "a" silent .. "z" loud: the goon's jaw follows it;
#   alone / sim: each cut line transcribed on its own (whisper hears a breathy one-liner better without the take around it) and how close that is to the script, 0..1 by letters;
#   swap: in a two-speaker take, a line whose timbre (mean MFCCs and median pitch of its voiced frames) is nearer the other speaker's lines than its own speaker's. ADVICE ONLY:
#   vocal effort sways it as much as the voice does (a man's calm or dying lines sit nearer a breathy partner, a shouted one nearer a shouting one), so it says what to listen to.
# Prints, per line, its length, how many of the script's words were heard in the take, the alone match, a SWAP? mark, and what was heard on its own.
import json
import os
import re
import sys
import difflib
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly
from scipy.fft import dct

sys.dont_write_bytecode = True
ENV_HZ = 25
FLOOR = 0.05      # a line's speech RMS is lifted to at least this (a shout sits near 0.15)


def norm(w):
    w = re.sub(r"[^a-z0-9]", '', w.lower())
    if w == 'em':
        w = 'them'
    if len(w) > 3 and w.endswith('in'):      # goin' / going, hittin' / hitting: the same on both sides
        w += 'g'
    return w


def words_of(text):
    text = re.sub(r'\[[^\]]*\]', ' ', text)
    return [w for w in (norm(x) for x in re.split(r"[\s\-…]+|\.\.\.", text)) if w]


def rms(x, sr, win=0.04):
    n = max(1, int(sr * win))
    k = np.ones(n) / n
    return np.sqrt(np.convolve(x * x, k, mode='same') + 1e-12)


def mel_bank(n_mel, n_fft, sr):
    hz = lambda m: 700.0 * (10 ** (m / 2595.0) - 1.0)
    mel = lambda f: 2595.0 * np.log10(1.0 + f / 700.0)
    pts = hz(np.linspace(mel(60.0), mel(sr / 2.0), n_mel + 2))
    bins = np.floor((n_fft + 1) * pts / sr).astype(int)
    fb = np.zeros((n_mel, n_fft // 2 + 1))
    for i in range(n_mel):
        a, b, c = bins[i], bins[i + 1], bins[i + 2]
        for k in range(a, b):
            fb[i, k] = (k - a) / max(1, b - a)
        for k in range(b, c):
            fb[i, k] = (c - k) / max(1, c - b)
    return fb


FB = mel_bank(26, 512, 16000)


def timbre(y):
    """Mean MFCC 1..13 and log median pitch over the louder half of a 16 kHz line; None if it is too short."""
    n, hop = 400, 160
    if len(y) < n * 4:
        return None
    fr = np.lib.stride_tricks.sliding_window_view(y, n)[::hop]
    e = (fr * fr).sum(1)
    keep = e > np.percentile(e, 50)
    spec = np.abs(np.fft.rfft(fr[keep] * np.hamming(n), 512)) ** 2
    c = dct(np.log(spec @ FB.T + 1e-10), type=2, axis=1, norm='ortho')[:, 1:14]
    # pitch: autocorrelation of 40 ms frames, 70..400 Hz, voiced where the peak is strong
    n2 = 640
    fr2 = np.lib.stride_tricks.sliding_window_view(y, n2)[::hop]
    e2 = (fr2 * fr2).sum(1)
    fr2 = fr2[e2 > np.percentile(e2, 50)]
    fr2 = fr2 - fr2.mean(1, keepdims=True)
    ac = np.fft.irfft(np.abs(np.fft.rfft(fr2, 2 * n2)) ** 2)[:, :n2]
    ac = ac / (ac[:, :1] + 1e-9)
    lo, hi = 16000 // 400, 16000 // 70
    lag = lo + np.argmax(ac[:, lo:hi], axis=1)
    pk = ac[np.arange(len(ac)), lag]
    f0 = 16000.0 / lag[pk > 0.45]
    lf0 = np.log(np.median(f0)) if f0.size else np.nan
    return np.concatenate([c.mean(0), [lf0]])


def main():
    man = json.load(open(sys.argv[1], encoding='utf8'))
    from faster_whisper import WhisperModel
    model = WhisperModel('small', device='cpu', compute_type='int8')
    results = {}
    for take in man['takes']:
        sr, x = wavfile.read(take['wav'])
        x = x.astype(np.float32) / 32768.0
        if x.ndim > 1:
            x = x.mean(axis=1)
        # the take's word timings, kept next to it (<take>.words.json) while the take is unchanged, so a re-cut is quick
        cache = take['wav'][:-4] + '.words.json'
        if os.path.exists(cache) and os.path.getmtime(cache) > os.path.getmtime(take['wav']):
            heard = [tuple(h) for h in json.load(open(cache, encoding='utf8'))]
        else:
            g = np.gcd(sr, 16000)
            y = resample_poly(x, 16000 // g, sr // g).astype(np.float32)
            segs, _ = model.transcribe(y, language='en', beam_size=5, word_timestamps=True, vad_filter=False)      # (unconditioned it aligned worse: tried)
            heard = []
            for s in segs:
                for w in (s.words or []):
                    for part in re.split(r'[\-…]+', w.word):
                        n = norm(part)
                        if n:
                            heard.append((n, w.start, w.end))
            json.dump(heard, open(cache, 'w', encoding='utf8'))
        lines = take['lines']
        script, owner = [], []
        for i, L in enumerate(lines):
            ws = words_of(L['text'])
            script += ws
            owner += [i] * len(ws)
        sm = difflib.SequenceMatcher(None, script, [h[0] for h in heard], autojunk=False)
        hit = {}
        for a, b, size in sm.get_matching_blocks():
            for k in range(size):
                hit[a + k] = b + k
        env = rms(x, sr)
        thr = max(0.004, float(np.percentile(env, 20)) * 3.0)
        raw, lead = [], []
        for i in range(len(lines)):
            own = [j for j in range(len(script)) if owner[j] == i]
            got = [j for j in own if j in hit]
            raw.append([heard[hit[got[0]]][1], heard[hit[got[-1]]][2], len(got), len(own)] if got else [None, None, 0, len(own)])
            lead.append((got[0] - own[0], own[-1] - got[-1]) if got else (0, 0))
        for i, L in enumerate(lines):      # placed by hand (build.mjs AT): whisper's timing of the take went wrong there
            if L.get('at'):
                raw[i] = [float(L['at'][0]), float(L['at'][1]), raw[i][3], raw[i][3]]
                lead[i] = (0, 0)
        # words whisper missed at either end of a line still take time: its span widens by them (0.4 s a word, 0.65 s in a line with "..."), never past its
        # neighbours' own heard words, so the cut between two lines cannot land inside it (it once fell in the pause of "Nobody... even knew... my name...", heard only from "my")
        spans = []
        for i, sp in enumerate(raw):
            if sp[0] is None or lead[i] == (0, 0):
                spans.append(list(sp))
                continue
            wt = 0.65 if '...' in lines[i]['text'] else 0.4
            prev = next((raw[j][1] for j in range(i - 1, -1, -1) if raw[j][0] is not None), 0.0)
            nxt = next((raw[j][0] for j in range(i + 1, len(raw)) if raw[j][0] is not None), len(x) / sr)
            spans.append([min(sp[0], max(prev + 0.1, sp[0] - lead[i][0] * wt)), max(sp[1], min(nxt - 0.1, sp[1] + lead[i][1] * wt)), sp[2], sp[3]])
        # a line nothing was heard of: the sound between its neighbours' words (kept clear of them by 0.15 s)
        for i, sp in enumerate(spans):
            if sp[0] is not None:
                continue
            a = next((spans[j][1] for j in range(i - 1, -1, -1) if spans[j][0] is not None), 0.0) + 0.15
            b = next((spans[j][0] for j in range(i + 1, len(spans)) if spans[j][0] is not None), len(x) / sr) - 0.15
            ia, ib = int(a * sr), int(b * sr)
            loud = np.nonzero(env[ia:ib] > thr * 2.0)[0] if ib > ia else np.array([])
            if loud.size:
                sp[0], sp[1] = (ia + loud[0]) / sr, (ia + loud[-1]) / sr
        cuts = [0.0]
        for i in range(len(lines) - 1):
            a = spans[i][1] if spans[i][0] is not None else cuts[-1]
            nxt = next((spans[j] for j in range(i + 1, len(lines)) if spans[j][0] is not None), None)
            b = nxt[0] if nxt else len(x) / sr
            if b <= a:
                cuts.append((a + b) * 0.5)
                continue
            ia, ib = int(a * sr), int(b * sr)
            cuts.append((ia + int(np.argmin(env[ia:ib]))) / sr)
        cuts.append(len(x) / sr)
        gain = min(2.5, 0.89 / max(1e-4, float(np.abs(x).max())))
        fl = sr // ENV_HZ
        nfr = len(x) // fl
        fr_rms = np.sqrt((x[:nfr * fl].reshape(nfr, fl) ** 2).mean(1))
        ref = float(np.percentile(fr_rms[fr_rms > thr], 99)) if (fr_rms > thr).any() else 0.1      # (a shout still has its syllables: few frames reach "z")
        feats, segs16 = [], []
        for i, L in enumerate(lines):
            s0, s1 = int(cuts[i] * sr), int(cuts[i + 1] * sr)
            seg = x[s0:s1]
            e = env[s0:s1]
            lt = min(thr, float(e.max()) * 0.12) if e.size else thr      # (a whispered dying line is quieter than the take's floor: trim it against its own level)
            # the sound islands of the stretch (10 ms frames, gaps under 0.25 s bridged, 0.8 s in a line with "..."); an island stays if it is within 0.7 s (1.5 s) of the line's
            # heard words (or of its longest island, when under half its words were heard in the take) or lasts 0.45 s or more, so a breath or a click out in the two-second
            # gap does not stretch the clip
            hop = sr // 100
            on = e[::hop] > lt
            slow = '...' in L['text']      # a line with dramatic pauses ("Nobody... even knew... my name...") bridges and reaches further
            bridge, reach = (80, 1.5) if slow else (25, 0.7)
            isl, k = [], 0
            while k < len(on):
                if on[k]:
                    j, last = k, k
                    while j < len(on) and (on[j] or j - last < bridge):
                        if on[j]:
                            last = j
                        j += 1
                    isl.append((k * hop, (last + 1) * hop))
                    k = j
                else:
                    k += 1
            sp = spans[i]
            if isl:
                if sp[0] is not None and sp[2] * 2 >= sp[3]:
                    w0, w1 = sp[0] * sr - s0, sp[1] * sr - s0
                else:
                    w0, w1 = max(isl, key=lambda q: q[1] - q[0])
                isl = [(a, b) for a, b in isl if (b >= w0 - reach * sr and a <= w1 + reach * sr) or b - a >= 0.45 * sr]
            if isl:
                pad = int(0.06 * sr)
                a, b = max(0, isl[0][0] - pad), min(len(seg), isl[-1][1] + pad)
                seg, e = seg[a:b], e[a:b]
            seg = seg.copy()
            f = int(0.015 * sr)
            if len(seg) > 2 * f:
                seg[:f] *= np.linspace(0, 1, f)
                seg[-f:] *= np.linspace(1, 0, f)
            # a quiet line (a mutter, a dying whisper) is lifted toward a floor it can be heard at across a fight, keeping its tone: x20 at most, its peak at -1 dB at most
            act = e[e > lt]
            level = float(np.sqrt((act ** 2).mean())) * gain if act.size else 1.0
            g_line = gain * min(20.0, max(1.0, FLOOR / max(level, 1e-5)))
            if g_line > gain:
                g_line = max(gain, min(g_line, 0.89 / max(1e-4, float(np.abs(seg).max()))))
            out = np.clip(seg * g_line, -1, 1)
            wavfile.write(L['out'], sr, (out * 32767).astype(np.int16))
            m = len(seg) // fl + (1 if len(seg) % fl else 0)
            padded = np.zeros(m * fl, np.float32)
            padded[:len(seg)] = seg * (g_line / gain)
            lv = np.sqrt((padded.reshape(m, fl) ** 2).mean(1)) / ref
            lv[lv < 0.06] = 0.0
            envs = ''.join(chr(97 + int(round(min(1.0, v) * 25))) for v in lv)
            got = ' '.join(h[0] for h in heard if sp[0] is not None and sp[0] - 0.01 <= h[1] <= sp[1] + 0.01)
            g2 = np.gcd(sr, 16000)
            y1 = resample_poly(seg, 16000 // g2, sr // g2).astype(np.float32)
            s1, _ = model.transcribe(y1, language='en', beam_size=5, vad_filter=False, temperature=0.0, condition_on_previous_text=False, without_timestamps=True)      # (one pass: the fallback ladder takes minutes on a grunt)
            alone = ' '.join(s.text.strip() for s in s1)
            a_txt = ' '.join(words_of(L['text']))
            b_txt = ' '.join(words_of(alone))
            sim = difflib.SequenceMatcher(None, a_txt, b_txt, autojunk=False).ratio() if a_txt else 1.0
            results[L['id']] = {'dur': round(len(seg) / sr, 3), 'env': envs, 'words': [sp[2], sp[3]], 'heard': got, 'alone': alone, 'sim': round(sim, 2),
                                'swap': False, 'spk': L['spk'], 'take': take['take']}
            feats.append(timbre(y1))
        # the speaker check: z-scored timbre, each line against the other lines of both speakers
        spk = [L['spk'] for L in lines]
        if len(set(spk)) == 2:
            ok = [i for i, ft in enumerate(feats) if ft is not None and not np.isnan(ft).any()]
            F = np.array([feats[i] for i in ok])
            F = (F - F.mean(0)) / (F.std(0) + 1e-6)
            S = np.array([spk[i] for i in ok])
            for k, i in enumerate(ok):
                own = (S == spk[i])
                own[k] = False
                other = S != spk[i]
                if own.sum() < 2 or other.sum() < 2:
                    continue
                d_own = np.linalg.norm(F[k] - F[own].mean(0))
                d_other = np.linalg.norm(F[k] - F[other].mean(0))
                results[lines[i]['id']]['swap'] = bool(d_other < d_own * 0.8)
                results[lines[i]['id']]['tim'] = [round(float(d_own), 2), round(float(d_other), 2)]
            for v in sorted(set(spk)):
                f0 = [np.exp(feats[i][-1]) for i in ok if spk[i] == v and not np.isnan(feats[i][-1])]
                print(f"  {take['take']}: {v} median pitch {np.median(f0):.0f} Hz over {len(f0)} lines", flush=True)
        for L in lines:
            r = results[L['id']]
            print(f"{L['id']:<18} {r['dur']:5.2f}s  words {r['words'][0]}/{r['words'][1]:<3} alone {r['sim']:.2f} {'SWAP?' if r['swap'] else '     '} | {r['alone']}", flush=True)
    json.dump(results, open(sys.argv[2], 'w', encoding='utf8'), indent=1)


main()
