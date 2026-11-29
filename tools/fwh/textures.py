# FOINT WAREHOUSE slice: paints the level's texture set into assets/fwh/tex (tools/fwh/paint.py is the paint box). Every texture is a tile in metres; alpha 1 is paint, lower is bare metal.
#   python tools/fwh/textures.py [name ...]       (no name: all of them)
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paint import *

OUT = "F:/prog-godot/assets/fwh/tex"
os.makedirs(OUT, exist_ok=True)

# FOINT's house colours (user, 2026-11-24: "a slightly less flashy colorful palette considering their dark brooding neo goth city"; the first set, bright enamels, was GOINT's kind of fun). Blue-violet black
# iron carries everything; ash, tarnished brass, oxblood and rust are what is painted on it, all low; the rooms only lean: aubergine, verdigris, midnight, slate. What is bright is the light and the cyan line.
SLATE = hexc("3a3e4c")
TEAL = hexc("2b444d")
CREAM = hexc("938d86")
MUSTARD = hexc("786144")
ORANGE = hexc("643a2f")
RED = hexc("541b1e")
GRAPH = hexc("2c2d35")
STEEL = hexc("7b7d88")
DARK = hexc("15161b")
VIOLET = hexc("3d364e")
GREEN = hexc("37474a")
BLUE = hexc("333c52")
DOCK = hexc("3b454e")


def finish(c, name, chips=0.4, grime=0.5, brush=0.016, blotch=0.035, hue=0.03, drips=10, scratch=16, keep=True):
    c.hue(hue)
    c.blotch(blotch)
    c.brush(brush, 18, (1, 2))
    c.grime(grime)
    if drips:
        c.drips(drips)
    if scratch:
        c.scratches(scratch, 0.3)
    if chips:
        c.chips(chips)
    p = c.save("%s/%s.png" % (OUT, name), keep)
    print(name, c.px)
    return p


def wall_lower():
    # 4 x 4 m: the lower wall, big inset plates with a cream info band, a kick plate at the foot (the bottom of the tile)
    c = Canvas(4.0, 1024, SLATE * 0.72, 11)
    for i in range(2):
        x = i * 2.0
        c.panel(x + 0.04, 0.04, 1.92, 2.46, 0.10, 0.07, SLATE * 1.02)
        c.panel(x + 0.26, 0.28, 1.48, 1.98, 0.14, 0.06, SLATE * 0.84, raised=False)
        for yy in (0.16, 2.38):
            for xx in (0.16, 1.84):
                c.bolt(x + xx, yy, 0.042)
        c.vent(x + 0.62, 1.62, 0.76, 0.42, 4)
    # the mid band
    c.panel(0.0, 2.58, 4.0, 0.34, 0.0, 0.05, CREAM * 0.82, grad=0.05)
    for k in range(10):
        c.rivet(0.2 + k * 0.4, 2.75, 0.024)
    # kick plate
    c.panel(0.02, 2.98, 1.96, 0.98, 0.06, 0.06, GRAPH * 1.02)
    c.panel(2.02, 2.98, 1.96, 0.98, 0.06, 0.06, GRAPH * 1.02)
    for x in (0.0, 2.0):
        for xx in (0.18, 1.0, 1.82):
            c.bolt(x + xx, 3.47, 0.05)
    finish(c, "wall_lower", 0.5, 0.6, drips=16)


def wall_upper():
    # 4 x 4 m: the plates above, quieter: tall ribbed sheet between frames
    c = Canvas(4.0, 1024, SLATE * 0.7, 12)
    for i in range(2):
        x = i * 2.0
        c.panel(x + 0.05, 0.05, 1.9, 3.9, 0.12, 0.07, SLATE * 0.94)
        for k in range(5):
            c.panel(x + 0.24 + k * 0.3, 0.36, 0.24, 3.28, 0.12, 0.09, SLATE * 0.9, hi=0.3, lo=0.45, seam=0.012)
        for yy in (0.2, 3.8):
            for xx in (0.2, 1.8):
                c.bolt(x + xx, yy, 0.045)
    finish(c, "wall_upper", 0.35, 0.5, drips=14)


