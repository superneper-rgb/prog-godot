# PROG
# MASTER LEVEL DESIGN PHILOSOPHY & AI PRODUCTION STANDARD
### Version 1.0 — PS2-Era AAA Action-Platformer Design Framework

**Project:** PROG  
**Game type:** Third-person 3D action-platformer / shooter  
**Primary inspiration:** Ratchet & Clank (2002), Going Commando, Up Your Arsenal, and Deadlocked  
**Technology:** Godot 4.7 (GDScript, Forward+, Windows .exe)  
**Purpose:** Permanent design and implementation standard for all future PROG levels  
**Intended recipient:** Claude Code or any other AI coding/development agent working in this project

---

# 1. THE ULTIMATE CREATIVE OBJECTIVE

PROG is an original third-person action-platformer that aims to capture the exceptional level design, movement, combat, atmosphere, and craftsmanship of the original PlayStation 2 Ratchet & Clank games.

The goal is not simply to recreate PS2 graphics or copy familiar mechanics.

The goal is to understand **why those games felt so good to play** and apply those principles to an original, bizarre, darkly comedic science-fiction universe.

We are aiming for the **quality and intentionality of a flagship PS2-era AAA game**, not a quick indie prototype assembled from primitive geometry.

Every level should have:

- A distinctive identity, visual silhouette, and atmosphere.
- Strong, deliberately composed architecture.
- Engaging moment-to-moment movement.
- Purposefully constructed enemy encounters.
- Varied combat spaces and interesting verticality.
- Memorable traversal and platforming.
- Meaningful exploration and optional rewards.
- A clear sense of adventure and progression.
- Substantial environmental storytelling.
- Carefully paced escalation and downtime.
- At least several moments that players will genuinely remember.
- Well-integrated mechanics, enemies, and set pieces.
- Thorough gameplay testing, iteration, and polish.

However, production quality must not be confused with excessive detail, unnecessary complexity, or sheer content volume.

**A smaller, tightly designed level is better than a giant mediocre one. A longer level is justified only when its gameplay warrants the additional length.**

The guiding standard is that every important space, encounter, and traversal sequence must exist for a reason.

---

# 2. UNDERSTANDING THE PS2 RATCHET & CLANK DESIGN DNA

The original PS2 Ratchet & Clank games provide our primary design reference.

Study the original four releases for their underlying level-design principles rather than reproducing their actual environments or copyrighted assets.

## 2.1 The feeling of moving through an authored adventure

Classic Ratchet levels rarely feel like featureless rooms connected by random passages.

The player experiences a sequence of locations that belong to a convincing larger environment.

A level might lead through:

- A recognizable arrival area.
- An open combat space.
- A narrower connecting route.
- A vertical platforming section.
- A larger landmark visible earlier.
- An environmental interaction.
- A major battle or story event.
- A secret route.
- A final challenge.
- A satisfying exit or destination.

The geometry reinforces the illusion that the player is navigating a real place, even when that place is absurd, fantastical, or architecturally exaggerated.

## 2.2 Distinct planets and destinations

Classic Ratchet levels have identifiable personalities.

Their architecture, enemies, palette, machinery, hazards, music, and atmosphere combine into a cohesive identity.

PROG must reproduce that degree of environmental individuality.

A mafia mansion, an alien casino, a giant industrial factory, an organic living staircase, and a terrifying scientific laboratory should never feel like reskins of the same level.

Their underlying gameplay architecture should reflect the function and identity of the place.

## 2.3 Combat as spatial gameplay

Ratchet-style combat is not merely standing behind cover and shooting.

The player's movement is part of the combat system.

Good arenas encourage:

- Constant repositioning.
- Strafing.
- Jumping.
- Midair movement.
- Switching elevation.
- Responding to different threats.
- Using multiple weapons.
- Exploiting environmental openings.
- Recognizing attack patterns.
- Understanding when to advance and when to retreat.

An arena must be interesting even before enemies are placed.

Its architecture should encourage satisfying decisions.

## 2.4 Platforming as a major ingredient

Traversal is not filler placed between firefights.

It should be enjoyable in its own right.

The player should encounter:

- Jumping challenges.
- Varied elevations.
- Moving platforms.
- Narrow routes.
- Vertical shafts.
- Timing-based hazards.
- Environmental machinery.
- Optional difficult paths.
- Interesting combinations of mechanics.

Because PROG already has movement systems inspired by the original Ratchet games, levels should take advantage of those systems rather than constantly inventing new traversal controls.

## 2.5 Exploration and optional rewards

Good exploration rewards curiosity.

Interesting secondary routes, strange architectural details, distant platforms, and visible inaccessible areas can motivate the player to search.

Secrets should feel discovered, not randomly assigned.

Optional content may include:

- Currency.
- Weapon-related rewards.
- Existing upgrade resources.
- Health or ammo.
- Collectibles.
- Environmental storytelling.
- Hidden encounters.
- Shortcuts.
- Special optional challenges.

Inspect the game's real progression systems before deciding which rewards exist.

Do not invent an unsupported economy or upgrade framework.

## 2.6 Purposeful pacing

One of the biggest lessons from the classic games is variety.

A memorable adventure might transition from:

1. Light exploration.
2. Small skirmish.
3. Platforming.
4. Environmental spectacle.
5. Medium combat arena.
6. Recovery and discovery.
7. New hazard.
8. Large battle.
9. Narrative surprise.
10. Final challenge.

Not every level needs this exact sequence.

The principle is that intensity should rise and fall deliberately.

If the player is continuously fighting identical enemies in identical spaces, the level is failing.

---

# 3. LEVEL ARCHITECTURE: NO SINGLE TEMPLATE

**Every level must use the structure that best suits its concept.**

Do not force every level into the same hub-and-three-branches formula.

Available approaches include:

## Linear cinematic assault

A primarily forward-moving level designed around escalating combat and dramatic story beats.

