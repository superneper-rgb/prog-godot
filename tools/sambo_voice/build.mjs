// Voices Sambo Fenrir's mission (Sambo and Prog) with Gemini 3.1 Flash TTS and writes the subtitle table the game reads:
//   node tools/sambo_voice/build.mjs [--force] [--only take,take] [--cut-only] [--no-import]
// (The free tier also caps this model at 10 requests a DAY: a take that fails is left for the next run, and the takes already there are still cut.)
// Each TAKE (a scene) is ONE Gemini request, its lines a long pause apart, two-speaker where Prog talks (the free tier allows 3 requests a minute, and one take
// keeps a scene's delivery consistent). Raw takes go to F:/prog-godot-cache/sambo-voice/ (skipped when there, unless --force or named in --only); cut.py
// (faster-whisper word timings) cuts them into assets/sfx/sambo/<id>.wav; then npcs/sambo/sambo_lines.gd (generated: id -> speaker, subtitle); then node tools/import.mjs.
// One voice per character (CLAUDE.md): Sambo = Fenrir, Prog = Algenib (as in CLUB 9). The FOINT crew on the site have their own voices: tools/crew_voice/build.mjs.
// A line is [id, who, scene, tts text with audio tags, subtitle (optional: the tts text without its [tags])]; its scene only says which take it belongs in.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, '../..');
const OUT = path.join(ROOT, 'assets/sfx/sambo');
const GD = path.join(ROOT, 'npcs/sambo/sambo_lines.gd');
const args = process.argv.slice(2);
const force = args.includes('--force');
const only = args.includes('--only') ? args[args.indexOf('--only') + 1].split(',') : null;

const VOICE = { S: 'Fenrir', P: 'Algenib' };
const NAME = { S: 'SAMBO', P: 'PROG' };
const SAMBO = 'Sambo Fenrir: a skeevy, dorky, wannabe-famous livestreamer with early-twenties energy. Nasal, smug, fast-talking and a little whiny; his voice cracks when he gets excited. '
  + 'He is always performing for his chat, even mid-sentence with somebody else. He is really a tiny alien driving a rubber human suit, so there is something small and tinny under all the bravado.';
const PROG = 'Prog: a big, bald, tired 45-year-old man. Low, gravelly, dry and unimpressed. He says as little as he can and means all of it. Never theatrical, never jokey, never warm.';
const SCENE = {
  roam: 'He walks down a rainy neon city street at night filming himself on a selfie stick, live to his chat, narrating and mocking the strangers he passes, loud enough for them to hear.',
  pitch: 'On a rainy city street at night, talking to a big, tired, bald man who just bumped into him; he is sizing him up as a free cameraman.',
  ad: 'He swings the selfie stick round to his own face and does a sponsor ad read in an exaggerated, cringe-worthy FAKE Jamaican accent, hamming it up for the camera and waving the stick around. Commit fully to the bad accent.',
  climb: 'Climbing a construction site at night, chased by angry construction workers; panting, yelling to his chat and to his cameraman.',
  hang: 'At the top of a construction crane two hundred feet up, at night, talking to his livestream before a stunt.',
  crawl: 'In a cartoon sci-fi comedy game, his costume has fallen apart and he is scuttling across a construction site at night toward a giant robot suit, yelling up at his livestream audience, who have been mocking him as a scam fraud. A tiny, shrill, furious tantrum. Pronunciation: FOINT is a made-up city name said FOYNT, with a clear F sound (like FOIL + NT); FOINTERS is FOYN-terz. Never say pointers.',
  fit: 'His fake rubber body has just snapped off at the neck; he is only a head now, dangling from a rope, reading his chat call him a fraud: a shrill, tiny, furious tantrum.',
  mech: 'Now piloting a giant gold luxury mech his rich parents sent him, drunk on power, taunting the man fighting him, yelling over gunfire and explosions.',
  descent: 'Piloting a giant gold luxury mech, exposed on his own stream as a fraud and out for revenge: he is trying to climb the mech down the outside of a skyscraper under construction to go and stomp on FOINT CITY, while the big bald cameraman he hired rides on its back smashing the glass dome over his head. Furious, petulant, panicking, yelling over metal scraping and wind. Pronunciation: FOINT is a made-up city name said FOYNT, with a clear F sound; FOINTER is FOYN-ter. Never say pointer.',
  beg: 'Lying tiny and battered in the wreckage of his mech, begging for his life while still being a condescending little prick.',
  final: 'Calling after the man who just spared him and is walking away; suddenly totally fine and thrilled, like it was the best day of his life.',
  p_street: 'On a rainy city street, talking to an obnoxious young streamer who will not leave him alone.',
  p_site: 'At a construction site gate at night, with an obnoxious streamer and an unhelpful foreman.',
  p_end: 'Standing over the tiny, beaten little alien who just tried to kill him, deciding to let him go.',
  // (the Tommy lines: TOMMY_IS is who he is talking to or about)
  t_street: 'He walks down a rainy neon city street at night filming himself on a selfie stick, live to his chat, roasting TOMMY to his face as he waddles past. He roasts like a looksmaxxing streamer: mogging, jawline, canthal tilt, mewing, aura, chopped. Smug, gleeful, merciless.',
  t_pitch: 'On a rainy city street at night, pitching a job to TOMMY, who just stares back and never says a word. The silence unnerves him a little, so he fills it, sizing the little guy up as a free cameraman.',
  t_climb: 'Climbing a construction site at night, chased by angry construction workers; panting, yelling to his chat and to his cameraman, TOMMY, who is far too small for this.',
  t_mech: 'Now piloting a giant gold luxury mech his rich parents sent him, drunk on power but rattled, taunting TOMMY, who is fighting him and has never said a word, while his own chat cheers for TOMMY; yelling over gunfire and explosions. Pronunciation: FOINT is a made-up city name said FOYNT, with a clear F sound; FOINTER is FOYN-ter. Never say pointer.',
};
const TOMMY_IS = 'TOMMY: a tiny, silent, smooth white bean-shaped cartoon guy, no neck, stubby little legs, short arms, a face of two dot eyes, and a blue-and-red propeller cap. He never speaks.';

