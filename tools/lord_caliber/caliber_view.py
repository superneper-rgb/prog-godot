## Lord Caliber: studio EEVEE multi-angle turntable, facial close-up (neutral, blink 50%/100%, jaw+teeth open),
## and extreme pose stress-test render suite (hands-on-hips power stance, arms overhead taunt, deep lunge/squat).
import bpy, math, os
from mathutils import Vector, Euler
import caliber_common as C


def _setup_studio():
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.film_transparent = False
    sc.render.image_settings.file_format = 'PNG'
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Base Contrast'
    sc.view_settings.exposure = 0.2

    # Dark moody purple-charcoal studio world so crimson velvet & gold brocade pop dramatically!
    if not sc.world:
        sc.world = bpy.data.worlds.new("StudioWorld")
    sc.world.use_nodes = True
    nt = sc.world.node_tree
    nt.nodes.clear()
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = (0.045, 0.036, 0.058, 1.0)
    bg.inputs["Strength"].default_value = 0.65
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])

    # Remove old studio lights/cam
    for nm in ("LC_Cam", "LC_Key", "LC_Fill", "LC_Rim", "LC_Top"):
        C.drop(nm)

    def add_area(name, loc, target, energy, color, size):
        ld = bpy.data.lights.new(name, 'AREA')
        ld.energy = energy
        ld.color = color
        ld.size = size
        lo = bpy.data.objects.new(name, ld)
        sc.collection.objects.link(lo)
        lo.location = Vector(loc)
        lo.rotation_euler = (Vector(target) - lo.location).to_track_quat('-Z', 'Y').to_euler()
        return lo

    # Warm lavish club-gold key + cool violet fill + crisp amber rim light!
    add_area("LC_Key",  (1.5, -2.2, 1.7),  (0.0, 0.0, 0.75), 140.0, (1.0, 0.92, 0.84), 1.4)
    add_area("LC_Fill", (-1.8, -1.6, 1.2), (0.0, 0.0, 0.70), 55.0,  (0.75, 0.78, 1.0), 1.8)
    add_area("LC_Rim",  (-0.9, 1.8, 1.6),  (0.0, 0.0, 0.85), 130.0, (1.0, 0.76, 0.42), 1.2)
    add_area("LC_Top",  (0.0, -0.8, 2.4),  (0.0, 0.0, 1.00), 45.0,  (1.0, 0.96, 0.95), 1.0)

    cd = bpy.data.cameras.new("LC_Cam")
    cam = bpy.data.objects.new("LC_Cam", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def _shoot(cam, loc, target, lens, res, path):
    sc = bpy.context.scene
    cam.data.type = 'PERSP'
    cam.data.lens = lens
    cam.location = Vector(loc)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def _reset_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_mode = 'XYZ'
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
    for ob in bpy.data.objects:
        if ob.type == 'MESH' and ob.data.shape_keys:
            for kb in ob.data.shape_keys.key_blocks:
                kb.value = 0.0


def _set_sk(name, val):
    for ob in bpy.data.objects:
        if ob.type == 'MESH' and ob.data.shape_keys:
            kb = ob.data.shape_keys.key_blocks.get(name)
            if kb:
                kb.value = val


def _rot_deg(arm, bname, rx=0.0, ry=0.0, rz=0.0):
    pb = arm.pose.bones.get(bname)
    if pb:
        pb.rotation_mode = 'XYZ'
        pb.rotation_euler = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), 'XYZ')