Ideal for:

- Military invasions.
- Prison escapes.
- Pursuits.
- City attacks.
- Emergency situations.
- Large-scale battles.

Even linear levels should contain interesting architecture, tactical choices, small side paths, and visual depth.

## Branching adventure level

A recognizable hub or series of interconnected spaces provides multiple substantial routes.

Ideal for:

- Cities.
- Complexes.
- Research facilities.
- Alien settlements.
- Huge mansions.
- Industrial sites.

Branches should differ in their actual gameplay, not merely their color or decorations.

## Interconnected loop level

The player encounters shortcuts, interconnected floors, return paths, and previously visible locations.

Ideal for:

- Dense urban areas.
- Vertical structures.
- Mechanical facilities.
- Castles.
- Fortresses.
- Compact exploratory destinations.

## Vertical traversal level

The level is principally about ascending, descending, crossing, or navigating unusual geometry.

Ideal for:

- Towers.
- Gigantic creatures.
- Floating structures.
- Mountain environments.
- Moving machinery.
- Living architecture.

## Arena-focused level

A combat-heavy destination with a sequence of distinct encounters, arena transformations, and major enemy confrontations.

Ideal for:

- Gladiatorial competitions.
- Criminal fighting venues.
- Military strongholds.
- Controlled combat trials.

## Hybrid level

A carefully selected combination of the above.

Most ambitious story levels can use hybrid structures, but only when the combination serves the concept.

**Do not add branches merely because branching sounds sophisticated. Do not force linearity merely because it is easier to code.**

Choose deliberately.

---

# 4. LEVEL SCALE AND DURATION

There is no mandatory universal level duration.

Some destinations should be compact and intense.

Others should feel like substantial adventures.

Determine the correct length from:

- The story significance.
- Variety of gameplay.
- Number of genuinely distinct environments.
- Encounter complexity.
- Required objectives.
- Traversal depth.
- Exploration opportunities.
- Boss importance.
- The amount of novelty the level can sustain.

A major campaign destination may justify 30–50 minutes or more.

A short story mission may be far shorter.

These are possibilities, not quotas.

**Never pad a level with duplicate encounters, enormous empty distances, or unnecessary fetch objectives.**

Avoid making levels so short that their primary concept is barely explored.

---

# 5. ARCHITECTURAL DESIGN STANDARDS

## 5.1 Every location needs a recognizable identity

Important rooms and spaces should possess memorable features.

Examples:

- A gigantic suspended engine above a factory chamber.
- An alien casino floor with enormous mechanical slot machines.
- A government building with a bizarre central monument.
- A laboratory suspended above a massive reactor.
- A flooded industrial canyon full of moving cargo.
- A mansion that turns out to be a spacecraft.

The player should be able to describe major areas from memory.

## 5.2 Design spaces for gameplay first

Before detailing scenery, establish:

- The player's entry and exit.
- Ground elevations.
- Important sightlines.
- Cover structures.
- Platforming routes.
- Enemy positions.
- Hazard locations.
- Optional connections.
- Safe recovery areas.
- Camera requirements.
- The intended emotional impact.

Do not build beautiful rooms that are unpleasant to navigate.

## 5.3 Avoid generic geometric construction

A room is not interesting merely because it contains many boxes, pipes, cylinders, and ramps.

Strong architecture comes from:

- Silhouette.
- Massing.
- Proportion.
- Functional organization.
- Vertical relationships.
- Layering.
- Material contrast.
- Sightlines.
- Architectural landmarks.
- Purposeful asymmetry.
- Believable structural connections.

Build a convincing primary form before adding decoration.

## 5.4 Functional environmental logic

Even ridiculous environments should appear to function according to their own rules.

A factory should explain how materials move through production.

A casino should have gambling floors, staff/service access, security, administration, and financial operations.

A military base should provide defensible positions, transport infrastructure, staging areas, and logistics.

A mansion should have residential spaces, ceremonial areas, staff facilities, and security infrastructure.

A spaceship should have recognizable propulsion, command, maintenance, and transport systems.

Not every structure needs realistic engineering.

But the environment must appear intentionally designed, not randomly assembled.

## 5.5 Verticality and spatial relationships

Prefer spaces with interesting layered geometry.

Possibilities include:

- Overhead walkways.
- Balconies.
- Suspended platforms.
- Pits and shafts.
- Elevated firing positions.
- Sloped approaches.
- Moving machinery.
- Multi-level combat arenas.
- Bridges overlooking previous destinations.

Use verticality to improve gameplay, not merely for visual spectacle.

## 5.6 Recontextualize previous spaces

A powerful technique is allowing the player to see previous locations from new positions.

Examples:

- Crossing a bridge above an earlier arena.
- Returning to a familiar hub after opening a shortcut.
- Seeing a machinery room from the maintenance deck above.
- Revisiting a hallway after an environmental transformation.
- Watching a city or landscape from a spacecraft leaving it behind.

This helps the world feel interconnected and gives progression spatial meaning.

---

# 6. NAVIGATION AND PLAYER GUIDANCE

Players should usually understand where they are trying to go without relying on constant floating arrows.

Use:

- Recognizable landmarks.
- Strong lighting and composition.
- Clear destinations.
- Architectural framing.
- Leading lines.
- Visible machinery.
- Distinct doorways.
- NPC clues.
- Environmental motion.
- Short views of later objectives.

Allow some genuine exploration.

The objective is intuitive navigation, not eliminating discovery.

## 6.1 Main paths

Required routes must be identifiable, even in unfamiliar environments.

## 6.2 Optional paths

Secondary routes should have subtle but understandable clues.

## 6.3 Branching spaces

When multiple paths exist, clearly communicate meaningful distinctions through the environment.

## 6.4 Dead ends

Avoid empty dead ends with no reward, joke, encounter, view, or narrative purpose.

## 6.5 Objective indicators

Use existing objective markers when useful, particularly in complicated multi-stage missions.

