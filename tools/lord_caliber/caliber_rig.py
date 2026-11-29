## Lord Caliber: full hero skeleton (~68 bones including jaw, eyes, hair, 5-finger hands, and 7x4 coat-tail physics chains),
## region-safe analytic skinning (zero limb/coat cross-bleed or joint tearing), shape-key consolidation, and GLB export.
import bpy, bmesh, math, os
from mathutils import Vector
import caliber_common as C
import caliber_outfit as CO

# 7 coat-tail physics chains around the open-front cape skirt: (name_prefix, side_suffix, u_wrap)
COAT_CHAINS = [
    ("coat_front", ".R", -0.92),
    ("coat_side", ".R", -0.62),
    ("coat_backside", ".R", -0.31),
    ("coat_back", "", 0.00),
    ("coat_backside", ".L", 0.31),
    ("coat_side", ".L", 0.62),
    ("coat_front", ".L", 0.92),
]
COAT_SEGS = 4


def define_bones():
    """Returns dict: bone_name -> (head, tail, parent, connected)."""
    B = {}
    B["root"] = (Vector((0.0, 0.0, 0.0)), Vector((0.0, 0.12, 0.0)), None, False)
    B["hips"] = (Vector((0.0, 0.005, 0.500)), Vector((0.0, 0.005, 0.585)), "root", False)
    B["spine_1"] = (Vector((0.0, 0.005, 0.585)), Vector((0.0, 0.005, 0.675)), "hips", True)
    B["spine_2"] = (Vector((0.0, 0.005, 0.675)), Vector((0.0, 0.006, 0.770)), "spine_1", True)
    B["chest"] = (Vector((0.0, 0.006, 0.770)), Vector((0.0, 0.002, 0.880)), "spine_2", True)
    B["neck"] = (Vector((0.0, 0.002, 0.880)), Vector((0.0, -0.003, 0.946)), "chest", True)
    B["head"] = (Vector((0.0, -0.003, 0.946)), Vector((0.0, -0.006, 1.195)), "neck", True)

    # Jaw, eyes, and secondary hair bones (all children of head)
    B["jaw"] = (C.JAW_PIVOT.copy(), C.JAW_TIP.copy(), "head", False)
    B["eye.L"] = (C.EYE_L.copy(), C.EYE_L + Vector((0.0, -0.032, 0.0)), "head", False)
    B["eye.R"] = (C.EYE_R_POS.copy(), C.EYE_R_POS + Vector((0.0, -0.032, 0.0)), "head", False)
    B["hair_back"] = (Vector((0.0, 0.088, 1.075)), Vector((0.0, 0.106, 0.942)), "head", False)
    B["hair_side.L"] = (Vector((0.098, -0.005, 1.075)), Vector((0.118, -0.012, 0.928)), "head", False)
    B["hair_side.R"] = (Vector((-0.098, -0.005, 1.075)), Vector((-0.118, -0.012, 0.928)), "head", False)

    # Mirrored Left (+X) -> Right (-X) limb & hand bones
    L = {}
    J = C.ARM_J
    a = C.ARM_DIR
    e1 = C.ARM_E1
    e2 = C.ARM_E2

    L["clavicle"] = (Vector((0.025, 0.005, 0.848)), J.copy(), "chest", False)
    L["upper_arm"] = (J.copy(), J + a * C.L_UPPER, "clavicle", True)
    L["forearm"] = (J + a * C.L_UPPER, J + a * C.L_WRIST, "upper_arm", True)
    L["hand"] = (J + a * C.L_WRIST, J + a * (C.L_WRIST + C.L_PALM), "forearm", True)

    # 4 Fingers (3 phalanges each)
    for i, nm in enumerate(("index", "middle", "ring", "pinky")):
        sp = math.radians((1.5 - i) * 4.5)
        fdir = (a * math.cos(sp) + e2 * math.sin(sp)).normalized()
        base = J + a * (0.392 - abs(i - 1.2) * 0.004) + e2 * (0.033 - i * 0.022) - e1 * 0.002
        Ln = C.FINGER_LEN[i]
        pts = [
            base,
            base + fdir * (0.42 * Ln) - e1 * 0.003,
            base + fdir * (0.76 * Ln) - e1 * 0.008,
            base + fdir * (1.02 * Ln) - e1 * 0.012,
        ]
        for k in range(3):
            L[f"{nm}_{k + 1}"] = (pts[k], pts[k + 1], "hand" if k == 0 else f"{nm}_{k}", k > 0)

    # Thumb (3 phalanges)
    tdir = (e2 * 0.72 + a * 0.64 - e1 * 0.26).normalized()
    tnrm = (e1 * 0.85 + e2 * 0.35 - a * 0.20).normalized()
    tbase = J + a * 0.352 + e2 * 0.026 - e1 * 0.008
    tlen = 0.056
    tpts = [
        tbase,
        tbase + tdir * (0.35 * tlen) - tnrm * 0.001,
        tbase + tdir * (0.70 * tlen) - tnrm * 0.004,
        tbase + tdir * (1.03 * tlen) - tnrm * 0.007,
    ]
    for k in range(3):
        L[f"thumb_{k + 1}"] = (tpts[k], tpts[k + 1], "hand" if k == 0 else f"thumb_{k}", k > 0)

    # Legs + articulated feet & toes
    L["thigh"] = (Vector((0.092, 0.005, 0.495)), Vector((0.105, 0.001, C.Z_KNEE)), "hips", False)
    L["shin"] = (Vector((0.105, 0.001, C.Z_KNEE)), Vector((0.114, 0.004, C.Z_ANKLE)), "thigh", True)
    L["foot"] = (Vector((0.114, 0.004, C.Z_ANKLE)), Vector((0.119, -0.088, 0.036)), "shin", True)
    L["toe"] = (Vector((0.119, -0.088, 0.036)), Vector((0.123, -0.146, 0.036)), "foot", True)

    for nm, (h, t, par, con) in L.items():
        for sfx, sg in ((".L", 1.0), (".R", -1.0)):
            m = lambda v: Vector((sg * v.x, v.y, v.z))
            B[nm + sfx] = (m(h), m(t), par if par in ("chest", "hips") else par + sfx, con)

    # 7 Physics Coat-Tail Chains x 4 segments (parented to hips so lower coat flows smoothly!)
    for prefix, sfx, u_wrap in COAT_CHAINS:
        pts = [CO.skirt_shell_pt(u_wrap, k / float(COAT_SEGS), inner=False)[0] for k in range(COAT_SEGS + 1)]
        for k in range(COAT_SEGS):
            bname = f"{prefix}_{k + 1}{sfx}"
            par = "hips" if k == 0 else f"{prefix}_{k}{sfx}"
            B[bname] = (pts[k], pts[k + 1], par, k > 0)

    return B


