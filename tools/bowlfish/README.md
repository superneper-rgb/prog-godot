# tools/bowlfish: the swamp's bowlfish

The second swamp village's people: squat swamp fish (catfish feel: wide mouth, barbels, small eyes, mottled olive skin, a spiny crest,
a short tail) who walk on land on two stubby webbed legs, their fish head inside a round glass bowl of murky swamp water worn upside down
and sealed round the neck with a collar of tar, mud and reeds (a reed spout in it, to pour pool water in). Four individuals on one rig:
`chief` (old, fat, the biggest bowl, cracked and patched with tar, long drooping barbels, a stoop), `bather` (plump, a smaller clean
bowl, sits in the bath), `fisher` (lanky, long legs, a dented bowl, a crooked fishing stick in the right fin), `kid` (small, a jam jar
for a bowl, big eyes). In the game they are `BowlfishNpc` (enemies/bowlfish_npc.gd).

`build_bowlfish.py` builds them in background Blender with the folk kit's clay (tools/folk/kit, used, never edited), exactly as the
Lampmoths are built (tools/lampmoths): every piece sculpted as signed-distance clay, painted per vertex (countershading, mottling,
fin rays, gold-ringed eyes, tar and reeds), decimated, unwrapped and baked into one albedo map per kind, then cut back into rigid parts,
each on a joint (an Empty named `J_<joint>`), which `CreatureModel` reads. The barbels and the fishing line are plain vertex-coloured
meshes. The glass vessel is a plain lathed mesh named `bf_glass` under `J_bowl`: the game takes it out before the batch is made and
draws it with `enemies/bowlfish_glass.gdshader` (the murky water is worked out per pixel from the depth behind it, not modelled).

    "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/bowlfish/build_bowlfish.py -- <kind|all> [--clay] [--views front,q3,side,back,face@0,face@-40,face@-90]

- `--clay`: the painted clay only, rendered (about 2 minutes a kind): for shape and face work. Face views hide the glass.
- Without it, the game model (about 4 minutes a kind): `assets/swamp/bowlfish_<kind>.gltf` + `.bin` + `_albedo.png` (and its
  `.import`, written first: lossless, never moved to VRAM compression). Then `node tools/import.mjs`.
- Renders and sheets (`sheet_clay.png`, `sheet_game.png`) and the .blend go to `F:/prog-godot-cache/bowlfish/<kind>/`.
- The bake takes the folk kit's machine-wide lock (`F:/prog-godot-cache/folk/bake.lock`): one GPU bake at a time.
- Run builds headless only, never in the user's open Blender.

Each kind is a spec in `KINDS` (size, body, legs, head and eye size, vessel radius and shape, barbels, crest, tail, tar patches, dent,
palette). Pieces and their joints are in `PIECES`, triangle budgets in `BUDGET`. Joints (shared by all four): pelvis, spine, belly
(the body, scaled by the breathing), chest, neck, bowl (the vessel, its collar and patches; the glass is drawn on it), crystal (a
DORBATELEPHINIUM cluster in the water, scaled to nothing until `set_warm`), head (the fish, turning inside its bowl), jaw, mouth and
seat (no mesh: the voice's point and where it sits), tail, and L/R: arm, hand (the fin), leg, foot, barb0, barb1 (the upper barbels).
The fisher's stick and line ride on handR.

The water's look per kind (murk colour, density, silt, the chief's cracks) is in `STYLE` in enemies/bowlfish_npc.gd; `CRACK_DIR` there
mirrors the chief's first tar patch here.
