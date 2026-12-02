// Voices the swamp (level `swamp`): the crash (Prog and the Ticket Man) and the Lampmoths, with Gemini 3.1 Flash TTS, and writes the subtitle table the game reads:
//   node tools/swamp_voice/build.mjs [--force] [--only take,take] [--cut-only] [--no-import]
// The same pipeline as tools/sambo_voice/build.mjs (and its cut.py): each TAKE is ONE Gemini request (the free tier allows about 10 a day and 3 a minute), its lines a long pause
// apart, two speakers where Prog talks. Raw takes go to F:/prog-godot-cache/swamp-voice/ (kept: a take already there is not asked for again unless --force or --only names it);
// tools/sambo_voice/cut.py cuts them into assets/sfx/swamp/<id>.wav; then levels/swamp/sw_lines.gd (generated: id -> speaker, subtitle); then node tools/import.mjs.
// One voice per character, none shared with another NPC (user, 2026-11-26): Prog = Algenib (as everywhere), the Ticket Man = Zubenelgenubi, the Lampmoths: elder Sadaltager,
// adult_a Vindemiatrix, adult_b Achird, kid Leda, twitchy Sadachbia; (2026-11-28) the Bowlfish: chief Rasalgethi, bather Alnilam, fisher Despina, kid Laomedeia;
// the Mossback ticks: matron Pulcherrima, whiner_a Autonoe, whiner_b Achernar, nymph Zephyr. (Checked against every other voice tool's picks: none of these is anyone else's.)
// A line is [id, who, take, tts text with audio tags, subtitle (optional: the tts text without its [tags])].
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '../..');
const OUT = path.join(ROOT, 'assets/sfx/swamp');
const SCRATCH = 'F:/prog-godot-cache/swamp-voice';
const GD = path.join(ROOT, 'levels/swamp/sw_lines.gd');
const CUT = path.join(ROOT, 'tools/sambo_voice/cut.py');
const args = process.argv.slice(2);
const force = args.includes('--force');
const only = args.includes('--only') ? args[args.indexOf('--only') + 1].split(',') : null;

const WHO = {
  P: { name: 'PROG', speaker: 'Prog', voice: 'Algenib' },
  T: { name: 'TICKET MAN', speaker: 'Ticket', voice: 'Zubenelgenubi' },
  E: { name: 'LAMPMOTH ELDER', speaker: 'Elder', voice: 'Sadaltager' },
  A: { name: 'LAMPMOTH', speaker: 'Mothmother', voice: 'Vindemiatrix' },
  B: { name: 'LAMPMOTH', speaker: 'Mothfather', voice: 'Achird' },
  K: { name: 'LAMPMOTH KID', speaker: 'Kid', voice: 'Leda' },
  W: { name: 'LAMPMOTH', speaker: 'Twitchy', voice: 'Sadachbia' },
  C: { name: 'BOWLFISH CHIEF', speaker: 'Chief', voice: 'Rasalgethi' },
  H: { name: 'BOWLFISH', speaker: 'Bather', voice: 'Alnilam' },
  F: { name: 'BOWLFISH', speaker: 'Fisher', voice: 'Despina' },
  J: { name: 'BOWLFISH KID', speaker: 'Fishkid', voice: 'Laomedeia' },
  M: { name: 'TICK MATRON', speaker: 'Matron', voice: 'Pulcherrima' },
  X: { name: 'TICK', speaker: 'Whiner', voice: 'Autonoe' },
  Y: { name: 'TICK', speaker: 'Dreamer', voice: 'Achernar' },
  N: { name: 'TICK NYMPH', speaker: 'Nymph', voice: 'Zephyr' },
};
const PROG = 'Prog: a big, balding, tired 45-year-old man with long hair at the back. Low, gravelly, dry and unimpressed. He says as little as he can and means all of it. Never theatrical, never jokey, never warm.';
const MOTHS = 'The LAMPMOTHS: fat, furry, moth-like little folk who live in a glowing swamp at night, far from any city. Sweet, slow, dreamy and not very bright; they talk softly, as if half asleep, and anything that glows distracts them. '
  + 'Pronunciation: FOINT is a made-up name said FOYNT (like FOIL with an NT); GOINT is GOYNT.';
