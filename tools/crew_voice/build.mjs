// Voices the FOINT site crew (the Pervert Palace's FointGoon costumes crew, crew_hod, foreman) with Gemini 3.1 Flash TTS and writes the bank the game reads:
//   node tools/crew_voice/build.mjs [--force] [--only take,take] [--cut-only] [--no-import] [--dry]
// Eight crewmen, one Gemini voice each (CLAUDE.md: one voice per character). Each TAKE is ONE two-speaker Gemini request (the free tier allows 3 requests a minute and
// about 10 a day): two crewmen's barks, a long pause apart, in fight order. Raw takes go to F:/prog-godot-cache/crew-voice/ (skipped when there, unless --force or named
// in --only); cut.py (faster-whisper word timings) cuts them into assets/sfx/crew/<id>.wav and measures each line (length, jaw envelope, words heard, a speaker check);
// then enemies/foint_goon_voices.gd (generated: voices, bark lines, scripted lines) and node tools/import.mjs. A line whisper could not hear is left out of the bank
// and listed at the end (voice it again with --only <take> --force, or drop it); lines whose timbre sits nearer the take's other speaker are listed to listen to.
// A line is [id, voice, kind, tts text with audio tags, subtitle (optional: the tts text without its [tags])]. kind is the bark kind (Barks.say) or "talk" / "shout"
// for a scripted line a level cues itself (FointGoonVoices.SCRIPT, FointGoon.say_line).
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '../..');
const OUT = path.join(ROOT, 'assets/sfx/crew');
const GD = path.join(ROOT, 'enemies/foint_goon_voices.gd');
const SCRATCH = process.env.CREW_VOICE_SCRATCH || 'F:/prog-godot-cache/crew-voice';
const args = process.argv.slice(2);
const force = args.includes('--force');
const only = args.includes('--only') ? args[args.indexOf('--only') + 1].split(',') : null;

// voice id -> costume, subtitle name ('' keeps the goon's own), Gemini voice, speaker label in the take, who he is (the --style)
const VOICES = {
  foreman: { costume: 'foreman', name: '', gemini: 'Charon', label: 'Foreman',
    who: 'The FOREMAN: the site boss, a barrel-chested man in his late fifties, hoarse and gravelly from thirty years of shouting over jackhammers. Gruff, bossy and territorial about HIS site, '
      + 'obsessed with the schedule, permits and the union rulebook. Deadpan and bored when calm; a red-faced, cracking bellow when angry.' },
  lou: { costume: 'crew_hod', name: 'BIG LOU', gemini: 'Enceladus', label: 'Lou',
    who: 'BIG LOU: a huge, slow, gentle hod carrier in his forties who hauls bricks up ladders all night. Always out of breath, breathy and heavy, a soft-spoken big lug who stays weirdly polite even while he hurls bricks at people.' },
  joe: { costume: 'crew', name: 'RIVET JOE', gemini: 'Orus', label: 'Joe',
    who: 'RIVET JOE: a cocky, aggressive steelworker in his thirties, a loudmouth hothead with a thick working-class city accent who has been itching for a fight all shift and loves his nail gun. Brash, macho, mean, enjoying himself.' },
  kid: { costume: 'crew', name: 'SITE CREW', gemini: 'Puck', label: 'Kid',
    who: 'THE KID: a nineteen-year-old apprentice in his first week on the job. Eager, jumpy and nervous, talks too fast, and his voice cracks when he gets scared. Nobody on the crew knows his name.' },
  sal: { costume: 'crew', name: 'SAL', gemini: 'Algieba', label: 'Sal',
    who: 'SAL: a sardonic, world-weary veteran in his sixties, thirty years on the job and eight months from his pension. A dry, sarcastic old-school wiseguy with a gravelly city accent who has seen it all and is unimpressed by everything.' },
  skip: { costume: 'crew', name: 'SCAFFOLDER', gemini: 'Umbriel', label: 'Skip',
    who: 'SKIP, THE SCAFFOLDER: a laid-back, slow-talking slacker in his twenties with stoner energy, sulking because the trespassers interrupted his break. Drawling, mellow, sighing, calls everyone dude.' },
  fixer: { costume: 'crew', name: 'STEEL FIXER', gemini: 'Iapetus', label: 'Fixer',
    who: 'THE STEEL FIXER: an uptight, by-the-book site-safety fanatic in his forties who quotes regulations and is personally offended by every safety violation. Clipped and precise, shrill and indignant when outraged.' },
  brickie: { costume: 'crew_hod', name: 'BRICKIE', gemini: 'Schedar', label: 'Brickie',
    who: 'THE BRICKIE: a crusty old bricklayer in his sixties with a smoker\'s rasp, grumpy and proud of every brick he lays, and resentful that he has to waste good bricks throwing them at people.' },
};
const SCENE = 'A cartoon sci-fi comedy action game. Night shift on a construction site: an obnoxious livestreamer in a rubber human suit and his cameraman (a big, tired, bald, middle-aged man '
  + 'carrying the stream camera) have broken in and are climbing the scaffolding and the crane. The crew are union construction workers, furious about it, fighting them with nail guns and '
  + 'thrown bricks across the scaffolds and the concrete decks. These are short combat barks shouted across a noisy site, as in an action game: loud, punchy and full of character.';

