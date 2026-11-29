// The stuttering man's two lines (levels/hub/tick_guy.gd), from two Gemini takes kept in F:/prog-godot-cache/tick_voice/:
//   a.wav  Iapetus: "Hey man... can you help me? I'm tryin' to- truh- try- truh- truh- ..." (it spaced the stutter ~1 s apart)
//   b_analog.wav  Fish Audio, the community voice "Analog Horror" (2bd17d122405429cb89c4be14edca7b8: deep, raspy, emergency broadcast): "I hate... spoonfaced... schleedknackers."
//   (user, 2026-11-28: the radio line is a deep, scary radio voice, from Fish, replacing Gemini's chipper announcer b.wav. b_oldradio.wav is the runner-up, the voice "old radio":
//   node tools/tick_voice/build.mjs b_oldradio.wav)
// tick_a.wav: the plea as said, then its own "truh" / "try" syllables re-sequenced into a skipping-record loop that tightens and cuts off dead mid-syllable.
// tick_b.wav: a needle click (the slack beat before it is the talk's `after`), then the voice pitched down ~8 % through a dead old radio:
// band-limited 170-3000 Hz (low enough to keep the depth), a boxy 900 Hz bump, driven hard into a soft clip, a slow wow, hum, hiss and crackle.
// node tools/tick_voice/build.mjs   (prints the cutoff time the actor snaps its head on)
import fs from 'fs';
const SRC = 'F:/prog-godot-cache/tick_voice/', OUT = 'F:/prog-godot/assets/sfx/tick_guy/', R = 24000;
const read = (f, speed = 1) => { const b = fs.readFileSync(SRC + f); const rate = b.readUInt32LE(24), n = (b.length - 44) >> 1; let s = new Float32Array(n); for (let i = 0; i < n; i++) s[i] = b.readInt16LE(44 + i * 2) / 32768;
  const step = rate * speed / R; if (step === 1) return s;      // resample to 24 kHz (speed < 1: slower and lower), a one-pole-pair low-pass first against aliasing
  if (step > 1) { const a = Math.exp(-2 * Math.PI * 10000 / rate); for (let k = 0; k < 2; k++) { let y = 0; for (let i = 0; i < n; i++) { y = s[i] * (1 - a) + y * a; s[i] = y; } } }
  const m = Math.floor(n / step), o = new Float32Array(m); for (let i = 0; i < m; i++) { const x = i * step, j = Math.floor(x), f2 = x - j; o[i] = s[j] * (1 - f2) + (s[Math.min(n - 1, j + 1)] || 0) * f2; } return o; };
const write = (f, s) => { const h = Buffer.alloc(44 + s.length * 2); h.write('RIFF', 0); h.writeUInt32LE(36 + s.length * 2, 4); h.write('WAVEfmt ', 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22); h.writeUInt32LE(R, 24); h.writeUInt32LE(R * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34); h.write('data', 36); h.writeUInt32LE(s.length * 2, 40);
  for (let i = 0; i < s.length; i++) h.writeInt16LE(Math.round(Math.max(-1, Math.min(1, s[i])) * 32767), 44 + i * 2); fs.writeFileSync(OUT + f, h); };
const cut = (s, a, b) => s.slice(Math.round(a * R), Math.round(b * R));
const fade = (s, fi, fo) => { const o = Float32Array.from(s); const ni = Math.round(fi * R), no = Math.round(fo * R); for (let i = 0; i < ni && i < o.length; i++) o[i] *= i / ni; for (let i = 0; i < no && i < o.length; i++) o[o.length - 1 - i] *= i / no; return o; };
const sil = (t) => new Float32Array(Math.round(t * R));
const cat = (parts) => { const n = parts.reduce((a, p) => a + p.length, 0); const o = new Float32Array(n); let k = 0; for (const p of parts) { o.set(p, k); k += p.length; } return o; };