def make_armature():
    C.drop("ARM_LordCaliber")
    arm = bpy.data.armatures.new("ARM_LordCaliber")
    ob = bpy.data.objects.new("ARM_LordCaliber", arm)
    C.ensure_col().objects.link(ob)

    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.selected_objects:
        o.select_set(False)
    ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')

    B = define_bones()
    eb = {}
    for nm, (h, t, par, con) in B.items():
        b = arm.edit_bones.new(nm)
        b.head = h
        b.tail = t
        eb[nm] = b
    for nm, (h, t, par, con) in B.items():
        if par:
            eb[nm].parent = eb[par]
            eb[nm].use_connect = con

    # Clean, consistent bone rolls aligned to global -Y (character forward!)
    bpy.ops.armature.select_all(action='SELECT')
    bpy.ops.armature.calculate_roll(type='GLOBAL_NEG_Y')
    bpy.ops.object.mode_set(mode='OBJECT')
    arm.bones["root"].use_deform = False
    return ob


def _set_weights(ob, W, arm):
    """Writes top-4 normalized vertex weights and attaches Armature modifier."""
    ob.vertex_groups.clear()
    groups = {}
    for i, w in enumerate(W):
        top = sorted([(k, v) for k, v in w.items() if v > 1e-4], key=lambda kv: -kv[1])[:4]
        tot = sum(v for _, v in top)
        if tot <= 1e-6:
            top = [("hips", 1.0)]
            tot = 1.0
        for nm, val in top:
            g = groups.get(nm)
            if g is None:
                g = groups[nm] = ob.vertex_groups.new(name=nm)
            g.add([i], val / tot, 'REPLACE')
    ob.parent = arm
    ob.matrix_parent_inverse.identity()
    for m in list(ob.modifiers):
        if m.type == 'ARMATURE':
            ob.modifiers.remove(m)
    md = ob.modifiers.new("Armature", 'ARMATURE')
    md.object = arm
    md.use_deform_preserve_volume = True