const LINES = [
  // ---- THE FOREMAN (Charon): the talk at the gate (palace_level.gd's _add_talker and _sambo_runs), then his barks. He runs for the air horn on alert.
  ['foreman_gate_01', 'foreman', 'talk', '[bored, deadpan] Whoa, whoa. Site\'s closed. Hard hats only.'],
  ['foreman_gate_02', 'foreman', 'talk', '[sarcastic, squinting] Up the crane. Sure. You and the guy in the... [short pause] what is that? A skin suit?'],
  ['foreman_gate_03', 'foreman', 'talk', '[firm, flat] No cameras, no civilians, no rubber guys. Union rule. Turn around.'],
  ['foreman_gate_04', 'foreman', 'shout', '[furious bellow] HEY! GET OFF MY SCAFFOLD!'],
  ['foreman_alert_01', 'foreman', 'alert', '[shouting] That\'s it! I\'m hittin\' the horn!'],
  ['foreman_alert_02', 'foreman', 'alert', '[shouting] Nobody climbs my crane! NOBODY!'],
  ['foreman_alert_03', 'foreman', 'alert', '[shouting, running] Stop work! STOP WORK!'],
  ['foreman_alarm_01', 'foreman', 'alarm', '[bellowing] Everybody up! We got trespassers!'],
  ['foreman_alarm_02', 'foreman', 'alarm', '[bellowing] All hands! Drop your tools and get \'em!'],
  ['foreman_shoot_01', 'foreman', 'shoot', '[shouting] I got a permit for this! Somewhere!'],
  ['foreman_shoot_02', 'foreman', 'shoot', '[shouting] Back off! I\'m management!'],
  ['foreman_shoot_03', 'foreman', 'shoot', '[furious] Off my site! OFF!'],
  ['foreman_mate_01', 'foreman', 'mate', '[shouting] That was my best guy, you son of a bitch!'],
  ['foreman_mate_02', 'foreman', 'mate', '[anguished] Who\'s gonna finish the pour now?!'],
  ['foreman_pain_01', 'foreman', 'pain', '[pained] Agh! That\'s a lost-time injury!'],
  ['foreman_pain_02', 'foreman', 'pain', '[grunts] Twenty-six years! Never a scratch!'],
  ['foreman_pain_03', 'foreman', 'pain', '[pained, outraged] My clipboard! You shot my clipboard!'],
  ['foreman_die_01', 'foreman', 'die', '[weakly, dying] We were... two weeks... ahead of schedule...'],
  ['foreman_die_02', 'foreman', 'die', '[dying] Somebody... sign... my timesheet...'],
  // ---- BIG LOU (Enceladus), hod carrier: his "shoot" is a thrown brick
  ['lou_alert_01', 'lou', 'alert', '[out of breath] Oh, hey. Hey! You can\'t be up here, buddy.'],
  ['lou_alert_02', 'lou', 'alert', '[panting, dismayed] Aw, I just carried all these up...'],
  ['lou_alert_03', 'lou', 'alert', '[slow, heavy] Somebody\'s on the deck. [short pause] I got bricks.'],
  ['lou_move_01', 'lou', 'move', '[panting] Hang on. Hang on. Comin\' up.'],
  ['lou_move_02', 'lou', 'move', '[grunts] Bringin\' more bricks!'],
  ['lou_shoot_01', 'lou', 'shoot', '[grunts with effort] Sorry! Brick!'],
  ['lou_shoot_02', 'lou', 'shoot', '[politely, then a grunt] Heads up, buddy!'],
  ['lou_shoot_03', 'lou', 'shoot', '[grunts] Here. Have a brick.'],
  ['lou_shoot_04', 'lou', 'shoot', '[apologetic] This one\'s gonna hurt. Sorry.'],
  ['lou_mate_01', 'lou', 'mate', '[upset] Aw, no. He was gonna buy me lunch.'],
  ['lou_mate_02', 'lou', 'mate', '[angry, rumbling] Hey! That\'s my buddy!'],
  ['lou_pain_01', 'lou', 'pain', '[grunts] Oof. Right in the hod.'],
  ['lou_pain_02', 'lou', 'pain', '[pained] Ow! Okay. Now I\'m mad.'],
  ['lou_pain_03', 'lou', 'pain', '[groans] My back. There goes my back.'],
  ['lou_die_01', 'lou', 'die', '[weakly] Tell the guys... I carried my share...'],
  ['lou_die_02', 'lou', 'die', '[slowly, falling] Timberrr...', 'Timber...'],
  // ---- RIVET JOE (Orus): the hothead
  ['joe_alert_01', 'joe', 'alert', '[shouting] Oh, it is fuckin\' ON, Spielberg!'],
  ['joe_alert_02', 'joe', 'alert', '[aggressive] Hey! Camera guy! You lost?!'],
  ['joe_alert_03', 'joe', 'alert', '[gleeful] Finally! Some action on this shift!'],
  ['joe_move_01', 'joe', 'move', '[shouting] Go round the core! Box \'em in!'],
  ['joe_move_02', 'joe', 'move', '[shouting] I\'m goin\' up! Cover me!'],
  ['joe_shoot_01', 'joe', 'shoot', '[shouting] Eat nails, baldy!'],
  ['joe_shoot_02', 'joe', 'shoot', '[laughs, taunting] Smile for the camera!'],
  ['joe_shoot_03', 'joe', 'shoot', '[shouting] Get the fuck off my steel!'],
  ['joe_reload_01', 'joe', 'reload', '[shouting] New strip! Gimme a sec!'],
  ['joe_reload_02', 'joe', 'reload', '[annoyed] Jammed! Son of a bitch!'],
  ['joe_mate_01', 'joe', 'mate', '[shouting] Man down! Stop the pour!'],
  ['joe_mate_02', 'joe', 'mate', '[enraged] Oh, you\'re DEAD, camera guy!'],
  ['joe_pain_01', 'joe', 'pain', '[pained] Agh! That\'s comin\' outta your wages!'],
  ['joe_pain_02', 'joe', 'pain', '[grunts, taunting] Is that all you got, grandpa?!'],
  ['joe_pain_03', 'joe', 'pain', '[pained] Ow! Ow! I\'m callin\' the union!'],
  ['joe_die_01', 'joe', 'die', '[dying] Double time... for this...'],
  ['joe_die_02', 'joe', 'die', '[weakly] Tell the shop steward... I went out swingin\'...'],
  // ---- THE KID (Puck): the apprentice nobody knows the name of (his subtitle says SITE CREW)
  ['kid_alert_01', 'kid', 'alert', '[nervous] Uh, guys? GUYS! There\'s a dude on the crane!'],
  ['kid_alert_02', 'kid', 'alert', '[excited] Whoa! Am I on the stream? Hi, Mom!'],
  ['kid_alert_03', 'kid', 'alert', '[voice cracking] Hey! You can\'t be here! [short pause] I think!'],
  ['kid_move_01', 'kid', 'move', '[nervous] I\'ll, uh... I\'ll go left! Which way\'s left?'],
  ['kid_move_02', 'kid', 'move', '[eager] On it, boss! Where am I going?'],
  ['kid_shoot_01', 'kid', 'shoot', '[panicky] Sorry! Sorry! It\'s my job!'],
  ['kid_shoot_02', 'kid', 'shoot', '[excited] Did I get him? I think I got him!'],
  ['kid_shoot_03', 'kid', 'shoot', '[shouting, voice cracking] Get off our crane!'],
  ['kid_reload_01', 'kid', 'reload', '[panicky] How do you load this thing?!'],
  ['kid_reload_02', 'kid', 'reload', '[nervous] Nails! Who took my nails?!'],
  ['kid_mate_01', 'kid', 'mate', '[terrified] Oh my god, they got him! They GOT him!'],
  ['kid_mate_02', 'kid', 'mate', '[shaken] I didn\'t sign up for this! It\'s my first week!'],
  ['kid_pain_01', 'kid', 'pain', '[yelps] OW! Fuck! Sorry! FUCK!'],
  ['kid_pain_02', 'kid', 'pain', '[whimpers] Ow. Okay. Ow. Is that blood?'],
  ['kid_pain_03', 'kid', 'pain', '[pained] I\'m not even in the union yet!'],
  ['kid_die_01', 'kid', 'die', '[weakly] Nobody... even knew... my name...'],
  ['kid_die_02', 'kid', 'die', '[faint] Tell my mom... I was on the stream...'],
  // ---- SAL (Algieba): the old wiseguy
  ['sal_alert_01', 'sal', 'alert', '[sardonic] Thirty years on the job. Never seen a rubber man.'],
  ['sal_alert_02', 'sal', 'alert', '[unimpressed] Oh, look. Content creators. Wonderful.'],
  ['sal_alert_03', 'sal', 'alert', '[shouting] Hey! Who let the circus in?!'],
  ['sal_move_01', 'sal', 'move', '[calm] Take the stairs. I\'ll get the hoist.'],
  ['sal_move_02', 'sal', 'move', '[grumbling] Somebody flank \'em, I got a bad knee.'],
  ['sal_shoot_01', 'sal', 'shoot', '[shouting] Here\'s your content!'],
  ['sal_shoot_02', 'sal', 'shoot', '[mocking] Like and subscribe, ya bum!'],
  ['sal_shoot_03', 'sal', 'shoot', '[shouting] How\'s that for engagement?!'],
  ['sal_reload_01', 'sal', 'reload', '[sighs] Changin\' strips. Nobody touch me.'],
  ['sal_reload_02', 'sal', 'reload', '[annoyed] Hang on, she\'s empty.'],
  ['sal_mate_01', 'sal', 'mate', '[angry] That\'s a stop-work order, you animals!'],
  ['sal_mate_02', 'sal', 'mate', '[grim] He had eight months to his pension.'],
  ['sal_pain_01', 'sal', 'pain', '[pained] Agh! My good knee!'],
  ['sal_pain_02', 'sal', 'pain', '[grunts] Workers\' comp. WORKERS\' COMP!'],
  ['sal_pain_03', 'sal', 'pain', '[pained] That\'s goin\' on the board, pal!'],
  ['sal_die_01', 'sal', 'die', '[wheezing] Thirty years... for this...'],
  ['sal_die_02', 'sal', 'die', '[weakly, sardonic] Put me down... as a no-show...'],
  // ---- SKIP, THE SCAFFOLDER (Umbriel): on his break
  ['skip_alert_01', 'skip', 'alert', '[groans] Aw, man. I was on my break, dude.'],
  ['skip_alert_02', 'skip', 'alert', '[lazy] Ugh. Okay. Who\'s the guy in the onesie?'],
  ['skip_alert_03', 'skip', 'alert', '[annoyed] Dude. DUDE. That\'s my scaffold.'],
  ['skip_move_01', 'skip', 'move', '[reluctant sigh] Fine. I\'ll go up. Again.'],
  ['skip_move_02', 'skip', 'move', '[sighs] Cuttin\' \'em off at the hoist. Whatever.'],
  ['skip_shoot_01', 'skip', 'shoot', '[lazy] Pew pew, man. Nails.'],
  ['skip_shoot_02', 'skip', 'shoot', '[annoyed] Hold still, dude. My shift ends at six.'],
  ['skip_shoot_03', 'skip', 'shoot', '[drawling] Get off the scaffold, bro.'],
  ['skip_reload_01', 'skip', 'reload', '[sighs] Outta nails. Classic.'],
  ['skip_reload_02', 'skip', 'reload', '[lazy] Hang on. Loadin\'. Chill.'],
  ['skip_mate_01', 'skip', 'mate', '[stunned] Whoa. They totally killed him, man.'],
  ['skip_mate_02', 'skip', 'mate', '[groans] Aw, now we\'re gonna be here all night!'],
  ['skip_pain_01', 'skip', 'pain', '[pained] Ow! Dude! Not cool!'],
  ['skip_pain_02', 'skip', 'pain', '[groans] That totally harshed my whole shift.'],
  ['skip_pain_03', 'skip', 'pain', '[pained] Ow. Okay. I\'m takin\' my fifteen.'],
  ['skip_die_01', 'skip', 'die', '[fading] Tell the foreman... I\'m takin\'... a long break...'],
  ['skip_die_02', 'skip', 'die', '[weakly] Bummer... dude...'],
  // ---- THE STEEL FIXER (Iapetus): site safety
  ['fixer_alert_01', 'fixer', 'alert', '[outraged] Unauthorized personnel on an active deck!'],
  ['fixer_alert_02', 'fixer', 'alert', '[shouting] No hard hat! NO HARD HAT!'],
  ['fixer_alert_03', 'fixer', 'alert', '[shrill] Fall hazard! You are a FALL HAZARD!'],
  ['fixer_move_01', 'fixer', 'move', '[shouting] Securing the stairwell!'],
  ['fixer_move_02', 'fixer', 'move', '[shouting] I\'ll take the east side! Mind the open edge!'],
  ['fixer_shoot_01', 'fixer', 'shoot', '[shouting] Code violation! CODE VIOLATION!'],
  ['fixer_shoot_02', 'fixer', 'shoot', '[shouting] Three points of contact, pal!'],
  ['fixer_shoot_03', 'fixer', 'shoot', '[angry] That\'s a safety citation!'],
  ['fixer_reload_01', 'fixer', 'reload', '[clipped] Reloading! Muzzle down! Muzzle DOWN!'],
  ['fixer_reload_02', 'fixer', 'reload', '[quick] New strip! Clear my line of fire!'],
  ['fixer_mate_01', 'fixer', 'mate', '[shouting] Man down! Where\'s the first aider?!'],
  ['fixer_mate_02', 'fixer', 'mate', '[outraged] That\'s a reportable incident!'],
  ['fixer_pain_01', 'fixer', 'pain', '[pained] Agh! I\'m logging this!'],
  ['fixer_pain_02', 'fixer', 'pain', '[pained, shrill] Unsafe act! Unsafe ACT!'],
  ['fixer_pain_03', 'fixer', 'pain', '[grunts] That was a near miss. [short pause] No. That was a hit.'],
  ['fixer_die_01', 'fixer', 'die', '[weakly] Four hundred days... without an accident...'],
  ['fixer_die_02', 'fixer', 'die', '[weakly] Reset... the sign...'],
  // ---- THE BRICKIE (Schedar), hod carrier: his "shoot" is a thrown brick
  ['brickie_alert_01', 'brickie', 'alert', '[gruff] Hey! You\'re standin\' on a fresh course!'],
  ['brickie_alert_02', 'brickie', 'alert', '[gruff, shouting] Hey! Off my wall!'],
  ['brickie_alert_03', 'brickie', 'alert', '[grumbling] Forty years layin\' brick. Now this.'],
  ['brickie_move_01', 'brickie', 'move', '[gruff] Gettin\' the high ground!'],
  ['brickie_move_02', 'brickie', 'move', '[shouting] More bricks! Up here!'],
  ['brickie_shoot_01', 'brickie', 'shoot', '[shouting] Special delivery!'],
  ['brickie_shoot_02', 'brickie', 'shoot', '[grunts] Catch!'],
  ['brickie_shoot_03', 'brickie', 'shoot', '[gruff] That\'s a good brick! Don\'t waste it!'],
  ['brickie_shoot_04', 'brickie', 'shoot', '[shouting] Mind your head!'],
  ['brickie_mate_01', 'brickie', 'mate', '[shouting] Stop the job! STOP THE JOB!'],
  ['brickie_mate_02', 'brickie', 'mate', '[angry] You\'ll pay for that! With interest!'],
  ['brickie_pain_01', 'brickie', 'pain', '[pained] Agh! My throwin\' arm!'],
  ['brickie_pain_02', 'brickie', 'pain', '[groans] My knees, man!'],
  ['brickie_pain_03', 'brickie', 'pain', '[gruff, pained] That one\'s comin\' outta your hide!'],
  ['brickie_die_01', 'brickie', 'die', '[weakly] Should\'ve... stayed a plumber...'],
  ['brickie_die_02', 'brickie', 'die', '[weakly] Lay me... in mortar...'],
];