Avoid plastering the entire environment with markers that trivialize navigation.

---

# 7. COMBAT ENCOUNTER DESIGN

Combat must feel authored, tactical, mobile, and exciting.

Do not simply place enemies at random positions and call it an encounter.

Each significant battle needs a reason to exist and a distinct gameplay identity.

## 7.1 Encounter planning

For each encounter, define:

- The intended opening.
- Number and roles of enemies.
- Initial enemy positions.
- Player approach direction.
- Cover and elevation.
- Reinforcement triggers.
- Environmental hazards.
- Intended pressure.
- Player movement options.
- Ammo and health assumptions.
- Ending condition.
- Next pacing beat.

## 7.2 Enemy roles

Different enemies should produce different problems for the player.

Examples:

**Basic shooters:** Provide ordinary ranged pressure.

**Aggressive rushers:** Prevent the player from remaining stationary.

**Marksmen:** Force awareness of distant elevated threats.

**Heavy enemies:** Require sustained attention or particular weapon strategies.

**Mobile ranged enemies:** Challenge aiming and positioning.

**Support enemies:** Buff, protect, reposition, or otherwise alter the fight.

**Flying enemies:** Add vertical and tracking pressure.

**Specialized enemies:** Introduce location-specific mechanics.

Enemies do not have to fit conventional sci-fi soldier archetypes.

PROG can use bizarre aliens, robots, mutants, living objects, grotesque creatures, or other original designs.

Their gameplay roles still need to be readable.

## 7.3 Mixed compositions

Do not create every encounter using identical packs of enemies.

A good battle might combine:

- A heavy enemy controlling the middle.
- Marksmen on an upper gallery.
- Fast enemies entering from the sides.
- Environmental hazards.
- A moment of temporary relief.
- A final push by specialized reinforcements.

The exact composition depends on the level.

## 7.4 Deliberate enemy placement

Use a hybrid of:

- Pre-positioned enemies.
- Scripted ambushes.
- Triggered reinforcements.
- Controlled enemy waves.
- Boss summons.
- Level-specific enemy behaviors.

Do not rely on unlimited random spawning.

## 7.5 Physical enemy deployment

Reinforcements should enter from believable sources:

- Doors.
- Corridors.
- Elevators.
- Security alcoves.
- Transport vehicles.
- Hatches.
- Dropships.
- Concealed passages.
- Mechanically opening deployment stations.

Enemies should not visibly pop into existence in open space.

If concealed spawning is used, it must be hidden from the player until the enemy can emerge naturally.

FOINT WAREHOUSE (`levels/foint_warehouse`) contains work toward physical deployment infrastructure. Inspect that implementation before building redundant systems.

## 7.6 Large-scale battles

Occasional massive firefights are explicitly desired.

Do not shy away from enormous confrontations involving many enemies.

However, large battles must have structure.

A major encounter should feature:

- A strong visual setting.
- Clear opening pressure.
- Multiple tactical phases.
- Different reinforcement paths.
- Interesting terrain.
- Opportunities to move aggressively.
- Controlled escalation.
- A satisfying conclusion.

The excitement should come from the battle's composition, not merely the enemy count.

Use measured performance optimization so large encounters remain playable.

## 7.7 Combat spaces and movement

Arenas should make use of PROG's existing movement system.

Encourage:

- Strafing.
- Jumping.
- Directional movement.
- Elevation changes.
- Air control.
- Weapon switching.
- Environmental awareness.

Avoid combat spaces that demand remaining perfectly stationary behind a single wall for long periods.

## 7.8 Encounter identity

Every major battle should have a recognizable defining feature.

Examples:

- A moving factory platform battle.
- A firefight around rotating casino machinery.
- A siege across multiple balconies.
- A battle with a collapsing bridge.
- A fight on a moving train.
- A large courtyard ambush followed by enemy air support.
- A room whose safe areas change as machinery cycles.

Do not repeat a gimmick without meaningfully developing it.

---

# 8. PLATFORMING AND TRAVERSAL DESIGN

Movement and platforming are core pillars of PROG.

They deserve the same attention as combat.

## 8.1 Respect the existing movement mechanics

Before designing jumps, inspect the game's actual controller.

PROG has been developed toward the feel of classic Ratchet & Clank movement.

Relevant systems may include:

- Variable-height jumping.
- Double jump or front-flip behavior.
- Directional flip animations.
- Strafing.
- Air control.
- Sprinting.
- High jumping.
- Ledge grabbing.
- Camera recentering.
- Controller support.

**Inspect the actual current implementation. Do not assume every historically discussed mechanic is still implemented exactly as described.**

Design levels around the systems that genuinely exist.

## 8.2 A traversal challenge needs a purpose

Interesting platforming can:

- Provide a shortcut.
- Cross dangerous machinery.
- Create vertical progression.
- Reach an optional reward.
- Escape a collapsing environment.
- Traverse moving vehicles.
- Prepare the player for a boss mechanic.

Do not add a random sequence of floating platforms simply because a room needs more gameplay.

## 8.3 Teach, develop, combine, test

When introducing an unfamiliar traversal hazard:

1. Show it safely.
2. Let the player practice a simple version.
3. Increase timing or movement complexity.
4. Combine it with another familiar element.
5. Introduce limited enemy pressure if appropriate.
6. Deliver a satisfying final challenge.

Not every mechanic needs a long tutorial.

Simple concepts may be communicated through level geometry alone.

## 8.4 Moving machinery must make sense

Platforms should feel physically grounded.

When possible, show:

- Rails.
- Motors.
- Pistons.
- Cables.
- Rotating supports.
- Suspension hardware.
- Hinges.
- Actuators.
- Fictional propulsion devices with consistent visual rules.

Their collision should track the actual visible motion.

Do not animate one platform while its collider remains elsewhere.

## 8.5 Platforming safety

Test:

- Jump reach.
- Headroom.
- Landing width.
- Moving-platform speeds.
- Fall recovery.
- Checkpoint placement.
- Camera visibility.
- Player momentum.
- Ledge-grab reliability.
- Repeated failure frustration.

Do not require unreasonable pixel-perfect timing.

Challenges should feel demanding but fair.

---

# 9. TWO PLAYABLE CHARACTERS: PROG AND TOMMY

PROG contains at least two playable characters.

## Prog

Prog is the larger and taller protagonist.

He is unusually powerful and physically imposing, despite his absurd appearance.

He is not a weak comic-relief character.

## Tommy

Tommy is the smaller, white, cylindrical/blobby character with a propeller hat.

He rarely speaks and generally communicates through actions and presence.

## Shared movement expectations

Prog and Tommy have essentially equivalent movement capabilities.

They may differ in scale, animation, and collision requirements.

### Mandatory geometry compatibility

Every required and optional route must work for both characters.

This includes:

- Doorways.
- Corridors.
- Lifts.
- Narrow ledges.
- Platforms.
- Jump arcs.
- Low ceilings.
- Moving machinery.
- Combat arenas.
- Environmental interactions.
- Camera collision.

Inspect actual character metrics, collision capsules, rigs, and movement values.

Never assume that a path tested with one character automatically works for the other.

### Story-controlled switching

Playable-character selection and switching are story-dependent.

There is no general unrestricted mid-level character switching.

If a level is explicitly assigned to one character, follow that assignment.

A level designer may propose a switch, but **must request approval before implementing an unrequested story-controlled switch**.

---

# 10. WEAPON AND GADGET PHILOSOPHY

PROG's weapons are primarily combat tools.

Levels should encourage players to use their existing arsenal in creative ways.

Avoid designing progression around arbitrary weapon-as-key requirements unless a specific weapon or gadget is intentionally introduced for that purpose.

## Allowed creativity

A level may introduce:

- A temporary weapon.
- A situational environmental weapon.
- A unique combat gadget.
- A new weapon specifically effective against a boss.
- An existing weapon given special utility in a particular encounter.

These must serve meaningful gameplay.

## Restrictions

Do not introduce mandatory equipment that players cannot reasonably obtain.

Do not make required progression depend on a weapon the player may lack.

Do not invent whole new progression economies casually.

Do not substantially modify core weapon feel, damage handling, aiming, recoil, or movement-combat interactions without approval.

New mechanics should be modular and preserve established combat quality.

---

# 11. BOSS DESIGN — FLAGSHIP STANDARD

Boss fights must receive significantly more attention than ordinary encounters.

A memorable boss is not simply a giant enemy with enormous health.

It should represent a distinctive gameplay event.

## 11.1 Bosses are not mandatory everywhere

Some levels may end with:

- A major battle.
- A spectacular escape.
- A cinematic set piece.
- An objective defense.
- An environmental challenge.
- A narrative confrontation.

Choose the finale that suits the level.

Do not force a boss into every destination.

## 11.2 Boss identity

Every major boss needs:

- A memorable visual design.
- A coherent relationship to the environment.
- A recognizable fighting style.
- Distinctive attacks.
- Clear strengths and weaknesses.
- Meaningful player counterplay.
- A satisfying introduction.
- A memorable resolution.

## 11.3 Foreshadowing

Introduce important bosses through the environment before the fight.

Possible methods:

- Rumors.
- Strange damage.
- Environmental displays.
- NPC dialogue.
- Distant appearances.
- Previous victims.
- Arena architecture.
- Small demonstrations of their abilities.

The boss should feel like part of the world, not an arbitrary creature placed behind the final door.

## 11.4 Attack readability

Boss attacks must have:

- Recognizable anticipation.
- Understandable timing.
- Clear danger areas.
- Fair reaction opportunities.
- Consistent behavior.
- Appropriate audiovisual feedback.

Fast attacks are permitted.

Unavoidable or unreadable attacks are not.

## 11.5 Multi-phase escalation

Major bosses should evolve during the battle.

A proper phase transition may change:

- Attacks.
- Movement.
- Defensive behavior.
- Arena geometry.
- Vulnerability conditions.
- Environmental hazards.
- Support enemies.
- The player's optimal strategy.

Do not merely raise damage and attack speed.

## 11.6 Arena interaction

A flagship boss should interact with its environment where appropriate.

Examples:

- Smashing cover.
- Activating machinery.
- Shifting platform positions.
- Breaking sections of floor.
- Repositioning between elevations.
- Transforming the arena.
- Using level-specific hazards.

All arena changes must remain readable and physically playable.

## 11.7 Vulnerability and counterplay

The player needs meaningful ways to damage the boss.

Possibilities include:

- Open vulnerability windows.
- Breaking shields.
- Interrupting attacks.
- Exploiting recovery periods.
- Targeting environmental machinery.
- Using certain weapon types efficiently.

Avoid arbitrary invulnerability without explanation.

Avoid tedious waiting cycles that prevent active participation.

## 11.8 Resource fairness

Check player survivability across phases.

Ensure:

- Health and ammunition are reasonably available.
- Boss damage is tuned for realistic player mistakes.
- Checkpoints do not create frustrating repetition.
- Long introductory scenes can be skipped or replayed appropriately.
- Phase reset logic is reliable.
- No weapon softlocks occur.

## 11.9 Dynamic and unusual bosses

PROG's surreal universe allows extremely unconventional boss designs.

A boss may:

- Transform into bizarre geometry.
- Manipulate the arena.
- Use living machinery.
- Possess highly abnormal anatomy.
- Shift between fighting forms.
- Weaponize environmental systems.

For example, the established major antagonist FRUG can transform into a giant red cube and violently leap and smash around the environment.

That kind of extraordinary transformation is appropriate for PROG.

However, established characters and abilities must remain consistent with canon.

Do not introduce FRUG into unrelated levels without approval.

