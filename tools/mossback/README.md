# tools/mossback: the swamp's third village

MOTHER, a colossal bog-toad asleep belly-down in the shallows (she never wakes), and the tick-folk who live in the moss on her back. In the game
Mother is `MossbackMother` (enemies/mossback_mother.gd) and the ticks are `MossbackNpc` (enemies/mossback_npc.gd, the same interface as `LampmothNpc`).

`build_mossback.py` follows the Lampmoths' pipeline (tools/lampmoths) with the folk kit's clay (tools/folk/kit: `sdf`, `mesher`, `paint`, `game`; used,
never edited): every piece is sculpted as signed-distance clay, painted per vertex, decimated, unwrapped and baked into one albedo map per kind, then cut
back into rigid parts, each on a joint (an Empty named `J_<joint>`).

    "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/mossback/build_mossback.py -- <kind|mother|ticks|all> [--clay]

- Kinds: `mother`, and the ticks `matron`, `whiner_a`, `whiner_b`, `nymph`.
- `--clay`: the painted clay only, rendered: for shape work. Without it, the game model: `assets/swamp/mossback_<kind>.gltf` + `.bin` + `_albedo.png` (and
  its `.import`, written first). Then `node tools/import.mjs`.
- Times: a tick about 6 minutes, Mother about 25.
- Renders and sheets (`sheet_clay.png`, `sheet_game.png`, Mother's `sheet_game2.png`), the .blend and the logs go to `F:/prog-godot-cache/mossback/<kind>/`.
- The bake takes the folk kit's machine-wide lock (`F:/prog-godot-cache/folk/bake.lock`): another builder may hold it; the build waits.
- Run builds headless only, never in the user's open Blender.

**Scale.** Every shape is authored in real metres and meshed at a build scale (`Scaled`): a tick at 4x, Mother at 1/20, so both are about a lampmoth's
size while the kit's fixed sizes (occlusion steps, edge wear, bake ray lengths) do their work; the baked model is scaled back before it is cut and exported.

**Ticks.** Specs in `TICKS` (size, how full the body is, eye size, the upper lid's rest angle, pupil, legs, festoons, the garden, the matron's flower
crown, palette). Joints (shared): pelvis, body (the swollen sack and its garden, scaled by breathing), head, eye (it darts), lid (it blinks: a cap that
swings down over the eye), jaw (the mouthparts), mouth (no mesh: the voice's point), palpL/R, legL1..3 / legR1..3 (hips) and kneeL1..3 / kneeR1..3.
Front legs are 1, back legs 3.

**Mother.** Authored with the waterline at z = 0 and her belly flat at -1.6; the export moves the belly to the origin, so a level stands her on the
pool's floor. Joints: root (the whole of her rides the breath), body (swells), head, jaw, lid_L / lid_R, mouth (no mesh: the back of her mouth, where the
lodged thing comes out), throat (the sac her chin rests on), arm_L (the leg ramp, never moves), arm_R. `COL_walk` is a separate low triangle mesh of
her walkable outside in the rest pose (back, moss, cushions, head, throat, both front legs; nothing under water, nothing facing down): the game reads it
and drops it. Placement lists: `CUSHIONS`, `TREES`, `FERNS`, `MUSHROOMS` (the village's middle, about x -4.5..4.5, y -4..6 in her space, is left clear).
Her glowing caps and blisters are their own material (`mb_glow`), lit by their baked colour.
