# THE LITTLE TABLE — THE VIOLET SHALLOWS: paints the level's PS2-era texture set into assets/little_table/tex/.
# Reuses tools/fwh/paint.py for hand-painted bevels, seams, rivets, wear, and brushwork.
#   python tools/little_table/textures.py
import os
import sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "fwh"))
from paint import Canvas, hexc, smooth, tile_noise  # noqa: E402

OUT = os.path.join(ROOT, "assets", "little_table", "tex")
os.makedirs(OUT, exist_ok=True)

SLATE_LILAC = hexc("6c6384")
SLATE_DEEP = hexc("443d59")
MOSS_TEAL = hexc("4a8878")

PORCELAIN_CREAM = hexc("efe9dc")
PORCELAIN_SHADOW = hexc("d6cebe")
COBALT_BLUE = hexc("2c549e")
GOLD_KINTSUGI = hexc("e6b244")

ROOF_PLUM = hexc("8c3e4c")
ROOF_DARK = hexc("592330")
ROOF_PATINA = hexc("56968c")

JADE_MAIN = hexc("4a9484")
JADE_LIGHT = hexc("78c4ae")
JADE_DARK = hexc("295a52")

WOOD_LACQUER = hexc("5e2324")
WOOD_DARK = hexc("361114")
BRASS_GOLD = hexc("d9a33c")

VELVET_PLUM = hexc("6b2868")
VELVET_HI = hexc("994592")
VELVET_DARK = hexc("3d123d")

BASALT_DARK = hexc("262333")
BASALT_LIGHT = hexc("3f3952")
VIOLET_GLOW = hexc("b259ff")

PAPER_WARM = hexc("f7d494")
PAPER_HOT = hexc("ffecc2")
BAMBOO_RIB = hexc("784d2a")


def save_tex(c, name, chips=0.2, grime=0.38, brush=0.04, blotch=0.045, hue=0.025, drips=0, scratch=8):
    c.hue(hue)
    c.blotch(blotch)
    c.brush(brush, 11, (2, 3))
    c.grime(grime)
    if drips:
        c.drips(drips)
    if scratch:
        c.scratches(scratch, 0.22)
    if chips:
        c.chips(chips)
    p = os.path.join(OUT, f"{name}.png")
    c.save(p, True)
    print(name, c.px)
    return p


def slate_lilac():
    # 4 x 4 m: carved twilight lavender-grey temple flagstones with teal moss joints
    c = Canvas(4.0, 512, SLATE_DEEP, 201)
    rows = [
        (0.0, 1.0, [0.0, 1.35, 2.65, 4.0]),
        (1.0, 1.0, [0.0, 0.85, 2.25, 3.30, 4.0]),
        (2.0, 1.0, [0.0, 1.55, 2.85, 4.0]),
        (3.0, 1.0, [0.0, 1.15, 2.40, 3.55, 4.0]),
    ]
    moss = tile_noise(c.n, 10, 2011, 3, 0.55)
    for ri, (y, h, cols) in enumerate(rows):
        for ci in range(len(cols) - 1):
            x0, x1 = cols[ci], cols[ci + 1]
            tone = 0.90 + 0.16 * (((ri * 3 + ci) % 5) / 4.0)
            c.panel(x0 + 0.035, y + 0.035, (x1 - x0) - 0.07, h - 0.07, 0.08, 0.05, SLATE_LILAC * tone, grad=0.04, hi=0.22, lo=0.34)
    # Moss in the recessed mortar channels
    mortar = c.occ
    c.mix(smooth(0.28, 0.72, mortar) * smooth(0.45, 0.78, moss) * 0.75, MOSS_TEAL)
    save_tex(c, "slate_lilac", chips=0.35, grime=0.42, brush=0.05, scratch=14)


