// Voices the New Game Opening Cutscene (cutscenes/opening_intro/) via Gemini 3.1 Flash TTS:
//   node tools/opening_voice/build.mjs [--only <take>] [--model <name>] [--force] [--fetch-only] [--cut-only] [--no-import] [--dry]
// Three multi-speaker takes -> F:/prog-godot-cache/opening-voice/<take>.wav -> cut with tools/crew_voice/cut.py
// into assets/sfx/opening_intro/<id>.wav + assets/sfx/opening_intro/lines.json (text, speaker, exact duration, 25 Hz jaw envelope).
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '../..');
const OUT = path.join(ROOT, 'assets/sfx/opening_intro');
const SCRATCH = process.env.OPENING_VOICE_SCRATCH || 'F:/prog-godot-cache/opening-voice';
const args = process.argv.slice(2);
const flagVal = (k, d = null) => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : d; };
const force = args.includes('--force');
const fetchOnly = args.includes('--fetch-only');
const cutOnly = args.includes('--cut-only');
const onlyTake = flagVal('--only');
const modelArg = flagVal('--model');

const TAKES = [
  {
    take: 'act1_station',
    speakers: [
      { id: 'owner', label: 'Owner', gemini: 'Charon', who: 'OWNER: a loud, aggressive, macho Italian-American tough guy from Brooklyn / New Jersey in a tracksuit and gold chain (classic Sopranos / Goodfellas wise-guy archetype). Deep, heavy, booming, gravelly, masculine low-pitched baritone voice with a thick aggressive New York / New Jersey Italian-American street accent, dropped Rs, big chest-thumping Italian-American cadence and hot-headed street bravado. Furious, theatrical and sarcastic, exploding into loud macho intimidation.' },
      { id: 'klorky', label: 'Klorky', gemini: 'Puck', who: 'KLORKY: a noticeably high-pitched, squeaky, dorky, nasally Italian-American goofball from Queens / Staten Island (a whiny, combative, nerdy little Jersey wiseguy-cousin archetype). Very high-pitched compared to Owner, fast-talking, squeaky, nasally, defensive, whiny and petty with a thick dorky New York / Jersey Italian-American street accent. Refuses to admit fault, gets shrill and resentful, then instigates like a scrappy little dork.' },
    ],
    scene: 'Two aggressive Italian-American street-guy archetypes arguing loudly in the pouring rain at night outside a gritty city bus stop in a Rick and Morty / Smiling Friends style dark comedy. EXTREME vocal contrast between the two speakers: Owner is a deep, booming, gravelly masculine Jersey tough-guy baritone; Klorky is a noticeably higher-pitched, squeaky, nasally, dorky whiny Italian-American goober. Big, animated, confrontational Brooklyn / New Jersey Italian-American bickering energy throughout every single line. Pronunciation guide: say "Aye" as New York Italian-American "Eyy!" / "Ayy!" (never "eye"), "schleedknack" as "shleed-nack", "GOINT" as "goynt", and "shorkling" as "shork-ling". Leave a clear 1.8-second silent pause between every single line so each line can be edited cleanly.',
    lines: [
      ['o1', 'owner', '[deep, gravelly, frustrated, heavy NY Italian accent] I lend you my schleedknack. [booming, emphatic] My personal schleedknack. [incredulous, aggressive] And this is how you return it?', 'I lend you my schleedknack. My personal schleedknack. And this is how you return it?'],
      ['k1', 'klorky', '[high-pitched, dorky, nasally, defensive NY Italian accent] What? I put batteries in it.', 'What? I put batteries in it.'],
      ['o2', 'owner', '[deep, booming, furious Jersey Italian shout] These cheap fucking GOINT batteries!', 'These cheap fucking GOINT batteries!'],
      ['k2', 'klorky', "[high-pitched, whiny, dismissive dorky Italian] They fit, don't they?", "They fit, don't they?"],
      ['o3', 'owner', "[deep, sarcastic NY Italian tough guy] A turd floats in water. [booming, aggressive] Doesn't MAKE IT A BOAT!", "A turd floats in water. Doesn't MAKE IT A BOAT!"],
      ['k3', 'klorky', '[high-pitched, squeaky, resentful dorky NY Italian] You know what your problem is? You gotta make somebody feel small. [insistent, whiny] I did you a favor.', 'You know what your problem is? You gotta make somebody feel small. I did you a favor.'],
      ['o4', 'owner', "[deep, incredulous, shouting aggressively] A favor? [booming] It's fucking shorkling now!", "A favor? It's fucking shorkling now!"],
      ['k4', 'klorky', '[high-pitched, nasally, matter-of-fact dorky Italian] It was doing that when you gave it to me.', 'It was doing that when you gave it to me.'],
      ['o5', 'owner', '[deep, gravelly, exasperated Italian shout] Through the VENT, Klorky!', 'Through the VENT, Klorky!'],
      ['k5', 'klorky', "[high-pitched, shrill, taunting dorky NY Italian] Yeah, well, I bet this guy thinks you're a fucking asshole too!", "Yeah, well, I bet this guy thinks you're a fucking asshole too!"],
      ['o6', 'owner', "[deep, confrontational macho Jersey Italian] Oh yeah? [booming, shouting] Aye! AYE! ASSHOLE, HUH? [furious, stumbling aggressively] You think I'm some kind of—some kind of [roaring, deep Italian rage] ORIFICE FOR A SHIT MACHINE, HUH?", "Oh yeah? Aye! AYE! ASSHOLE, HUH? You think I'm some kind of—some kind of ORIFICE FOR A SHIT MACHINE, HUH?"],
      ['k6', 'klorky', '[high-pitched, annoyed dorky NY Italian calling after him] Aye, leave the schleedknack!', 'Aye, leave the schleedknack!'],
    ],
  },
  {
    take: 'act3_elev_a',
    speakers: [
      { id: 'heavy', label: 'Heavy', gemini: 'Orus', who: 'HEAVY: gritty, gruff, loud male alien voices in a chaotic rundown sci-fi apartment building — ranging from furious shouting to weirdly polite deadpan.' },
      { id: 'wild', label: 'Wild', gemini: 'Puck', who: 'WILD: frantic, nasally, high-energy panicking or defensive alien voices getting wrecked in chaotic hallway incidents.' },
    ],
    scene: 'Short chaotic overheard lines from different weird alien neighbors in a rundown sci-fi apartment elevator montage (Rick and Morty / Smiling Friends style). Punchy, loud, full of character. Leave a clear two-second silent pause after every single line.',
    lines: [
      ['f3_a', 'heavy', "[angry, exasperated] I'm telling you, you fucked my wife in my dream!", "I'm telling you, you fucked my wife in my dream!"],
      ['f3_b', 'wild', "[defensive, exasperated] Dude, we have the same cock!", "Dude, we have the same cock!"],
      ['f7_a', 'heavy', "[furious, shouting] Watch where you're fuckin' clicking, jar-boy!", "Watch where you're fuckin' clicking, jar-boy!"],
      ['f7_b', 'wild', "[panicking, yelping] Hey! Hold the door, my fuckin' knee!", "Hey! Hold the door, my fuckin' knee—!"],
      ['f15_a', 'wild', "[screaming, thrashing] Get your grey fuckin' hands off me, you bastards!", "Get your grey fuckin' hands off me, you bastards!"],
      ['f15_b', 'heavy', "[warm, polite, casual] Evenin', neighbor.", "Evenin', neighbor."],
      ['f22_a', 'heavy', "[furious bellow] Get back here, you two-legged doorway! I'll weld your ass shut!", "Get back here, you two-legged doorway! I'll weld your ass shut!"],
      ['f26_a', 'heavy', '[friendly, totally casual] Alright man, have a good night!', 'Alright man, have a good night!'],
    ],
  },
  {
    take: 'act3_elev_b',
    speakers: [
      { id: 'shrill', label: 'Shrill', gemini: 'Kore', who: 'SHRILL: furious, shrill, high-strung alien apartment residents yelling in hallway chaos.' },
      { id: 'manic', label: 'Manic', gemini: 'Zephyr', who: 'MANIC: unhinged, ecstatic, or wildly panicking bizarre alien creatures in absurd situations.' },
    ],
    scene: 'Short unhinged cartoon sci-fi hallway outbursts overheard when an elevator opens on chaotic floors (Smiling Friends / Rick and Morty comedy). Leave a clear two-second silent pause after every single line.',
    lines: [
      ['f11_a', 'shrill', '[furious, shouting] Give me the little bastard, he ate my keys!', 'Give me the little bastard, he ate my keys!'],
      ['f11_b', 'manic', '[ecstatic, giggling wildly] Ha-haaa! Pull harder, my ribs are popping!', 'Ha-haaa! Pull harder, my ribs are popping!'],
      ['f19_a', 'manic', "[shrieking in sheer panic] Shit! Shit! It's ovulating on the carpet!", "Shit! Shit! It's ovulating on the carpet!"],
      ['f22_b', 'shrill', "[panicked screaming] Somebody call maintenance, the floor's breathing!", "Somebody call maintenance, the floor's breathing!"],
      ['f25_a', 'manic', '[frantic, shouting] Stop biting my bun, you CRT piece of shit!', 'Stop biting my bun, you CRT piece of shit!'],
    ],
  },
];