def wall_violet():
    c = Canvas(4.0, 1024, VIOLET * 0.66, 13)
    for i in range(2):
        for j in range(2):
            x, y = i * 2.0, j * 2.0
            c.panel(x + 0.05, y + 0.05, 1.9, 1.9, 0.16, 0.08, VIOLET * 0.95)
            c.panel(x + 0.34, y + 0.34, 1.32, 1.32, 0.3, 0.06, VIOLET * 0.8, raised=False)
            for yy in (0.2, 1.8):
                for xx in (0.2, 1.8):
                    c.bolt(x + xx, y + yy, 0.042)
    c.vent(0.62, 0.72, 0.76, 0.56, 5)
    c.vent(2.62, 2.72, 0.76, 0.56, 5)
    finish(c, "wall_violet", 0.35, 0.5, drips=12)


def wall_green():
    # 4 x 4 m: Sorting's enamel: one broad plate and one narrow one to a bay, pigeon-hole slots down the narrow one
    c = Canvas(4.0, 1024, GREEN * 0.66, 51)
    c.panel(0.05, 0.05, 2.5, 2.5, 0.22, 0.09, GREEN * 0.98)
    c.panel(0.36, 0.36, 1.88, 1.88, 0.42, 0.06, GREEN * 0.84, raised=False)
    c.panel(0.05, 2.65, 2.5, 1.3, 0.16, 0.08, GREEN * 0.92)
    c.vent(0.5, 2.98, 1.6, 0.6, 4)
    c.panel(2.65, 0.05, 1.3, 3.9, 0.16, 0.08, CREAM * 0.8, grad=0.06)
    for k in range(5):
        c.panel(2.9, 0.34 + k * 0.7, 0.8, 0.44, 0.1, 0.05, CREAM * 0.62, raised=False)
        c.rect(3.02, 0.52 + k * 0.7, 0.56, 0.08, (0.05, 0.06, 0.05), 0.03, 0.85)
    for (x, y) in ((0.2, 0.2), (2.4, 0.2), (0.2, 2.4), (2.4, 2.4), (0.2, 3.8), (2.4, 3.8), (2.78, 0.18), (3.82, 0.18), (2.78, 3.82), (3.82, 3.82)):
        c.bolt(x, y, 0.044)
    finish(c, "wall_green", 0.4, 0.5, drips=14)


def wall_blue():
    # 4 x 4 m: the Machine Hall's plating: two heavy plates stacked, a rivet-lined strap between them, deep ribs in the lower one
    c = Canvas(4.0, 1024, BLUE * 0.62, 52)
    c.panel(0.05, 0.05, 3.9, 1.7, 0.2, 0.1, BLUE * 0.98)
    c.panel(0.5, 0.36, 1.2, 1.08, 0.3, 0.07, BLUE * 0.8, raised=False)
    c.panel(2.3, 0.36, 1.2, 1.08, 0.3, 0.07, BLUE * 0.8, raised=False)
    c.panel(0.0, 1.82, 4.0, 0.36, 0.0, 0.06, GRAPH * 1.15)
    for k in range(12):
        c.rivet(0.17 + k * 0.333, 2.0, 0.034)
    c.panel(0.05, 2.25, 3.9, 1.7, 0.2, 0.1, BLUE * 0.9)
    for k in range(6):
        c.panel(0.34 + k * 0.57, 2.5, 0.42, 1.2, 0.16, 0.09, BLUE * 0.84, hi=0.3, lo=0.45, seam=0.014)
    for (x, y) in ((0.22, 0.22), (3.78, 0.22), (0.22, 1.58), (3.78, 1.58), (2.0, 0.22), (2.0, 1.58), (0.2, 3.78), (3.8, 3.78)):
        c.bolt(x, y, 0.06)
    finish(c, "wall_blue", 0.55, 0.65, drips=20)


def wall_dock():
    # 4 x 4 m: Freight's sheeting: fat level corrugations over a plain skirting, a cream stripe along the top
    c = Canvas(4.0, 1024, DOCK * 0.66, 53)
    c.panel(0.0, 0.04, 4.0, 0.42, 0.0, 0.06, CREAM * 0.84, grad=0.04)
    for k in range(8):
        c.panel(0.0, 0.5 + k * 0.32, 4.0, 0.3, 0.08, 0.11, DOCK * (0.98 if k % 2 == 0 else 0.93), hi=0.2, lo=0.36, seam=0.012)
    for x in (0.0, 2.0):
        c.panel(x + 0.02, 3.1, 1.96, 0.86, 0.1, 0.07, DOCK * 0.78)
        for (xx, yy) in ((0.18, 3.24), (1.82, 3.24), (0.18, 3.82), (1.82, 3.82)):
            c.bolt(x + xx, yy, 0.045)
    for k in range(16):
        c.rivet(0.125 + 0.25 * k, 0.25, 0.018)
    finish(c, "wall_dock", 0.45, 0.6, drips=20)