// the takes: [take id, the two voices, a note for the take (optional)]. Lines go in fight order (KIND_ORDER), the two men alternating within a kind.
const TAKES = [
  ['foreman_lou', ['foreman', 'lou'], 'The foreman\'s first four lines come before the fight, at the site gate: he is standing in the way of the streamer and the cameraman, calm, deadpan, bored and '
    + 'unimpressed; the fourth is a sudden furious bellow as the streamer runs past him. Then the fight starts and he runs for the air horn on his hut.'],
  ['joe_kid', ['joe', 'kid']],
  ['sal_skip', ['sal', 'skip']],
  ['fixer_brickie', ['fixer', 'brickie']],
];
// Lines placed by hand where whisper's timing of the take went wrong: id -> [start, end] in seconds of its take (found with whisper on that stretch alone)
const AT = {
};
const KIND_ORDER = ['talk', 'shout', 'alert', 'alarm', 'move', 'shoot', 'reload', 'mate', 'pain', 'die'];
const SCRIPTED = new Set(['talk', 'shout']);      // not barks: a level cues them (kind for the jaw: shout = alert)

const strip = (t) => t.replace(/\[[^\]]*\]\s*/g, '').replace(/\s+/g, ' ').trim();
const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
const BY_ID = Object.fromEntries(LINES.map((L) => [L[0], L]));
for (const L of LINES) if (!VOICES[L[1]] || !KIND_ORDER.includes(L[2])) throw new Error('bad line ' + L[0]);
if (new Set(LINES.map((L) => L[0])).size !== LINES.length) throw new Error('repeated line id');