## 11.10 Bosses in the first slice they appear in

The first time a boss is shown for review, it must include:

- Functional attacks.
- Telegraphs.
- Hit detection.
- Damage and vulnerability logic.
- Phase transitions.
- Arena interactions.
- Defeat conditions.
- Reset behavior.
- Finished model, textures, animation, effects, and sound.
- Story progression after victory.

A static boss model or ordinary enemy with inflated health is not an acceptable substitute.

Placeholder visuals are not acceptable.

Placeholder mechanics are not acceptable either.

---

# 12. WORLD, TONE, AND ART DIRECTION

## Core world identity

PROG is a bizarre sci-fi universe where nearly anything can exist.

Characters can be:

- Aliens.
- Mutants.
- Robots.
- Cryptids.
- Grotesque biological creatures.
- Living objects.
- Sentient machinery.
- Unusual humanoids.
- Creatures with nonsensical anatomy.

The world can be inspired by the surreal social comedy and unpredictable creature variety of shows such as Smiling Friends and Rick and Morty.

However, **do not copy those shows' specific characters, plots, visual designs, or jokes**.

Create original PROG material.

## The tonal combination

The universe should feel:

- Absurd.
- Weird.
- Funny.
- Sometimes grotesque.
- Occasionally genuinely disturbing.
- Inventive and surprising.
- Cynical.
- Violent when appropriate.
- Colorful or grim depending on location.
- Filled with strange everyday behavior.

Characters often treat astonishingly bizarre situations as completely normal.

That deadpan normalcy is important.

**Weird first (user, 2026-11-25).** The corporations (FOINT, GOINT, Schleed) are part of the world, not the theme of every level, and PROG is not a capitalism allegory. Do not build a level's ideas, props or jokes around commerce, offices and paperwork (vending machines, office chairs, bills, subscriptions, payments, forms) unless the level belongs to one of those companies, and even then sparingly. A level's identity should come from a strange creature, place, culture, experiment or mechanic. See "Weird first" in section 1 of `docs/universe_bible.md`.

## Humor

Do not fill every scene with nonstop jokes.

Humor works best when embedded in:

- Environmental signage.
- NPC conversations.
- Background activity.
- Alien customs.
- Strange biology.
- Weird domestic routines.
- Ridiculous security procedures.
- Unexpected creature behavior.

Allow serious and threatening moments to remain serious.

## Existing world references

Established or previously developed PROG concepts include:

**FOINT:** An important commercial/corporate entity with high-ranking members including FRUG.

**Foint-N-Shoot:** A weapons-related commercial brand.

**Goint Life Assurance:** An armor-related business with the slogan "Premium Coverage."

**Foint Arena / Foint Dome:** An arena and its associated venue, connected to a green-alien hub-world tip about earning money.

**Green aliens:** Generally on friendly terms with Prog and Tommy, without a permanent formal alliance.

**Grey aliens:** A hostile, mafia-like criminal faction with strong prejudice against greens.

**The Mother:** Head of the grey mafia.

**The Mothership:** Her mansion-shaped spaceship residence and fortress.

**SERN:** A shady scientific organization responsible for unethical experimentation.

**Dorbatelaphinium:** A powerful element used in augmenting living beings and technology. It was secretly involved in Prog's creation, which Prog discovers only later in the story.

**The Dyosphere:** A major SERN experiment whose precise nature is not yet established.

**FRUG:** A major antagonist and high-ranking FOINT member, originally a runaway from SERN who later renewed a paid relationship with them. Extremely strong, fast, intelligent, hot-headed, sociopathic, and capable of transforming into a giant red cube. Wears a suit in office settings, but fights unclothed in his established form.

These world elements provide continuity, not a mandate to include all of them in every mission.

Do not casually connect unrelated factions, mysteries, or storylines without permission.

---

# 13. ENVIRONMENTAL STORYTELLING

Levels should communicate history and function through their surroundings.

Examples:

- A criminal mansion covered in family portraits and anti-green propaganda.
- A factory whose machines reveal what it produces.
- An abandoned district that something large has been nesting in.
- A research facility whose staff attempted to conceal a disastrous experiment.
- A settlement built in and around the bones of a creature its people still worship.
- A military fortress built around a recognizable defensive purpose.

Environmental storytelling should be discoverable without requiring lengthy exposition.

NPC conversations and scripted interactions can supplement it.

Do not over-explain every bizarre detail.

Some of the world's absurdity should simply exist.

---

# 14. NARRATIVE INTEGRATION

Level events should feel connected to the game's larger story.

Potential techniques:

- Conditional NPC dialogue.
- Environmental changes after player decisions.
- Faction reactions.
- Character-specific interactions.
- Story-controlled player-character assignment.
- Recurring locations and enemies.
- Meaningful mission outcomes.

An established example is the hub-world interaction where a green alien suggests visiting Foint Arena for cash, after which approaching a grey alien on the other side of the hub can trigger accusations of being a green sympathizer, an ambush, and the greys' escape in a UFO car.

This is an **already implemented example of world reactivity**, not a new feature request.

Inspect the existing event system and preserve such continuity where relevant.

## Campaign consistency

A new level must respect:

- Existing completed missions.
- Player progression.
- Available weapons.
- Known characters.
- Existing faction relationships.
- Established narrative consequences.

Do not require the entire future campaign to be built to test one mission.

Levels should be locally testable through the checkpoint tools and the peek tool.

---

# 15. CAMERA AND VISIBILITY

The camera is part of level design.

It must be considered throughout construction.

Important issues include:

- Low ceilings.
- Tight corridors.
- Narrow platforms.
- Large foreground objects.
- Vertical drops.
- Fast jumps.
- Moving machinery.
- Combat near walls.
- Boss-scale attacks.
- Overhead architecture.
- Strafing and directional movement.

Every important challenge must remain readable with the game's real camera.

Do not solve collision or camera issues by silently changing the global camera behavior for the entire game.