def container(name, col, seed):
    # 3 x 3 m: a freight container's side: upright corrugations between a top and a bottom rail
    c = Canvas(3.0, 768, col * 0.72, seed)
    for k in range(8):
        c.panel(0.03 + k * 0.375, 0.2, 0.31, 2.6, 0.06, 0.11, col * (1.0 if k % 2 == 0 else 0.95), hi=0.36, lo=0.5, seam=0.016)
    c.panel(0.0, 0.0, 3.0, 0.2, 0.0, 0.06, col * 0.84)
    c.panel(0.0, 2.8, 3.0, 0.2, 0.0, 0.06, col * 0.78)
    finish(c, name, 0.85, 0.6, drips=18, scratch=26)


def floor_plate():
    # 4 x 4 m: the deck, four big plates, a worn middle, a few bolts
    base = hexc("494c57")
    c = Canvas(4.0, 1024, hexc("3d404a") * 0.8, 14)
    for i in range(2):
        for j in range(2):
            x, y = i * 2.0, j * 2.0
            s = 1.0 + 0.06 * (((i * 2 + j) % 3) - 1)
            c.panel(x + 0.02, y + 0.02, 1.96, 1.96, 0.07, 0.035, base * s, grad=0.02, hi=0.12, lo=0.24)
            for yy in (0.14, 1.86):
                for xx in (0.14, 1.86):
                    c.bolt(x + xx, y + yy, 0.036)
    # tread lozenges on two of the plates
    for (x, y) in ((0.0, 0.0), (2.0, 2.0)):
        for a in range(9):
            for b in range(9):
                cx, cy = x + 0.28 + a * 0.18, y + 0.28 + b * 0.18
                w, h = (0.11, 0.035) if (a + b) % 2 == 0 else (0.035, 0.11)
                c.window(cx - 0.1, cy - 0.1, cx + 0.1, cy + 0.1)
                d, dx, dy, _, _ = c.rrect(cx - w * 0.5, cy - h * 0.5, w, h, 0.017)
                c.mul(c.aa(d) * 0.2, 1.6)
                sh, _, _, _, _ = c.rrect(cx - w * 0.5 + 0.008, cy - h * 0.5 + 0.012, w, h, 0.017)
                c.mul(np.clip(c.aa(sh) - c.aa(d), 0, 1) * 0.35, 0.5)
                c.done()
    finish(c, "floor_plate", 0.3, 0.55, brush=0.02, drips=0, scratch=40)


def floor_concrete():
    # 8 x 8 m: the loading floor: sealed slab in big pours, tyre scuffs
    c = Canvas(8.0, 1024, hexc("434550"), 15)
    for i in range(2):
        for j in range(2):
            c.panel(i * 4.0 + 0.015, j * 4.0 + 0.015, 3.97, 3.97, 0.03, 0.02, hexc("484a54") * (1.0 + 0.05 * ((i + j) % 2)), grad=0.0, hi=0.12, lo=0.16, seam=0.02)
    c.blotch(0.06, 6, 5)
    for k in range(7):
        c.rect(0, 0.3 + k * 1.13 + 0.2 * np.sin(k * 2.1), 8.0, 0.18, (0.16, 0.16, 0.17), 0.05, 0.10)
    finish(c, "floor_concrete", 0.0, 0.5, brush=0.03, blotch=0.05, drips=0, scratch=60)