def _rigid(ob, bone_name, arm):
    _set_weights(ob, [{bone_name: 1.0} for _ in ob.data.vertices], arm)


# ---------------------------------------------------------------- Analytic Region-Locked Skinning Functions
def _spine_weights(z):
    """Smooth vertical blend across hips -> spine_1 -> spine_2 -> chest -> neck -> head."""
    # Joint centers: hips(0.50), spine_1(0.585..0.675), spine_2(0.675..0.770), chest(0.770..0.880), neck(0.880..0.946)
    zones = [
        ("hips",    0.500, 0.085),
        ("spine_1", 0.625, 0.075),
        ("spine_2", 0.720, 0.075),
        ("chest",   0.828, 0.078),
        ("neck",    0.912, 0.042),
        ("head",    0.975, 0.045),
    ]
    w = {}
    for nm, zc, sig in zones:
        val = math.exp(-((z - zc) / sig) ** 2)
        if nm == "hips" and z < 0.500:
            val = 1.0
        if nm == "head" and z > 0.975:
            val = 1.0
        if val > 1e-3:
            w[nm] = val
    return w


def _arm_chain_weights(p, side, include_fingers=True):
    """Exact projection along shoulder -> upper_arm -> forearm -> hand -> individual fingers."""
    sg = 1.0 if side > 0 else -1.0
    sfx = ".L" if side > 0 else ".R"
    J = Vector((sg * C.ARM_J.x, C.ARM_J.y, C.ARM_J.z))
    a = Vector((sg * C.ARM_DIR.x, C.ARM_DIR.y, C.ARM_DIR.z))
    e1 = Vector((sg * C.ARM_E1.x, C.ARM_E1.y, C.ARM_E1.z))
    e2 = C.ARM_E2.copy()

    d = p - J
    t = d.dot(a)

    # Finger region (past palm or near thumb base!)
    if include_fingers and t > 0.342:
        # Check distance to thumb vs 4 fingers
        best_chain = None
        best_dist = 1e9
        best_u = 0.0
        best_len = 0.05

        # Thumb check
        tdir = (e2 * 0.72 + a * 0.64 - e1 * 0.26).normalized()
        tbase = J + a * 0.352 + e2 * 0.026 - e1 * 0.008
        tlen = 0.056
        tv = p - tbase
        tu = tv.dot(tdir)
        if tu > -0.004:
            tdist = (tv - tdir * max(0.0, min(tlen, tu))).length
            if tdist < 0.0185:
                best_chain = "thumb"
                best_dist = tdist
                best_u = tu
                best_len = tlen

        # 4 Fingers check
        if t > 0.382:
            for i, nm in enumerate(("index", "middle", "ring", "pinky")):
                sp = math.radians((1.5 - i) * 4.5)
                fdir = (a * math.cos(sp) + e2 * math.sin(sp)).normalized()
                base = J + a * (0.392 - abs(i - 1.2) * 0.004) + e2 * (0.033 - i * 0.022) - e1 * 0.002
                Ln = C.FINGER_LEN[i]
                fv = p - base
                fu = fv.dot(fdir)
                if fu > -0.004:
                    fdist = (fv - fdir * max(0.0, min(Ln, fu))).length
                    if fdist < best_dist and fdist < 0.016:
                        best_chain = nm
                        best_dist = fdist
                        best_u = fu
                        best_len = Ln

        if best_chain is not None:
            f = best_u / max(1e-5, best_len)
            # Blend knuckle root -> phalanx 1 -> phalanx 2 -> phalanx 3
            if f < 0.08:
                k = C.smooth01((f + 0.05) / 0.13)
                return {"hand" + sfx: 1.0 - k, f"{best_chain}_1{sfx}": k}
            elif f < 0.42:
                k = C.smooth01((f - 0.30) / 0.18)
                return {f"{best_chain}_1{sfx}": 1.0 - k, f"{best_chain}_2{sfx}": k}
            elif f < 0.76:
                k = C.smooth01((f - 0.64) / 0.18)
                return {f"{best_chain}_2{sfx}": 1.0 - k, f"{best_chain}_3{sfx}": k}
            else:
                return {f"{best_chain}_3{sfx}": 1.0}

    # Main arm segments: clavicle/chest -> upper_arm -> forearm -> hand
    w = {}
    if t < 0.048:
        # Smooth deltoid shoulder transition
        k_arm = C.smooth01((t + 0.015) / 0.063)
        k_cl = (1.0 - k_arm) * 0.65
        k_ch = (1.0 - k_arm) * 0.35
        w["upper_arm" + sfx] = k_arm
        w["clavicle" + sfx] = k_cl
        w["chest"] = k_ch
    elif t < C.L_UPPER - 0.024:
        w["upper_arm" + sfx] = 1.0
    elif t < C.L_UPPER + 0.024:
        # Smooth 4.8 cm elbow blend (prevents elbow collapse at 140+ deg!)
        k = C.smooth01((t - (C.L_UPPER - 0.024)) / 0.048)
        w["upper_arm" + sfx] = 1.0 - k
        w["forearm" + sfx] = k
    elif t < C.L_WRIST - 0.016:
        w["forearm" + sfx] = 1.0
    elif t < C.L_WRIST + 0.016:
        k = C.smooth01((t - (C.L_WRIST - 0.016)) / 0.032)
        w["forearm" + sfx] = 1.0 - k
        w["hand" + sfx] = k
    else:
        w["hand" + sfx] = 1.0
    return w


