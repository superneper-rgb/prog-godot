# FOINT WAREHOUSE: the plan

The warehouse heist, from the original level's idea (the three.js WAREHOUSE ROBBERY, ported as `levels/warehouse`). Third attempt. The first (2026-11-22) was deleted; the second (2026-11-23, `levels/foint_warehouse`, id `foint-warehouse`) is turned down but still in the project until the user says to delete it. Lines marked **(proposal)** are mine; everything else is the user's.

## The brief (user, 2026-11-24)

- **The original level's idea, very simple.** In essence an introduction to the combat and all the movement. Enter by hacking in; go down through the warehouse, combat encounters with platforming spacing them out, each encounter more intense than the last; get the item; a brief ascent with danger rushing you up; end on the boss.
- The original "had a lot going for it". It needed a better look, a little more platforming, clearer direction (where to go, what to do), and a slightly better, more cohesive sci-fi warehouse look.
- **A level slice first**, before the whole level.
- **Enclosed level: reveal room by room.** No rule asks to see the whole level; landmarks and views ahead are for open, outdoor levels. Dispatch keeps its two floors.
- **Jumping is the early platforming.** Ledges are used sometimes, never a section's lesson. Ladders only where one makes sense. Belts are conveyor belts that carry you: a surface to jump from, not a move.
- `docs/universe_bible.md` and `docs/level_design_philosophy.md` are the law. Triple-A PS2 look: simple, chunky, readable shapes and textures; good light inside the 2005-2010 budget; never under 60 fps on a GTX 1660 Ti.
- Still standing from before: a FOINT warehouse (not Dorbat); the roof entry in the rain; RAILJACK to get in and, harder, into Containment; the worker robots (PALLET JACK, TICKET PUNCH, BUMPER); attack robots only out of real doors; the Foreman (the old port's model in the new yellow / graphite / red / orange colours) before the escape; no switch hunts; no timed room hazards, no platforms you wait for; light humour, few good lines, a handler voiced by Gemini (stern, rigid, slightly playful).

## The route (approved as a pitch 2026-11-24; built stretch by stretch, a stop for the user's verdict after each)

| | Place | Teaches | Fight |
|---|---|---|---|
| 1 | **Roof** | run, jump, double jump, RAILJACK | a few worker robots |
| 2 | **Dispatch** | punch, shoot, strafe | robots |
| 3 | *Parcel Line* | chained jumps, on and off moving belts | |
| 4 | **Sorting** | aiming up, hammer fist | adds drones and spiders |
| 5 | *Machine Hall* | long leap, jumping between machines, the Press | |
| 6 | **Freight** | flips, volt drums | adds gun heavies, then the carriage ride down |
| 7 | *Scrap Cranes* | every move so far, faster | |
| 8 | **Reclamation** | flanking, switching guns | adds ramming heavies |
| 9 | **Containment** | harder RAILJACK, take Batch 07 | all of them |
| 10 | *Outbound* | the movement exam | the Slag Compactor chases you up |
| 11 | **The Yard** | the combat exam | the Foreman, then the van |

- **Every fight is bigger than the last (user, 2026-11-24):** the robots are easy to kill and players enjoy mowing them down, so each room has a good number of them, and more than the room before.
- **A mix with flow, never a spam of one kind (user, 2026-11-24):** a decent amount of robots as the fodder, fewer spiders, a drone or two thrown in here and there, a heavy with its escort. Fights are lists of squads (`FwhFight`): one squad at a time, each a mix from one or two doors, the next when that one is nearly down and after a breath. A tube lets out one drone, a vent two spiders (three at a room's end), a shutter its robots two abreast.
- **Robots never come in single file (user, 2026-11-24; fixed for the whole game, not here):** `enemies/robot_squad.gd` gives every robot in a fight a job: some hold spots round you and shoot (moving after most shots, behind something low when there is one), one or two go round your side, a few push at a time from different sides. A hit makes one hop aside.
- **The palette (user's swatch, 2026-11-25; first Dispatch, then "the rest of the level"):** 30% petroleum blue, 25% cold steel blue, 20% deep navy teal, 10% dark olive, 7% blackened steel, 5% weathered sage, 3% electric turquoise (the line and what glows). It is put on by the shader over the painted textures, the same for every room: `PAINT` and `LEAN` in `fwh_level.gd`, no bake. Red stays danger. The first two palettes (bright enamels, then blue-violet iron and oxblood) are gone from what you see.
- **Small props are separate objects (user, 2026-11-25; CLAUDE.md):** `const PROPS` in each room's script, one line each; models in `tools/fwh/art_props.py` and the end of `art_dyn3.py`.
- **Where they come from is where you go:** the last wave of a room walks out of the door you need. A straggler can't hold it shut.
- **Direction:** one painted line runs the whole route; huge department numbers count down; each colour has one meaning (cyan = this way, red = danger, FOINT yellow = a machine that moves).
- **Safety posters are the tutorial:** each forbids the exact move you need next, and shows its button.
- **One employee per floor behind glass** keeps working through the gunfight.
- **FOINT heavies** (OmHeavy's brain) instead of scaled-up robots, from Freight on.

- **Prog arrives with the service pistol and the SMG (user, 2026-11-24):** they come with the level, as in the original; fights are balanced round them.

## Prog's reach (measured 2026-11-23)

Single jump 3.6 m across, 1.6 m up. Double jump 6.3 m across at a run (8.7 m sprinting), 3.3 m up, 1.0 s in the air. Crouch leap 6.3 m across, 2.1 m up. Ledge grab 1.35 to 2.15 m above the feet. Rules: single-jump gaps up to 2.5 m and steps up to 1.2 m; double-jump gaps 3.5 to 5 m and steps up to 2.8 m; 5.5 m is the hardest required jump. A fall costs seconds, never health.

## The first stretch (built 2026-11-24)

Roof, Dispatch, Parcel Line. Level `fwh` (`levels/fwh/`), LEVEL SELECT "FOINT WAREHOUSE (SLICE)". The user played it and asked for three changes (below), then "Build the next rooms".

- **The place (proposal):** Dispatch is where FOINT *dispatches*: four enormous launch cannons fire cargo pods over the city ("SAME-MINUTE DELIVERY"). Their barrels stand out of the roof and fire while you cross it; inside you meet their breeches. The yard, the van and the Foreman at work are far below the roof's edge.
- **Pipeline:** gameplay, colliders and machines in `levels/fwh/*.gd`; the level dumps its layout for Blender; `tools/fwh/` paints the textures, builds the static art over that layout, bakes the light (a lightmap for the big surfaces, vertex light for the small ones, the alarm as a second light in the alpha) and exports `assets/fwh/`. Static surfaces are unshaded texture times baked light plus the shared flash lights; characters and machines take real, shadowless lamps and the room's hemisphere.

## The second stretch (built 2026-11-24): Sorting, Machine Hall, Freight and the carriage

Ends at the Scrap Cranes' door at the bottom of the shaft.

- **Sorting**: in high on a gallery, the way on lit across the hall. A tower reads every parcel and sends it down one of four chutes: GOLD CUSTOMERS, CUSTOMERS, LATE PAYERS, and LOST PROPERTY, which is a furnace. Six squads: two along the mezzanine (each with one drone), three on the floor (robots with a pair of spiders or a drone), and the best mix out of the door you need. Quality assurance ("TODAY'S ACCURACY 4%") works on behind glass.
- **Machine Hall** (midnight over ember): two long leaps, three pistons, a turning gear, two coupling rods, a belt under three presses that lift one after another as fast as he runs. Nothing is waited for. No fight.
- **Freight** (slate, sodium docks): container lanes, six dock shutters, volt drums, FOINT's gun heavies (they paint you before they fire). The last wave comes up on the freight carriage; take it down. It stops at B1 RETURNS, B2 COMPLAINTS and B3 HUMAN RESOURCES, and each floor's staff gets on.
- **How the ride works:** the carriage stays where it is; Freight and the shaft go up past it. So everything after it is built at Freight's own height (the carriage's deck is y -10) south of the shaft, and whoever loads a later checkpoint has the shaft all the way up.
- **Fights** (reworked after the user's play, 2026-11-24): Dispatch 26 robots + 7 workers; Sorting 33 robots, 7 spiders, 6 drones + 8 workers; Freight 37 robots, 4 heavies, 7 spiders, 4 drones + 8 workers, then the ride's 12 robots, 3 spiders, 2 drones and a heavy. How hard they are is the user's to judge by playing: bot runs say little about a person's (user, 2026-11-24).
- **Measured** (GTX 1660 Ti, 1080p): 2.7 to 4.7 ms of GPU, 140 to 290 draws; with 22 robots after him, firing, the alarm on, 11.6 ms a frame in all.
- **Known:** the first pistol shot, SMG burst, kill and drone of a session each cost one 50 to 130 ms frame (the game's own effects being made, in every level; the robots themselves are made during loading here).
- **Voices:** the handler's new lines, quality assurance's and the dock clerk's are subtitled and silent until the Gemini limit allows (`FwhSound.LINES`, the same `v_<id>.wav` names).
- **Proposals of mine to judge with it:** the tower and its four chutes, LOST PROPERTY's furnace, the floors the carriage stops at, the posters, adverts and lines, who sits behind the glass (Sorting: the cyclops; Freight: the snakeneck).

## The third stretch (built 2026-11-25): Scrap Cranes to the Yard

"Build the rest of the level" (user, 2026-11-25). The level now runs from the roof to the van. Everything after the carriage stands south and west of the shaft at Freight's own height, going down to y -22 and back up to the Yard's y 0.

- **Scrap Cranes** (`fwh_scrap.gd`): the bottom of the shaft opens onto a pit over a shredder: two containers swinging on their hooks, a belt that carries him, a turning magnet, a zigzag over three wrecks. Nothing is waited for. No fight. The dock's floor is the floor of the passage in from the shaft; its walls only stand while the carriage is down (`FwhFreight.down()`).
- **Reclamation** (`fwh_reclaim.gd`): two reclaimers down the middle with a lane each side, one between and their tops for whoever leaps. Six squads: 41 robots, 5 ramming heavies (OmHeavy's "assault", new here as `ram`), 2 gun heavies, 7 spiders, 5 drones, 7 workers; volt drums. The last squad walks out of Containment's door.
- **Containment** (`fwh_vault.gd`): quiet with six guards and a gun heavy, a harder RAILJACK at the round vault's panel, its door rolls aside, take Batch 07 (hold), and the biggest fight of the level: five squads, 44 robots, 4 rammers, 3 gun heavies, 10 spiders, 6 drones. The door to Outbound opens with the last of them.
- **Outbound** (`fwh_outbound.gd`): 22 m up a shaft round the parcel lift, two belts, a piston, a long leap, and the Slag Compactor from wall to wall under him, faster the further ahead he is (0.55 to 3.2 m/s). Caught or fallen: back on the last landing at full health, the Compactor 8 m below it.
- **The Yard** (`fwh_apron.gd`): the Foreman, then the gate, the van, three fixed shots and FOINT CITY.
  - **The Foreman, rebuilt 2026-11-25** on the original warehouse's (`levels/warehouse/wh_foreman.gd`, JS `boss.js`), which the user rated far above the 11-23 one in everything (animation, weight, attacks, size, movement, sounds, eye, camera, platforms). `fwh_foreman.gd` is the simulation (one pose drives the model, the weapons and the hits), `fwh_foreman_view.gd` its look and its floor tells. Life size (not 0.85); a stride walk that plants a foot every 0.56 s with dust, a step sound and a thud in the camera; a chassis 4 m up that you can run under; eight attacks, each with its wind-up and its tell: FREIGHT RAM (lane and chevrons, jets), MISSILE SALVO (rings that fill under you), DECK PURGE (a floor lane charges amber then goes live, `fwh_purge.gdshader`), PRESS (a ring where the hammer lands), FORK (a low sweep you jump, its arc on the floor), RIVETS (a fan from the fork's gun), PILE DRIVER (a shockwave ring you jump, two in phase 3), CARGO (crates fall where you stand and stay 6 s as platforms). After every attack the eye opens slowly (0.45 s), stays open, latches shut (0.55 s): 3x damage there, 0.3x on the armour. Phase 2 at 66% (PILE DRIVER ONLINE) and 3 at 33% (OVERDRIVE) chain attacks without a break ("OVERTIME"). A health cell every 12% of its hp. The original's sound cues (`RobotAudio` boss-*). Robots out of the docks while its eye is open (the original's support waves, cap 5); they shut down with it.
  - **Its arena** (after the original's apron): a line of perches (2.6 m) along each side with a traverse shuttling between them (2.5 m gaps), boarding steps (1.3 m), a lift deck at each end that rises 1.8 m from phase 2 (up for the waves, the purge and the open eye, down for the cargo), three purge lanes across the yard with safe gaps between. The pieces are props and movers (`fm_perch`, `fm_step`, `fm_rail`, `fm_pit` in `const PROPS`; `fm_traverse`, `fm_deck`, `fm_cargo` in `art_dyn3.py`): move one with a line and a restart. The camera pulls back to 11.5 m with a wider lens for the fight (the original's), and the way back into the shaft shuts behind you.
- **Art:** `tools/fwh/art_deep.py` dresses whatever `lay.hall / passage / landing / mark` lay out; each room's own file adds its set piece. Draft bakes (1024 px, 40 samples, 1 to 1.5 minutes a room).
- **Checked by bot:** every jump of the Scrap Cranes and Outbound, one at a time.
- **Voices:** the handler's new lines, the inspector's and the custodian's are subtitled and silent until they are recorded with Gemini.
- **Proposals of mine to judge with it:** the two employees behind glass (twohead, tvbot) and their lines, the adverts, the vault's look, the vault's guards before the hack, the Compactor's chase being about seconds and not health.

## Status of the first stretch (2026-11-24)

Built and tested: Roof, Dispatch, Parcel Line. LEVEL SELECT "FOINT WAREHOUSE (SLICE)", console `level fwh`, F6 checkpoints `roof`, `roof.hack`, `dispatch`, `dispatch.exit`, `parcel`, `parcel.moving` ...

- **Play-tested by bots:** RAILJACK run to its end by its own autopilot opens the roof door; Dispatch cleared by a good, a careless and a bad-aiming player (the last one dies once); every jump of the roof and the Parcel Line made by Prog and by Tommy (26 s for a perfect run of the Line); falls put you back on the last landing at full health; a death comes back at the checkpoint.
- **Changed after the user's first play (2026-11-24):** a soft chime instead of the siren; no belt runs against you any more (it broke the pace and made the jumps too easy), so the two fast belts carry you and their parcels ride ahead; a shutter waits until you come near, opens once, lets its robots out and stays open.
- **Since then:** Dispatch has 19 robots instead of 13 (Prog arrives with the SMG); a jumping course's step now counts only once he has landed on it.
- **Frame time** (GTX 1660 Ti, 1080p, two other games running): 1.8 to 3.4 ms of GPU, 98 to 201 draws.
- **Voices:** Prog's two lines are recorded (Gemini, Algenib). The handler's seven and the clerk's four are written and subtitled but silent: Gemini's free limit (10 takes a day) was used up. They go through `FwhSound`'s radio once `assets/sfx/fwh/v_<id>.wav` exists (handler Alnilam, clerk Schedar; `F:/prog-godot-cache/fwh/voice/cut.py` cuts a take into lines).
- **How the art is made and rebuilt:** `tools/fwh/README.md`.
- **Proposals of mine to judge with it:** the launch cannons and "SAME-MINUTE DELIVERY", the posters' and adverts' texts, the clerk in the complaints booth and their lines, "RETURN TO SENDER" after a missed jump, the strip curtains, the handler's and clerk's voices.
- `levels/schleed_range` uses `FwhMachines` too (another session): keep its functions.