const BOWLS = 'The BOWLFISH: squat swamp fish who walk about on stubby legs with their heads inside round glass bowls of murky swamp water. Simple, slow, cheerful country folk who have never left the swamp; '
  + 'they talk as if through water, a little wet, bubbly and gurgly, slurring their words softly. Pronunciation: GOINT is a made-up name said GOYNT.';
const TICKS = 'The MOSSBACK TICKS: tiny six-legged tick-folk, each the size of a fist, with one huge eye, living in the moss on the back of a giant sleeping toad they call Mother. '
  + 'High, thin, nasal and WHINY voices, needy, fussy and possessive, always complaining, always a little afraid. Pronunciation: FOINT is a made-up name said FOYNT.';
const SPECIES = { E: MOTHS, A: MOTHS, B: MOTHS, K: MOTHS, W: MOTHS, C: BOWLS, H: BOWLS, F: BOWLS, J: BOWLS, M: TICKS, X: TICKS, Y: TICKS, N: TICKS };
const CHAR = {
  T: 'The Ticket Man: a scrawny, stooped old tortoise train conductor from the ruins under the city. An EXTRA dopey, goofy, dimwitted, thick-tongued cartoon oaf voice — deepish-goofy, dumb, slightly slurred and goofy-nasal like a dimwit cartoon sidekick completely losing his mind in a panic. Keep each line brisk and urgent, never dragging.',
  E: 'The Lampmoth elder: the oldest of them, a big grey furry moth with droopy antennae. Deep, slow, kindly and very dreamy, a little wheezy, never in a hurry.',
  A: 'A Lampmoth mother: gentle, reverent and hushed, like someone speaking in church.',
  B: 'A Lampmoth father: cheerful, slow and proud of things that are not impressive.',
  K: 'A Lampmoth child: small, curious, blunt and very honest, the way little kids are.',
  W: 'A twitchy, jittery Lampmoth: fast, breathless and easily startled, always distracted by light and shadow.',
  C: 'The Bowlfish chief: old, fat and slow, a deep wet gurgling voice, proud and sleepy, every sentence taking its time, like a grandad in a warm bath.',
  H: 'A lazy Bowlfish lying in the bath: drowsy, contented, barely bothering to talk, slurring, sinking lower as he speaks.',
  F: 'A lanky, twitchy Bowlfish who fishes with a stick: quick, nervous, rambling, her words tumbling out, jumpy and odd.',
  J: 'A tiny Bowlfish kid with a jam-jar for a bowl: excited, loud, sloshing, rude without meaning to be, asking everything at once.',
  M: 'The tick matron, who speaks for Mother: older and bossier than the others, shrill and fussy, quick to take offence, tearful when she is relieved.',
  X: 'A whiny tick: miserable, self-pitying, a nasal moan, every line a complaint.',
  Y: 'A daydreaming tick: whiny but starry-eyed, sly and a bit smug, wants to see the world.',
  N: 'A newborn tick nymph: a tiny, high, piping little voice, cheerful and a little creepy.',
};
const SCENE = {
  crash: 'A train has just come through a hole in the sky and crashed into a moonlit swamp. In the wreck, Prog gets up slowly, hurt and confused, and says nothing but pain grunts and a confused huh. '
    + 'The Ticket Man crawls out after him and panics. He grabs at Prog\'s gun and they wrestle for it on their knees in the mud; Prog stays calm. The gun goes off and kills the Ticket Man. Prog sighs.',
  elder: 'At night in a tiny village of silk cocoons in a glowing swamp, a big tired man walks up to the old Lampmoth elder, who sits gazing up at a glowing machine part hanging from a tree branch.',
  mother: 'In the Lampmoth village at night, a Lampmoth mother tells the big stranger about the talking box they found in the crashed sky-boat.',
  father: 'In the Lampmoth village at night, a Lampmoth father tells the big stranger about his cousin\'s hat from the crashed sky-boat. The stranger realises he is still on his own world, just very far from home.',
  kid: 'In the Lampmoth village at night, a Lampmoth child walks right up to the big, sad-looking stranger and studies him.',
  twitchy: 'In the Lampmoth village at night, a jittery Lampmoth flaps around the stranger, panicking about light and shadow.',
  bowl_chief: 'At night in a little swamp village of big clay pots, the old Bowlfish chief sits on a seat torn out of a crashed ship, beside a bath made from the ship\'s upturned glass canopy. A big tired man walks up.',
  bowl_bather: 'A lazy Bowlfish lies in the bath (a crashed ship\'s upturned glass canopy full of swamp water) and talks to the big stranger without getting up.',
  bowl_fisher: 'By a dark pool at the edge of the Bowlfish village, a lanky Bowlfish fishing with a crooked stick chatters at the stranger.',
  bowl_kid: 'In the Bowlfish village at night, a tiny Bowlfish kid with a jam-jar on its head runs up to the big stranger, fascinated that his head has no water round it.',
  moss_matron: 'High on the mossy back of an enormous sleeping toad, among tiny moss huts, the tick matron scuttles up to the big man who has just climbed on, and tells him off. The toad snores under them.',
  moss_whine_a: 'On the sleeping toad\'s back, a miserable tick sits by its knocked-over mushroom house and moans to the stranger.',
  moss_whine_b: 'On the sleeping toad\'s back, a dreamy tick shows the stranger a picture it found in the crashed ship.',
  moss_nymph: 'On the sleeping toad\'s back, a newborn tick nymph pipes up at the stranger.',
  ship: 'In a moonlit swamp a big tired man stands alone at a small crashed ship, half buried in mud, picked apart. He talks to himself, low and quiet.',
};
const TAKE_NOTE = {
  crash: 'Keep every single line BRISK, PUNCHY and TIGHT — no drawn-out pauses inside a line. '
    + 'CRITICAL FOR PROG: speak sharply, loudly, gruffly and dryly — NEVER breathy, NEVER whispered, NEVER slow, NO panting or sensual groaning. His first two lines are very brief gruff grunts (under a second), then a flat "Huh?", then firm clipped speech during a sudden scuffle, then a short dry annoyed sigh at the end. '
    + 'CRITICAL FOR TICKET MAN: make him sound hilariously dopey, dumb and goofy — a thick-headed goofy cartoon dimwit freaking out fast, ending in a tiny dumb surprised "oh" when the gun goes off.',
};