def _skin_head(head, mouth_info, arm):
    """Skins Head with razor-clean jaw/mouth-bag separation, smooth corner falloff, and seamless neck blend."""
    lower_set = set(mouth_info["lower"])
    upper_set = set(mouth_info["upper"])
    corner_set = set(mouth_info["corners"])
    row_z = mouth_info["row_z"]

    W = []
    for i, v in enumerate(head.data.vertices):
        p = v.co
        if i in lower_set:
            # Smooth horizontal taper near mouth corners so lower lip curves gracefully into corners without a step!
            c_env = C.smooth01((0.0365 - abs(p.x)) / 0.010)
            wj = 0.45 + 0.55 * c_env
            W.append({"jaw": wj, "head": 1.0 - wj})
            continue
        if i in upper_set:
            W.append({"head": 1.0})
            continue
        if i in corner_set:
            W.append({"head": 0.58, "jaw": 0.42})
            continue

        # Outer face jaw influence: smoothly covers lower lip, chin, and lower mandible below mouth line!
        w_jaw = 0.0
        if p.z < row_z + 0.003 and p.y < -0.015:
            vz = C.smooth01((row_z + 0.001 - p.z) / 0.011) * C.smooth01((p.z - 0.906) / 0.018)
            vy = C.smooth01((-p.y - 0.018) / 0.055)
            vx = C.smooth01((0.092 - abs(p.x)) / 0.052)
            lip_boost = math.exp(-((p.x / 0.033) ** 2 + ((p.z - (row_z - 0.008)) / 0.012) ** 2))
            w_jaw = min(1.0, max(vz * vy * vx * 0.96, lip_boost * vz * vy))

        rad_neck = math.hypot(p.x, p.y)
        w_neck = C.smooth01((0.948 - p.z) / 0.036) * C.smooth01((0.082 - rad_neck) / 0.022)
        if p.z < 0.916:
            w_neck = max(w_neck, C.smooth01((0.922 - p.z) / 0.015))
        w_jaw *= (1.0 - w_neck)
        w_head = max(0.0, 1.0 - w_jaw - w_neck)
        W.append({"head": w_head, "jaw": w_jaw, "neck": w_neck})

    _set_weights(head, W, arm)