def porcelain_cobalt():
    # 4 x 4 m: glazed cream ceramic tile with cobalt wave borders & thin gold kintsugi veins
    c = Canvas(4.0, 512, PORCELAIN_CREAM, 202)
    for ix in range(2):
        for iy in range(2):
            x, y = ix * 2.0, iy * 2.0
            c.panel(x + 0.03, y + 0.03, 1.94, 1.94, 0.10, 0.035, PORCELAIN_CREAM, grad=0.03, hi=0.14, lo=0.20)
            # Cobalt fretwork border inside each tile
            c.rect(x + 0.16, y + 0.16, 1.68, 0.07, COBALT_BLUE, 0.01)
            c.rect(x + 0.16, y + 1.77, 1.68, 0.07, COBALT_BLUE, 0.01)
            c.rect(x + 0.16, y + 0.16, 0.07, 1.68, COBALT_BLUE, 0.01)
            c.rect(x + 1.77, y + 0.16, 0.07, 1.68, COBALT_BLUE, 0.01)
            # Cobalt medallion diamond in center
            dx = np.abs(c.X - (x + 1.0))
            dy = np.abs(c.Y - (y + 1.0))
            dia = np.abs((dx + dy) - 0.34)
            ring = 1.0 - smooth(0.015, 0.045, dia)
            c.mix(ring * 0.92, COBALT_BLUE)
            dot = 1.0 - smooth(0.08, 0.11, np.hypot(dx, dy))
            c.mix(dot * 0.85, COBALT_BLUE)
    # Kintsugi gold veins running through hairline glaze cracks
    kn = tile_noise(c.n, 6, 2029, 4, 0.55)
    vein = 1.0 - smooth(0.012, 0.032, np.abs(kn - 0.52))
    c.mix(vein * 0.88, GOLD_KINTSUGI)
    c.wear = np.maximum(c.wear, vein * 0.55)
    save_tex(c, "porcelain_cobalt", chips=0.12, grime=0.22, brush=0.025, blotch=0.03, scratch=5)


def terracotta_roof():
    # 4 x 4 m: scalloped plum-terracotta temple roof tiles with verdigris teal rim patina
    c = Canvas(4.0, 512, ROOF_DARK, 203)
    cols, rows = 8, 8
    tw, th = 4.0 / cols, 4.0 / rows
    patina_n = tile_noise(c.n, 8, 2033, 3, 0.5)
    for r in range(rows):
        off = 0.5 * tw if (r % 2 == 1) else 0.0
        for col in range(cols + 1):
            cx = (col * tw + off) % 4.0
            cy = r * th
            tone = 0.92 + 0.14 * ((r + col) % 3) / 2.0
            c.panel(cx, cy + 0.02, tw - 0.02, th - 0.03, 0.10, 0.045, ROOF_PLUM * tone, grad=0.08, hi=0.25, lo=0.38)
            # curved lower lip highlight
            c.rect(cx + 0.05, cy + th - 0.09, tw - 0.10, 0.04, ROOF_PATINA * 0.78, 0.015)
    c.mix(smooth(0.62, 0.88, patina_n) * 0.35, ROOF_PATINA)
    save_tex(c, "terracotta_roof", chips=0.30, grime=0.40, brush=0.045, scratch=10)


def jade_table():
    # 4 x 4 m: seafoam-jade carved slab for the Little Table with subtle brass compass lines & marbling
    c = Canvas(4.0, 512, JADE_MAIN, 204)
    veins = tile_noise(c.n, 5, 2041, 4, 0.58)
    cloud = tile_noise(c.n, 9, 2042, 3, 0.5)
    c.mix(smooth(0.45, 0.78, cloud) * 0.45, JADE_LIGHT)
    c.mix(smooth(0.65, 0.92, veins) * 0.42, JADE_DARK)
    # Carved geometric border & grid lines inlaid with brass
    for g in (0.0, 2.0):
        c.rect(g, 0.0, 0.045, 4.0, BRASS_GOLD * 0.85, 0.005)
        c.rect(0.0, g, 4.0, 0.045, BRASS_GOLD * 0.85, 0.005)
    c.panel(0.14, 0.14, 3.72, 3.72, 0.12, 0.04, None, hi=0.22, lo=0.28)
    save_tex(c, "jade_table", chips=0.14, grime=0.24, brush=0.03, scratch=8)


