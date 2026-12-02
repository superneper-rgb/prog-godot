# THE DOZING HILLS (working name, level id `dozing-hills`)

A good-vibes breather between PROG's crazy missions, and a nod to Spyro 1 and 2: their look, feel and play, with PROG's own place, creatures and twist. Nothing from Spyro itself (characters, levels, art, music) is reused.

**User's picks (2026-11-28):** Tommy plays it. Setting: a sunset valley that is a hill-sized creature, asleep. Structure: Spyro 1's collecting and rescues, plus Spyro 2's locals with odd jobs and a super-move gate. (SUNMEADOW KEEP, the earlier try, was removed the same day at the user's word; its files are in `F:/prog-godot-cache/sunmeadow_removed/`.)

**Status (2026-12-01):** the whole level is built, start to end (the user asked to go on past the slice). It waits for the user's play-through. The newest section comes first; read the sections in that order.

## The rest of the level, past the slice (user, 2026-12-01: "continue past that initial slice through to the end")
Built from the approved pitch (the thief chase, a locked chest and key, odd jobs, the yawn up to the high crown). Names are working names, the user's to change.
- **The north shore.** From the island, stepping stones lead north (or swim). A squad of bad dreams hatches as you come ashore (fight 3: bigger than the ledge's).
- **The bell thief chase (Spyro 1's thieves).** It waits on the north meadow jingling its sack until you come close, then runs a loop round the meadow: up the hamlet's ramp, across its terrace, past the giant's chin, round the ring knoll, back along the shore. It stops to taunt at the loop's corners, which is your window. Only the blade catches it (bullets whizz past: it is too quick). Each hit knocks a bell out of the sack; the third makes it drop the sack and scamper off over the wall. You have the bells.
- **The hamlet.** A raised terrace on the east of the north meadow with its tower. GRANNY HUSH, the bell-keeper, sends you on: the bells must ring from the crown on the giant's nose, and the only way up is its yawn. It will only yawn once the bad dreams under its chin are gone.
- **Odd job (Spyro 2): the itch.** TAMSEL, by the shore, can't get the giant to settle: five burrs are caught in its fur round the meadow. Cut each with the blade. When the last is out the ground gives a long happy shiver, and Tamsel gives you the key to the old chest.
- **The locked chest** on the hamlet terrace's far corner: the key opens it and its beads spill out.
- **Two more rescues (Spyro 1's dragons):** DOB, a Tender baby, asleep in a bubble on the east shelf (the glide-only secret off the tail meadow), and WISP, in a bubble over the ring knoll on the west of the meadow, reached up three breathing standing stones (the knolls again, now combined with the glide).
- **Fight 4, under its chin: the finale fight.** The biggest: three squads, each from a new side, hatching out of its snore.
- **The yawn.** With the chin clear and the bells in hand, the giant yawns: its mouth opens, and its long warm breath rises as a column in front of it. Glide into it and it carries Tommy up; glide on to the crown on the bridge of its nose.
- **The crown.** The Tenders' old bell-frame. Hang the bells, they ring, the giant smiles in its sleep and settles; every bad dream left in the valley pops into beads. LEVEL COMPLETE.

**As built (2026-12-01):**
- **Code:**
  - `dh_thief.gd`: the getaway and the chase.
  - `dh_north.gd`: the stepping stones, the burrs, the chest, the yawn, the crown and the finale.
  - `dh_tenders.gd`: Granny Hush, Tamsel, Dob and Wisp, the bubbles, and the thief's model with its poses.
  - `dh_dreams.gd`: the shore and chin sites, `site_done`, `pop_all`, and a `needs` flag on a site.
  - `dh_ground.gd`: the ring knoll (`Z_MOUND`, 8 m), the hamlet's terrace and ramp (`Z_HAMLET` and `Z_HRAMP`, 4.2 m), and the chin plaza.
  - `dh_knolls.gd`: three more breathing stones.
  - `dh_props.gd`: the giant's head moved in, `DhProps.HEAD` and `MOUTH`.
  - `dh_castle.gd`: the walls now run to z 182.
- **Where things are:**
  - The giant's head was far scenery. It now closes the north meadow: its pink muzzle hangs over the chin plaza at z 196, and its mouth is just under it.
  - The north edge is a low wall at z 199, so the glide passes over it.
  - A fall into the fur under its face brings you back to the chin plaza.
  - One tower moved, from (-20, 146) to (-51, 133), out of the breathing stones' way.
- **The yawn:**
  - The breath column stands at (0, 192) and is 39 m tall. Walk or jump in and it lifts Tommy and holds him in its middle.
  - From its top, a glide north lands on the crown at (0, 26, 228), bot-measured.
  - A line of beads hangs along that glide.
- **Stages** (each a checkpoint):
  - "glide": rescue Pim.
  - "north": catch the thief.
  - "crown": Granny Hush, then the chin, the yawn and the ring. The objectives show "Tenders woken n / 3".
- **Beads:** about 1050 in all, counting the thief's bells, the chest (100), the burrs and the new pods.
- **Bot-tested** (peek, 2026-12-01):
  - the getaway across the lake
  - the chase loop up the hamlet ramp
  - a real blade swing knocking a bell out while the thief taunts
  - three hits, the dropped sack and the bells picked up
  - a real blade swing cutting a burr
  - the chin's three squads popping, then the yawn: mouth open, column up
  - walking into the column, the lift to the top, the glide landing on the crown
  - ringing the bells, the mouth closing, the dreams popping, `dhDone`, and in one full run the Blockout's LEVEL COMPLETE
  - Wisp's bubble popping and her talk starting
- **Frame rate:** 144 fps (the vsync cap) with a worst frame of 8.2 ms during the chin fight, at 1280x720 on the GTX 1660 Ti.
- **Not tested:**
  - a human play-through for feel and difficulty: how hard the chase is, the breathing stones' timing, the glide to the crown
  - Tamsel's key hand-over and the chest opening, end to end
  - Dob's bubble after it moved onto the shelf
- **Voices:** Granny Hush (Gacrux), Tamsel (Sulafat) and Wisp (Aoede) have their lines written in `tools/dozing_voice/build.mjs`. Gemini's free daily quota was already spent on 2026-12-01, so the lines type out with the babble for now. To record them, run `node tools/dozing_voice/build.mjs --only h_02,h_03,h_04,h_01,t_01,t_02,t_04,w_01,w_02,h_06,e_03b,h_05,t_05` on another day (about 10 a day).
- **Saves:** a game started with `--level=` (peek, quick launch) keeps its record in memory only. Tests never touch the save slots.

## Night and castle pass (2026-11-30, latest): read this first
The user's verdict on the PS1 pass: it still didn't look like Spyro, and "no filter, I think it's dumb". They sent reference frames (Dark Hollow, Haunted Towers, Lofty Castle, Stone Hill, Summer Forest, a dark lava level) and asked to lean toward Spyro's darker levels. What changed:
- **No screen filter.** The low-res, dithered output pass (`dh_post.gdshader`) and the vertex snapping (`dh_psx.gdshaderinc`) are deleted. Tiles stay point-sampled.
- **Night.** The moon (`MOON_DIR`, big, low over the north-north-east) lights everything: ground, props and Tommy. The sky is saturated: a magenta afterglow where the sun went down, violet, a navy-indigo top, stars, long cloud streaks (the heaped cumulus are gone). Grass goes teal in the moonlight and deep blue in shade; cliffs lilac and indigo; water deep blue.
- **Castle walls** (`dh_castle.gd`): sandstone curtain walls with merlons along both cliff tops, from a south gate (two cone towers, shut doors with light through the crack) to the north meadow. Round towers with flared feet, glowing windows, and domes or cone roofs at the bends and every 32 m. They stand on the level's existing invisible edge, so play space is unchanged.
- **Mountains:** two rings of sharp low-poly peaks, navy to pale lavender, replace the round far hills. The north is left open for the giant's head, now moonlit teal.
- **Trees:** one big faceted gumdrop crown on a thick trunk, scalloped leaf tile, in teal, blue, deep green, violet and one gold.
- **Tiles** (`tools/dozing_tex/build.py`): busy saturated grass with visible blades, big-block cliff rock, bigger sandstone bricks, scalloped leaves, a darker path.
- Measured at 1280x720 on the GTX 1660 Ti: 1.4 to 1.5 ms GPU, about 140 to 180 draw calls, 144 fps (the vsync cap).
- The sections below still describe the older sunset and PS1-filter look where they talk about the look.

## Rework after the audit (2026-11-30): read this first, it replaces what the older sections below say
The user's decisions on the audit:
- **PROG's HUD stays exactly as it is** in this level. Do not hide, move or restyle it.
- **Dialogue:** the shared system, with a soft storybook skin for this level (no foint-tech, no TRANSLATED tag). *Half built, see below.*
- **No cap-spin dash and no new attacks.** Tommy's weapon here is the BLADE (`melee_combo`), and he keeps his pistol.
- **Glide and hover stay**, with weight like the heli-pack glide of the PS2 Ratchet & Clank games, far milder particles, and a propeller you can see spinning.
- **Pickups:** most beads come from things you break open; a few lie loose; no spam. Only changes that earn their place.

What is built and checked:
- **The land is low-poly** (`dh_ground.gd`, about 16,000 triangles where there were 132,000): zones with their own height cut from a loose 4 m grid, walls where zones meet, one surface a polygon, light painted per vertex with real cast shadows, a dark foot and a bright lip on every wall, strata on the cliffs, a painted shadow under each tower and tree. New: a stone-sided ramp, a stone stair up the terraces, an east shelf you can only glide to from the tail meadow, cliffs for the valley walls, a lower neck ridge so the giant's sleeping face shows from the island and the lookout.
- **Props:** 37 trees placed by hand (`DhProps.TREES`), 46 lighter bushes, the whisker removed.
- **Beads** are fat rings stood on edge, in true saturated colours. About 60 lie loose as breadcrumbs. **Dreampods** (working name, the user's to rename): 18 gourds that swell with the breath; a hit pops one and its beads spring out (small: one hit, 10; big: two blade hits, 30). Total 490 with the dreams' share.
- **Tommy's moves:** dash removed; blade and pistol loadout; glide `glide_fall` 3.3, `glide_turn` 1.7 rad/s with a bank, a sag as the rotor bites; both required glides bot-tested; the rotor is 2.6x and lit while gliding; the trail is five tiny motes; ledge hang, shimmy and pull-up follow a moving solid's top (the breathing knolls).
- **Bad dreams:** a Grumble pops to one blade swing or two pistol shots; bullets ping off a Crust; the blade knocks its shell off and any hit then pops it.
- **Fixed:** the bead counter sits under the CASH box; bead, dream and pod progress is kept in saved games (`SaveGame.level_get` / `level_set`, the record's `level_data`).
- Measured: 144 fps at the vsync cap, worst frame 8.8 ms, 1280x720, GTX 1660 Ti. `node tools/check.mjs --quick` passes.

Not finished (stopped to save the user's usage):
- The dialogue skin: the mechanism was started in `ui/` and Fredoka was added to `assets/fonts`, but the Dozing Hills skin itself is not built or opted in.
- The bell thief still runs far off along the north shore (the plan: it bursts out by the island tower and strides away across the lake on its stilts).
- Old Wobbin's changed line (`e_03b`) and his repeat line (`e_05`) have no recording.
- The sky has its cloud masses; stars and colour pockets may be incomplete.
- Not done: rock ribs on the cliffs, a gateway at the ramp head, a human play-through, the bad dreams' rule end to end with a bot, a real quit-and-reload of a save.

## The place
The valley is the creature's back. It has slept for longer than anyone remembers. Its fur is the grass, its knolls rise and fall slowly as it breathes, and its dreams condense into glittering beads that fall into the grass. A small round folk, the **Tenders**, live on it: they comb its grass, sing to it so it stays asleep and harvest the dreambeads. Nobody owns it; no corporations here.

Played straight (bible rule 3): to the Tenders this is a farm and a home. If the giant woke, the valley would stand up. Nobody finds that strange; they just keep it asleep.

## The look: a PS1 Spyro level (user, 2026-11-30)
The user's verdict on the first pass (a modern stylised look): "looks nothing like a ps1 game spyro level". So this level, unlike the rest of PROG, is drawn the way the PlayStation Spyro games were. The rules come from research, not from screenshots alone:

**From Insomniac's own production notes** ("Lessons in Color Theory for Spyro the Dragon", with the production design by Insomniac artist John Fiorito):
- A level's core palette is **two or three base colours**, with detail in shades and values plus small amounts of complementary colour. Here: grass green, warm sandstone and peach, and the sky's violet and pink; teal water and gold beads are the accents.
- **The sky sets the mood more than anything.** A bright, saturated world gets a softer, less saturated sky (and the other way round), so the horizon reads.
- **Textures are soft and a little desaturated:** no hard outlines, no high contrast, little detail in a tile (the PlayStation's display sharpened detail into noise). **Coloured vertex shading** puts the colour and the light on top, and **the sky's colour shows in that shading.**
- **No fog.** The world is built in solid, continuous masses (mountain ranges, cliffs, castle walls) that hide the distance. Big surfaces are broken up with buttresses and decoration so they never dwarf the hero.
- **Fairy-tale architecture:** flared bases, crenellated turrets, decorative buttresses, the same amount of ornament everywhere.
- **Gems move and sparkle**, so they are always the brightest thing around.
- **Edges and landmarks:** a ledge's lip reads at a glance by value or colour; unique buildings with waterfalls, rivers and trees by them are landmarks; a gateway or a long glide marks progress.

**From Craig Stitt** (Spyro artist; his 2025 interview and his papers at the Video Game History Foundation):
- The look is "softer, much more painterly", in loose pastel colours.
- Repeatable shapes not on a grid, so big areas never look like wallpaper.
- The skies are polygons coloured at each corner: Al Hastings' technique, painted vertex by vertex.

**From the hardware and the data** (the PlayStation's rasterizer; Spyro-Scope, a community tool for reading the games' data):
- Textures are point-sampled with no filtering and no mipmaps, about 64×64 with few colours.
- No subpixel precision: vertices snap to whole pixels and crawl.
- 15-bit colour with the GPU's 4×4 dither table.
- Gouraud vertex colours.
- Separate far low-poly and near high-poly meshes, the far ones untextured.

**What the level does with it:**
- **Tiles:** `tools/dozing_tex/build.py` paints soft 64-texel tiles cut to 16 colours: grass, cobble path, banded sandstone, sand, brick, shingle, wood, leaf, bark, water and stone.
- **Ground:** `dh_ground.gdshader` puts the tiles on point-sampled and multiplies them by vertex light painted in `DhGround.light()`:
  - warm where the low sun falls, the sky's violet in the shade
  - darker in hollows, at the foot of the cliffs and down in the ravine
  - a bright lip on every ledge
  - far off, the texture fades to its average colour, like the originals' untextured far meshes.
- **Props:** `dh_prop.gdshader` lights them per vertex (Gouraud). They are low-poly, as they would have been on the PlayStation.
- **Sky:** a vertex-coloured polygon dome with cloud bands, moon and sun (`dh_sky.gd`).
- **Light:** no real-time shadows (only Tommy's blob), no fog, no bloom, ambient occlusion or grading; the tone map is off.
- **Output:** every level vertex snaps to the output's pixel grid. The frame goes out at 360 lines in 15-bit colour with the PS1 dither table (`dh_post.gdshader`, under the HUD). `PSX_LINES` in `dh_level.gd` sets the resolution: the PS1 drew 240.

## How it plays
- **Glide:** hold jump through the double jump (or press it again while falling after one). The cap holds Tommy to a slow sink at 9 m/s forward; the stick turns it. **Hover:** a fresh press of jump while gliding gives a short lift, once per airtime. Crouch lets go. (`Config.glide_speed`, off in every other level.)
- **Cap-spin dash:** the attack button. Tommy spins like a top and rushes forward, cracking shells. (The punch is off in this level.)
- **Breathing knolls:** they rise and fall on the giant's breath (6 s), a wave from the bowl side to the far bank. The last one lifts you level with the ledge at the top of the breath.
- **Dreambeads:** collected on trails into the side places, in a line hanging along the first glide, one on each knoll. Colour gives the value: 1 blue, 2 green, 5 pink, 10 gold, 25 violet. Bad dreams burst into them. The count shows top right when it changes. 310 lie in the slice, plus 65 the dreams carry.
- **Bad dreams** (`enemies/bad_dream.gd`, working names):
  - **Grumbles:** storm-cloud puffs that hop at you. The gun pops them.
  - **Crusts:** a hard shell that bullets ping off. The dash cracks them.
  - They're gentle: after one bumps you, none can for a second. No blood in this level.
  - Squads, a breath between: the bowl (3 Grumbles, then 2 Crusts with 2 Grumbles, then 3 Grumbles), then a mixed welcome on the far ledge. Later squads hatch out of dark bubbles you can watch swell.
- **Rescue:** Pim asleep in a dream bubble by the island tower. Walk into it and it pops, and she tells you about the soup.
- **The thief:** right after, it sprints along the north shore with the lullaby bells, and the camera follows it for a moment. That's the hook for the next stretch.
- **Still to come** (not in the slice): the thief chase itself, a locked chest and key, odd jobs, the yawn gate.

## The slice as built (2026-11-30)
- **Route:** the tail meadow (spawn) → the bead trail down the ramp → the bowl fight (the elder at his tower gives the hint) → the breathing knolls over the ravine → the far ledge fight → the terraces → the lookout → the first long glide to the island → Pim's bubble → the thief on the north shore.
- **Play it:** LEVEL SELECT → THE DOZING HILLS. Checkpoints: the tail meadow, the knolls, the lookout.
- **Code:** `levels/dozing_hills/` (`dh_level.gd` lists the pieces), `enemies/bad_dream*.gd`, Tommy's moves in `player/player.gd` and `player/animator.gd`.
- **Audio:** `tools/dozing_music/build.py` (music and sound effects), `tools/dozing_voice/build.mjs` (Gemini voices: Old Wobbin = Callirrhoe, Pim = Erinome).
- **Bot-tested:**
  - the glide from the lookout to the island
  - the double jump and glide from the last knoll to the ledge
  - riding a knoll
  - shooting Grumbles and the second squad hatching
  - bullets pinging off a Crust and the dash cracking it
  - the rescue, Pim's talk and the thief's run
- **Not tested:** a human play-through for feel and difficulty (bots don't judge that).
- **Missing:** Old Wobbin's repeat line (`e_05`) came back from Gemini with no audio twice, so it types out with the babble.
- **Load cost:** building the ground takes about 2 s in script.

## Open (the user's calls)
- The look: is PS1 right for it, and is the resolution (`PSX_LINES` 360) and dither strength right?
- The Tenders' and the bad dreams' looks, and the working names (Old Wobbin, Pim, Granny Hush, Tamsel, Dob, Wisp, Grumble, Crust, the dreampods; the thief is unnamed).
- The cap-spin dash on the attack button, and the glide's feel.
- How you reach the level in the game (LEVEL SELECT only for now).
- The final name.