def _skin_hair(hair, arm):
    """Crown stays 100% rigid to head; lower framing bob gently follows hair_side.L/R and hair_back."""
    W = []
    for v in hair.data.vertices:
        p = v.co
        # Only sway below z=1.055 so forehead hairline & temples stay rock-solid on skull
        sway = C.smooth01((1.055 - p.z) / 0.120) * 0.85
        if sway < 1e-3:
            W.append({"head": 1.0})
            continue
        # Partition lower curtain cleanly into left, right, and back locks
        w_back = C.smooth01((p.y - 0.015) / 0.055)
        w_l = C.smooth01((p.x - 0.025) / 0.055) * (1.0 - w_back * 0.7)
        w_r = C.smooth01((-p.x - 0.025) / 0.055) * (1.0 - w_back * 0.7)
        s_tot = w_back + w_l + w_r
        if s_tot < 1e-4:
            W.append({"head": 1.0})
        else:
            W.append({
                "head": 1.0 - sway,
                "hair_back": sway * (w_back / s_tot),
                "hair_side.L": sway * (w_l / s_tot),
                "hair_side.R": sway * (w_r / s_tot),
            })
    _set_weights(hair, W, arm)


def _skin_body_skin(body_skin, arm):
    """Skins exposed V-neck chest/neck + forearms/wrists/5-finger hands cleanly without any cross-contamination."""
    W = []
    for v in body_skin.data.vertices:
        p = v.co
        # Wrists/hands sit laterally away from torso (|x| > 0.24 or along lower arm below z=0.68)
        if abs(p.x) > 0.22 or p.z < 0.65:
            side = 1.0 if p.x >= 0.0 else -1.0
            W.append(_arm_chain_weights(p, side, include_fingers=True))
        else:
            W.append(_spine_weights(p.z))
    _set_weights(body_skin, W, arm)


def _skin_shirt_belt(ob, arm):
    W = []
    for v in ob.data.vertices:
        p = v.co
        w = _spine_weights(p.z)
        # Subtle shoulder/clavicle follow on outermost shoulder edges of shirt
        if p.z > 0.79 and abs(p.x) > 0.145:
            sfx = ".L" if p.x >= 0.0 else ".R"
            k = C.smooth01((abs(p.x) - 0.145) / 0.055) * 0.45
            w = {nm: val * (1.0 - k) for nm, val in w.items()}
            w["clavicle" + sfx] = w.get("clavicle" + sfx, 0.0) + k
        W.append(w)
    _set_weights(ob, W, arm)


def _skin_pants(pants, arm):
    """Skins jeans with clean hip-pelvis zone, per-side thigh/shin separation, and smooth knee bends."""
    W = []
    for v in pants.data.vertices:
        p = v.co
        sfx = ".L" if p.x >= 0.0 else ".R"
        if p.z >= 0.515:
            W.append(_spine_weights(p.z))
        elif p.z >= 0.415:
            # Smooth pelvic-to-thigh transition: inner crotch stays more on hips so squatting never tears!
            k_leg = C.smooth01((0.510 - p.z) / 0.085) * C.smooth01((abs(p.x) - 0.010) / 0.045)
            W.append({"hips": 1.0 - k_leg, "thigh" + sfx: k_leg})
        elif p.z >= C.Z_KNEE + 0.025:
            W.append({"thigh" + sfx: 1.0})
        elif p.z >= C.Z_KNEE - 0.025:
            # Smooth 5 cm knee blend!
            k = C.smooth01(((C.Z_KNEE + 0.025) - p.z) / 0.050)
            W.append({"thigh" + sfx: 1.0 - k, "shin" + sfx: k})
        else:
            W.append({"shin" + sfx: 1.0})
    _set_weights(pants, W, arm)