def trim():
    # 4 x 4 m sheet of horizontal strips (top to bottom, metres): 0.0 hazard | 0.5 graphite bolts | 1.0 mustard fascia | 1.5 cream fascia | 2.0 slate rib | 2.5 cable tray | 3.0 vents | 3.5 nosing
    c = Canvas(4.0, 1024, GRAPH, 16)
    c.hazard(0, 0, 4.0, 0.5, MUSTARD, DARK, 0.5)
    c.panel(0, 0.0, 4.0, 0.5, 0.0, 0.03, None, grad=0.04)
    c.panel(0, 0.5, 4.0, 0.5, 0.0, 0.05, GRAPH * 1.05)
    for k in range(8):
        c.bolt(0.25 + 0.5 * k, 0.75, 0.05)
    c.panel(0, 1.0, 4.0, 0.5, 0.0, 0.06, MUSTARD)
    for k in range(4):
        c.panel(0.12 + k, 1.12, 0.76, 0.26, 0.08, 0.035, MUSTARD * 0.88, raised=False)
    c.panel(0, 1.5, 4.0, 0.5, 0.0, 0.06, CREAM * 0.9)
    for k in range(16):
        c.rivet(0.125 + 0.25 * k, 1.58, 0.018)
        c.rivet(0.125 + 0.25 * k, 1.92, 0.018)
    c.panel(0, 2.0, 4.0, 0.5, 0.0, 0.05, SLATE * 0.9)
    for k in range(3):
        c.panel(0, 2.06 + k * 0.14, 4.0, 0.1, 0.05, 0.045, SLATE * 0.95, seam=0.012)
    c.panel(0, 2.5, 4.0, 0.5, 0.0, 0.04, DARK * 1.6)
    for k, col in enumerate((ORANGE * 0.7, DARK * 1.3, TEAL * 0.8, DARK * 1.2, RED * 0.8)):
        c.panel(0, 2.55 + k * 0.08, 4.0, 0.066, 0.033, 0.03, col, seam=0.006)
    for k in range(4):
        c.panel(0.42 + k, 2.5, 0.16, 0.5, 0.02, 0.03, GRAPH)
    c.panel(0, 3.0, 4.0, 0.5, 0.0, 0.05, GRAPH * 1.1)
    for k in range(4):
        c.vent(0.14 + k, 3.1, 0.72, 0.3, 7, horiz=False)
    c.panel(0, 3.5, 4.0, 0.5, 0.0, 0.1, GRAPH * 0.9, hi=0.5)
    c.edge[int(2.0 * c.k):int(3.0 * c.k)] *= 0.25
    finish(c, "trim", 0.5, 0.5, drips=8)


def hull(name, col, seed):
    # 4 x 4 m: a machine's painted body: big soft plates, few seams
    c = Canvas(4.0, 1024, col * 0.8, seed)
    c.panel(0.03, 0.03, 2.34, 1.94, 0.2, 0.09, col)
    c.panel(2.43, 0.03, 1.54, 1.94, 0.2, 0.09, col * 0.97)
    c.panel(0.03, 2.03, 1.34, 1.94, 0.2, 0.09, col * 0.97)
    c.panel(1.43, 2.03, 2.54, 1.94, 0.2, 0.09, col * 1.02)
    c.panel(2.72, 0.34, 0.96, 0.8, 0.12, 0.05, col * 0.82, raised=False)
    c.vent(2.86, 0.5, 0.68, 0.48, 4)
    c.panel(0.28, 2.32, 0.84, 1.36, 0.16, 0.05, col * 0.86, raised=False)
    for (x, y) in ((0.22, 0.22), (2.18, 0.22), (0.22, 1.78), (2.18, 1.78), (1.62, 2.22), (3.78, 2.22), (1.62, 3.78), (3.78, 3.78), (3.78, 1.78), (2.62, 1.78)):
        c.bolt(x, y, 0.045)
    for k in range(6):
        c.rivet(0.6 + k * 0.28, 0.2, 0.02)
        c.rivet(1.95 + k * 0.28, 3.8, 0.02)
    finish(c, name, 0.75, 0.55, drips=12, scratch=24)


def cast():
    # 2 x 2 m: cast graphite steel, for frames, limbs, boots
    c = Canvas(2.0, 512, GRAPH, 18)
    c.panel(0.02, 0.02, 1.96, 1.96, 0.08, 0.05, GRAPH * 1.05, grad=0.04)
    for (x, y) in ((0.2, 0.2), (1.8, 0.2), (0.2, 1.8), (1.8, 1.8)):
        c.bolt(x, y, 0.06)
    finish(c, "cast", 0.8, 0.4, blotch=0.06, drips=4, scratch=30)


def steel():
    c = Canvas(2.0, 512, STEEL, 19)
    c.panel(0.01, 0.01, 1.98, 1.98, 0.05, 0.04, STEEL, grad=0.06)
    finish(c, "steel", 0.0, 0.25, brush=0.06, blotch=0.04, drips=0, scratch=50)