If a level-specific adjustment is required, implement it conservatively and test it with both characters.

---

# 16. DIFFICULTY, RESOURCES, AND CHECKPOINTS

Challenges should feel substantial but fair.

Do not artificially inflate difficulty through:

- Excessive enemy health.
- Unavoidable attacks.
- Cheap ambushes without warning.
- Unreasonably narrow platforms.
- Long checkpoint repetition.
- Poor visibility.
- Resource starvation.
- Broken enemy targeting.
- Punishing controls.

## Difficulty curve

Build difficulty through changing demands:

- New enemy combinations.
- More demanding movement.
- Complicated spatial situations.
- Arena transformations.
- Stronger specialized enemies.
- Carefully layered hazards.

## Recovery spaces

After major challenges, give the player occasional opportunities to recover.

These may include:

- Quiet rooms.
- Vendors or resupply facilities.
- Hidden resources.
- Story moments.
- Exploration branches.
- Environmental overlooks.

## Checkpoint philosophy

Place checkpoints at meaningful transitions.

Examples:

- Before major combat encounters.
- After substantial platforming sections.
- Before bosses.
- After difficult objectives.
- At major story changes.

A checkpoint must preserve the correct progression state.

For complicated levels, restarting from a checkpoint must not accidentally respawn completed objectives, trap the player behind doors, or leave required machinery in the wrong state.

---

# 17. EXISTING DEVELOPMENT TOOLS AND VERTICAL SLICE WORKFLOW

PROG already has development tools:

- The in-level checkpoint jump (F6, or `Game.level.load_checkpoint(...)`).
- FORGE, the in-game level editor (F8 in a level).
- The peek tool (`node tools/peek.mjs`), which drives a running game: `eval`, `run`, `shot`, `logs`.
- `node tools/check.mjs`, which compiles every script and runs the project rules.

**Reuse these tools. Do not invent an entirely new level-building interface.**

Every major level should expose useful test checkpoints.

For complicated sequences, checkpoints should support not only teleportation but, where feasible, setup of the intended encounter state.

Examples:

- Required objectives completed.
- Proper enemy composition loaded.
- Appropriate health and ammunition.
- Boss phase initialized.
- Environmental machinery reset.
- Correct story flags applied.

Debug checkpoints are testing tools, not replacements for player-facing checkpoint design.

---

# 18. TECHNICAL PHILOSOPHY — WORK WITH THE EXISTING GAME

The existing game is built in Godot 4.7 with GDScript, with its own simulation, collision, level and editor code.

It is not a new project to be rebuilt from scratch.

Before implementing a level, inspect the actual repository.

Read:

- `CLAUDE.md` (project instructions) and `docs/universe_bible.md`.
- Current level-loading architecture.
- Player controller.
- Weapon and combat systems.
- Animation systems.
- Camera.
- Collision.
- Enemy AI.
- Objective and event systems.
- Checkpoint tools, FORGE and the peek tool.
- Asset loading.
- Existing test infrastructure.

Do not assume that previously discussed mechanics remain unchanged.

## Preserve unrelated work

The repository may contain substantial uncommitted changes.

Never reset, clean, or overwrite unrelated work.

Do not remove functioning systems to simplify implementation.

## Allowed technical improvements

Improvements may include:

- Enemy pathing.
- Physical spawning.
- Collision robustness.
- Level-specific moving platforms.
- Boss scripting.
- Encounter management.
- Performance.
- Checkpoint handling.
- Modular interaction systems.
- Supporting animation behavior.

## Restricted changes

Request user approval before substantially changing:

- Core combat feel.
- Global movement physics.
- Weapon handling.
- Player-character switching.
- Fundamental game architecture.

Do not disguise a major redesign as a minor level-specific improvement.

---

# 19. PS2-ERA PRESENTATION PHILOSOPHY

The goal is not modern photorealism.

The art direction should be inspired by the stylized craftsmanship of sixth-generation console games.

Key qualities include:

- Strong silhouettes.
- Readable colors and materials.
- Distinctive architecture.
- Stylized proportions.
- Purposeful texture work.
- Attractive but efficient lighting.
- Economical geometry.
- Memorable props.
- Consistent scale.
- Clear visual hierarchy.

PS2-inspired does not mean primitive, unfinished, or ugly.

A well-authored low-poly environment can look dramatically better than an environment filled with large quantities of repetitive procedural geometry.

## Material and texturing goals

In later approved polish passes, prioritize:

- Coherent material families.
- Purposeful texture atlases.
- Painted and weathered surfaces.
- Surface breakup where appropriate.
- Meaningful grime and edge wear.
- Contact grounding.
- Lighting composition.
- Recognizable silhouettes.

Do not cover everything in indiscriminate noise or excessive detail.

## Performance target

Never drop below 60 FPS on a GTX 1660 Ti, even in a dip.

The frame budget at 60 FPS is roughly 16.7 milliseconds.

This is a target, not something that may be claimed without measurement.

Optimize through appropriate:

- MultiMesh instancing for repeated props.
- Merging meshes per material.
- Draw-call reduction.
- Occlusion and visibility ranges.
- LOD.
- Sensible shadow use.
- Particle budgeting.
- Reused geometry and materials.
- Efficient enemy updates.

Large fights must remain playable.

---

# 20. AI ASSET PRODUCTION POLICY

## No grey blockouts, ever

**A level is never a grey blockout. It is always a full vertical slice.**

Plain boxes, untextured primitives, placeholder enemies, stand-in props, and approximate lighting are never shown, never registered in LEVEL SELECT, and never handed over for review.

Anything the user can open must already look, sound, and play like the finished game.

## What a vertical slice is made of

- Existing project assets.
- Properly modeled low-poly environmental structures.
- New stylized assets where feasible.
- Finished enemies, props, and interactions.
- Functional mechanical designs.
- Correctly integrated animations.
- Coherent material work.
- Final-quality lighting, effects, and sound.