const LINES = [
  // ---- roaming the waterfront: patter to the phone
  ['s_roam_01', 'S', 'roam', '[excited] Yo yo YO, what is UP chat! Sambo Fenrir, LIVE in FOINT CITY. Smash that follow. Smash it. SMASH it.'],
  ['s_roam_02', 'S', 'roam', 'Chat, if we hit a thousand followers today, I\'m doing something insane. Like, actually insane. Like, legally insane.'],
  ['s_roam_03', 'S', 'roam', '[whispers] Chat. Chat. Don\'t look now, but this whole city is NPCs. [short pause] Except me. I\'m the main character.'],
  ['s_roam_04', 'S', 'roam', 'Shoutout to everybody in the chat. Shoutout to Dave. [annoyed] Dave, stop asking for your money back, bro, it was a donation.'],
  ['s_roam_05', 'S', 'roam', '[sniffs] It smells like poor people out here, chat. No offense. [laughs] Full offense.'],
  ['s_roam_06', 'S', 'roam', 'Chat says I should do a face reveal. [scoffs] Chat, this IS my face. Hello? [short pause] Hello?'],
  // ---- someone walks past him
  ['s_ins_01', 'S', 'roam', '[laughs] Chat, look at this guy. LOOK at him. Bro dressed up as a before picture.'],
  ['s_ins_02', 'S', 'roam', 'Ma\'am. MA\'AM. Chat says you\'re mid. Not me. Chat. I\'m just the messenger.'],
  ['s_ins_03', 'S', 'roam', 'Bro\'s walking like his rent is due. [laughs] Is it due, bro? It\'s due. Chat, his rent is due.'],
  ['s_ins_04', 'S', 'roam', 'Nobody tell him. Nobody tell him what he looks like. [short pause] Okay, I\'ll tell him. You look like that.'],
  ['s_ins_05', 'S', 'roam', 'Yo, can I get a quick clip? [short pause] No? Chat, he said no because he\'s ugly. Respect it.'],
  ['s_ins_06', 'S', 'roam', 'Look at this freak. Chat, rate him one to ten. [short pause] Chat is saying negative four. [laughs] Brutal.'],
  ['s_ins_07', 'S', 'roam', '[mock sympathy] Aww. Look at her. She thinks she\'s in the video. [laughs] You\'re not in the video, sweetie.'],
  // ---- someone walks past him, by what they are (the crowd's species)
  ['s_sp_hotdog', 'S', 'roam', 'Bro is literally a hot dog. [laughs] Bro IS what he eats, chat.'],
  ['s_sp_twohead', 'S', 'roam', 'Two heads, chat. Two heads, and NEITHER of them has a job.'],
  ['s_sp_tvbot', 'S', 'roam', 'Bro\'s face is a TV and it\'s STILL a rerun. [laughs] Clip it. Clip it!'],
  ['s_sp_fishbowl', 'S', 'roam', 'Fishbowl guy. Chat, he\'s breathing his own spit in there. All day. Every day.'],
  ['s_sp_cone', 'S', 'roam', 'Bro\'s a traffic cone. [laughs] Bro is literally a warning, chat.'],
  ['s_sp_slime', 'S', 'roam', 'Ew. EW. Chat, he\'s dripping. He\'s dripping on my stream.'],
  ['s_sp_brainjar', 'S', 'roam', 'Big brain in a jar, and he STILL can\'t get a girlfriend. [laughs] Big brain, small game.'],
  ['s_sp_ufo', 'S', 'roam', 'Yo, UFO guy. Chat, he came all the way across space for THIS? [laughs] Go home, bro.'],
  // ---- run into, or hit
  ['s_bump', 'S', 'pitch', '[yelps] WHOA, whoa, WHOA! Watch it, grandpa, I\'m LIVE! [to his chat] Chat, this guy just body-checked me on stream!'],
  ['s_bump2', 'S', 'roam', '[annoyed] Bro. BRO. Personal space. I\'m streaming.'],
  ['s_hit', 'S', 'roam', '[yelps] OW! Chat, he just assaulted a creator! On stream! Report him!'],
  // ---- the pitch (run into him on the street)
  ['s_pitch_01', 'S', 'pitch', '[scheming, to his chat] Wait. Wait wait wait. Chat. Look at this guy. Big. Sad. Bald. [excited] He\'s perfect. [to the man] Yo, big dog. You wanna be famous?'],
  ['p_pitch_01', 'P', 'p_street', 'No.'],
  ['s_pitch_02', 'S', 'pitch', 'Too late, you\'re on stream. Look, I need a camera guy. For one day. Easiest job of your life.'],
  ['p_pitch_02', 'P', 'p_street', 'Doing what?'],
  ['s_pitch_03', 'S', 'pitch', '[bright presenter voice, to the camera] Hey guys, Sambo Fenrir here! On today\'s stream, I\'m going to be finding out if I can still get into heaven if I kill myself.',
    'Hey guys, Sambo Fenrir here. On today\'s stream I\'m going to be finding out if I can still get into heaven if I kill myself.'],
  ['p_pitch_03', 'P', 'p_street', '[long sigh] ...Fine. One day.', 'Well, in that case... I\'m all for it.'],      // (re-voiced on its own: SOLO below)
  ['s_ad_01', 'S', 'ad', '[fake Jamaican accent] But first! I want to give a BIG shoutout to the sponsor of today\'s stream: Daddy Pastafar, and his RASTA PASTA!',
    'First I want to give a big shoutout to the sponsor of today\'s stream, Daddy Pastafar and his Rasta Pasta!'],
  ['s_ad_02', 'S', 'ad', '[fake Jamaican accent] Me tink me gwaan take me own life for da stream... but de Rasta Pasta already got me feelin\' HEAVEN!',
    'Me tink me gwaan take me own life for da stream, but the Rasta Pasta already got me feelin\' heaven!'],
  ['s_pitch_04', 'S', 'pitch', '[his normal voice again, leaning in] Okay. Real talk. I need you to get me into the FOINT Pervert Palace. The construction site on the water. They won\'t let me in. Something about [sarcastically] "liability."'],
  ['s_pitch_05', 'S', 'pitch', 'I\'ll pay you. Five grand. [short pause] Plus exposure. Mostly exposure. But also five grand.'],
  ['p_pitch_04', 'P', 'p_street', 'Five grand.'],
  ['s_pitch_06', 'S', 'pitch', '[thrilled] LET\'S GOOO! Here, take the camera. Keep me in frame. Always in frame. My left side\'s my good side. [short pause] Both sides are my good side.'],
  ['s_pitch_07', 'S', 'pitch', 'Meet me at the site. Big crane on the water. Don\'t be weird about it.'],
  ['s_gate_01', 'S', 'pitch', '[to his chat] Chat, the camera guy\'s here! Okay. Okay. Let\'s get this bread.'],
  // ---- the site gate (the foreman's lines are his own babble)
  ['p_site_01', 'P', 'p_site', 'We just need to get up the crane.'],
  ['s_site_01', 'S', 'pitch', '[offended] It\'s a VINTAGE skin suit. [to his chat] Chat, he\'s hating.'],
  ['p_site_02', 'P', 'p_site', '[flat] He said no.'],
  ['s_site_02', 'S', 'pitch', '[mischievous whisper] Chat... watch this.'],
  // ---- the climb
  ['s_climb_01', 'S', 'climb', '[running, laughing] CHAT! We are SO in! Keep up, old man!'],
  ['s_climb_02', 'S', 'climb', '[panting] Chat, this is literally parkour. I\'m a parkour guy now. Put it in my bio.'],
  ['s_climb_03', 'S', 'climb', '[taunting] HA! Missed me, toad boy! Chat, clip that! CLIP IT!'],
  ['s_climb_04', 'S', 'climb', 'Camera guy! Camera guy, are you getting this?! Get my good side!'],
  ['s_climb_05', 'S', 'climb', '[yelps] OW! He threw a BRICK at me! Chat, that\'s assault! Report him!'],
  ['s_climb_06', 'S', 'climb', 'Rest in peace to the toad that just fell off the scaffold. [laughs] Shoutout to him.'],
  ['s_climb_07', 'S', 'climb', '[out of breath] How is the camera guy in worse shape than ME? Pick it up, grandpa!'],
  ['s_climb_08', 'S', 'climb', '[screaming with joy] Chat\'s going CRAZY! Ten thousand viewers! TEN THOUSAND!'],
  ['s_climb_09', 'S', 'climb', 'Old man! Quit fighting and FILM! You\'re losing me viewers!'],
  ['s_climb_10', 'S', 'climb', 'Why are there so MANY of them?! Is this a union thing?!'],
  ['s_climb_11', 'S', 'climb', '[nervous] Okay, this is high. This is really high. [to his chat] I\'m not scared, chat. I\'m acting scared. For content.'],
  ['s_climb_12', 'S', 'climb', '[impatient] Helloooo? Camera guy? The stream doesn\'t film itself!'],
  // ---- the top of the crane
  ['s_hang_01', 'S', 'hang', '[out of breath, then hushed and dramatic] Okay, chat. This is it. We made it. The top of the city. [short pause] If I don\'t come back... it\'s been an honor being your king.'],
  ['s_hang_02', 'S', 'hang', '[deep breath] Like. Comment. Subscribe. [short pause] Three... two...', 'Like. Comment. Subscribe.'],      // (cut by hand: HAND_CUT below)
  ['s_hang_03', 'S', 'fit', '[tiny, shocked] ...Oh. Oh no. My body. [shrieks] MY BODY! CHAT! CHAT, MY BODY!'],
  ['s_hang_04', 'S', 'fit', '[reading, offended] "Scam fraud"? "Faking it"?! I\'m not FAKING it! That was a real suicide! I really did it!'],
  ['s_hang_05', 'S', 'fit', '[tantrum, shrieking] It was REAL! I\'m DEAD! I\'m literally in heaven right now! THIS IS HEAVEN!'],
  ['s_hang_06', 'S', 'fit', '[reading, furious] "Exposed"? Who said exposed? Who keeps spamming "scum fuck"?! I can SEE your names!'],
  ['s_hang_07', 'S', 'fit', '[seething, then flat and cold] ...You know what? Fuck it.'],
  ['s_hang_09', 'S', 'crawl', '[furious, shrieking] I\'ll show you a scam fraud! [shouting] When I get down there I\'ll show all you FUCKING... FOYN-TERS!', 'I\'ll show you a scam fraud! When I get down there I\'ll show all you FUCKING FOINTERS!'],      // (voiced on its own: SOLO above)
  ['s_hang_08', 'S', 'mech', '[maniacal laughter] Chat! Meet SAMBO TWO POINT OH! Mommy and Daddy\'s money, BABY!'],
  ['p_mech_01', 'P', 'p_site', '[sighs] Of course.'],
  // ---- the mech
  ['s_mech_01', 'S', 'mech', 'Chat, look at him RUN! Run, old man! [laughs]'],
  ['s_mech_02', 'S', 'mech', 'You like that? That\'s generational wealth, baby!'],
  ['s_mech_03', 'S', 'mech', 'This mech costs more than your whole bloodline!'],
  ['s_mech_04', 'S', 'mech', '[angry] Stop shooting my stuff! Do you know who my DAD is?!'],
  ['s_mech_05', 'S', 'mech', '[pained] OW! That\'s the leather! That\'s ITALIAN leather!'],
  ['s_mech_06', 'S', 'mech', '[whining] Why is chat on HIS side?! I\'M the streamer! I\'M the content!'],
  ['s_mech_07', 'S', 'mech', 'Mods! MODS! Ban everybody saying "scum fuck"!'],
  ['s_mech_08', 'S', 'mech', 'Fine! FINE! Gold-plated missiles! Let\'s GO!'],
  ['s_mech_09', 'S', 'mech', '[desperate] Okay, okay, chat, if I win this, everybody gets a shoutout! Everybody!'],
  ['s_mech_10', 'S', 'mech', '[panicking] Warning lights?! Why are there warning lights?! MOM! MOOOM!'],
  // (user, 2026-11-20: the fight goes down the building, he wants to wreck FOINT CITY for exposing him; sambo_mech.gd's acts)
  ['s_mech_11', 'S', 'descent', '[shouting, furious] Move, old man! Every FOYN-ter who typed "scam" is getting STEPPED on!', 'Move, old man! Every FOINTER who typed "scam" is getting STEPPED on!'],
  ['s_mech_12', 'S', 'descent', "[screaming with glee] FOYNT CITY! Sambo's coming DOWN! Clip THIS!", "FOINT CITY! Sambo's coming DOWN! Clip THIS!"],
  ['s_mech_13', 'S', 'descent', "[outraged, shrill] Get OFF me! Chat, he's on my BACK! That's harassment!"],
  ['s_mech_14', 'S', 'descent', "[horrified] Not the DOME! That's hand-blown! That's VENETIAN!"],
  ['s_mech_15', 'S', 'descent', '[frantic] Shoo! SHOO! Get off, get off, get OFF!'],
  ['s_mech_16', 'S', 'descent', "[panicked yelp] Whoa whoa WHOA! [shaky] Okay. Okay! That's a lawsuit. That's a LAWSUIT!"],
  ['s_mech_17', 'S', 'descent', "[seething, unhinged] I'm still going down there! I'm gonna flatten every last FOYN-ter who called me a fraud!", "I'm still going down there! I'm gonna flatten every last FOINTER who called me a fraud!"],
  // ---- the end
  ['s_end_01', 'S', 'beg', '[small, coughing] Okay. Okay. Easy. Easy, big dog. Let\'s not do anything we\'ll regret.'],
  ['s_end_02', 'S', 'beg', '[pleading but condescending] Look. You can\'t kill me. Legally. I\'m verified. You know what verified means? It means I matter. More than you. No offense.'],
  ['s_end_03', 'S', 'beg', '[pleading] I have SO much content left. I\'m a role model. To kids. Do you have kids? [short pause] They watch me. Probably.'],
  ['p_end_01', 'P', 'p_end', '[long sigh] ...Go.'],
  ['s_end_04', 'S', 'final', '[calling after him, suddenly thrilled] Yo! YO! Big dog! I\'ll let you know if I need help with another stream! That was fucking SICK!'],
  // ==== played as TOMMY (user, 2026-11-21: "he's not an old man like Prog... he is his own weird thing"; Tommy has minimal to no dialogue of his own). The game swaps these in by TOMMY below.
  // ---- on the street: run into, hit, and roasted as he walks past (levels/hub/hub_sambo.gd T_PASS)
  ['t_bump', 'S', 't_street', '[yelps] WHOA, whoa, WHOA! Watch it, lil bro, I\'m LIVE! [to his chat] Chat, a Tic Tac just body-checked me on stream!'],
  ['t_bump2', 'S', 't_street', '[annoyed] Bro. BRO. You\'re three feet tall. How are you in my personal space?'],
  ['t_hit', 'S', 't_street', '[yelps] OW! Chat, the mascot hit me! The MASCOT! Report the mascot!'],
  ['t_pass_01', 'S', 't_street', '[laughs] Chat, look at this guy. Zero jawline. ZERO. Bro\'s not chopped, bro\'s not even a face. Bro\'s a thumb with a hat.'],
  ['t_pass_02', 'S', 't_street', 'Canthal tilt? Chat, his eyes are two dots. Two dots. [short pause] That\'s not a face, that\'s a font.'],
  ['t_pass_03', 'S', 't_street', '[mock sympathy] Aww. Bro is height-mogged by a fire hydrant. [laughs] I\'m so sorry, lil bro. Clip it.'],
  ['t_pass_04', 'S', 't_street', 'Is he looksmaxxing or is he a laundry pod? [to his chat] Chat, do NOT eat him.'],
  ['t_pass_05', 'S', 't_street', 'Propeller hat. In this economy. [laughs] Bro\'s not ascending, chat. He\'s hovering. Barely.'],
  ['t_pass_06', 'S', 't_street', 'No neck, chat. Where would he even mew? [short pause] His face just... stops. It just stops.'],
  ['t_pass_07', 'S', 't_street', '[laughs] Bro walks like a dropped phone. Waddle, waddle. Chat, he\'s waddling AT me.'],
  ['t_pass_08', 'S', 't_street', 'Is that a person or a brand deal? [to him] Whose mascot are you, bro? [short pause] He won\'t say. Chat, he\'s under NDA.'],
  // ---- the pitch: Tommy stares and says nothing, so Sambo fills the silence
  ['t_pitch_01', 'S', 't_pitch', '[scheming, to his chat] Wait. Wait wait wait. Chat. Look at this little guy. No neck. No jaw. Propeller hat. [excited] He\'s perfect. He\'s basically merch. [to him] Yo, lil bro. You wanna be famous?'],
  ['t_pitch_02', 'S', 't_pitch', '[unnerved] ...He\'s not saying anything. Chat, he\'s doing the silent thing. [impressed] That\'s so hard. That\'s lowkey mogging me. [recovering] Okay. I need a camera guy. One day. You don\'t even have to talk. [short pause] Clearly.'],
  ['t_pitch_03', 'S', 't_pitch', '[short pause] ...Not even a blink. Chat, he\'s locked in. That\'s a yes. [smug] That\'s a verbal contract. Non-verbal. Whatever.'],
  ['t_pitch_05', 'S', 't_pitch', 'I\'ll pay you. Five grand. [short pause] Do you... use money? Do you eat? [suspicious] Is there a guy who winds you up? I\'ll pay HIM. Five grand.'],
  ['t_pitch_06', 'S', 't_pitch', '[short pause] I\'m gonna take that as a yes. [thrilled] LET\'S GOOO! Here, take the camera. Can you hold it with those little arms? [short pause] He\'s holding it. Okay. Keep me in frame. Both sides are my good side.'],
  ['t_site_01', 'S', 't_pitch', '[cocky, to the foreman] He\'s with me. He doesn\'t talk. We just need to get up the crane.'],
  // ---- the climb
  ['t_climb_01', 'S', 't_climb', '[running, laughing] CHAT! We are SO in! Keep up, lil bro! Use the propeller! Does it work?! USE it!'],
  ['t_climb_07', 'S', 't_climb', '[out of breath] How is the camera guy slower than ME?! Bro, your legs are two inches long! Take MORE steps!'],
  ['t_climb_09', 'S', 't_climb', 'Lil bro! Quit fighting and FILM! You\'re the cameraman, not the mascot!', 'Lil bro! Stop fighting and FILM! You\'re losing me viewers!'],      // (re-voiced: SOLO)
  ['t_climb_12', 'S', 't_climb', '[impatient] Helloooo? Camera guy? Blink twice if you\'re filming! [short pause] Do you blink?!'],
  // ---- the mech (t_mech_18 on were his own, added to the fight's banter; the user cut them: DROPPED)
  ['t_mech_01', 'S', 't_mech', 'Chat, look at him RUN! [laughs] Look at the little legs GO! Waddle, bro! WADDLE!'],
  ['t_mech_03', 'S', 't_mech', 'This mech costs more than whoever MADE you! Did you come with a receipt?!'],
  ['t_mech_06', 'S', 't_mech', '[whining] Why is chat on HIS side?! He hasn\'t said ONE word! I\'M the content!'],
  ['t_mech_11', 'S', 't_mech', '[shouting, furious] Move, Tic Tac! Every FOYN-ter who typed "scam" is getting STEPPED on!', 'Move, Tic Tac! Every FOINTER who typed "scam" is getting STEPPED on!'],
  ['t_mech_18', 'S', 't_mech', '[outraged] Chat is saying he\'s MOGGING me?! He\'s three feet tall! I\'m in a MECH! How is he mogging me?!'],
  ['t_mech_19', 'S', 't_mech', '[unnerved, shrill] Stop LOOKING at me like that! Say something! SAY SOMETHING, you creepy little bean!'],
  ['t_mech_20', 'S', 't_mech', 'What are you even supposed to BE?! A bowling pin?! [to his chat] Chat, I\'m losing to a bowling pin with a gun!'],
  // ---- the end
  ['t_end_01', 'S', 'beg', '[small, coughing] Okay. Okay. Easy. Easy, lil bro. Let\'s not do anything we\'ll regret.'],
  ['t_end_02', 'S', 'beg', '[pleading but condescending] Look. You can\'t kill me. Legally. I\'m verified. You\'re not even a person, you\'re, like, a keychain. I matter. More than you. No offense.'],
  ['t_end_03', 'S', 'beg', '[pleading] I have SO much content left. I\'m a role model. To kids. [short pause] Does your creator watch? He watches me. Probably.'],
  ['t_end_04', 'S', 'final', '[calling after him, suddenly thrilled] Yo! YO! Lil bro! You didn\'t say ONE word the whole stream! That\'s so hard! I\'ll hit you up for another stream! That was fucking SICK!'],
];
// Played as Tommy (Game.char_pick "tommy"), SamboLines.as_played(id) says this in place of a line: a line id, "..." (Tommy's silent beat, a held stare) or "" (left out). Prog's own
// lines not in here are left out; Sambo's not in here are said as they are.
const TOMMY = {
  s_bump: 't_bump', s_bump2: 't_bump2',      // (s_hit as it is: t_hit was a "mascot" joke the user cut)
  s_pitch_01: 't_pitch_01', p_pitch_01: '...', s_pitch_02: 't_pitch_02', p_pitch_02: '', p_pitch_03: 't_pitch_03', s_pitch_05: 't_pitch_05', p_pitch_04: '...', s_pitch_06: 't_pitch_06',
  p_site_01: 't_site_01', p_site_02: '...',
  s_climb_01: 't_climb_01', s_climb_07: 't_climb_07', s_climb_09: 't_climb_09', s_climb_12: 't_climb_12',
  s_mech_01: 't_mech_01', s_mech_03: 't_mech_03', s_mech_06: 't_mech_06', s_mech_11: 't_mech_11', p_mech_01: '',
  s_end_01: 't_end_01', s_end_02: 't_end_02', s_end_03: 't_end_03', p_end_01: '...', s_end_04: 't_end_04',
};