def roof():
    # 4 x 4 m: the roof's membrane decking: long sheets, lapped seams, patched
    c = Canvas(4.0, 1024, hexc("2e3240"), 20)
    for k in range(2):
        c.panel(k * 2.0 + 0.015, 0.0, 1.97, 4.0, 0.0, 0.05, hexc("363b4b") * (1.0 + 0.05 * k), grad=0.0, hi=0.22)
        for j in range(9):
            c.rivet(k * 2.0 + 0.1, 0.22 + j * 0.44, 0.02)
    c.panel(0.5, 0.7, 0.9, 0.7, 0.06, 0.03, hexc("3d4254"), grad=0.02)
    c.panel(2.4, 2.4, 1.1, 0.8, 0.06, 0.03, hexc("313646"), grad=0.02)
    finish(c, "roof", 0.2, 0.5, blotch=0.06, drips=0, scratch=24)


def grate():
    # 1 x 1 m: walkway grating, the gaps painted dark
    c = Canvas(1.0, 256, hexc("565962"), 21)
    for i in range(8):
        for j in range(4):
            c.slot(0.012 + i * 0.125, 0.02 + j * 0.25, 0.1, 0.21, 1.0)
    finish(c, "grate", 0.4, 0.2, drips=0, scratch=8, brush=0.02)


def rubber():
    # 2 x 2 m: belt rubber: raised chevrons, worn down the middle (v runs along the belt)
    c = Canvas(2.0, 512, hexc("2b2d33"), 22)
    v = (c.Y + 0.35 * np.abs(c.X - 1.0)) % 0.5
    line = np.clip(1 - np.abs(v - 0.1) / 0.05, 0, 1)
    c.mul(np.clip(line * 3, 0, 1) * 0.5, 1.35)
    under = np.clip(1 - np.abs(v - 0.165) / 0.03, 0, 1)
    c.mul(under * 0.7, 0.35)
    c.mix(np.clip(1 - np.abs(c.X - 1.0) / 0.7, 0, 1) * 0.3 * tile_noise(c.n, 6, 5), hexc("55524b"))
    finish(c, "rubber", 0.0, 0.2, brush=0.05, drips=0, scratch=30)


def pod(name, col, band, seed):
    # 2 x 2 m: a cargo pod's shell
    c = Canvas(2.0, 512, col * 0.8, seed)
    c.panel(0.04, 0.04, 1.92, 1.1, 0.18, 0.1, col)
    c.panel(0.04, 1.2, 1.92, 0.34, 0.04, 0.05, band)
    c.panel(0.04, 1.6, 1.92, 0.36, 0.08, 0.06, GRAPH)
    c.panel(0.5, 0.3, 1.0, 0.56, 0.12, 0.05, col * 0.85, raised=False)
    for x in (0.16, 1.84):
        c.bolt(x, 0.18, 0.045)
        c.bolt(x, 1.0, 0.045)
        c.bolt(x, 1.78, 0.045)
    for k in range(7):
        c.rivet(0.4 + 0.2 * k, 1.37, 0.02)
    finish(c, name, 0.7, 0.5, drips=6, scratch=20)


ALL = {
    "wall_lower": wall_lower, "wall_upper": wall_upper, "wall_violet": wall_violet, "floor_plate": floor_plate, "floor_concrete": floor_concrete, "trim": trim,
    "hull_yellow": lambda: hull("hull_yellow", MUSTARD, 31), "hull_teal": lambda: hull("hull_teal", TEAL, 32), "hull_cream": lambda: hull("hull_cream", CREAM * 0.92, 33),
    "hull_red": lambda: hull("hull_red", RED, 34), "hull_orange": lambda: hull("hull_orange", ORANGE, 35), "hull_slate": lambda: hull("hull_slate", SLATE, 36),
    "wall_green": wall_green, "wall_blue": wall_blue, "wall_dock": wall_dock,
    "cont_red": lambda: container("cont_red", RED * 1.06, 61), "cont_teal": lambda: container("cont_teal", TEAL, 62), "cont_cream": lambda: container("cont_cream", CREAM * 0.88, 63),
    "cont_orange": lambda: container("cont_orange", ORANGE * 0.96, 64),
    "cast": cast, "steel": steel, "roof": roof, "grate": grate, "rubber": rubber,
    "pod_cream": lambda: pod("pod_cream", CREAM * 0.92, ORANGE, 41), "pod_teal": lambda: pod("pod_teal", TEAL, CREAM * 0.8, 42), "pod_red": lambda: pod("pod_red", RED * 1.05, CREAM * 0.85, 43),
}

if __name__ == "__main__":
    names = sys.argv[1:] or list(ALL)
    for n in names:
        ALL[n]()
