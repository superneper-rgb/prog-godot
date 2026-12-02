# The opening cutscene's bus (kind busStage -> assets/vehicles/city/busStage.glb): the city bus (more_cars.py bus(): the same body, glass line, face and wheels)
# built as a set piece a character can board and be seen riding. What it has that the street's bus does not:
#   - a real passenger doorway on the kerb side (the right, s < 0) between the axles, 1.15 m wide over a low floor, with two glazed leaves that swing in
#     (DoorA hinged on its front edge, DoorB on its back edge; origins on the hinges, so the game turns them about Y: A negative, B positive);
#   - a hollow saloon: floor, wheel boxes, rows of seats, a rear bench, grab poles, ceiling lamps;
#   - windows that are holes in the wall behind the glass, both flanks and the tail, so the lit inside shows from the street.
# It has no driver's door and no cab: nobody drives it in play (cutscenes/opening_intro/opening_sets.gd places it).
# exec'd by build_cars.py, after more_cars.py (it uses its helpers).

STAGE_DOOR = (-0.40, -1.55, 0.47, 2.36)      # the doorway: front edge, back edge (f), sill, head (u). opening_sets.gd BUS_DOOR_* match these.
STAGE_FLOOR = 0.47                            # the low floor between the axles
STAGE_DECK = 1.10                             # the top of the wheel boxes


