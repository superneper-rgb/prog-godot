## Builds Lord Caliber from scratch in Blender 5.2, rigs his full skeleton + jaw + blink + 7-chain coat physics,
## exports assets/lord_caliber/lord_caliber.glb, saves F:/prog-godot-cache/lord_caliber/lord_caliber.blend,
## and optionally renders the full verification contact sheets.
## Run: "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" --background --factory-startup --python tools/lord_caliber/build_lord_caliber.py -- --render
import bpy, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import caliber_common as C
import caliber_body as CB
import caliber_head as CH
import caliber_outfit as CO
import caliber_textures as CT
import caliber_rig as CR
import caliber_view as CV


def build(do_export=True, do_render=False):
    # Clean default scene (cube/camera/light)
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)

    body_parts = CB.make_body_parts()
    head_parts = CH.make_head_parts()
    outfit_parts = CO.make_outfit_parts()
    CT.apply_all_textures(body_parts, head_parts, outfit_parts)
    arm = CR.rig_all(body_parts, head_parts, outfit_parts)

    os.makedirs(C.CACHE_DIR, exist_ok=True)
    blend_path = os.path.join(C.CACHE_DIR, "lord_caliber.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)

    if do_export:
        glb_path = os.path.join(C.ASSET_DIR, "lord_caliber.glb")
        CR.export_glb(glb_path)

    if do_render:
        CV.render_verification_sheets()

    return arm


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    build(do_export="--no-export" not in argv, do_render="--render" in argv)