function takeLines(voices) {
  const out = [];
  for (const kind of KIND_ORDER) {
    const per = voices.map((v) => LINES.filter((L) => L[1] === v && L[2] === kind));
    for (let i = 0; i < Math.max(...per.map((p) => p.length)); i++) for (const p of per) if (p[i]) out.push(p[i]);
  }
  return out;
}

fs.mkdirSync(OUT, { recursive: true });
fs.mkdirSync(SCRATCH, { recursive: true });
const manifest = { takes: [] };
let asked = 0;
for (const [take, voices, note] of TAKES) {
  const lines = takeLines(voices);
  const raw = path.join(SCRATCH, take + '.wav');
  manifest.takes.push({ take, wav: raw, speakers: voices, lines: lines.map(([id, v, , tts]) => ({ id, spk: v, text: tts, out: path.join(OUT, id + '.wav'), ...(AT[id] ? { at: AT[id] } : {}) })) });
  const style = voices.map((v) => VOICES[v].who).join('\n') + '\nScene: ' + SCENE + (note ? '\n' + note : '')
    + '\nEach line is its own moment: leave a long silent pause (about two seconds) after every line.';
  const text = lines.map(([, v, , tts]) => VOICES[v].label + ': ' + tts + ' [long pause]').join('\n');
  if (args.includes('--dry')) {
    console.log(`==== ${take} (${lines.length} lines)\n${style}\n#### TRANSCRIPT\n${text}\n`);
    continue;
  }
  if (!force && !(only && only.includes(take)) && fs.existsSync(raw)) continue;
  if ((only && !only.includes(take)) || args.includes('--cut-only')) continue;
  const cmd = [path.join(ROOT, 'tools/apis.mjs'), 'gemini', 'tts', text, '--style', style, '--out', raw, '--speakers', voices.map((v) => VOICES[v].label + '=' + VOICES[v].gemini).join(',')];
  for (let attempt = 1; ; attempt++) {
    if (asked++ > 0) sleep(21000);      // (3 requests a minute)
    const r = spawnSync('node', cmd, { stdio: 'inherit', cwd: ROOT });
    if (r.status === 0) break;
    if (attempt >= 2) {
      console.log('take ' + take + ' not voiced (quota?): run again later');
      break;
    }
    sleep(40000);
  }
}
if (args.includes('--dry')) process.exit(0);
manifest.takes = manifest.takes.filter((t) => fs.existsSync(t.wav));
const man = path.join(SCRATCH, 'manifest.json');
const res = path.join(SCRATCH, 'results.json');
fs.writeFileSync(man, JSON.stringify(manifest, null, 1));
const cut = spawnSync('python', ['-I', path.join(HERE, 'cut.py'), man, res], { stdio: 'inherit', cwd: ROOT });
if (cut.status !== 0) throw new Error('cut.py failed');
const R = JSON.parse(fs.readFileSync(res, 'utf8'));