def render_verification_sheets(out_dir=None):
    """Renders individual verification shots + stitches clean contact sheets into out_dir."""
    import numpy as np
    if out_dir is None:
        out_dir = os.path.join(C.CACHE_DIR, "renders")
    os.makedirs(out_dir, exist_ok=True)
    arm = bpy.data.objects["ARM_LordCaliber"]
    cam = _setup_studio()

    def load_rgb(p):
        im = bpy.data.images.load(p)
        w, h = im.size[0], im.size[1]
        arr = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)[..., :3]
        bpy.data.images.remove(im)
        return arr

    def stitch_row(paths, out_path):
        imgs = [load_rgb(p) for p in paths]
        row = np.concatenate(imgs, axis=1)
        h, w = row.shape[:2]
        rgba = np.concatenate([row, np.ones((h, w, 1), dtype=np.float32)], axis=2)
        im = bpy.data.images.new("stitch_tmp", w, h, alpha=False)
        im.colorspace_settings.name = 'sRGB'
        im.pixels.foreach_set(rgba.ravel())
        im.filepath_raw = out_path
        im.file_format = 'PNG'
        im.save()
        bpy.data.images.remove(im)

    # ---- Sheet 1: Full-Body Turntable (Front, 3/4, Side, Back) ----
    _reset_pose(arm)
    t_paths = []
    for tag, az in (("front", 0), ("q3", 38), ("side", 90), ("back", 180)):
        a = math.radians(az)
        loc = (2.1 * math.sin(a), -2.1 * math.cos(a), 0.68)
        p = os.path.join(out_dir, f"turn_{tag}.png")
        _shoot(cam, loc, (0.0, 0.0, 0.63), 55.0, (440, 640), p)
        t_paths.append(p)
    stitch_row(t_paths, os.path.join(out_dir, "sheet_turntable.png"))

    # ---- Sheet 2: Face Close-Up Sheet (Neutral, Blink 50%, Blink 100%, Jaw Open + Teeth/Tongue!) ----
    f_paths = []
    # 2a. Neutral front-3/4 close-up
    _reset_pose(arm)
    p = os.path.join(out_dir, "face_neutral.png")
    _shoot(cam, (0.14, -0.62, 1.06), (0.0, -0.04, 1.045), 85.0, (460, 520), p)
    f_paths.append(p)

    # 2b. Mid-blink (50% — proves ZERO eyeball poke-through!)
    _reset_pose(arm)
    _set_sk("blink_L", 0.55)
    _set_sk("blink_R", 0.55)
    p = os.path.join(out_dir, "face_blink50.png")
    _shoot(cam, (0.10, -0.58, 1.06), (0.0, -0.05, 1.055), 90.0, (460, 520), p)
    f_paths.append(p)

    # 2c. Full blink (100% — crisp closed eyelid seam!)
    _reset_pose(arm)
    _set_sk("blink_L", 1.0)
    _set_sk("blink_R", 1.0)
    _set_sk("smirk", 0.6)
    p = os.path.join(out_dir, "face_blink100.png")
    _shoot(cam, (0.10, -0.58, 1.06), (0.0, -0.05, 1.055), 90.0, (460, 520), p)
    f_paths.append(p)

    # 2d. Jaw open shouting (proves sculpted upper/lower teeth, gums, tongue & clean mouth corners!)
    _reset_pose(arm)
    _rot_deg(arm, "jaw", rx=-26.0)
    _set_sk("brow_furrow", 1.0)
    _set_sk("mouth_wide", 0.85)
    p = os.path.join(out_dir, "face_jaw_open.png")
    _shoot(cam, (0.14, -0.60, 1.03), (0.0, -0.05, 1.015), 88.0, (460, 520), p)
    f_paths.append(p)
    stitch_row(f_paths, os.path.join(out_dir, "sheet_face.png"))

    # ---- Sheet 3: Extreme Pose Stress Tests (Power Stance, Overhead Taunt, Deep Wrestling Squat, Cape Flare!) ----
    p_paths = []

    # 3a. Hands-on-hips Club Power Stance
    _reset_pose(arm)
    _rot_deg(arm, "spine_2", rx=-6.0)
    _rot_deg(arm, "head", rx=-8.0, rz=6.0)
    _rot_deg(arm, "upper_arm.L", rx=10.0, rz=22.0)
    _rot_deg(arm, "forearm.L", rx=0.0, rz=-102.0)
    _rot_deg(arm, "upper_arm.R", rx=10.0, rz=-22.0)
    _rot_deg(arm, "forearm.R", rx=0.0, rz=102.0)
    for sfx in (".L", ".R"):
        for fn in ("index", "middle", "ring", "pinky"):
            for k in (1, 2, 3):
                _rot_deg(arm, f"{fn}_{k}{sfx}", rz=-65.0 if sfx == ".L" else 65.0)
    p = os.path.join(out_dir, "pose_power.png")
    _shoot(cam, (0.55, -1.95, 0.72), (0.0, 0.0, 0.63), 55.0, (460, 620), p)
    p_paths.append(p)

    # 3b. Arms Overhead Power-Up / Top-Rope Taunt + Billowing Coat Tails!
    _reset_pose(arm)
    _rot_deg(arm, "clavicle.L", rz=18.0)
    _rot_deg(arm, "clavicle.R", rz=-18.0)
    _rot_deg(arm, "upper_arm.L", rz=112.0, rx=-15.0)
    _rot_deg(arm, "upper_arm.R", rz=-112.0, rx=-15.0)
    _rot_deg(arm, "forearm.L", rz=28.0)
    _rot_deg(arm, "forearm.R", rz=-28.0)
    _rot_deg(arm, "jaw", rx=-18.0)
    # Billow coat tails outward!
    for prefix, sfx, u_wrap in [("coat_front", ".L", 0.92), ("coat_side", ".L", 0.62), ("coat_backside", ".L", 0.31),
                                ("coat_back", "", 0.0), ("coat_backside", ".R", -0.31), ("coat_side", ".R", -0.62), ("coat_front", ".R", -0.92)]:
        for k in range(1, 5):
            # Flare outward from body
            _rot_deg(arm, f"{prefix}_{k}{sfx}", rx=-12.0 * (1.0 - abs(u_wrap) * 0.6), rz=(14.0 if u_wrap > 0 else (-14.0 if u_wrap < 0 else 0.0)))
    p = os.path.join(out_dir, "pose_overhead.png")
    _shoot(cam, (0.65, -2.15, 0.78), (0.0, 0.0, 0.68), 52.0, (460, 620), p)
    p_paths.append(p)

    # 3c. Deep Athletic Lunge / Wrestling Squat (verifies hips/knees/boots/cape clearance!)
    _reset_pose(arm)
    arm.pose.bones["hips"].location = (0.0, 0.0, -0.10)
    _rot_deg(arm, "thigh.L", rx=-68.0, rz=12.0)
    _rot_deg(arm, "shin.L", rx=88.0)
    _rot_deg(arm, "foot.L", rx=-18.0)
    _rot_deg(arm, "thigh.R", rx=38.0, rz=-10.0)
    _rot_deg(arm, "shin.R", rx=52.0)
    _rot_deg(arm, "spine_1", rx=16.0)
    _rot_deg(arm, "upper_arm.L", rx=-45.0, rz=30.0)
    _rot_deg(arm, "forearm.L", rx=-55.0)
    _rot_deg(arm, "upper_arm.R", rx=30.0, rz=-25.0)
    _rot_deg(arm, "forearm.R", rx=-70.0)
    # Sweep back coat chains dramatically backward!
    for prefix, sfx in [("coat_back", ""), ("coat_backside", ".L"), ("coat_backside", ".R"), ("coat_side", ".L"), ("coat_side", ".R")]:
        for k in range(1, 5):
            _rot_deg(arm, f"{prefix}_{k}{sfx}", rx=-16.0)
    p = os.path.join(out_dir, "pose_lunge.png")
    _shoot(cam, (1.55, -1.45, 0.65), (0.0, 0.0, 0.56), 52.0, (460, 620), p)
    p_paths.append(p)

    stitch_row(p_paths, os.path.join(out_dir, "sheet_poses.png"))
    _reset_pose(arm)
    print("RENDERED SHEETS:", out_dir)
