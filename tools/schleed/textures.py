# SCHLEEDTECH RANGE 09 ("THE KILN"): paints the level's PS2-era texture set into assets/schleed/tex/.
# Reuses tools/fwh/paint.py so panels, bevels, bolts, vents, hazard stripes, wear and brushwork match the game's hand-painted look.
#   python tools/schleed/textures.py
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "fwh"))
from paint import Canvas, FONT, hexc, smooth, tile_noise  # noqa: E402

OUT = os.path.join(ROOT, "assets", "schleed", "tex")
os.makedirs(OUT, exist_ok=True)

TERRACOTTA = hexc("b55233")
OCHRE = hexc("d67a42")
CANYON_DARK = hexc("632b1c")
GUNMETAL = hexc("2c313a")
STEEL_SLATE = hexc("454d59")
CHARCOAL = hexc("1d2026")
CRIMSON = hexc("b2241d")
CRIMSON_DARK = hexc("6d1612")
AMBER = hexc("ff8a1e")
CREAM = hexc("e2d4b5")
CRT_BG = hexc("071a0d")
CRT_GREEN = hexc("46ff82")
CRT_BRIGHT = hexc("b8ffc8")


def finish(c, name, chips=0.45, grime=0.5, brush=0.035, blotch=0.04, hue=0.03, drips=10, scratch=18, keep=True):
    c.hue(hue)
    c.blotch(blotch)
    c.brush(brush, 12, (1, 4))
    c.grime(grime)
    if drips:
        c.drips(drips)
    if scratch:
        c.scratches(scratch, 0.32)
    if chips:
        c.chips(chips)
    p = os.path.join(OUT, f"{name}.png")
    c.save(p, keep)
    print(name, c.px)
    return p


def canyon_rock():
    # 8 x 8 m: warm layered terracotta & ochre desert canyon strata with dark horizontal erosion joints
    c = Canvas(8.0, 1024, TERRACOTTA, 101)
    strata_n = tile_noise(c.n, 6, 1011, 4, 0.55, (1, 3))
    band = np.sin(c.Y * (np.pi * 2.0 / 2.0) + strata_n * 1.4) * 0.5 + 0.5
    c.mix(smooth(0.3, 0.85, band) * 0.55, OCHRE)
    crevice = smooth(0.86, 0.98, np.abs(np.cos(c.Y * (np.pi / 1.333) + strata_n * 0.9)))
    c.mix(crevice * 0.72, CANYON_DARK)
    # chunky strata facets so it reads painterly and PS2-crisp rather than noisy
    grain = tile_noise(c.n, 14, 1012, 3, 0.5, (1, 2))
    c.mul(smooth(0.35, 0.7, grain) * 0.25, 1.25)
    c.mul(smooth(0.65, 0.9, 1.0 - grain) * 0.35, 0.65)
    c.hue(0.045, cells=4)
    c.blotch(0.08, cells=5, tint=OCHRE * 1.05)
    c.brush(0.05, 10, (4, 1))
    p = os.path.join(OUT, "canyon_rock.png")
    c.save(p, True)
    print("canyon_rock", c.px)


def deck_steel():
    # 4 x 4 m: gunmetal steel catwalk plates with diamond-style tread lozenges & subtle amber corner tie-downs
    c = Canvas(4.0, 1024, GUNMETAL * 0.85, 102)
    for i in range(2):
        for j in range(2):
            x, y = i * 2.0, j * 2.0
            s = 0.96 + 0.08 * ((i + j) % 2)
            c.panel(x + 0.03, y + 0.03, 1.94, 1.94, 0.08, 0.04, GUNMETAL * s, grad=0.05, hi=0.28, lo=0.36)
            for yy in (0.16, 1.84):
                for xx in (0.16, 1.84):
                    c.bolt(x + xx, y + yy, 0.04)
            # amber corner calibration ticks
            if (i + j) % 2 == 0:
                c.rect(x + 0.14, y + 0.92, 0.08, 0.16, AMBER * 0.75, 0.02, 0.75)
                c.rect(x + 1.78, y + 0.92, 0.08, 0.16, AMBER * 0.75, 0.02, 0.75)
    for (x, y) in ((0.0, 0.0), (2.0, 2.0)):
        for a in range(8):
            for b in range(8):
                cx, cy = x + 0.33 + a * 0.19, y + 0.33 + b * 0.19
                w, h = (0.11, 0.036) if (a + b) % 2 == 0 else (0.036, 0.11)
                c.window(cx - w, cy - h, cx + w, cy + h)
                d, _, _, _, _ = c.rrect(cx - w * 0.5, cy - h * 0.5, w, h, 0.016)
                c.mul(c.aa(d) * 0.32, 1.6)
                c.done()
    finish(c, "deck_steel", chips=0.35, grime=0.55, brush=0.04, drips=0, scratch=45)


