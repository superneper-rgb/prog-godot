# tools/lampmoths: the swamp's lampmoths

The first swamp village's people: fat, round, furry moth-folk who hung a glowing ship part in a tree and keep staring at it. Five
individuals on one rig: `elder`, `adult_a`, `adult_b`, `kid`, `twitchy`. In the game they are `LampmothNpc` (enemies/lampmoth_npc.gd).

`build_lampmoths.py` builds them in background Blender with the folk kit's clay (tools/folk/kit: `sdf`, `mesher`, `paint`, `game`; used, never
edited): every piece is sculpted as signed-distance clay (fur as sculpted clumps), painted per vertex (fur strokes, light tips, occlusion,
the wing patterns), decimated, unwrapped and baked into one albedo map per kind, then cut back into rigid parts, each on a joint (an Empty
named `J_<joint>`), which `CreatureModel` reads. The feathered antennae are plain meshes (comb barbs on a shaft, vertex coloured), three
segments each.

    "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/lampmoths/build_lampmoths.py -- <kind|all> [--clay] [--views front,q3,side,back,face@0,face@-40,face@-90]

- `--clay`: the painted clay only, rendered (about 2 minutes a kind): for shape and face work.
- Without it, the game model (about 4 minutes a kind): `assets/swamp/lampmoth_<kind>.gltf` + `.bin` + `_albedo.png` (and its `.import`,
  written first: lossless, never moved to VRAM compression). Then `node tools/import.mjs`.
- Renders and sheets (`sheet_clay.png`, `sheet_game.png`), the bake and the .blend go to `F:/prog-godot-cache/lampmoths/<kind>/`.
- The bake takes the folk kit's machine-wide lock (`F:/prog-godot-cache/folk/bake.lock`): one GPU bake at a time.
- Run builds headless only, never in the user's open Blender.

Each kind is a spec in `KINDS` (size, body and head proportions, eyes, brow, ruffle, collar, antenna shaft and barbs, wing outlines and
pattern, palette). Pieces and their joints are in `PIECES`, triangle budgets in `BUDGET`. Joints (shared by all five): pelvis, spine,
belly (the body, scaled by the breathing), chest, neck, head, jaw, mouth and seat (no mesh: the voice's point and where it sits), and
L/R: arm, hand, leg, foot, wing, wing2, ant0..ant2. (A small second pair of arms folded on the belly was tried and dropped: from the
front it read as a grin.)