def _skin_boots(boots, arm):
    """Chunky platform boots: rigid foot, subtle toe-box flex for running/leaping, smooth ankle collar blend."""
    W = []
    for v in boots.data.vertices:
        p = v.co
        sfx = ".L" if p.x >= 0.0 else ".R"
        if p.z > 0.125:
            k_sh = C.smooth01((p.z - 0.125) / 0.042)
            W.append({"foot" + sfx: 1.0 - k_sh, "shin" + sfx: k_sh})
        elif p.y < -0.082:
            k_toe = C.smooth01((-0.082 - p.y) / 0.036) * 0.85
            W.append({"foot" + sfx: 1.0 - k_toe, "toe" + sfx: k_toe})
        else:
            W.append({"foot" + sfx: 1.0})
    _set_weights(boots, W, arm)


def _skin_coat_upper(coat, arm):
    """Skins CoatUpper cleanly:
      - High standing vampire collar (z > 0.868) stays regal & crisp on chest (85%) + neck (15%) — zero shoulder/arm pull!
      - Sleeves & gold cuffs strictly follow the arm chains (with smooth deltoid/shoulder blend into bodice)!
      - Open bodice follows the exact torso spine curve matching the shirt & waist seam!
    """
    W = []
    for v in coat.data.vertices:
        p = v.co
        # 1. High standing vampire collar (EVERYTHING above z=0.862 stays regal on chest+neck, immune to arm motion!)
        if p.z > 0.862:
            k_neck = C.smooth01((p.z - 0.880) / 0.16) * 0.12
            W.append({"chest": 1.0 - k_neck, "neck": k_neck})
            continue

        # 2. Check proximity to Left / Right arm sleeve axis
        side = 1.0 if p.x >= 0.0 else -1.0
        J = Vector((side * C.ARM_J.x, C.ARM_J.y, C.ARM_J.z))
        a = Vector((side * C.ARM_DIR.x, C.ARM_DIR.y, C.ARM_DIR.z))
        d = p - J
        t = d.dot(a)
        radial = (d - a * t).length

        # Sleeve vertices lie strictly along the arm cylinder (radial < 0.086, out past torso edge, NOT front lapels!)
        if t > -0.010 and radial < 0.086 and abs(p.x) > 0.188 and p.y > -0.085:
            w_arm = _arm_chain_weights(p, side, include_fingers=False)
            k_slv = C.smooth01((abs(p.x) - 0.188) / 0.042)
            if k_slv < 0.999:
                w_sp = _spine_weights(p.z)
                w = {}
                for k, val in w_arm.items():
                    w[k] = w.get(k, 0.0) + val * k_slv
                for k, val in w_sp.items():
                    w[k] = w.get(k, 0.0) + val * (1.0 - k_slv)
                W.append(w)
            else:
                W.append(w_arm)
        else:
            # Bodice: matches waist seam (hips/spine_1) at z=0.605 smoothly up to chest!
            w = _spine_weights(p.z)
            # At exact waist seam z=0.605, lock smoothly to hips+spine_1 matching CoatSkirt top row!
            if p.z < 0.625:
                k_hip = C.smooth01((0.625 - p.z) / 0.022)
                w = {nm: val * (1.0 - k_hip) for nm, val in w.items()}
                w["hips"] = w.get("hips", 0.0) + k_hip * 0.72
                w["spine_1"] = w.get("spine_1", 0.0) + k_hip * 0.28
            W.append(w)
    _set_weights(coat, W, arm)