// ---- the bank the game reads. A line goes in when its clip was cut and whisper heard it: at least half its words in the take, or its own transcription close to the
// script (0.45 by letters: a breathy "Oof, right in the hod" comes back as "Oh, white in the heart"). The timbre check only says what to listen to (cut.py).
const esc = (s) => s.replace(/\\/g, '\\\\').replace(/"/g, '\\"');
const dropped = [];
const listen = [];
const ok = (id) => {
  const r = R[id];
  if (!r) {
    dropped.push(`${id}: not voiced yet`);
    return false;
  }
  const bad = r.words[1] > 0 && r.words[0] / r.words[1] < 0.5 && r.sim < 0.45 ? `words ${r.words.join('/')}, alone ${r.sim} ("${r.alone}")` : '';
  if (bad) dropped.push(`${id}: ${bad}`);
  if (r.swap) listen.push(`${id} ("${r.alone}")`);
  return !bad && fs.existsSync(path.join(OUT, id + '.wav'));
};
const lineGd = ([id, , kind, tts, sub]) => `{"id": "${id}", "kind": "${kind === 'shout' ? 'alert' : kind}", "text": "${esc(sub || strip(tts))}", "dur": ${R[id].dur.toFixed(2)}, "env": "${R[id].env}"}`;
const voiceRows = Object.entries(VOICES).map(([v, V]) => `\t"${v}": ["${V.costume}", "${V.name}", "${V.gemini}"],`);
const barkRows = [];
for (const v of Object.keys(VOICES)) {
  const kinds = [];
  for (const kind of KIND_ORDER) {
    if (SCRIPTED.has(kind)) continue;
    const ls = LINES.filter((L) => L[1] === v && L[2] === kind && ok(L[0]));
    if (ls.length) kinds.push(`\t\t"${kind}": [\n${ls.map((L) => '\t\t\t' + lineGd(L) + ',').join('\n')}\n\t\t],`);
  }
  if (kinds.length) barkRows.push(`\t"${v}": {\n${kinds.join('\n')}\n\t},`);
}
const scriptRows = LINES.filter((L) => SCRIPTED.has(L[2]) && ok(L[0])).map((L) => `\t"${L[0]}": ${lineGd(L)},`);
fs.writeFileSync(GD, `class_name FointGoonVoices
extends RefCounted
## The FOINT site crew's recorded voices (FointGoon costumes crew, crew_hod, foreman). GENERATED by tools/crew_voice/build.mjs: edit the lines there and run it (it voices them into assets/sfx/crew/<id>.wav).
## Each crewman takes one voice at spawn and keeps it (FointGoon._take_voice); its lines become his bark_set, which Barks plays as recordings with the jaw on their loudness.

const DIR := "res://assets/sfx/crew/"
## voice id -> [costume, subtitle name ("" keeps the goon's own), Gemini voice]
const VOICES := {
${voiceRows.join('\n')}
}
## voice id -> bark kind -> lines. A line: id (its clip: DIR + id + ".wav"), kind, text (the subtitle), dur (seconds), env (its loudness, Barks.ENV_RATE frames a second, "a" silent .. "z" loud)
const BARKS := {
${barkRows.join('\n')}
}
## Lines a level cues itself (FointGoon.say_line): the foreman's talk at the gate
const SCRIPT := {
${scriptRows.join('\n')}
}


## The voices a costume can take ([] off the site crew).
static func voices_for(costume: String) -> Array[String]:
\tvar out: Array[String] = []
\tfor v: String in VOICES:
\t\tif String((VOICES[v] as Array)[0]) == costume and BARKS.has(v):
\t\t\tout.append(v)
\treturn out


## A line by its id (a bark or a scripted line); {} when there is none.
static func line(id: String) -> Dictionary:
\tif SCRIPT.has(id):
\t\treturn SCRIPT[id]
\tfor v: String in BARKS:
\t\tvar kinds: Dictionary = BARKS[v]
\t\tfor kind: String in kinds:
\t\t\tfor L: Dictionary in (kinds[kind] as Array):
\t\t\t\tif String(L.id) == id:
\t\t\t\t\treturn L
\treturn {}


## Every recording into the sound's voice table (Sfx.speak plays a bark's key from it), once: at the first crewman's spawn, which is at level load.
static func warm(sfx: Sfx) -> void:
\tvar ids: Array[String] = []
\tfor v: String in BARKS:
\t\tvar kinds: Dictionary = BARKS[v]
\t\tfor kind: String in kinds:
\t\t\tfor L: Dictionary in (kinds[kind] as Array):
\t\t\t\tids.append(String(L.id))
\tfor id: String in SCRIPT:
\t\tids.append(id)
\tif ids.is_empty() or sfx.voice_buf.get(ids[-1]) != null:
\t\treturn
\tvar map := {}
\tfor id in ids:
\t\tmap[id] = DIR + id + ".wav"
\tsfx.load_voices(map)
`);
const n = LINES.length - dropped.length;
console.log(`\nbank: ${n} of ${LINES.length} lines -> ${path.relative(ROOT, GD)}`);
if (dropped.length) console.log('left out (voice again or drop):\n  ' + dropped.join('\n  '));
if (listen.length) console.log('timbre nearer the other speaker of the take (often just a calm or dying line next to a shouting partner): listen to\n  ' + listen.join('\n  '));
if (!args.includes('--no-import')) spawnSync('node', [path.join(ROOT, 'tools/import.mjs')], { stdio: 'inherit', cwd: ROOT });