def timber_lacquer():
    # 4 x 4 m: deep red-walnut lacquered temple timber planks with brass corner studs
    c = Canvas(4.0, 512, WOOD_DARK, 205)
    grain = tile_noise(c.n, 6, 2051, 3, 0.55, (1, 6))
    for i in range(4):
        x = i * 1.0
        tone = 0.92 + 0.14 * (i % 2)
        c.panel(x + 0.02, 0.0, 0.96, 4.0, 0.04, 0.04, WOOD_LACQUER * tone, grad=0.03, hi=0.18, lo=0.30)
        for yy in (0.18, 1.98, 3.82):
            c.bolt(x + 0.16, yy, 0.036, BRASS_GOLD)
            c.bolt(x + 0.84, yy, 0.036, BRASS_GOLD)
    c.mul(smooth(0.35, 0.75, grain) * 0.22, 0.72)
    c.rect(0.0, 1.88, 4.0, 0.24, BRASS_GOLD * 0.9, 0.02)
    save_tex(c, "timber_lacquer", chips=0.22, grime=0.32, brush=0.04, scratch=14)


def velvet_plum():
    # 2 x 2 m: plush royal-plum velvet cushion & glove textile with soft woven sheen & gold border braid
    c = Canvas(2.0, 512, VELVET_PLUM, 206)
    weave = tile_noise(c.n, 16, 2061, 3, 0.5)
    c.mix(smooth(0.35, 0.82, weave) * 0.42, VELVET_HI)
    c.mix(smooth(0.68, 0.95, 1.0 - weave) * 0.48, VELVET_DARK)
    # quilted diamond stitch
    sx = np.abs((c.X * 2.0 + c.Y * 2.0) % 1.0 - 0.5)
    sy = np.abs((c.X * 2.0 - c.Y * 2.0) % 1.0 - 0.5)
    stitch = np.minimum(sx, sy)
    c.mix((1.0 - smooth(0.015, 0.04, stitch)) * 0.55, VELVET_DARK * 0.65)
    # gold cuff braid near bottom border
    c.rect(0.0, 1.76, 2.0, 0.14, BRASS_GOLD, 0.01)
    save_tex(c, "velvet_plum", chips=0.05, grime=0.16, brush=0.03, scratch=2)


def basalt_cracked():
    # 4 x 4 m: dark volcanic basalt with glowing violet harmonic fissure seams
    c = Canvas(4.0, 512, BASALT_DARK, 207)
    n1 = tile_noise(c.n, 5, 2071, 4, 0.58)
    n2 = tile_noise(c.n, 12, 2072, 3, 0.52)
    c.mix(smooth(0.45, 0.80, n2) * 0.55, BASALT_LIGHT)
    fissure = 1.0 - smooth(0.015, 0.055, np.abs(n1 - 0.50))
    core_hot = 1.0 - smooth(0.005, 0.022, np.abs(n1 - 0.50))
    c.mix(fissure * 0.85, VIOLET_GLOW)
    c.mix(core_hot * 0.95, hexc("f3dcff"))
    save_tex(c, "basalt_cracked", chips=0.45, grime=0.45, brush=0.05, scratch=18)


def paper_lantern():
    # 2 x 2 m: warm glowing rice paper lantern panels ribbed in dark bamboo
    c = Canvas(2.0, 512, PAPER_WARM, 208)
    glow_v = np.sin(c.Y * np.pi / 2.0)
    c.mix(smooth(0.2, 0.95, glow_v) * 0.65, PAPER_HOT)
    for y in np.linspace(0.18, 1.82, 7):
        c.rect(0.0, y, 2.0, 0.032, BAMBOO_RIB, 0.004)
    c.rect(0.0, 0.0, 2.0, 0.12, WOOD_LACQUER, 0.01)
    c.rect(0.0, 1.88, 2.0, 0.12, WOOD_LACQUER, 0.01)
    save_tex(c, "paper_lantern", chips=0.04, grime=0.14, brush=0.02, scratch=2)


if __name__ == "__main__":
    slate_lilac()
    porcelain_cobalt()
    terracotta_roof()
    jade_table()
    timber_lacquer()
    velvet_plum()
    basalt_cracked()
    paper_lantern()
