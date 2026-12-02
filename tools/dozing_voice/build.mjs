// Voices THE DOZING HILLS' Tenders (level `dozing-hills`, levels/dozing_hills/dh_tenders.gd) with Gemini 3.1 Flash TTS:
//   node tools/dozing_voice/build.mjs [--force] [--only id,id]
// One request per line (the free tier allows about 10 a day and 3 a minute: it waits 22 s between requests), written straight to assets/sfx/dozing_hills/voice/<id>.wav.
// A line already there is not asked for again unless --force or --only names it. The subtitles are in dh_tenders.gd (the text without its [tags]).
// One voice per character, none shared with another NPC (checked against every other voice tool's picks, 2026-11-30): Old Wobbin = Callirrhoe, Pim = Erinome,
// Granny Hush = Gacrux, Tamsel = Sulafat, Wisp = Aoede (2026-12-01, the rest of the level; Dob is a baby and only babbles, unvoiced).
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '../..');
const OUT = path.join(ROOT, 'assets/sfx/dozing_hills/voice');
const args = process.argv.slice(2);
const force = args.includes('--force');
const only = args.includes('--only') ? args[args.indexOf('--only') + 1].split(',') : null;

const TENDERS = 'The TENDERS: a small round folk, egg-shaped with big eyes and nightcaps, who live on the back of a giant creature that has been asleep for longer than anyone remembers. '
  + 'They comb its fur and sing it lullabies so it stays asleep. Soft, warm, unhurried country folk; they talk quietly so as not to wake it.';
const WHO = {
  E: { voice: 'Callirrhoe', style: TENDERS + ' OLD WOBBIN, the eldest: very old, kindly, a little creaky and very sleepy, half whispering, warm and grandfatherly, '
    + 'speaking to a small quiet visitor in front of his tower at sunset. Never loud.' },
  P: { voice: 'Erinome', style: TENDERS + ' PIM: young, bright and chatty, a bit scatterbrained; she has just tumbled out of a dream bubble on an island at sunset, still groggy, '
    + 'then gets worried. Sweet and quick.' },
  H: { voice: 'Gacrux', style: TENDERS + ' GRANNY HUSH, the bell-keeper of the hamlet: an old, warm, brisk grandmother who rings the lullaby bells every night. '
    + 'Kind but no-nonsense, a little breathless, speaking softly at night under a big moon to a small brave visitor at her tower door.' },
  T: { voice: 'Sulafat', style: TENDERS + ' TAMSEL, a fur-comber: friendly, fussy and a bit flustered, worried that the giant keeps twitching in its sleep. '
    + 'Speaking quietly at night by a moonlit lake shore.' },
  W: { voice: 'Aoede', style: TENDERS + ' WISP: a dreamy, airy young Tender who has just woken up inside a floating dream bubble on a hilltop at night. '
    + 'Soft, floaty, happy, a little sleepy.' },
};
const LINES = [
  ['e_01', 'E', '[whispers] Shh, shh! Not so loud, little one. The hills are sleeping.'],
  ['e_02', 'E', 'Its bad dreams are out again, the grumpy little things. [chuckles] Pop one and it turns back into a good dream. See? Beads!'],
  ['e_03', 'E', "The crusty ones won't feel that little gun of yours. [laughs softly] Give 'em a spin, like a top!"],
  ['e_04', 'E', '[sighs] And if you see Pim, send her home. She went out to the island tower to sing it a lullaby, and that was hours ago.'],
  ['e_05', 'E', "[whispers] When it breathes in, the knolls come up to meet you. Hop while they're high."],
  ['p_01', 'P', '[yawns] Huh? Oh! I fell asleep inside one of its dreams. It was about soup. [giggles] A really, really big soup.'],
  ['p_02', 'P', '[gasps] Wait. Where are the bells? The lullaby bells were right here!'],
  ['p_03', 'P', "[shouting] Hey! Those are ours! Without the bells it's going to wake up!"],
  ['p_04', 'P', '[worried] Please get the bells back before it wakes up!'],
  // (2026-12-01, the rest of the level: most needed first, the free tier makes about ten a day)
  ['h_02', 'H', "My bells! Oh, you clever thing. [whispers] But listen... hear how it's grumbling?"],
  ['h_03', 'H', "The bells have to ring from the crown, up on the bridge of its nose. That's where a lullaby carries."],
  ['h_04', 'H', "And the only way up is a yawn. It won't yawn with all those bad dreams crowding under its chin. Pop them, and its breath will carry you up. [laughs softly] Hold on to your little hat!"],
  ['h_01', 'H', "[gasps] Oh! Did you see it? That long-legged rascal has my lullaby bells. Catch it, dear, quick as you can!"],
  ['t_01', 'T', "It won't settle! Can you feel it twitching? Burrs. [sighs] Five of them, stuck in its fur where it can't scratch."],
  ['t_02', 'T', "You've got a blade. Cut them out for me? I'll make it worth your while."],
  ['t_04', 'T', "[happy] Oh, listen to it sigh! Here: the key to the old chest on the hamlet's terrace. It's been stuck shut since my granny lost it."],
  ['w_01', 'W', "[yawns] Mmh... I dreamt I could fly. Then I could! Then I was in a bubble."],
  ['w_02', 'W', "Thank you! If you're after the bells, Granny Hush rings them. She's at the big tower."],
  ['h_06', 'H', "[whispers] Listen to it. Sleeping like a baby."],
  ['e_03b', 'E', "The crusty ones won't feel that little gun of yours. [chuckles] Crack the shell with that blade, then pop what's inside!"],
  ['h_05', 'H', "Under its chin, dear. Pop the bad dreams, then ride the yawn."],
  ['t_05', 'T', "The chest's on the hamlet's terrace, past the big tower. Go on!"],
];

fs.mkdirSync(OUT, { recursive: true });
let asked = 0;
for (const [id, who, text] of LINES) {
  const out = path.join(OUT, id + '.wav');
  const want = only ? only.includes(id) : (force || !fs.existsSync(out));
  if (!want) {
    console.log('have', id);
    continue;
  }
  if (asked > 0) {
    spawnSync(process.execPath, ['-e', 'setTimeout(()=>{}, 22000)']);
  }
  asked++;
  const W = WHO[who];
  const r = spawnSync(process.execPath, [path.join(ROOT, 'tools/apis.mjs'), 'gemini', 'tts', text, '--style', W.style, '--voice', W.voice, '--out', out],
    { encoding: 'utf8', cwd: ROOT });
  const ok = r.status === 0 && fs.existsSync(out) && fs.statSync(out).size > 2000;
  console.log(ok ? 'made' : 'FAILED', id, ok ? '' : (r.stderr || r.stdout || '').slice(-400));
  if (!ok && /quota|429|RESOURCE_EXHAUSTED/i.test((r.stderr || '') + (r.stdout || ''))) {
    console.log('out of quota for today: run again later, it picks up where it stopped');
    break;
  }
}