def _skin_coat_skirt(skirt, arm):
    """Skins CoatSkirt smoothly across the 7 vertical 4-segment physics bone chains!
    Every vertex blends smoothly between its 2 nearest circumferential chains AND its 2 nearest vertical segments,
    with waist seam (v=0) anchored cleanly to hips+spine_1 so it never cracks apart from CoatUpper!
    """
    chain_us = [u for _, _, u in COAT_CHAINS]
    W = []
    for v in skirt.data.vertices:
        p = v.co
        # Recover exact v_down in [0..1] from z
        v_down = max(0.0, min(1.0, (CO.SKIRT_Z_TOP - p.z) / (CO.SKIRT_Z_TOP - CO.SKIRT_Z_BOT)))
        # Recover azimuth around back (+Y -> u=0, left front -> u=+1, right front -> u=-1)
        th = math.atan2(p.x, -(p.y - 0.008))   # 0 front, +pi/2 left, +/-pi back, -pi/2 right
        open_ang = CO.SKIRT_OPEN_TOP + (CO.SKIRT_OPEN_BOT - CO.SKIRT_OPEN_TOP) * (v_down ** 0.85)
        span = max(0.2, math.pi - open_ang)
        if th >= 0.0:
            u_wrap = max(0.0, min(1.0, (math.pi - th) / span))
        else:
            u_wrap = -max(0.0, min(1.0, (math.pi + th) / span))

        # Find 2 bracketing chains around u_wrap
        if u_wrap <= chain_us[0]:
            c0, c1, cu = 0, 0, 0.0
        elif u_wrap >= chain_us[-1]:
            c0, c1, cu = len(chain_us) - 1, len(chain_us) - 1, 0.0
        else:
            c0 = 0
            for idx in range(len(chain_us) - 1):
                if chain_us[idx] <= u_wrap <= chain_us[idx + 1]:
                    c0 = idx
                    break
            c1 = c0 + 1
            cu = C.smooth01((u_wrap - chain_us[c0]) / max(1e-5, chain_us[c1] - chain_us[c0]))

        # Vertical segment weights across 4 segments (v_down in [0..1])
        # Anchor top row (v_down < 0.07) smoothly to hips+spine_1 to match CoatUpper waist seam 100%!
        if v_down < 0.015:
            W.append({"hips": 0.72, "spine_1": 0.28})
            continue

        seg_f = v_down * COAT_SEGS   # 0.0 .. 4.0
        s_idx = min(COAT_SEGS - 1, int(math.floor(seg_f)))
        frac = seg_f - s_idx         # 0..1 within segment

        # Smooth Hermite joint overlap near segment boundaries
        vert_w = {}
        if s_idx == 0 and frac < 0.35:
            # Blend from waist anchor into segment 1
            k_s1 = C.smooth01(frac / 0.35)
            w_waist = 1.0 - k_s1
            vert_w["hips"] = w_waist * 0.72
            vert_w["spine_1"] = w_waist * 0.28
            segs_here = [(1, k_s1)]
        elif frac > 0.65 and s_idx < COAT_SEGS - 1:
            k_nxt = C.smooth01((frac - 0.65) / 0.35) * 0.5
            segs_here = [(s_idx + 1, 1.0 - k_nxt), (s_idx + 2, k_nxt)]
        elif frac < 0.35 and s_idx > 0:
            k_prv = C.smooth01((0.35 - frac) / 0.35) * 0.5
            segs_here = [(s_idx + 1, 1.0 - k_prv), (s_idx, k_prv)]
        else:
            segs_here = [(s_idx + 1, 1.0)]

        # Distribute across bracketing chain(s)
        chain_pairs = [(c0, 1.0)] if c0 == c1 else [(c0, 1.0 - cu), (c1, cu)]
        for ci, cw in chain_pairs:
            pre, sfx, _ = COAT_CHAINS[ci]
            for seg_num, sw in segs_here:
                bn = f"{pre}_{seg_num}{sfx}"
                vert_w[bn] = vert_w.get(bn, 0.0) + cw * sw
        W.append(vert_w)

    _set_weights(skirt, W, arm)


def rig_all(body_parts, head_parts, outfit_parts):
    arm = make_armature()
    _skin_head(head_parts["head"], head_parts["mouth"], arm)
    _rigid(head_parts["lid_l"], "head", arm)
    _rigid(head_parts["lid_r"], "head", arm)
    _rigid(head_parts["eye_l"], "eye.L", arm)
    _rigid(head_parts["eye_r"], "eye.R", arm)
    _rigid(head_parts["teeth_u"], "head", arm)
    _rigid(head_parts["teeth_l"], "jaw", arm)
    _rigid(head_parts["tongue"], "jaw", arm)
    _rigid(head_parts["brows"], "head", arm)
    _skin_hair(head_parts["hair"], arm)

    _skin_body_skin(body_parts["body_skin"], arm)
    _skin_shirt_belt(outfit_parts["shirt"], arm)
    _skin_shirt_belt(outfit_parts["belt"], arm)
    _skin_pants(outfit_parts["pants"], arm)
    _skin_boots(outfit_parts["boots"], arm)
    _skin_coat_upper(outfit_parts["coat_upper"], arm)
    _skin_coat_skirt(outfit_parts["coat_skirt"], arm)

    # Hide BodyRef so it is never rendered or exported
    body_parts["body_ref"].hide_viewport = True
    body_parts["body_ref"].hide_render = True
    return arm