// Hand-verified cut spans (in seconds) for the 2026-11-29 crash take (F:/prog-godot-cache/swamp-voice/crash.wav); delete if re-voiced.
const CUT_AT = {
  p_crash_01: [0.20, 1.15],
  p_crash_02: [4.85, 6.00],
  p_crash_03: [7.05, 7.75],
  t_crash_01: [8.40, 13.00],
  t_crash_02: [16.45, 21.70],
  t_crash_03: [24.95, 28.30],
  p_crash_04: [28.90, 31.60],
  t_crash_04: [31.95, 34.90],
  p_crash_05: [35.30, 36.05],
  t_crash_05: [36.45, 36.90],
  p_crash_06: [37.95, 38.75],
};
const LINES = [
  // ---- the crash
  ['p_crash_01', 'P', 'crash', '[brief, sharp, gruff grunt of pain, under one second] Ugh!'],
  ['p_crash_02', 'P', 'crash', '[short, dry effort grunt pushing off the ground] Hmph.'],
  ['p_crash_03', 'P', 'crash', '[flat, dry, deadpan] Huh?'],
  ['t_crash_01', 'T', 'crash', '[extra dopey, goofy, fast dimwit panic] Oh no! Oh no no no, we\'re so fucked, man! We are SO fucked!'],
  ['t_crash_02', 'T', 'crash', '[dopey, goofy, bewildered, fast] Where ARE we?! The trees are glowin\', man! Trees don\'t DO that!'],
  ['t_crash_03', 'T', 'crash', '[dopey, goofy, frantic, lunging] I need your fucking gun, man! I need your fucking gun!'],
  ['p_crash_04', 'P', 'crash', '[firm, gruff, brisk, NO whispering or panting] Hey. Easy! We can work together.'],
  ['t_crash_04', 'T', 'crash', '[dopey, goofy, straining and yanking] Gimme the gun! Gimme the fucking gun, man!'],
  ['p_crash_05', 'P', 'crash', '[sharp, gruff, loud bark, fast, NO panting] Let go!'],
  ['t_crash_05', 'T', 'crash', '[tiny, dumb, dopey surprised squeak] ...oh.'],
  ['p_crash_06', 'P', 'crash', '[one short, dry, annoyed sigh]', '(sighs)'],
  // ---- the elder
  ['e_meet_01', 'E', 'elder', '[softly, dreamy] Oh. Oh, look. A big one. [gently] Hello, big one. Mind the bright. It\'s very important.'],
  ['p_meet_01', 'P', 'elder', '[low, flat] What dimension is this?'],
  ['e_meet_02', 'E', 'elder', '[puzzled, kindly] The... wet one?'],
  ['p_meet_02', 'P', 'elder', '[looking up at it] That\'s a ship part.'],
  ['e_meet_03', 'E', 'elder', '[proudly] That\'s the bright. It fell out of the sky-boat, before my wings came in. We hung it up so it wouldn\'t be lonely.'],
  ['p_meet_03', 'P', 'elder', 'I need it.'],
  ['e_meet_04', 'E', 'elder', '[soft gasp] Oh, no. No, no, no. We look at it. That\'s what we do. [pause] ...Unless. Have you got any glow-stones?'],
  ['e_meet_05', 'E', 'elder', 'The pink ones. They grow in the rocks, out where the snappers wade. Bring us eight, and we\'ll have something new to look at.'],
  ['e_wait_01', 'E', 'elder', '[dreamy] Eight pink glow-stones, big one. The snappers bite, so be brave about it.'],
  ['e_wait_02', 'E', 'elder', '[gently, sure of himself] Not eight yet. Eight is more than that.'],
  ['e_trade_01', 'E', 'elder', '[gasps, delighted] Oh... oh, they\'re so PINK. Everybody, look. Look at them.'],
  ['e_trade_02', 'E', 'elder', '[warmly] Take the bright, big one. We have new brights now. Better ones.'],
  ['p_trade_01', 'P', 'elder', '[dry] Thanks.'],
  ['e_trade_03', 'E', 'elder', '[dreamy, vague] The rest of the sky-boat? The fish-heads by the pools took its big glass bowl. And the little biters on Mother took its heart. [worried] Mother didn\'t like that.'],
  ['e_after_01', 'E', 'elder', '[whispering, entranced] Shh. We\'re looking.'],
  // ---- the mother: GOINT
  ['a_01', 'A', 'mother', '[dreamy, reverent] The sky-boat had a little talking box in it. It said "premium coverage" over and over, very quietly. We think it was praying.'],
  ['p_a_01', 'P', 'mother', '[flat, to himself] ...GOINT.'],
  ['a_02', 'A', 'mother', '[hushed] Don\'t stand in front of the bright, dear. It\'s rude.'],
  // ---- the father: FOINT, and Prog works out where he is
  ['b_01', 'B', 'father', '[cheerful, slow] My cousin found a hat in the sky-boat. It says FOINT on it. He sleeps in it, so his head stays warm. [proudly] It\'s very warm.'],
  ['p_b_01', 'P', 'father', '[quietly, to himself] FOINT. [beat] So I\'m still home. Just... far.'],
  ['b_02', 'B', 'father', '[proud] You can touch it, if he\'s asleep.'],
  // ---- the kid
  ['k_01', 'K', 'kid', '[curious, small] Are you a monster? Mama says monsters come out of the sky-boat.'],
  ['k_02', 'K', 'kid', '[decides] No. You\'re too sad to be a monster.'],
  ['p_k_01', 'P', 'kid', '[a beat, dry] ...Thanks, kid.'],
  // ---- the twitchy one
  ['w_01', 'W', 'twitchy', '[jittery, fast] Don\'t stand there, you\'re in the light, no, now you\'re in it MORE!'],
  ['w_02', 'W', 'twitchy', '[gasps] Oh no, there\'s two of you! One of you is flat and dark and follows you around! [whispers] Is he nice?'],
  // ---- the Bowlfish (2026-11-28): the chief carries their story; the canopy, ten crystals
  ['c_meet_01', 'C', 'bowl_chief', '[slow, wet, gurgling] Blub. A dry one. You\'ve got your whole head out in the air. [concerned] Doesn\'t it get cold?'],
  ['p_c_01', 'P', 'bowl_chief', '[flat] You\'re bathing in a cockpit canopy.'],
  ['c_meet_02', 'C', 'bowl_chief', '[proudly] The big bowl. It fell out of the sky with the shiny bird. Best bath in the swamp. Warm all day, when the sun comes out. [beat] It never comes out.'],
  ['p_c_02', 'P', 'bowl_chief', 'I need it.'],
  ['c_meet_03', 'C', 'bowl_chief', '[thinking it over, slow] Hmm. Our heads get cold at night, see. The water goes thick. Bring us ten of the pink stones. One in every bowl, and we won\'t need a bath.'],
  ['c_wait_01', 'C', 'bowl_chief', '[sleepy] Ten pink stones, dry one. Count them on your fins.'],
  ['c_trade_01', 'C', 'bowl_chief', '[a long delighted gurgle] Ohhh. Oh, it\'s warm. [amazed] It\'s warm in my head!'],
  ['c_trade_02', 'C', 'bowl_chief', '[calling out, happy] Everybody out of the bath! Tip it up! Give the dry one his big bowl.'],
  ['c_after_01', 'C', 'bowl_chief', '[contented bubbling] Don\'t talk to me. I\'m warm.'],
  ['h_01', 'H', 'bowl_bather', '[drowsy, slurring] I\'m not getting out. I\'ve been in here since the last moon. My legs have gone soft. [sighs happily] Lovely.'],
  ['h_02', 'H', 'bowl_bather', '[barely awake] If you\'re getting in, you go at the cold end.'],
  ['f_01', 'F', 'bowl_fisher', '[quick, jumpy] I fish. Not for fish! We ARE fish. I fish for things. Yesterday I caught a boot with GOINT on it. [beat, puzzled] It had a foot in it. Not a fish foot.'],
  ['p_f_01', 'P', 'bowl_fisher', '[dry] Throw that one back.'],
  ['f_02', 'F', 'bowl_fisher', '[nervous laugh] I did. Something else ate it.'],
  ['j_01', 'J', 'bowl_kid', '[excited, loud] Why\'s your head got no water on it? Did it fall off? Mine fell off once! Mum put it back on!'],
  ['j_02', 'J', 'bowl_kid', '[matter-of-fact] You should get a bowl. Then you\'d be handsome.'],
  ['p_j_01', 'P', 'bowl_kid', '[a beat, dry] I\'ll think about it.'],
  // ---- the Mossback ticks (2026-11-28): the matron carries their story; the engine core in Mother's throat, fourteen crystals
  ['m_meet_01', 'M', 'moss_matron', '[shrill, outraged] Off! Off, off, you\'re too heavy! You\'re squashing Mother! [sulky] ...Oh, fine. Stay. But walk soft.'],
  ['p_m_01', 'P', 'moss_matron', '[flat] She\'s a toad.'],
  ['m_meet_02', 'M', 'moss_matron', '[deeply offended] She is MOTHER. She\'s been asleep forever, and she\'s going to sleep forever, and we live on her, and that\'s the whole world.'],
  ['m_meet_03', 'M', 'moss_matron', '[whining, worried] Only now she\'s got a cough. The sky-thing\'s shiny heart fell down and she swallowed it in her sleep. It\'s stuck. She coughs all night and our houses fall over.'],
  ['p_m_02', 'P', 'moss_matron', 'I\'ll take it off your hands.'],
  ['m_meet_04', 'M', 'moss_matron', '[sniffs, bossy] Pink stones are good for coughs. Everybody knows that. Fourteen. Put them where she breathes and she\'ll bring it up.'],
  ['m_wait_01', 'M', 'moss_matron', '[impatient whine] Fourteen pink stones! Mother can\'t wait forever. [beat] Well, she can. But WE can\'t.'],
  ['m_trade_01', 'M', 'moss_matron', '[frantic] Into her nose! Quick, into the nose, before she wakes! [beat] She won\'t wake. Quick anyway!'],
  ['m_trade_02', 'M', 'moss_matron', '[tearful with relief] She\'s breathing so quiet now. Take the heart. Take it and never bring it back.'],
  ['m_after_01', 'M', 'moss_matron', '[hissing whisper] Shh! You\'ll wake her. [beat] You won\'t. But shh.'],
  ['x_01', 'X', 'moss_whine_a', '[moaning] My house fell down again. It was a good house. It was a whole mushroom.'],
  ['x_02', 'X', 'moss_whine_a', '[suspicious whine] Are you going to fix Mother? You look like you break things.'],
  ['y_01', 'Y', 'moss_whine_b', '[starry-eyed, whiny] I found a little picture in the sky-thing. A big city all lit up, called FOINT. I\'m going to live there when I\'m bigger. [beat] When I\'m about this big. Bigger.'],
  ['p_y_01', 'P', 'moss_whine_b', '[dry] It\'s not that great.'],
  ['y_02', 'Y', 'moss_whine_b', '[smug] You\'re only saying that because you\'re jealous.'],
  ['n_01', 'N', 'moss_nymph', '[tiny, piping, cheerful] I bit Mother. She didn\'t notice. I bite her every day.'],
  ['n_02', 'N', 'moss_nymph', '[generous] Do you want to bite her too? You can have a little bit.'],
  ['p_n_01', 'P', 'moss_nymph', '[flat] No.'],
  // ---- the ship (2026-11-28): Prog alone
  ['p_ship_01', 'P', 'ship', '[low, looking it over] Somebody\'s been taking this apart.'],
  ['p_ship_02', 'P', 'ship', '[to himself] Still missing pieces.'],
  ['p_ship_03', 'P', 'ship', '[quiet, satisfied] That\'ll hold.'],
  ['p_fly_01', 'P', 'ship', '[a long tired sigh, then quietly] ...Home.'],
];
const TAKES = [...new Set(LINES.map((L) => L[2]))];
const strip = (s) => s.replace(/\[[^\]]*\]\s*/g, '').replace(/\s+/g, ' ').trim();
const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);