const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
if (!args.includes('--dry')) {
  fs.mkdirSync(OUT, { recursive: true });
  fs.mkdirSync(SCRATCH, { recursive: true });
}

let asked = 0;
const activeTakes = onlyTake ? TAKES.filter((t) => t.take === onlyTake) : TAKES;
if (!activeTakes.length) {
  console.error('Unknown --only take:', onlyTake);
  process.exit(1);
}
const manifest = { takes: [] };
const metaById = {};

for (const T of activeTakes) {
  const raw = path.join(SCRATCH, T.take + '.wav');
  const spkMap = Object.fromEntries(T.speakers.map((s) => [s.id, s]));
  manifest.takes.push({
    take: T.take,
    wav: raw,
    speakers: T.speakers.map((s) => s.id),
    lines: T.lines.map(([id, spk, tts, sub]) => {
      metaById[id] = { spk, text: sub };
      return { id, spk, text: tts, out: path.join(OUT, id + '.wav') };
    }),
  });
  const style = T.speakers.map((s) => s.who).join('\n') + '\nScene: ' + T.scene;
  const text = T.lines.map(([, spk, tts]) => `${spkMap[spk].label}: ${tts} [long pause]`).join('\n');
  if (args.includes('--dry')) {
    console.log(`==== ${T.take} (${T.lines.length} lines)\n${style}\n#### TRANSCRIPT\n${text}\n`);
    continue;
  }
  if (cutOnly) continue;
  if (!force && fs.existsSync(raw)) {
    console.log('cached:', raw);
    continue;
  }
  const speakersFlag = T.speakers.map((s) => `${s.label}=${s.gemini}`).join(',');
  const models = modelArg ? [modelArg] : ['gemini-3.1-flash-tts-preview', 'gemini-2.5-flash-preview-tts'];
  let ok = false;
  for (let attempt = 0; attempt < models.length; attempt++) {
    const m = models[attempt];
    if (asked++ > 0) sleep(12000);
    const cmd = [path.join(ROOT, 'tools/apis.mjs'), 'gemini', 'tts', text, '--style', style, '--out', raw, '--speakers', speakersFlag, '--model', m];
    console.log(`fetching ${T.take} (${m})...`);
    const r = spawnSync('node', cmd, { stdio: 'inherit', cwd: ROOT });
    if (r.status === 0) {
      ok = true;
      break;
    }
    console.warn(`take ${T.take} failed on ${m}`);
  }
  if (!ok) {
    console.error('FAILED take:', T.take);
    process.exit(1);
  }
}