# ---------------------------------------------------------------- Clean Consolidated GLB Export
EXPORT_GROUPS = {
    # All blend-shaped head meshes joined into ONE MeshInstance3D ("Caliber_Head") so blink_L/blink_R/squint/brow_furrow/smirk/mouth_wide sit on one node!
    "Caliber_Head": ["SM_Caliber_Head", "SM_Caliber_Eyelid_L", "SM_Caliber_Eyelid_R"],
    "Caliber_FaceExtras": ["SM_Caliber_Eye_L", "SM_Caliber_Eye_R", "SM_Caliber_Teeth_Upper", "SM_Caliber_Teeth_Lower",
                           "SM_Caliber_Tongue", "SM_Caliber_Eyebrows", "SM_Caliber_Hair"],
    "Caliber_Body": ["SM_Caliber_BodySkin", "SM_Caliber_Shirt", "SM_Caliber_Pants", "SM_Caliber_Belt", "SM_Caliber_Boots"],
    "Caliber_Coat": ["SM_Caliber_CoatUpper", "SM_Caliber_CoatSkirt"],
}


def export_glb(path):
    """Exports consolidated, skinned, morph-target-preserving GLB to path (Y-up, facing +Z in Godot)."""
    arm = bpy.data.objects["ARM_LordCaliber"]
    # Ensure armature is in pure rest pose before export!
    for pb in arm.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    # Zero all shape keys before export
    for ob in bpy.data.objects:
        if ob.type == 'MESH' and ob.data.shape_keys:
            for kb in ob.data.shape_keys.key_blocks:
                kb.value = 0.0

    tmp = bpy.data.collections.new("COL_CaliberExport")
    bpy.context.scene.collection.children.link(tmp)
    made = []
    try:
        for grp_name, src_names in EXPORT_GROUPS.items():
            for o in bpy.context.selected_objects:
                o.select_set(False)
            dups = []
            for sn in src_names:
                src = bpy.data.objects[sn]
                d = src.copy()
                d.data = src.data.copy()
                tmp.objects.link(d)
                d.select_set(True)
                dups.append(d)
            bpy.context.view_layer.objects.active = dups[0]
            if len(dups) > 1:
                bpy.ops.object.join()
            joined = dups[0]
            joined.name = grp_name
            joined.data.name = grp_name
            made.append(joined)

        for o in bpy.context.selected_objects:
            o.select_set(False)
        for o in made:
            o.select_set(True)
        arm.select_set(True)
        bpy.context.view_layer.objects.active = arm

        os.makedirs(os.path.dirname(path), exist_ok=True)
        bpy.ops.export_scene.gltf(
            filepath=path,
            export_format='GLB',
            use_selection=True,
            export_yup=True,
            export_apply=False,
            export_skins=True,
            export_morph=True,
            export_morph_normal=True,
            export_animations=False,
            export_materials='EXPORT',
            export_image_format='AUTO',
            export_tangents=False,
        )
        # Report exported stats
        total_tris = sum(len(o.data.polygons) * 2 for o in made)
        head_sks = [k.name for k in made[0].data.shape_keys.key_blocks] if made[0].data.shape_keys else []
        print(f"EXPORTED {path}: {len(arm.data.bones)} bones, ~{total_tris} tris, head shape keys={head_sks}")
    finally:
        for o in made:
            me = o.data
            bpy.data.objects.remove(o, do_unlink=True)
            if me and me.users == 0:
                bpy.data.meshes.remove(me)
        bpy.data.collections.remove(tmp)