def wall_schleed():
    # 4 x 4 m: charcoal-slate bulkhead plates with a bold crimson mid-band, inset cooling vents & kickplate
    c = Canvas(4.0, 1024, CHARCOAL, 103)
    for i in range(2):
        x = i * 2.0
        c.panel(x + 0.04, 0.04, 1.92, 2.38, 0.10, 0.07, STEEL_SLATE * 0.95)
        c.panel(x + 0.24, 0.26, 1.52, 1.90, 0.12, 0.06, STEEL_SLATE * 0.78, raised=False)
        for yy in (0.16, 2.30):
            for xx in (0.16, 1.84):
                c.bolt(x + xx, yy, 0.042)
        c.vent(x + 0.58, 1.48, 0.84, 0.48, 4)
    # Schleed crimson accent band
    c.panel(0.0, 2.48, 4.0, 0.42, 0.0, 0.05, CRIMSON * 0.94, grad=0.06)
    for k in range(10):
        c.rivet(0.2 + k * 0.4, 2.69, 0.024)
    # lower heavy kick plate
    c.panel(0.02, 2.96, 1.96, 1.00, 0.06, 0.06, GUNMETAL * 0.92)
    c.panel(2.02, 2.96, 1.96, 1.00, 0.06, 0.06, GUNMETAL * 0.92)
    for x in (0.0, 2.0):
        for xx in (0.2, 1.0, 1.8):
            c.bolt(x + xx, 3.46, 0.05)
    finish(c, "wall_schleed", chips=0.5, grime=0.55, drips=14)


def armor_crimson():
    # 4 x 4 m: spiked crimson SchleedTech war-plate armor (matching the SchleedTech Combat Suit & O.M.E.N. palette)
    c = Canvas(4.0, 1024, CRIMSON_DARK * 0.85, 104)
    c.panel(0.04, 0.04, 2.32, 1.92, 0.16, 0.08, CRIMSON)
    c.panel(2.42, 0.04, 1.54, 1.92, 0.16, 0.08, CRIMSON * 0.92)
    c.panel(0.04, 2.04, 1.54, 1.92, 0.16, 0.08, CRIMSON * 0.92)
    c.panel(1.64, 2.04, 2.32, 1.92, 0.16, 0.08, CRIMSON * 1.02)
    c.panel(2.70, 0.34, 0.98, 0.80, 0.10, 0.05, CRIMSON_DARK, raised=False)
    c.vent(2.84, 0.48, 0.70, 0.50, 4)
    c.panel(0.28, 2.30, 1.06, 1.38, 0.12, 0.05, CHARCOAL * 1.15, raised=False)
    c.rect(0.42, 2.44, 0.78, 0.12, AMBER * 0.9, 0.04)
    for (x, y) in ((0.22, 0.22), (2.18, 0.22), (0.22, 1.78), (2.18, 1.78), (1.82, 2.22), (3.78, 2.22), (1.82, 3.78), (3.78, 3.78)):
        c.bolt(x, y, 0.046)
    finish(c, "armor_crimson", chips=0.65, grime=0.5, drips=10, scratch=24)


def trim_schleed():
    # 4 x 4 m horizontal strip sheet:
    # 0.0 amber/black hazard | 0.5 charcoal bolts | 1.0 crimson fascia | 1.5 cream tech band | 2.0 steel rib | 2.5 amber conduit | 3.0 vents | 3.5 nosing
    c = Canvas(4.0, 1024, GUNMETAL, 105)
    c.hazard(0, 0.0, 4.0, 0.5, AMBER * 0.92, CHARCOAL, 0.5)
    c.panel(0, 0.0, 4.0, 0.5, 0.0, 0.03, None, grad=0.04)
    c.panel(0, 0.5, 4.0, 0.5, 0.0, 0.05, GUNMETAL * 1.05)
    for k in range(8):
        c.bolt(0.25 + 0.5 * k, 0.75, 0.05)
    c.panel(0, 1.0, 4.0, 0.5, 0.0, 0.06, CRIMSON)
    for k in range(4):
        c.panel(0.12 + k, 1.12, 0.76, 0.26, 0.08, 0.035, CRIMSON_DARK, raised=False)
    c.panel(0, 1.5, 4.0, 0.5, 0.0, 0.06, CREAM * 0.88)
    for k in range(16):
        c.rivet(0.125 + 0.25 * k, 1.58, 0.018)
        c.rivet(0.125 + 0.25 * k, 1.92, 0.018)
    c.panel(0, 2.0, 4.0, 0.5, 0.0, 0.05, STEEL_SLATE)
    for k in range(3):
        c.panel(0, 2.06 + k * 0.14, 4.0, 0.1, 0.05, 0.045, STEEL_SLATE * 1.08, seam=0.012)
    c.panel(0, 2.5, 4.0, 0.5, 0.0, 0.04, CHARCOAL * 1.2)
    for k, col in enumerate((AMBER * 0.85, CHARCOAL, CRIMSON * 0.9, CHARCOAL, AMBER * 0.7)):
        c.panel(0, 2.55 + k * 0.08, 4.0, 0.066, 0.033, 0.03, col, seam=0.006)
    for k in range(4):
        c.panel(0.42 + k, 2.5, 0.16, 0.5, 0.02, 0.03, GUNMETAL)
    c.panel(0, 3.0, 4.0, 0.5, 0.0, 0.05, GUNMETAL * 1.1)
    for k in range(4):
        c.vent(0.14 + k, 3.1, 0.72, 0.3, 7, horiz=False)
    c.panel(0, 3.5, 4.0, 0.5, 0.0, 0.1, CHARCOAL * 1.25, hi=0.5)
    finish(c, "trim_schleed", chips=0.55, grime=0.5, drips=8)