const strip = (t) => t.replace(/\[[^\]]*\]\s*/g, '').replace(/\s+/g, ' ').trim();
const SCRATCH = process.env.SAMBO_VOICE_SCRATCH || 'F:/prog-godot-cache/sambo-voice';
// Lines voiced on their own (one `tools/apis.mjs gemini tts` request each, the same voice, with SAMBO / PROG and the line's SCENE as --style; the pauses tightened by hand). A
// re-voiced line's take still holds the old words (the tts text in LINES, so the rest of it cuts the same), and a re-cut of it goes to scratch instead of over the new clip; the
// subtitle is LINES' fifth field. A line in no take (s_hang_09) is never voiced here.
const SOLO = {
  p_pitch_03: '[dry, deadpan] Well, in that case... [short pause] I\'m all for it.',      // (user, 2026-11-19: was "...Fine. One day.")
  s_hang_09: 'LINES',      // (user, 2026-11-19: the head on its crawl to the mech; the third of three takes, the one with a clear F in FOINTERS, its "Ha!" and the pause before FOINTERS cut)
  // (user, 2026-11-21: "fix the line to say fointer correctly": the t_mech take's said "foiter", no N. One request of three takes with a pronunciation note in --style (FOYN rhymes
  // with COIN, then a clear T); the second, with this text, is heard as "fointer" by faster-whisper small on every decoding: solo_t_mech_11.wav in scratch, cut 12.38-18.06 s)
  // (user, 2026-11-21: no "mascot" jokes: it was "You're the cameraman, not the mascot!"; voiced on its own, solo_t_climb_09.wav in scratch, its second take, 8.15 s on)
  t_climb_09: '[shouting, out of breath] Lil bro! Stop fighting and FILM! You\'re losing me viewers!',
  t_mech_11: '[shouting, furious] Move, Tic Tac! Every FOIN-TER, who typed "scam", is getting STEPPED on!',
};
// Lines cut short by hand after the take's cut: a re-cut of them goes to scratch too, so the shorter clip stays
const HAND_CUT = {
  s_hang_02: 'cut after "Subscribe." (3.75 s, a 60 ms fade): user, 2026-11-19: he jumps off on it, no countdown',
  // (2026-11-20: the descent take came with up to 5 s of dead air round its lines; each trimmed to its words, 30 ms fades; the untrimmed cuts are untrimmed_<id>.wav in scratch)
  s_mech_11: 'trimmed to 0.0-5.7 s', s_mech_12: 'trimmed to 1.7-6.3 s', s_mech_13: 'trimmed to 1.42-6.7 s', s_mech_14: 'trimmed to 0.0-5.06 s',
  s_mech_15: 'trimmed to 5.0-7.86 s', s_mech_16: 'trimmed to 0.55-5.75 s', s_mech_17: 'trimmed to 0.65-5.64 s',
  // (2026-11-21: the Tommy pitch take came with 1-6 s pauses inside its lines; each silence over 0.7 s shrunk to 0.55 s, 0.9 s where it was over 3 s; untrimmed_<id>.wav in scratch)
  t_pitch_01: 'pauses tightened (16.5 -> 14.0 s)', t_pitch_02: 'pauses tightened (28.3 -> 15.1 s)', t_pitch_03: 'pauses tightened (10.3 -> 7.7 s)',
  t_pitch_05: 'pauses tightened (14.9 -> 9.0 s)', t_pitch_06: 'pauses tightened (19.6 -> 12.5 s)',
};
// Lines the user cut after hearing them: they stay in their take so its other lines cut the same (their audio would otherwise end up in a neighbour's clip), but their cut goes to
// scratch as dropped_<id>.wav and they are left out of the game's table
const DROPPED = {
  t_hit: 'user, 2026-11-21: no "mascot" jokes', t_pass_01: 'user, 2026-11-21: "zero jawline"', t_pass_04: 'user, 2026-11-21: "laundry pod"', t_pass_08: 'user, 2026-11-21: "NDA"',
  t_mech_18: 'user, 2026-11-21: "corny fight lines"', t_mech_19: 'user, 2026-11-21: "say something you creepy little bean"', t_mech_20: 'user, 2026-11-21: "corny fight lines"',
};
// Not lines (no words, no subtitle, not in the table; this script never writes them): s_hang_huht.wav, his choked grunt as the rope catches him in the finale (user, 2026-11-22:
// "a huht kind of sound"). One `apis.mjs gemini tts` request of three grunts, Fenrir, solo_s_hang_huht.wav in scratch; the first take (0.33-0.48 s, faster-whisper hears "Ha"), a
// 6 ms fade in and an 8 ms cut-off out. levels/palace/palace_finale.gd plays it.
// the takes: [take id, scene description key, line ids in order]
const TAKES = [
  ['roam', 'roam', ['s_roam_01', 's_roam_02', 's_roam_03', 's_roam_04', 's_roam_05', 's_roam_06']],
  ['insult', 'roam', ['s_ins_01', 's_ins_02', 's_ins_03', 's_ins_04', 's_ins_05', 's_ins_06', 's_ins_07']],
  ['species', 'roam', ['s_sp_hotdog', 's_sp_twohead', 's_sp_tvbot', 's_sp_fishbowl', 's_sp_cone', 's_sp_slime', 's_sp_brainjar', 's_sp_ufo']],
  ['bump', 'pitch', ['s_bump', 's_bump2', 's_hit']],
  ['pitch', 'pitch', ['s_pitch_01', 'p_pitch_01', 's_pitch_02', 'p_pitch_02', 's_pitch_03', 'p_pitch_03', 's_ad_01', 's_ad_02', 's_pitch_04', 's_pitch_05', 'p_pitch_04', 's_pitch_06', 's_pitch_07']],
  ['site', 'p_site', ['s_gate_01', 'p_site_01', 's_site_01', 'p_site_02', 's_site_02']],
  ['climb', 'climb', ['s_climb_01', 's_climb_02', 's_climb_03', 's_climb_04', 's_climb_05', 's_climb_06', 's_climb_07', 's_climb_08', 's_climb_09', 's_climb_10', 's_climb_11', 's_climb_12']],
  ['hang', 'hang', ['s_hang_01', 's_hang_02', 's_hang_03', 's_hang_04', 's_hang_05', 's_hang_06', 's_hang_07']],
  ['mech', 'mech', ['s_hang_08', 'p_mech_01', 's_mech_01', 's_mech_02', 's_mech_03', 's_mech_04', 's_mech_05', 's_mech_06', 's_mech_07', 's_mech_08', 's_mech_09', 's_mech_10']],
  ['descent', 'descent', ['s_mech_11', 's_mech_12', 's_mech_13', 's_mech_14', 's_mech_15', 's_mech_16', 's_mech_17']],
  ['end', 'beg', ['s_end_01', 's_end_02', 's_end_03', 'p_end_01', 's_end_04']],
  // (played as Tommy: one request each, Sambo alone)
  ['t_street', 't_street', ['t_bump', 't_bump2', 't_hit', 't_pass_01', 't_pass_02', 't_pass_03', 't_pass_04', 't_pass_05', 't_pass_06', 't_pass_07', 't_pass_08']],
  ['t_pitch', 't_pitch', ['t_pitch_01', 't_pitch_02', 't_pitch_03', 't_pitch_05', 't_pitch_06', 't_site_01']],
  ['t_climb', 't_climb', ['t_climb_01', 't_climb_07', 't_climb_09', 't_climb_12']],
  ['t_mech', 't_mech', ['t_mech_01', 't_mech_03', 't_mech_06', 't_mech_11', 't_mech_18', 't_mech_19', 't_mech_20']],
  ['t_end', 'beg', ['t_end_01', 't_end_02', 't_end_03', 't_end_04']],
];
const BY_ID = Object.fromEntries(LINES.map((L) => [L[0], L]));
const TAKE_NOTE = {
  pitch: 'When a line is tagged [fake Jamaican accent], Sambo swings into an exaggerated, cringe-worthy FAKE Jamaican accent for his sponsor read (commit fully to the bad accent), then drops it again for the next line.',
  hang: 'The first two lines are his big dramatic farewell at the top of the crane. From the third line on, his fake rubber body has just snapped off at the neck: ' + SCENE.fit,
  mech: 'Sambo\'s first line is his triumphant return in the mech; Prog answers with one weary line; the rest are Sambo\'s taunts across a long boss fight, each its own moment.',
  beg: 'The last line is Sambo calling after Prog as he walks away: ' + SCENE.final,
  descent: 'Each line is a different moment of the fight down the side of the building, each its own burst of emotion.',
};
const sleep = (ms) => Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
fs.mkdirSync(OUT, { recursive: true });
fs.mkdirSync(SCRATCH, { recursive: true });
const manifest = { takes: [] };
let asked = 0;
for (const [take, scene, ids] of TAKES) {
  const lines = ids.map((id) => BY_ID[id] || (() => { throw new Error('no line ' + id); })());
  const raw = path.join(SCRATCH, take + '.wav');
  manifest.takes.push({ take, wav: raw, lines: lines.map(([id, , , tts]) => ({ id, text: tts, out: (SOLO[id] || HAND_CUT[id]) ? path.join(SCRATCH, 'old_' + id + '.wav') : DROPPED[id] ? path.join(SCRATCH, 'dropped_' + id + '.wav') : path.join(OUT, id + '.wav') })) });
  if (!force && !(only && only.includes(take)) && fs.existsSync(raw)) continue;
  if ((only && !only.includes(take)) || args.includes('--cut-only')) continue;
  const two = lines.some((L) => L[1] === 'P');
  const tommy = take.startsWith('t_');
  const note = tommy && scene === 'beg' ? 'He is begging TOMMY, who beat him. The last line is Sambo calling after Tommy as he walks away: ' + SCENE.final : TAKE_NOTE[scene];
  const style = (two ? SAMBO + '\n' + PROG : SAMBO) + (tommy ? '\n' + TOMMY_IS : '') + '\nScene: ' + SCENE[scene] + (note ? '\n' + note : '')
    + '\nEach line is its own moment: leave a long silent pause (about two seconds) after every line.';
  const text = lines.map(([, who, , tts]) => (two ? (who === 'S' ? 'Sambo: ' : 'Prog: ') : '') + tts + ' [long pause]').join('\n');
  const cmd = [path.join(ROOT, 'tools/apis.mjs'), 'gemini', 'tts', text, '--style', style, '--out', raw, ...(two ? ['--speakers', 'Sambo=Fenrir,Prog=Algenib'] : ['--voice', 'Fenrir'])];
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
const cut = spawnSync('python', ['-I', path.join(HERE, 'cut.py'), man], { stdio: 'inherit', cwd: ROOT });
if (cut.status !== 0) throw new Error('cut.py failed');
// the subtitle table the game reads
const esc = (s) => s.replace(/\\/g, '\\\\').replace(/"/g, '\\"');
const rows = LINES.filter(([id]) => !DROPPED[id]).map(([id, who, , tts, sub]) => `\t"${id}": ["${NAME[who]}", "${esc(sub || strip(tts))}"],`);
fs.mkdirSync(path.dirname(GD), { recursive: true });
fs.writeFileSync(GD, `class_name SamboLines
extends RefCounted
## Sambo Fenrir's mission lines: who says each and its subtitle. GENERATED by tools/sambo_voice/build.mjs (edit the lines there and run it: it voices them into assets/sfx/sambo/<id>.wav).

const DIR := "res://assets/sfx/sambo/"
const LINES := {
${rows.join('\n')}
}
## Played as Tommy: what Sambo's mission says in place of a line (a line id; "..." Tommy's silent beat; "" left out). See as_played.
const TOMMY := {
${Object.entries(TOMMY).map(([k, v]) => `\t"${k}": "${v}",`).join('\n')}
}


## The recording of a line (null if it has not been voiced).
static func clip(id: String) -> AudioStream:
\tvar p := DIR + id + ".wav"
\treturn load(p) if ResourceLoader.exists(p) else null


## The line as it is said to whoever is playing (user, 2026-11-21: Sambo has his own lines for Tommy, who is "not an old man like Prog", and Tommy says next to nothing). As Prog,
## the line itself. As Tommy: his own version if it has one, "..." for a silent beat, "" when it is left out (Prog's own lines are, unless TOMMY says otherwise).
static func as_played(id: String) -> String:
\tif Game.char_pick != "tommy":
\t\treturn id
\tif TOMMY.has(id):
\t\treturn String(TOMMY[id])
\treturn "" if who(id) == "PROG" else id


## Tommy's silent beat in a talk: his name over a held stare, no voice
static func silent_beat() -> Dictionary:
\treturn {"text": "...", "who": "TOMMY", "voice": null, "hold_t": 2.2}


static func who(id: String) -> String:
\treturn String((LINES.get(id, ["", ""]) as Array)[0])


static func text(id: String) -> String:
\treturn String((LINES.get(id, ["", ""]) as Array)[1])
`);
console.log(`cut ${LINES.length} line(s); wrote ${path.relative(ROOT, GD)}`);
if (!args.includes('--no-import')) spawnSync('node', [path.join(ROOT, 'tools/import.mjs')], { stdio: 'inherit', cwd: ROOT });