Do not treat crude primitives as finished art merely because they are technically low-poly.

---

# 21. REQUIRED DEVELOPMENT WORKFLOW

The following process is mandatory for substantial new levels.

## Stage 0 — Repository inspection

Understand the existing systems and current implementation.

Record any relevant technical restrictions.

## Stage 1 — Mission analysis

Determine:

- Narrative purpose.
- Level identity.
- Structural approach.
- Expected pacing.
- Main objective.
- Optional content.
- Key set pieces.
- Boss or finale.
- Technical risks.

## Stage 2 — Spatial design

Produce a logical level layout.

Plan:

- Major zones.
- Vertical structure.
- Entrances and exits.
- Branches.
- Shortcuts.
- Encounter spaces.
- Traversal routes.
- Visual landmarks.
- Objective relationships.
- Checkpoints.

## Stage 3 — Choose the vertical slice

Choose a short stretch of the level that contains its look, at least one fight, at least one platforming stretch, and its way of guiding the player.

Build only that stretch, at finished quality.

Test actual player movement as it is built.

## Stage 4 — Stage-by-stage development

Implement areas progressively.

After each meaningful section:

1. Inspect the geometry.
2. Verify player navigation.
3. Test collision.
4. Assess camera behavior.
5. Check the route's purpose.
6. Improve weak composition.
7. Only then proceed.

Do not construct an entire level blindly and defer all testing until the end.

## Stage 5 — Gameplay implementation

Add:

- Enemies.
- Reinforcements.
- Hazards.
- Platforming machinery.
- Objectives.
- Interactions.
- Secrets.
- Scripted sequences.
- Boss phases.
- Finale logic.

## Stage 6 — Complete vertical slice

**The first reviewable milestone is a full vertical slice: never a grey blockout.**

It must be playable from its beginning to its end, with finished architecture, textures, lighting, enemies, effects, and sound.

Every gameplay system it calls for must work.

Do not submit a decorative map, a string of unfinished rooms, or anything built from plain boxes.

## Stage 7 — Aggressive self-audit

Look for:

- Generic geometry.
- Weak encounters.
- Uninteresting routes.
- Broken jumps.
- Poor camera positions.
- Unnecessary padding.
- Enemy spawning problems.
- Boss exploits.
- Technical regressions.
- Performance bottlenecks.
- Story inconsistencies.

Redesign weak sections where appropriate.

## Stage 8 — Automated verification

Run available tests and add targeted tests for new level systems.

Do not remove or weaken meaningful tests merely to achieve a passing result.

## Stage 9 — User review

Deliver the complete vertical slice and explain what works, what was tested, and what remains unverified.

**STOP for user approval.**

## Stage 10 — Iterative refinement

Only after the user approves the slice should the rest of the level be built, stretch by stretch, each at the same finished quality.

Possible refinements along the way include:

- Gameplay redesign.
- Encounter tuning.
- Platforming refinement.
- Architectural polish.
- Enemy animation refinement.
- Visual art.
- Textures.
- Lighting.
- Audio.
- Effects.
- Final optimization.

Work stretch by stretch.

Do not build the whole level before the slice is approved.

---

# 22. WHAT COUNTS AS A COMPLETE VERTICAL SLICE

**No grey blockouts, ever.**

A vertical slice is a short stretch of the level that is completely finished: it looks, sounds, and plays the way the whole level will.

For example, if the slice calls for a boss fight, the boss must actually fight.

If it calls for moving machinery, the machinery must move and interact with the player.

If it calls for enemy reinforcements, they must actually deploy.

If it calls for an escape, the escape must function.

If it calls for a transformation, the transformation must have the intended gameplay consequences.

## Minimum acceptance requirements

- Finished architecture, textures, and lighting.
- Playable path from the slice's start to its end.
- Required route geometry.
- Functioning player traversal.
- Objectives.
- Enemy encounters.
- Reinforcement logic.
- Hazards.
- Functional moving platforms.
- Functional boss, if specified.
- Functional finale.
- Optional exploration where specified.
- Debug checkpoints.
- Finished effects and sound.
- Both-character clearance testing.
- Regression checks.
- Candid implementation report.

Placeholder art is not acceptable.

An absent core mechanic is not acceptable.

---

# 23. REFERENCE EXAMPLE A — BRANCHING ADVENTURE LEVEL

### Example: Foint-N-Shoot — Live Fire

**Status:** Illustrative design example, not established or implemented canon. It shows a branching structure. Its factory theme is not a model for other levels.

A bizarre weapons factory where the guns are half grown and half built, and the player moves between the visitor side and the dangerous machinery that makes and tests them.

### Mission tree

ARRIVAL PLAZA  
→ VISITOR HALL  
→ MAIN FACTORY HUB

From the hub:

**Route A: Security Boulevard**
→ Control Gallery  
→ Shipping Yard  
→ Massive Security Battle

**Route B: Testing Gantries**
→ Vertical Machine Traversal  
→ Experimental Weapon Trial

Optional:
→ Rooftop Maintenance Secret  
→ Hidden Upgrade Cache

Routes converge:
→ Factory Atrium  
→ Assembly Line  
→ The Proving Machine Boss  
→ Exit

### Top-down conceptual layout

    [CONTROL / SECURITY] -- [SHIPPING YARD]
            |                      |
       [MAIN HUB]             [ATRIUM]
            |                      |
    [TEST GANTRIES] ---------- [ATRIUM]
                                   |
                            [ASSEMBLY LINE]
                                   |
                              [BOSS ARENA]

### Why the example works

The two routes provide contrasting experiences.

The security path emphasizes combat and large spaces.

The testing path emphasizes mechanical traversal and unusual weapon gameplay.

Both routes belong to the same believable factory.

The final sections unite the level's earlier mechanics.

Do not copy this route structure into every future level.

---