if (args.includes('--dry') || fetchOnly) process.exit(0);

manifest.takes = manifest.takes.filter((t) => fs.existsSync(t.wav));
const manPath = path.join(SCRATCH, onlyTake ? `manifest_${onlyTake}.json` : 'manifest.json');
const resPath = path.join(SCRATCH, onlyTake ? `results_${onlyTake}.json` : 'results.json');
fs.writeFileSync(manPath, JSON.stringify(manifest, null, 1));
const cut = spawnSync('python', ['-I', path.join(ROOT, 'tools/crew_voice/cut.py'), manPath, resPath], { stdio: 'inherit', cwd: ROOT });
if (cut.status !== 0) process.exit(cut.status ?? 1);

const R = JSON.parse(fs.readFileSync(resPath, 'utf8'));
const linesPath = path.join(OUT, 'lines.json');
const linesOut = onlyTake && fs.existsSync(linesPath) ? JSON.parse(fs.readFileSync(linesPath, 'utf8')) : {};
let updated = 0;
for (const [id, info] of Object.entries(metaById)) {
  const r = R[id];
  if (!r || !fs.existsSync(path.join(OUT, id + '.wav'))) {
    console.warn('MISSING clip:', id);
    continue;
  }
  linesOut[id] = {
    spk: info.spk,
    text: info.text,
    dur: Number(r.dur.toFixed(3)),
    env: r.env,
  };
  updated++;
}
fs.writeFileSync(linesPath, JSON.stringify(linesOut, null, 1) + '\n');
console.log(`wrote ${updated}/${Object.keys(metaById).length} updated clips (${Object.keys(linesOut).length} total) -> ${path.relative(ROOT, OUT)}/lines.json`);
if (!args.includes('--no-import')) {
  const imp = spawnSync('node', [path.join(ROOT, 'tools/import.mjs')], { stdio: 'inherit', cwd: ROOT });
  if (imp.status !== 0) process.exit(imp.status ?? 1);
}