// ---- tick_a: the plea, then the skip
const a = read('a.wav');
const truh = fade(cut(a, 4.07, 4.27), 0.004, 0.012), tri = fade(cut(a, 5.12, 5.33), 0.004, 0.012), truh2 = fade(cut(a, 6.27, 6.45), 0.004, 0.012);
const parts = [fade(cut(a, 0.22, 1.0), 0.01, 0.03), sil(0.32), fade(cut(a, 1.42, 2.22), 0.005, 0.03), sil(0.3), fade(cut(a, 2.68, 3.34), 0.005, 0.015), sil(0.09)];
const seq = [truh, tri, truh2, truh, truh, truh2, truh, truh, truh, truh];
const gaps = [0.1, 0.08, 0.06, 0.04, 0.025, 0.015, 0.006, 0.0, 0.0];
seq.forEach((p, i) => { parts.push(i === seq.length - 1 ? p.slice(0, Math.round(p.length * 0.45)) : p); if (i < gaps.length) parts.push(sil(gaps[i])); });   // the last one is cut off mid-syllable, with no fade: dead
const A = cat(parts);
write('tick_a.wav', A);

// ---- tick_b: the radio voice
const b0 = read(process.argv[2] || 'b_analog.wav', 0.92);
let i0 = 0, i1 = b0.length - 1; while (i0 < b0.length && Math.abs(b0[i0]) < 0.01) i0++; while (i1 > 0 && Math.abs(b0[i1]) < 0.01) i1--;
const v = b0.slice(Math.max(0, i0 - 240), Math.min(b0.length, i1 + 2400));
const biquad = (s, type, f, q, gainDb = 0) => { const w = 2 * Math.PI * f / R, cs = Math.cos(w), al = Math.sin(w) / (2 * q), A = Math.pow(10, gainDb / 40); let b0, b1, b2, a0, a1, a2;
  if (type === 'hp') { b0 = (1 + cs) / 2; b1 = -(1 + cs); b2 = b0; a0 = 1 + al; a1 = -2 * cs; a2 = 1 - al; }
  else if (type === 'lp') { b0 = (1 - cs) / 2; b1 = 1 - cs; b2 = b0; a0 = 1 + al; a1 = -2 * cs; a2 = 1 - al; }
  else { b0 = 1 + al * A; b1 = -2 * cs; b2 = 1 - al * A; a0 = 1 + al / A; a1 = -2 * cs; a2 = 1 - al / A; }
  const o = new Float32Array(s.length); let x1 = 0, x2 = 0, y1 = 0, y2 = 0; for (let i = 0; i < s.length; i++) { const x = s[i], y = (b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0; x2 = x1; x1 = x; y2 = y1; y1 = y; o[i] = y; } return o; };
let r = v;
for (let k = 0; k < 2; k++) { r = biquad(r, 'hp', 170, 0.7); r = biquad(r, 'lp', 3000, 0.7); }
r = biquad(r, 'pk', 900, 1.1, 5);
let pk = 0; for (const x of r) pk = Math.max(pk, Math.abs(x)); r = r.map((x) => Math.tanh((x / pk) * 3.4) / Math.tanh(3.4));
let seed = 7; const rnd = () => ((seed = (seed * 1103515245 + 12345) & 0x7fffffff) / 0x7fffffff);
const lead = 0.08, tail = 0.25, N = Math.round((lead + tail) * R) + r.length, B = new Float32Array(N), off = Math.round(lead * R);
const on = Math.round((lead - 0.06) * R);                  // the "set" switches on a little before he speaks
for (let i = on; i < N; i++) {
  const t = i / R; let s = 0;
  if (i - off >= 0 && i - off < r.length) s = r[i - off] * 0.78 * (1 + 0.1 * Math.sin(t * 2 * Math.PI * 1.7));   // a slow wow
  s += (rnd() - 0.5) * 0.045;                              // hiss
  s += 0.012 * Math.sin(t * 2 * Math.PI * 60) + 0.006 * Math.sin(t * 2 * Math.PI * 180);   // hum
  if (rnd() < 0.002) s += (rnd() - 0.5) * 0.5;            // crackle
  B[i] = s;
}
for (let i = 0; i < 90; i++) B[on + i] += (i < 12 ? 0.9 : 0.25) * (rnd() - 0.5) * (1 - i / 90);   // the click
for (let i = 0; i < Math.round(0.04 * R); i++) B[N - 1 - i] *= i / (0.04 * R);
write('tick_b.wav', B);
console.log(`tick_a.wav ${(A.length / R).toFixed(3)} s (cuts off at the end), tick_b.wav ${(B.length / R).toFixed(3)} s (voice from ${lead} s)`);