def bus_stage():
    """THE INTRO'S BUS: the city streamliner with a doorway you can walk through and a saloon you can see into"""
    global VIEW_K
    VIEW_K = 2.6
    M = materials(0x1c2230, 0xff7a18)
    M['sign'] = mat('Sign', (1.0, 0.55, 0.10), emit=(1.0, 0.50, 0.08), strength=8.0)
    M['wall'] = mat('Wall', (0.075, 0.095, 0.10), rough=0.72)
    M['floor'] = mat('Floor', (0.022, 0.020, 0.032), rough=0.45)
    M['vinyl'] = mat('Vinyl', (0.060, 0.030, 0.120), rough=0.48)
    M['vinyl2'] = mat('VinylB', (0.030, 0.070, 0.105), rough=0.48)
    M['pole'] = mat('Pole', (0.45, 0.40, 0.16), metallic=0.6, rough=0.35)
    M['nosing'] = mat('Nosing', (0.50, 0.33, 0.05), rough=0.6)
    M['lamp'] = mat('Neon', (0.80, 1.0, 0.86), emit=(0.70, 1.0, 0.80), strength=6.0)
    M['ad_a'] = mat('AdA', (0.05, 0.22, 0.30), rough=0.6)
    M['ad_b'] = mat('AdB', (0.26, 0.05, 0.20), rough=0.6)
    D0, D1, DU0, DU1 = STAGE_DOOR
    FL, DK = STAGE_FLOOR, STAGE_DECK
    AX_F, AX_R, TRACK, WR, WW = 3.8, -3.5, 1.10, 0.48, 0.32
    st = [(-5.76, 1.00, 0.62, 2.60, 2.78, 0.92), (-5.62, 1.20, 0.46, 2.78, 2.96, 0.95), (-4.60, 1.27, 0.36, 2.84, 3.04, 0.96), (-2.00, 1.27, 0.35, 2.85, 3.05, 0.96),
          (1.00, 1.27, 0.35, 2.85, 3.05, 0.96), (3.90, 1.27, 0.35, 2.84, 3.04, 0.96), (4.90, 1.24, 0.36, 2.66, 2.90, 0.95), (5.40, 1.14, 0.40, 2.10, 2.36, 0.93),
          (5.68, 0.96, 0.48, 1.30, 1.45, 0.90), (5.77, 0.70, 0.56, 0.95, 1.02, 0.85)]
    body = build_body('body', st, M['paint'], shoulder=0.85)
    arches(body, M, [(AX_F, WR, 0.92, None), (AX_R, WR, 0.92, 0.72)])
    bvh = bvh_of(body)
    parts = new_parts(body)

    def runs(a, b, sd, gap=0.03):
        """a line along a flank from a (front) to b (back): on the kerb side it stops either side of the doorway"""
        if sd > 0 or b >= D0 or a <= D1:
            return [(a, b)]
        out = []
        if a > D0 + gap:
            out.append((a, D0 + gap))
        if b < D1 - gap:
            out.append((D1 - gap, b))
        return out

    for sd in (1, -1):
        parts['trim'].append(arch_lip('lip', AX_F, WR, WR + 0.075, sd * 1.25, M['trim'], radial=0.05, axial=0.06))
    parts['trim'].append(ribbon('screen_frame', bvh, water_rays(3.0, 1.78, -52, 52, 90), 1.24, 0.003, M['trim'], across=8, snap=0.8))
    parts['glass'].append(ribbon('screen', bvh, water_rays(3.0, 1.78, -50, 50, 90), 1.12, 0.006, M['glass'], across=8, snap=0.8))
    PILLARS = (3.05, 1.55, 0.05, -1.45, -2.95, -4.45)
    for sd in (1, -1):
        for a, b in runs(4.20, -5.20, sd):
            parts['glass'].append(ribbon('band', bvh, side_rays([(a, 1.78), (b, 1.78)], sd, 0.12), 1.02, 0.006, M['glass'], across=4, snap=0.8))
        for a, b in runs(4.25, -5.25, sd):      # the glass line's frame: a rail over and under it (the street's bus has one dark band behind the glass: here that would shut the windows)
            parts['trim'].append(ribbon('rail_top', bvh, side_rays([(a, 2.32), (b, 2.32)], sd, 0.12), 0.07, 0.004, M['trim']))
            parts['trim'].append(ribbon('rail_low', bvh, side_rays([(a, 1.24), (b, 1.24)], sd, 0.12), 0.07, 0.004, M['trim']))
        for f in PILLARS:
            if sd < 0 and D1 - 0.06 < f < D0 + 0.06:
                continue
            parts['trim'].append(ribbon('pillar', bvh, side_rays([(f, 1.22), (f, 2.34)], sd, 0.06), 0.09, 0.008, M['trim']))
        for a, b in runs(4.6, -5.4, sd):
            parts['neon'].append(ribbon('pin', bvh, side_rays([(a, 1.08), (b, 1.08)], sd, 0.12), 0.03, 0.004, M['neon']))
        parts['neon'].append(ribbon('roofline', bvh, side_rays([(4.2, 2.52), (-5.3, 2.52)], sd, 0.12), 0.02, 0.004, M['neon']))
        for a, b in runs(3.15, -2.85, sd):
            parts['trim'].append(ribbon('sill', bvh, side_rays([(a, 0.46), (b, 0.46)], sd, 0.12), 0.16, 0.004, M['trim'], across=2))
        parts['neon'].append(ribbon('under', bvh, side_rays([(3.10, 0.39), (-2.80, 0.39)], sd, 0.12), 0.02, 0.006, M['neon']))
        parts['gap'].append(ribbon('skirt', bvh, side_rays([(-2.85, 0.76), (-4.15, 0.76)], sd, 0.05), 0.012, 0.0025, M['gap']))
        parts['trim'].append(ribbon('tail_bezel', bvh, back_rays([(sd * 1.0, 0.90), (sd * 1.0, 2.40)]), 0.13, 0.003, M['trim'], across=2))
        parts['tail'].append(ribbon('tail', bvh, back_rays([(sd * 1.0, 0.95), (sd * 1.0, 2.35)]), 0.055, 0.006, M['tail']))
    # the doorway's surround on the skin
    parts['trim'].append(ribbon('door_frame', bvh, side_rays([(D0 + 0.035, DU0), (D0 + 0.035, DU1 + 0.035), (D1 - 0.035, DU1 + 0.035), (D1 - 0.035, DU0)], -1, 0.05), 0.07, 0.006, M['trim']))
    parts['trim'].append(ribbon('sign_bezel', bvh, water_rays(3.0, 2.52, -24, 24, 40), 0.30, 0.004, M['trim'], across=3, snap=0.5))
    parts['sign'].append(ribbon('sign', bvh, water_rays(3.0, 2.52, -21, 21, 40), 0.18, 0.008, M['sign'], across=3, snap=0.5))
    front_face(parts, bvh, M, 3.6, 1.025, 47, 0.13, bumper=0.68)
    fittings(parts, bvh, M, mirror=(5.05, 1.95))
    parts['trim'].append(tube('bump_r', bvh, water_rays(-3.6, 0.66, 135, 225, 40), 0.07, 0.01, M['trim'], squash=0.8))
    parts['tail'].append(ribbon('tail_top', bvh, back_rays([(-0.8, 2.62), (0.8, 2.62)]), 0.04, 0.006, M['tail']))
    parts['glass'].append(ribbon('rear_screen', bvh, back_rays([(-0.80, 1.95), (0.80, 1.95)], 0.08), 0.70, 0.006, M['glass'], across=4, snap=0.6))
    for i in range(5):      # engine grille
        parts['gap'].append(ribbon('grille', bvh, back_rays([(-0.62, 0.95 + i * 0.09), (0.62, 0.95 + i * 0.09)], 0.08), 0.04, 0.003, M['gap']))
    parts['trim'].append(box('pod_a', 0.6, 3.2, -0.62, 0.62, 2.98, 3.17, M['trim'], 0.07))
    parts['trim'].append(box('pod_b', -4.4, -1.6, -0.62, 0.62, 2.98, 3.17, M['trim'], 0.07))

    # ---- the saloon: an aisle the length of the bus, the full width between the axles, and the full width above the wheel boxes
    CAV_F, CAV_R, CAV_S, CAV_T, AISLE = 4.20, -5.50, 1.10, 2.72, 0.80
    boolean(body, solid_box(CAV_R, CAV_F, -AISLE, AISLE, FL, CAV_T, M['wall']))
    boolean(body, solid_box(-2.85, 3.15, -CAV_S, CAV_S, FL, CAV_T, M['wall']))
    boolean(body, solid_box(CAV_R, CAV_F, -CAV_S, CAV_S, DK, CAV_T, M['wall']))
    # ---- windows: a hole behind every pane, both flanks; the doorway's own bays stop short of it
    edges = [4.20] + list(PILLARS) + [-5.20]
    for sd in (1, -1):
        for a, b in zip(edges, edges[1:]):
            a, b = a - 0.055, b + 0.055
            for a2, b2 in (runs(a, b, sd, 0.07) if sd < 0 else [(a, b)]):
                if a2 - b2 > 0.12:
                    lo, hi = (1.0, 3.0) if sd > 0 else (-3.0, -1.0)
                    boolean(body, solid_box(b2, a2, lo, hi, 1.275, 2.285, M['trim']))
    boolean(body, solid_box(-6.2, CAV_R + 0.02, -0.74, 0.74, 1.63, 2.27, M['trim']))      # the tail window
    # ---- the doorway
    boolean(body, solid_box(D1, D0, -3.0, -1.0, DU0, DU1, M['trim']))
    outward(body, None, 38)

    inner = parts['trim']
    inner.append(box('floor_mid', -2.84, 3.14, -1.09, 1.09, FL - 0.004, FL + 0.016, M['floor'], 0.004))
    inner.append(box('floor_fore', 3.14, CAV_F - 0.01, -AISLE + 0.01, AISLE - 0.01, FL - 0.004, FL + 0.016, M['floor'], 0.004))
    inner.append(box('floor_aft', -4.30, -2.84, -AISLE + 0.01, AISLE - 0.01, FL - 0.004, FL + 0.016, M['floor'], 0.004))
    inner.append(box('nosing', D1 + 0.02, D0 - 0.02, -1.262, -1.12, FL - 0.004, FL + 0.02, M['nosing'], 0.006))
    # the tail: a step up over the engine and a bench across the back, under the tail window
    inner.append(box('step_aft', CAV_R + 0.01, -4.30, -AISLE + 0.01, AISLE - 0.01, FL, 0.80, M['floor'], 0.02))
    inner.append(box('bench', -5.44, -4.92, -1.07, 1.07, DK, DK + 0.13, M['vinyl'], 0.04))
    inner.append(box('bench_back', -5.47, -5.33, -1.07, 1.07, DK + 0.10, 1.60, M['vinyl'], 0.04))
    # benches along the wheel boxes, facing the aisle
    for sd in (1, -1):
        lo, hi = (0.74, 1.08) if sd > 0 else (-1.08, -0.74)
        inner.append(box('side_bench', -4.80, -2.98, lo, hi, DK, DK + 0.10, M['vinyl2'], 0.035))
        inner.append(box('fore_shelf', 3.20, 4.12, lo, hi, DK, DK + 0.04, M['floor'], 0.015))

    def seat(f, sd, m):
        """a double seat facing forward, against the wall"""
        lo, hi = (0.50, 1.07) if sd > 0 else (-1.07, -0.50)
        inner.append(box('cushion', f - 0.21, f + 0.23, lo, hi, FL + 0.36, FL + 0.47, m, 0.04))
        inner.append(box('seat_back', f - 0.31, f - 0.19, lo, hi, FL + 0.40, FL + 1.02, m, 0.045))
        mid = (lo + hi) / 2
        inner.append(box('seat_leg', f - 0.12, f + 0.06, mid - 0.05, mid + 0.05, FL, FL + 0.37, M['trim'], 0.01))
        inner.append(box('seat_grip', f - 0.30, f - 0.20, min(sd * 0.47, sd * 0.51), max(sd * 0.47, sd * 0.51), FL + 0.90, FL + 1.10, M['pole'], 0.012))

    for k, f in enumerate((2.75, 1.95, 1.15, 0.35, -0.45, -1.25, -2.05)):
        seat(f, 1, M['vinyl'] if k % 3 else M['vinyl2'])
    for k, f in enumerate((2.75, 1.95, 1.15, 0.35, -2.25)):
        seat(f, -1, M['vinyl2'] if k % 2 else M['vinyl'])

    def pole(name, f, s_, u0, u1):
        rings = [[P(f + 0.019 * math.cos(a), s_ + 0.019 * math.sin(a), u) for a in [math.tau * q / 8 for q in range(8)]] for u in (u0, u1)]
        ob = loft(name, rings, M['pole'], cap_start=True, cap_end=True)
        outward(ob, P(f, s_, (u0 + u1) / 2), 50)
        inner.append(ob)

    pole('pole_door_a', D0 + 0.10, -0.90, FL, CAV_T)
    pole('pole_door_b', D1 - 0.10, -0.90, FL, CAV_T)
    for f in (2.44, 0.84, -0.76, -2.36):
        pole('pole_l', f, 0.47, FL + 1.05, CAV_T)
    for f in (2.44, 0.84):
        pole('pole_r', f, -0.47, FL + 1.05, CAV_T)
    for sd in (1, -1):
        inner.append(box('grab_rail', -4.70, 3.95, sd * 0.47 - 0.018, sd * 0.47 + 0.018, 2.40, 2.436, M['pole'], 0.012))
        for k in range(7):      # ceiling lamps: a broken line of tubes down each side of the aisle
            f1 = 3.85 - k * 1.25
            lo, hi = (0.60, 0.80) if sd > 0 else (-0.80, -0.60)
            inner.append(box('lamp_tray', f1 - 1.04, f1 + 0.02, lo - 0.02, hi + 0.02, CAV_T - 0.035, CAV_T, M['trim'], 0.008))
            parts['neon'].append(box('lamp', f1 - 1.0, f1 - 0.02, lo, hi, CAV_T - 0.05, CAV_T - 0.03, M['lamp'], 0.006))
        for k, f in enumerate((3.4, 2.3, 0.8, -2.2, -3.7)):      # cards in the cove over the windows
            if sd < 0 and D1 - 0.5 < f < D0 + 0.5:
                continue
            lo, hi = (1.085, 1.10) if sd > 0 else (-1.10, -1.085)
            inner.append(box('card', f - 0.36, f + 0.36, lo, hi, 2.37, 2.62, M['ad_a'] if (k + (sd > 0)) % 2 else M['ad_b'], 0.004))

    def leaf(name, fa, fb, hinge_f):
        """one door leaf from fa (front) to fb (back): a painted frame, a kick panel, a pane; origin on the hinge line"""
        s0, s1 = -1.238, -1.192
        obs = [box('stile', fa - 0.055, fa, s0, s1, DU0 + 0.03, DU1 - 0.02, M['paint'], 0.012),
               box('stile', fb, fb + 0.055, s0, s1, DU0 + 0.03, DU1 - 0.02, M['paint'], 0.012),
               box('rail', fb + 0.05, fa - 0.05, s0, s1, DU1 - 0.10, DU1 - 0.02, M['paint'], 0.012),
               box('rail', fb + 0.05, fa - 0.05, s0, s1, 1.17, 1.25, M['paint'], 0.012),
               box('rail', fb + 0.05, fa - 0.05, s0, s1, DU0 + 0.03, DU0 + 0.13, M['trim'], 0.012),
               box('kick', fb + 0.05, fa - 0.05, s0 + 0.012, s1 - 0.012, DU0 + 0.12, 1.18, M['paint'], 0.006),
               box('seal', (fa if hinge_f == fb else fb) - 0.012, (fa if hinge_f == fb else fb) + 0.012, s0 - 0.004, s1 + 0.004, DU0 + 0.03, DU1 - 0.02, M['gap'], 0.006)]
        pane = solid_box(fb + 0.05, fa - 0.05, -1.219, -1.211, 1.24, DU1 - 0.09, M['glass'])
        obs.append(pane)
        obs.append(box('pull', (fa + fb) / 2 - 0.015, (fa + fb) / 2 + 0.015, s1, s1 + 0.045, 1.00, 1.50, M['pole'], 0.012))
        ob = join(name, obs)
        hinge = P(hinge_f, (s0 + s1) / 2, 0.0)
        ob.data.transform(__import__('mathutils').Matrix.Translation(-hinge))
        ob.location = hinge
        return ob

    mid = (D0 + D1) / 2
    doors = [leaf('DoorA', D0 - 0.012, mid + 0.004, D0 - 0.012), leaf('DoorB', mid - 0.004, D1 + 0.012, D1 + 0.012)]
    wl = [(AX_F, TRACK, WR, WW), (AX_F, -TRACK, WR, WW), (AX_R, TRACK, WR, WW), (AX_R, -TRACK, WR, WW)]
    return finish(parts, doors, wl, M, blades=13)