def crate_schleed():
    # 2 x 2 m: rugged SchleedTech ordnance/field-trial crate
    c = Canvas(2.0, 512, CHARCOAL, 106)
    c.panel(0.04, 0.04, 1.92, 1.92, 0.10, 0.07, GUNMETAL * 1.06)
    c.panel(0.24, 0.24, 1.52, 1.52, 0.08, 0.05, STEEL_SLATE * 0.92, raised=False)
    c.panel(0.24, 0.82, 1.52, 0.36, 0.03, 0.04, CRIMSON)
    c.hazard(0.08, 0.08, 1.84, 0.14, AMBER * 0.9, CHARCOAL, 0.32)
    c.hazard(0.08, 1.78, 1.84, 0.14, AMBER * 0.9, CHARCOAL, 0.32)
    for (x, y) in ((0.18, 0.32), (1.82, 0.32), (0.18, 1.68), (1.82, 1.68)):
        c.bolt(x, y, 0.042)
    c.text("SCHLEED", 1.0, 1.0, 0.24, CREAM, k=0.95)
    finish(c, "crate_schleed", chips=0.65, grime=0.45, drips=4, scratch=26)


def make_sign(name, header, line1, line2, accent=AMBER, seed=200):
    # Paint a 4.0 x 2.0 m distressed billboard (top half of a 4.0 x 4.0 canvas, cropped cleanly to 1024 x 512)
    c = Canvas(4.0, 1024, CHARCOAL, seed)
    c.panel(0.04, 0.04, 3.92, 1.92, 0.12, 0.08, GUNMETAL * 0.95)
    c.panel(0.18, 0.18, 3.64, 1.64, 0.08, 0.05, CHARCOAL * 1.12, raised=False)
    # top crimson banner bar
    c.panel(0.18, 0.18, 3.64, 0.44, 0.06, 0.04, CRIMSON)
    c.hazard(0.18, 1.62, 3.64, 0.20, accent * 0.92, CHARCOAL, 0.45)
    for x in (0.12, 3.88):
        for y in (0.12, 1.88):
            c.bolt(x, y, 0.055)
    c.text(header, 2.0, 0.40, 0.20, CREAM, k=0.98)
    c.text(line1, 2.0, 0.88, 0.19, accent * 1.05, k=0.98)
    c.text(line2, 2.0, 1.32, 0.15, CREAM * 0.92, k=0.96)
    c.hue(0.02)
    c.blotch(0.03)
    c.brush(0.025, 10, (1, 4))
    c.grime(0.42)
    c.scratches(14, 0.26)
    c.chips(0.32)

    rgb = np.clip(c.c, 0, 1)
    a = 0.2 + 0.8 * (1.0 - np.clip(c.wear, 0, 1))
    s = c.ss
    n = c.px
    full = np.concatenate([rgb, a[..., None]], 2).reshape(n, s, n, s, 4).mean((1, 3))
    top_half = full[: n // 2, :, :]
    p = os.path.join(OUT, f"{name}.png")
    Image.fromarray((np.clip(top_half, 0, 1) * 255 + 0.5).astype(np.uint8)).save(p)
    print(name, top_half.shape[1], "x", top_half.shape[0])


def crt_hud():
    # 512 x 512 Alien-grit phosphor-green SchleedTech CRT telemetry readout
    n = 512
    im = Image.new("RGBA", (n, n), (7, 24, 12, 255))
    dr = ImageDraw.Draw(im)
    f_big = ImageFont.truetype(FONT, 38)
    f_med = ImageFont.truetype(FONT, 26)
    f_sml = ImageFont.truetype(FONT, 20)

    # Grid background
    for g in range(32, n, 48):
        dr.line([(20, g), (n - 20, g)], fill=(18, 62, 30, 255), width=1)
        dr.line([(g, 20), (g, n - 20)], fill=(18, 62, 30, 255), width=1)
    # Frame
    dr.rectangle([16, 16, n - 16, n - 16], outline=(70, 255, 130, 255), width=4)
    dr.rectangle([26, 26, n - 26, 86], fill=(22, 92, 42, 255), outline=(70, 255, 130, 255), width=2)
    dr.text((40, 36), "SCHLEEDTECH OS v4.9", fill=(184, 255, 200, 255), font=f_big)
    dr.text((38, 108), "SECTOR: RANGE 09 // THE KILN", fill=(70, 255, 130, 255), font=f_med)
    dr.text((38, 148), "SHIELD OUTPUT: 142% [NOMINAL]", fill=(255, 168, 40, 255), font=f_med)
    dr.text((38, 188), "GOINT BLUE DELTA: +60% BETTER", fill=(70, 255, 130, 255), font=f_med)
    dr.line([(36, 232), (n - 36, 232)], fill=(70, 255, 130, 255), width=2)
    dr.text((38, 250), "LIVE TEST SUBJECT: UNSCHEDULED", fill=(255, 168, 40, 255), font=f_sml)
    dr.text((38, 282), "COOLING RELAYS: 3/3 LEASED", fill=(70, 255, 130, 255), font=f_sml)
    dr.text((38, 314), "LEGAL WAIVER: AUTO-SIGNED", fill=(70, 255, 130, 255), font=f_sml)
    # Sine telemetry bar graph
    pts = []
    for x in range(44, n - 44, 6):
        t = (x - 44) / float(n - 88)
        y = 415 + int(np.sin(t * 22.0) * 30.0 * (0.5 + 0.5 * np.cos(t * 7.0)))
        pts.append((x, y))
    dr.rectangle([38, 362, n - 38, 472], fill=(8, 32, 16, 255), outline=(52, 180, 90, 255), width=2)
    dr.line(pts, fill=(130, 255, 165, 255), width=3)

    p = os.path.join(OUT, "crt_hud.png")
    im.save(p)
    print("crt_hud", n)


ALL = {
    "canyon_rock": canyon_rock,
    "deck_steel": deck_steel,
    "wall_schleed": wall_schleed,
    "armor_crimson": armor_crimson,
    "trim_schleed": trim_schleed,
    "crate_schleed": crate_schleed,
    "sign_welcome": lambda: make_sign(
        "sign_welcome",
        "SCHLEEDTECH RANGE 09 // THE KILN",
        "O.M.E.N. HARD-LIGHT FIELD TRIALS",
        "COVERAGE: ORANGE.  SURVIVAL: OPTIONAL.",
        AMBER,
        201,
    ),
    "sign_goint": lambda: make_sign(
        "sign_goint",
        "BENCHMARK NOTICE // SCHLEED R&D",
        "GOINT BLUE SHIELDS FAILED AT 40 kJ.",
        "OURS ONLY MELTED THE CATWALK.",
        AMBER,
        202,
    ),
    "sign_bridge": lambda: make_sign(
        "sign_bridge",
        "CAUTION: CAPACITOR CYCLING",
        "WATCH FOR AMBER FLUSH BEFORE DROP-OUT.",
        "GRAVITY REMAINS ACTIVE DURING REBOOT (LEGAL).",
        AMBER,
        203,
    ),
    "sign_court": lambda: make_sign(
        "sign_court",
        "SECTOR 09 // LIVE-FIRE SHIELD COURT",
        "AEGIS UNITS + PYLON SWEEP ACTIVE",
        "BREAK ALL 3 LEASED RELAYS TO UNLOCK GATE",
        CRIMSON * 1.35 + AMBER * 0.45,
        204,
    ),
    "sign_sector2": lambda: make_sign(
        "sign_sector2",
        "SECTOR 02 // PROPULSION FOUNDRY",
        "KINETIC LAUNCH DECKS — HELMETS OPTIONAL",
        "SHOOT AMBER CRYSTALS TO PROJECT BRIDGES",
        AMBER,
        205,
    ),
    "sign_kiln": lambda: make_sign(
        "sign_kiln",
        "PROTOTYPE KILN // UNIT-09 BASTION",
        "LIVE O.M.E.N. STRESS TEST — STAND CLEAR",
        "SEVER TETHER-DRONES + FLANK BEHIND SHIELD",
        CRIMSON * 1.35 + AMBER * 0.45,
        206,
    ),
    "crt_hud": crt_hud,
}

if __name__ == "__main__":
    picks = sys.argv[1:] or list(ALL.keys())
    for k in picks:
        ALL[k]()
