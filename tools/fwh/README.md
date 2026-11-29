# FOINT WAREHOUSE (slice): how its art is made

The level's colliders and moving parts are in `levels/fwh/*.gd`. Everything you see that does not move is modelled over them here, its light is baked, and the game loads the result from `assets/fwh/`.

1. **Layout.** After changing a piece in `levels/fwh/` (a wall, a belt, a landing), write it out from the running game: `PEEK_PORT=9244 node tools/peek.mjs start fwh`, then `eval "return Game.level.lay.dump(\"F:/prog-godot-cache/fwh/layout.json\")"`.
2. **Paint.** `python tools/fwh/textures.py [name ...]` (the tiling surfaces, `assets/fwh/tex/`) and `python tools/fwh/decals.py` (stencils, posters, adverts and where each one is: `decals.png`, `posters.png` for the first three rooms, `decals2.png`, `posters2.png` for the next, `atlas.json`). Where a mark lies in a sheet is baked into the rooms that use it: adding one to a sheet means baking its rooms again, so a new stretch gets its own sheet. `paint.py` is the paint box both use. Then `python tools/fwh/pack.py avg` (the colours surfaces bounce).
   The palette is FOINT's (2026-11-24, replacing a brighter one): the colours at the top of `textures.py`, the print colours at the top of `decals.py`, the lamps' at the top of `parts.py` and of each `art_*.py`. What moves and who walks in it takes `AIR`, `GAIN` and the lamps in `levels/fwh/*.gd`. Changing a paint needs `pack.py avg` and a new bake (its bounce is in the light).
3. **Models.** `art_roof.py`, `art_dispatch.py`, `art_parcel.py`, `art_sorting.py`, `art_machine.py`, `art_freight.py` (one zone each; Freight's also builds the zone `shaft`) and `art_dyn.py` with `art_dyn2.py` (everything that moves), over `bkit.py` (shapes), `parts.py` and `parts2.py` (walls, rails, lamps, pods, vents, tubes, booths). A turned shape's outline (`lathe`) runs from its bottom to its top, or it comes out inside out. Look at them without baking: the preview line at the top of `bake.py`.
4. **Bake** (Blender headless, about 3 to 9 minutes a zone on the 1660 Ti):
   `"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/fwh/bake.py -- --zones roof,dispatch --bake dispatch --res 2048 --spp 224`
   (`--zones`: what stands round it and throws light on it. Roof and Dispatch are baked together, every later room alone, the shaft with `--zones freight --bake shaft`, `--zones dyn --bake dyn` for what moves.)
   The room's reflections: `... -- --zones dispatch --pano F:/prog-godot-cache/fwh/out/dispatch_pano.exr --at 5 17.2 24 --spp 96` (roof `-4 27.5 -28`, with `--zones roof,dispatch`; parcel `42 15 3`; sorting `94 7 32`; machine `176 3 30`; freight `150 -5 90`).
5. **Pack.** `python tools/fwh/pack.py dispatch env:dispatch` writes `assets/fwh/dispatch.bin`, `dispatch_lm.png`, `dispatch_env.png`. Then `node tools/import.mjs`.

In the game, `levels/fwh/fwh_art.gd` loads the zones. Surfaces are unlit: texture times baked light (the alarm's light is a second one in the alpha), plus the shared flash lights. What moves is lit by real shadowless lamps and the zone's hemisphere (`fwh_level.gd` AIR).

**Third stretch (2026-11-25).** `art_deep.py` dresses a room from its layout (`FwhLayout.hall`, `passage`, `mark`; `FwhSection.bay`, `way_on`, `landing`); `art_scrap.py`, `art_reclaim.py`, `art_vault.py`, `art_outbound.py`, `art_yard.py` add each room's own set piece; `art_dyn3.py` what moves in them. Their marks and adverts are their own sheets: `python tools/fwh/decals.py third`. Bake with `--zones scrap --bake scrap` and so on.

**The Foreman's arena** (2026-11-25): `art_dyn3.py` builds its perch, step, rail, lift deck and pit, traverse and the crate it drops (`fm_*`); the Yard places the static ones from its `const PROPS`, the moving ones itself.

**Small props** are never part of a room's mesh (CLAUDE.md): each is a model in `art_props.py` (or the end of `art_dyn3.py`), baked with `--zones dyn --bake dyn`, its size in `FwhProps.SIZE`, placed by the room's `const PROPS`.

**Palette.** Every room wears the user's swatch (2026-11-25) through the shader: `PAINT`, `LEAN` and `GAIN` in `fwh_level.gd`, `FwhArt.recolour`. Nothing to paint or bake.