fs.mkdirSync(OUT, { recursive: true });
fs.mkdirSync(SCRATCH, { recursive: true });
const manifest = { takes: [] };
let asked = 0;
for (const take of TAKES) {
  if (only && !only.includes(take)) continue;
  const lines = LINES.filter((L) => L[2] === take);
  const raw = path.join(SCRATCH, take + '.wav');
  manifest.takes.push({ take, wav: raw, lines: lines.map(([id, , , tts]) => ({ id, text: tts, out: path.join(OUT, id + '.wav'), ...(CUT_AT[id] ? { at: CUT_AT[id] } : {}) })) });
  if (!force && !only && fs.existsSync(raw)) continue;
  if (args.includes('--cut-only')) continue;
  const whos = [...new Set(lines.map((L) => L[1]))];
  if (whos.length > 2) throw new Error('take ' + take + ' has more than two speakers');
  const two = whos.length === 2;
  const style = whos.map((w) => (w === 'P' ? PROG : CHAR[w])).join('\n') + [...new Set(whos.map((w) => SPECIES[w]).filter(Boolean))].map((t) => '\n' + t).join('') + '\nScene: ' + SCENE[take]
    + (TAKE_NOTE[take] ? '\n' + TAKE_NOTE[take] : '') + '\nEach line is its own moment: leave a long silent pause (about two seconds) after every line.';
  const text = lines.map(([, who, , tts]) => (two ? WHO[who].speaker + ': ' : '') + tts + ' [long pause]').join('\n');
  const voiceArgs = two ? ['--speakers', whos.map((w) => WHO[w].speaker + '=' + WHO[w].voice).join(',')] : ['--voice', WHO[whos[0]].voice];
  const cmd = [path.join(ROOT, 'tools/apis.mjs'), 'gemini', 'tts', text, '--style', style, '--out', raw, ...voiceArgs];
  for (let attempt = 1; ; attempt++) {
    if (asked++ > 0) sleep(21000);      // (3 requests a minute)
    const r = spawnSync('node', cmd, { stdio: 'inherit', cwd: ROOT });
    if (r.status === 0) break;
    if (attempt >= 3) {
      console.log('take ' + take + ' not voiced (quota?): run again later');
      break;
    }
    sleep(40000);
  }
}
manifest.takes = manifest.takes.filter((t) => fs.existsSync(t.wav));
const man = path.join(SCRATCH, 'manifest.json');
fs.writeFileSync(man, JSON.stringify(manifest, null, 1));
if (manifest.takes.length) {
  const cut = spawnSync('python', ['-I', CUT, man], { stdio: 'inherit', cwd: ROOT });
  if (cut.status !== 0) throw new Error('cut.py failed');
}
const esc = (s) => s.replace(/\\/g, '\\\\').replace(/"/g, '\\"');
const rows = LINES.map(([id, who, , tts, sub]) => `\t"${id}": ["${WHO[who].name}", "${esc(sub || strip(tts))}"],`);
fs.writeFileSync(GD, `class_name SwLines
extends RefCounted
## The swamp's voiced lines: who says each and its subtitle. GENERATED by tools/swamp_voice/build.mjs (edit the lines there and run it: it voices them into assets/sfx/swamp/<id>.wav).

const DIR := "res://assets/sfx/swamp/"
const LINES := {
${rows.join('\n')}
}


## The recording of a line (null if it has not been voiced).
static func clip(id: String) -> AudioStream:
\tvar p := DIR + id + ".wav"
\treturn load(p) if ResourceLoader.exists(p) else null


static func who(id: String) -> String:
\treturn String((LINES.get(id, ["", ""]) as Array)[0])


static func text(id: String) -> String:
\treturn String((LINES.get(id, ["", ""]) as Array)[1])


## A line for the shared dialogue (core/dialogue.gd): its subtitle, its clip if voiced, and for Prog's own lines \`who\` (his mouth stays shut on the talker).
static func talk(id: String) -> Dictionary:
\tvar L := {"text": text(id)}
\tvar p := DIR + id + ".wav"
\tif ResourceLoader.exists(p):
\t\tL["clip"] = p
\tif who(id) == "PROG":
\t\tL["who"] = Dialogue.player_name()
\treturn L
`);
console.log(`${LINES.length} line(s); wrote ${path.relative(ROOT, GD)}`);
if (!args.includes('--no-import')) spawnSync('node', [path.join(ROOT, 'tools/import.mjs')], { stdio: 'inherit', cwd: ROOT });