# 24. REFERENCE EXAMPLE B — LINEAR MILITARY ASSAULT

### Example: Breach at Glass Harbor

**Status:** Illustrative design example, not established campaign canon.

The player participates in an escalating battle through a futuristic harbor settlement.

### Mission tree

LANDING AREA  
→ BEACHHEAD DEFENSES  
→ SHATTERED MARKET  
→ VEHICLE DEPOT  
→ ARTILLERY APPROACH  
→ LARGE-SCALE STRONGHOLD ASSAULT  
→ EMERGENCY EVACUATION

### Top-down concept

    WATER / LANDING
          |
    [BEACHHEAD]
          |
    [MARKET STREETS]
       /       \
    SIDE     CENTRAL
    ALLEY     ROAD
       \       /
     [DEPOT]
          |
    [ARTILLERY]
          |
    [STRONGHOLD]
          |
       [EVAC]

### Why the example works

The level remains primarily linear, producing strong forward momentum.

However, individual battles offer multiple tactical routes.

Visual landmarks foreshadow later objectives.

The final evacuation creates a distinct finale instead of introducing an unnecessary boss.

---

# 25. REFERENCE EXAMPLE C — SURREAL TRAVERSAL LEVEL

### Example: The Living Staircase

**Status:** Illustrative example inspired by the established staircase-baby creature concept.

The player enters an environment made from living architectural organisms.

Smaller staircase creatures become functional traversal elements.

### Mission tree

ORGANIC ENTRY  
→ FIRST STAIRCASE CREATURE  
→ VERTICAL NURSERY  
→ MOVING CREATURE BRIDGES  
→ MULTI-LEVEL ORGANIC CHAMBER  
→ CENTRAL ASCENT  
→ EXIT

Optional:
→ Hidden biological passage  
→ Difficult creature-platform chain  
→ Secret reward

### Conceptual side elevation

                    [EXIT]
                      |
               [UPPER CHAMBER]
                  /       \
           [LIVING STEP] [PLATFORM]
                /
         [VERTICAL NURSERY]
              /
       [MOVING CREATURE]
             /
         [ENTRANCE]

### Why the example works

The entire level is built around its unique traversal identity.

The bizarre creatures are not just decoration.

They are the architecture and the movement mechanics.

Combat exists where useful, but it does not overwhelm the central platforming fantasy.

This illustrates how different PROG levels should be allowed to have different dominant gameplay identities.

---

# 26. FINAL QUALITY ASSURANCE STANDARD

Every level should receive at least six types of assessment.

## A. Structural quality

- Is the level spatially coherent?
- Are the major routes understandable?
- Does every major area have an identity?
- Are there meaningful landmarks?
- Does the level avoid obvious generic filler?
- Are optional routes worthwhile?
- Does the environment appear to function?

## B. Gameplay quality

- Are fights enjoyable and varied?
- Are platforming challenges fair?
- Is the movement system used properly?
- Are enemy roles distinct?
- Is the pacing deliberate?
- Is difficulty escalating appropriately?
- Are rewards meaningful?

## C. Technical quality

- Does collision match geometry?
- Are moving platforms stable?
- Do enemies spawn correctly?
- Are objectives reliable?
- Do checkpoints restore state?
- Does the camera behave?
- Do interactions work?
- Does the mission complete?
- Are there any errors or regressions?

## D. Character compatibility

- Does Prog work?
- Does Tommy work?
- Are both characters' sizes accommodated?
- Do all routes, combat spaces, and platforming challenges remain valid?
- Does the intended story-controlled character assignment behave correctly?

## E. Performance quality

- Does the level approach the 60 FPS target on relevant hardware?
- Are large battles practical?
- Is geometry being rendered unnecessarily?
- Are particles, lights, and shadows reasonably managed?
- Has actual performance been measured rather than guessed?

## F. Artistic and experiential quality

- Is the environment memorable?
- Does it have an original identity?
- Does the level feel like a coherent adventure?
- Are dramatic moments well staged?
- Is there a mixture of spectacle and quieter discovery?
- Is the humor appropriate to PROG?
- Does the entire experience feel deliberately authored?

### Failure rule

If a section fails a major category, revise it before presenting it as approved quality.

Functional code is not automatically good game design.

An impressive screenshot is not automatically a good level.

Passing automated tests does not automatically prove the experience is fun.

All three—functionality, visual composition, and gameplay quality—must be considered.

---

# 27. FINAL INSTRUCTIONS

You are not being asked to produce a generic Godot demo.

You are developing an existing game with established mechanics, characters, art direction, worldbuilding, and technical infrastructure.

Your responsibility is to act as an experienced:

- AAA action-platformer level designer.
- Combat encounter designer.
- Gameplay programmer.
- Technical level designer.
- Boss designer.
- Environment artist.
- Playability and performance tester.

You must balance all of these responsibilities.

**Be creative, but never careless.**

Build inventive environments without abandoning architectural logic.

Create exciting battles without relying on random enemy spam.

Design difficult platforming without fighting the controller.

Make bosses spectacular without sacrificing fairness.

Develop ambitious set pieces without destroying performance or existing systems.

Make the world ridiculous without removing its underlying sense of danger.

Take initiative when you can identify improvements.

Ask before making major changes to established combat or canon.

### Absolute first-pass rule

For every new level, the first milestone is a **full vertical slice**. It is **never a grey blockout**.

It must have the level's finished look and its real gameplay flow, not just its architecture.

Once it has been developed and critically tested, **stop and present it for user approval**.

Do not proceed autonomously into the rest of the level.

### Ultimate standard

The objective is not to generate as much content as possible.

The objective is to make **each PROG level feel as carefully conceived, varied, memorable, tactile, and enjoyable as a standout level from a great PS2-era action-platformer**.

Quality over speed.

Authored craftsmanship over generic generation.

Gameplay first.

Originality always.

**END OF MASTER LEVEL DESIGN PHILOSOPHY**
