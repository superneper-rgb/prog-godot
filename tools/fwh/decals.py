# FOINT WAREHOUSE slice: the painted marks (stencils, numbers, arrows, pod labels, FOINT's boards), the safety posters and the advert screens, as two atlases with a table of where each one is.
#   python tools/fwh/decals.py       -> assets/fwh/tex/decals.png, posters.png, atlas.json
import json, sys, math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops

OUT = "F:/prog-godot/assets/fwh/tex"
FB = "F:/prog-godot/assets/fonts/Rajdhani-Bold.ttf"
FO = "F:/prog-godot/assets/fonts/Orbitron-Variable.ttf"
BRAND = "F:/prog-godot/assets/ui/foint-n-shoot-brand.webp"
# (FOINT's print colours: bone, oxblood, ink, old brass, petrol, and the line's cold cyan)
CREAMC, REDC, INKC, MUSTC, TEALC, CYANC = (206, 198, 184), (122, 26, 28), (22, 21, 27), (172, 130, 62), (44, 72, 82), (120, 214, 240)


def font(sz, f=FB):
    return ImageFont.truetype(f, int(sz))


def fit(text, w, h, f=FB):
    """The biggest size at which text fits w x h."""
    lo, hi = 4, 900
    while lo < hi:
        m = (lo + hi + 1) // 2
        b = font(m, f).getbbox(text)
        if b[2] - b[0] <= w and b[3] - b[1] <= h:
            lo = m
        else:
            hi = m - 1
    return font(lo, f)


class Atlas:
    def __init__(self, n):
        self.n = n
        self.im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
        self.x = self.y = self.row = 0
        self.at = {}

    def put(self, name, im, pad=6):
        w, h = im.size
        if self.x + w + pad * 2 > self.n:
            self.x, self.y, self.row = 0, self.y + self.row, 0
        if self.y + h + pad * 2 > self.n:
            raise SystemExit("atlas full at " + name)
        # bleed the edge colour out round it, so mip-maps never pull in black
        self.im.paste(im, (self.x + pad, self.y + pad))
        self.at[name] = [(self.x + pad) / self.n, (self.y + pad) / self.n, (self.x + pad + w) / self.n, (self.y + pad + h) / self.n, w / h]
        self.x += w + pad * 2
        self.row = max(self.row, h + pad * 2)

    def save(self, path):
        a = np.asarray(self.im).astype(np.float32)
        rgb, al = a[..., :3], a[..., 3:] / 255.0
        # fill the empty pixels with the nearest painted colour
        acc, wt = rgb * al, al.copy()
        for r in (1, 2, 4, 8, 16):
            k = np.zeros_like(acc)
            kw = np.zeros_like(wt)
            for dx, dy in ((r, 0), (-r, 0), (0, r), (0, -r)):
                k += np.roll(np.roll(acc, dx, 1), dy, 0)
                kw += np.roll(np.roll(wt, dx, 1), dy, 0)
            fill = wt[..., 0] < 0.02
            acc[fill] = k[fill]
            wt[fill] = kw[fill]
        out = np.where(wt > 0.001, acc / np.maximum(wt, 0.001), 60.0)
        Image.fromarray(np.concatenate([np.clip(out, 0, 255), al * 255], 2).astype(np.uint8)).save(path)


rng = np.random.default_rng(77)


def wearmask(w, h, k=0.35, seed=1):
    """Worn paint: holes and scuffs."""
    r = np.random.default_rng(seed)
    n = np.zeros((h, w), np.float32)
    for s, a in ((6, 1.0), (14, 0.6), (40, 0.5)):
        g = r.random((max(2, h // max(1, (min(w, h) // s)) + 2), max(2, w // max(1, (min(w, h) // s)) + 2))).astype(np.float32)
        n += a * np.asarray(Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC), np.float32) / 255.0
    n /= 2.1
    return np.clip((n - k) / 0.08, 0, 1)


def worn(im, k=0.3, seed=1):
    a = np.asarray(im).astype(np.float32)
    a[..., 3] *= wearmask(im.size[0], im.size[1], k, seed)
    return Image.fromarray(a.astype(np.uint8))


def stencil(text, w, h, color, bg=None, f=FB, k=0.30, seed=1, bridge=True):
    im = Image.new("RGBA", (w, h), (*color, 0) if bg is None else (*bg, 255))
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)
    ft = fit(text, w * 0.94, h * 0.86, f)
    d.text((w / 2, h / 2), text, font=ft, fill=255, anchor="mm")
    if bridge:
        d.rectangle([0, int(h * 0.485), w, int(h * 0.515)], fill=0)
    layer = Image.new("RGBA", (w, h), (*color, 255))
    im.paste(layer, (0, 0), m)
    if bg is None:
        im.putalpha(m)
    return worn(im, k, seed) if k > 0 else im


def board(text, w, h, bg, fg, edge, f=FB):
    """An enamel sign board: rounded, a rim, letters."""
    S = 2
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = int(h * S * 0.18)
    d.rounded_rectangle([0, 0, w * S - 1, h * S - 1], r, fill=(*edge, 255))
    d.rounded_rectangle([int(h * S * 0.05)] * 2 + [w * S - int(h * S * 0.05), h * S - int(h * S * 0.05)], int(r * 0.8), fill=(*bg, 255))
    g = Image.new("L", (1, h * S))
    for y in range(h * S):
        g.putpixel((0, y), int(70 * max(0.0, 1 - y / (h * S * 0.55))))
    hi = Image.new("RGBA", im.size, (255, 255, 255, 0))
    hi.putalpha(ImageChops.multiply(g.resize(im.size), im.getchannel("A")))
    im = Image.alpha_composite(im, hi)
    d = ImageDraw.Draw(im)
    d.text((w * S / 2, h * S * 0.5), text, font=fit(text, w * S * 0.86, h * S * 0.6, f), fill=(*fg, 255), anchor="mm")
    return im.resize((w, h), Image.LANCZOS)


def brand_crops():
    im = Image.open(BRAND).convert("RGB")
    word = im.crop((468, 168, 1078, 410))        # "Foint" on its red enamel
    rd = im.crop((338, 538, 606, 792))           # the roundel (F hand), on black
    a = np.asarray(rd).astype(np.float32)
    n = rd.size
    yy, xx = np.mgrid[0:n[1], 0:n[0]]
    m = (np.hypot(xx - n[0] * 0.5, yy - n[1] * 0.498) < n[0] * 0.478).astype(np.float32)
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1)))
    rr = Image.fromarray(np.dstack([a.astype(np.uint8), m]))
    return word, rr


def chevron(w, h, color, n=1):
    S = 3
    im = Image.new("RGBA", (w * S, h * S), (*color, 0))
    d = ImageDraw.Draw(im)
    t = h * S * 0.34 / n
    for k in range(n):
        y = h * S * (k + 0.1) / n
        d.polygon([(0, y + h * S * 0.5 / n), (w * S / 2, y), (w * S, y + h * S * 0.5 / n), (w * S, y + h * S * 0.5 / n + t), (w * S / 2, y + t), (0, y + h * S * 0.5 / n + t)], fill=(*color, 255))
    return im.resize((w, h), Image.LANCZOS)


def label(kind, w, h, seed):
    r = np.random.default_rng(seed)
    S = 2
    im = Image.new("RGBA", (w * S, h * S), (*CREAMC, 255))
    d = ImageDraw.Draw(im)
    W, H = w * S, h * S
    d.rectangle([0, 0, W, int(H * 0.2)], fill=(*REDC, 255))
    d.text((W * 0.04, H * 0.1), "FOINT", font=fit("FOINT", W * 0.5, H * 0.13), fill=(*CREAMC, 255), anchor="lm")
    d.text((W * 0.96, H * 0.1), kind[1], font=fit(kind[1], W * 0.36, H * 0.1), fill=(*CREAMC, 255), anchor="rm")
    d.text((W * 0.5, H * 0.4), kind[0], font=fit(kind[0], W * 0.9, H * 0.26), fill=(*INKC, 255), anchor="mm")
    x = W * 0.06
    while x < W * 0.94:
        bw = r.uniform(1.5, 6) * S
        d.rectangle([x, H * 0.62, min(x + bw, W * 0.94), H * 0.86], fill=(*INKC, 255))
        x += bw + r.uniform(1.5, 5) * S
    d.text((W * 0.5, H * 0.93), "%d %04d %04d" % (r.integers(1, 9), r.integers(0, 9999), r.integers(0, 9999)), font=fit("0 0000 0000", W * 0.6, H * 0.08), fill=(*INKC, 255), anchor="mm")
    return im.resize((w, h), Image.LANCZOS)


# ---------------------------------------------------------------------------------- posters
PW, PH = 480, 640


class Fig:
    """A pictogram figure drawn with thick round strokes on a canvas of 480 x 640 (supersampled)."""
    S = 3

    def __init__(self):
        self.im = Image.new("RGBA", (PW * self.S, PH * self.S), (*CREAMC, 255))
        self.d = ImageDraw.Draw(self.im)

    def p(self, v):
        return (v[0] * self.S, v[1] * self.S)

    def line(self, pts, w, col=INKC):
        s = self.S
        P = [self.p(q) for q in pts]
        self.d.line(P, fill=(*col, 255), width=int(w * s), joint="curve")
        for q in P:
            r = w * s / 2
            self.d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=(*col, 255))

    def dot(self, c, r, col=INKC):
        s = self.S
        c = self.p(c)
        self.d.ellipse([c[0] - r * s, c[1] - r * s, c[0] + r * s, c[1] + r * s], fill=(*col, 255))

    def rect(self, x0, y0, x1, y1, col, r=0):
        s = self.S
        self.d.rounded_rectangle([x0 * s, y0 * s, x1 * s, y1 * s], r * s, fill=(*col, 255))

    def poly(self, pts, col):
        self.d.polygon([self.p(q) for q in pts], fill=(*col, 255))

    def arc_dash(self, pts, w, col, dash=3):
        for i in range(0, len(pts) - 1):
            if i % (dash * 2) < dash:
                self.line([pts[i], pts[i + 1]], w, col)

    def man(self, hip, lean=0.0, arm1=(40, -10), arm2=(-40, 20), leg1=(26, 62), leg2=(-30, 58), knee1=None, knee2=None, scale=1.0, col=INKC):
        """Prog-ish: a big round body, small head, long hair at the back."""
        k = scale
        hx, hy = hip
        top = (hx + lean * k, hy - 86 * k)
        sh = (hx + lean * 0.8 * k, hy - 66 * k)
        self.line([leg0 for leg0 in ([hip, (hx + knee1[0] * k, hy + knee1[1] * k), (hx + leg1[0] * k, hy + leg1[1] * k)] if knee1 else [hip, (hx + leg1[0] * k, hy + leg1[1] * k)])], 24 * k, col)
        self.line([leg0 for leg0 in ([hip, (hx + knee2[0] * k, hy + knee2[1] * k), (hx + leg2[0] * k, hy + leg2[1] * k)] if knee2 else [hip, (hx + leg2[0] * k, hy + leg2[1] * k)])], 24 * k, col)
        self.line([hip, sh], 52 * k, col)
        self.line([sh, (sh[0] + arm1[0] * k, sh[1] + arm1[1] * k)], 20 * k, col)
        self.line([sh, (sh[0] + arm2[0] * k, sh[1] + arm2[1] * k)], 20 * k, col)
        self.dot((top[0], top[1] - 14 * k), 21 * k, col)

    def ban(self, c, r, w=17):
        s = self.S
        cc = self.p(c)
        self.d.ellipse([cc[0] - r * s, cc[1] - r * s, cc[0] + r * s, cc[1] + r * s], outline=(*REDC, 255), width=int(w * s))
        a = math.radians(45)
        self.line([(c[0] - r * 0.93 * math.cos(a), c[1] - r * 0.93 * math.sin(a)), (c[0] + r * 0.93 * math.cos(a), c[1] + r * 0.93 * math.sin(a))], w, REDC)

    def finish(self, head, foot, no, seed):
        s = self.S
        W, H = PW * s, PH * s
        d = self.d
        d.rectangle([0, 0, W, int(H * 0.2)], fill=(*REDC, 255))
        lines = head.split("\n")
        hh = H * 0.15 / len(lines)
        for i, t in enumerate(lines):
            d.text((W / 2, H * 0.105 + (i - (len(lines) - 1) / 2) * hh), t, font=fit(t, W * 0.9, hh * 0.86), fill=(*CREAMC, 255), anchor="mm")
        d.rectangle([0, int(H * 0.8), W, H], fill=(*INKC, 255))
        fl = foot.split("\n")
        fh = H * 0.105 / len(fl)
        for i, t in enumerate(fl):
            d.text((W / 2, H * 0.862 + (i - (len(fl) - 1) / 2) * fh), t, font=fit(t, W * 0.88, fh * 0.8), fill=(*CREAMC, 255), anchor="mm")
        d.text((W * 0.05, H * 0.965), "FOINT SAFETY", font=fit("FOINT SAFETY", W * 0.4, H * 0.03), fill=(*MUSTC, 255), anchor="lm")
        d.text((W * 0.95, H * 0.965), "RULE " + no, font=fit("RULE 000", W * 0.3, H * 0.03), fill=(*MUSTC, 255), anchor="rm")
        d.rectangle([int(3 * s), int(3 * s), W - int(3 * s), H - int(3 * s)], outline=(*INKC, 255), width=int(5 * s))
        im = self.im.resize((PW, PH), Image.LANCZOS)
        # paper: a fold, stains, sun fade
        a = np.asarray(im).astype(np.float32)
        r = np.random.default_rng(seed)
        n = np.asarray(Image.fromarray((r.random((9, 7)) * 255).astype(np.uint8)).resize((PW, PH), Image.BICUBIC), np.float32) / 255.0
        a[..., :3] *= (0.9 + 0.16 * n)[..., None]
        for x in (PW * 0.5,):
            g = np.exp(-((np.arange(PW) - x) / 2.2) ** 2)
            a[..., :3] *= (1 - 0.16 * g)[None, :, None]
        g = np.exp(-((np.arange(PH) - PH * 0.5) / 2.2) ** 2)
        a[..., :3] *= (1 - 0.14 * g)[:, None, None]
        return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def posters():
    out = {}
    # jump
    f = Fig()
    f.rect(0, 440, 190, 520, TEALC)
    f.rect(290, 440, 480, 520, TEALC)
    arc = [(110 + 260 * t, 400 - 130 * math.sin(math.pi * t)) for t in np.linspace(0, 1, 26)]
    f.arc_dash(arc, 8, MUSTC)
    f.man((240, 300), 14, (58, -46), (-52, -30), (46, 40), (-58, 46), (40, 8), (-20, 34))
    f.ban((240, 318), 166)
    out["jump"] = f.finish("DO NOT JUMP", "JUMPING IS UNPAID.", "1", 1)
    # double jump
    f = Fig()
    f.rect(0, 452, 170, 520, TEALC)
    f.rect(300, 330, 480, 520, TEALC)
    a1 = [(80 + 110 * t, 420 - 90 * math.sin(math.pi * 0.6 * t)) for t in np.linspace(0, 1, 16)]
    a2 = [(190 + 170 * t, 336 - 150 * math.sin(math.pi * 0.9 * t)) for t in np.linspace(0, 1, 22)]
    f.arc_dash(a1 + a2, 8, MUSTC)
    f.man((150, 392), 8, (40, -40), (-40, -10), (30, 36), (-34, 40), scale=0.62, col=(150, 140, 124))
    f.man((268, 262), 20, (60, -30), (-40, -54), (54, 18), (-30, 54), (40, -10), (-30, 26))
    f.ban((240, 318), 166)
    out["jump2"] = f.finish("DO NOT\nJUMP AGAIN", "YOU WERE TOLD.", "2", 2)
    # strike
    f = Fig()
    f.rect(296, 250, 420, 470, TEALC, 26)
    f.rect(330, 280, 388, 318, (110, 230, 120), 6)
    f.line([(318, 470), (312, 516)], 18, INKC)
    f.line([(398, 470), (404, 516)], 18, INKC)
    f.man((150, 420), 22, (126, -18), (-36, 40), (38, 92), (-52, 92))
    f.poly([(268, 330), (292, 306), (290, 338), (318, 344), (292, 360), (300, 392), (272, 366), (246, 384), (258, 352), (236, 336)], MUSTC)
    f.ban((240, 318), 166)
    out["strike"] = f.finish("DO NOT STRIKE\nTHE STAFF", "STRIKES ARE ILLEGAL.", "14", 3)
    # strangers / hack
    f = Fig()
    f.rect(238, 170, 440, 520, TEALC, 10)
    f.rect(262, 196, 416, 520, (34, 60, 66), 8)
    f.rect(150, 300, 214, 384, INKC, 8)
    f.rect(160, 310, 204, 344, (110, 230, 120), 4)
    f.man((110, 420), 6, (66, -10), (-40, 46), (28, 94), (-30, 94))
    f.ban((240, 330), 166)
    out["hack"] = f.finish("DO NOT LET\nSTRANGERS IN", "ESPECIALLY YOURSELF.", "7", 4)
    # shoot
    f = Fig()
    f.man((150, 420), -6, (120, -14), (-34, 50), (34, 94), (-44, 94))
    f.rect(252, 322, 300, 342, INKC, 4)
    f.rect(258, 336, 274, 364, INKC, 4)
    for k in range(4):
        f.line([(318 + k * 34, 332), (334 + k * 34, 332)], 9, MUSTC)
    f.dot((440, 332), 26, REDC)
    f.dot((440, 332), 16, CREAMC)
    f.dot((440, 332), 8, REDC)
    f.ban((240, 330), 166)
    out["shoot"] = f.finish("NO SHOOTING\nON THE CLOCK", "LUNCH IS 12:00 TO 12:04.", "22", 5)
    # strafe
    f = Fig()
    f.man((240, 410), 0, (46, 20), (-46, 20), (34, 96), (-34, 96))
    for s in (-1, 1):
        f.poly([(240 + s * 96, 300), (240 + s * 96, 372), (240 + s * 160, 336)], MUSTC)
    f.ban((240, 330), 166)
    out["strafe"] = f.finish("DO NOT DODGE", "DODGING WORK IS THEFT.", "31", 6)
    # belt
    f = Fig()
    f.rect(30, 440, 450, 496, INKC, 28)
    for k in range(6):
        f.poly([(60 + k * 66, 452), (86 + k * 66, 468), (60 + k * 66, 484)], MUSTC)
    f.rect(320, 356, 420, 440, (196, 150, 90), 6)
    f.man((180, 350), 10, (52, -8), (-44, 28), (24, 84), (-28, 84))
    f.ban((240, 330), 166)
    out["belt"] = f.finish("THE BELT IS\nFOR PARCELS", "YOU ARE NOT A PARCEL.", "40", 7)
    # against (its old name: it is the sprint poster)
    f = Fig()
    f.rect(30, 440, 450, 496, INKC, 28)
    for k in range(6):
        f.poly([(60 + k * 66, 452), (86 + k * 66, 468), (60 + k * 66, 484)], REDC)
    f.man((200, 352), 26, (56, -20), (-50, 30), (44, 78), (-48, 80), (44, 34), (-20, 46))
    for k in range(3):
        f.line([(90, 250 + 34 * k), (130, 250 + 34 * k)], 9, MUSTC)
    f.ban((240, 330), 166)
    out["against"] = f.finish("DO NOT RUN\nON THE BELT", "THE BELT IS FAST ENOUGH.", "41", 8)
    return out


def posters2():
    """The second stretch's: Sorting, the Machine Hall, Freight."""
    out = {}
    # look up
    f = Fig()
    f.poly([(332, 150), (420, 150), (448, 206), (304, 206)], TEALC)
    f.rect(318, 206, 434, 244, TEALC, 16)
    f.dot((376, 226), 15, REDC)
    for k in range(3):
        f.line([(330 - 34 * k, 264 + 34 * k), (312 - 34 * k, 282 + 34 * k)], 9, MUSTC)
    f.man((150, 410), -16, (62, -66), (-40, 34), (36, 94), (-40, 94))
    f.ban((240, 330), 166)
    out["lookup"] = f.finish("DO NOT\nLOOK UP", "MANAGEMENT IS UP.", "9", 11)
    # hammer fist
    f = Fig()
    f.rect(30, 470, 450, 506, TEALC, 6)
    for s in (-1, 1):
        for k in range(3):
            f.line([(240 + s * (70 + 34 * k), 452 - 4 * k), (240 + s * (92 + 34 * k), 430 - 14 * k)], 9, MUSTC)
    f.man((240, 330), 0, (24, 92), (-24, 92), (46, 60), (-46, 60))
    f.poly([(206, 430), (274, 430), (262, 470), (218, 470)], INKC)
    f.ban((240, 330), 166)
    out["pound"] = f.finish("DO NOT POUND\nTHE FLOOR", "IT IS LEASED.", "17", 12)
    # long leap
    f = Fig()
    f.rect(0, 440, 110, 520, TEALC)
    f.rect(390, 440, 480, 520, TEALC)
    f.arc_dash([(90 + 310 * t, 400 - 70 * math.sin(math.pi * t)) for t in np.linspace(0, 1, 34)], 8, MUSTC)
    f.man((240, 300), 62, (70, -20), (40, -62), (-56, 40), (-70, 4), (-40, 10), (-50, -10))
    f.ban((240, 318), 166)
    out["leap"] = f.finish("DO NOT LEAP", "THE GAP IS PRIVATE PROPERTY.", "52", 13)
    # flips
    f = Fig()
    for k in range(5):
        f.line([(400 - 46 * k, 350), (422 - 46 * k, 350)], 9, REDC)
    f.man((150, 260), 150, (46, -30), (-40, 20), (36, 46), (-30, 60))
    f.arc_dash([(150 + 96 * math.cos(a), 290 + 96 * math.sin(a)) for a in np.linspace(math.pi * 0.2, math.pi * 1.7, 30)], 8, MUSTC)
    f.man((240, 420), 0, (30, 40), (-30, 40), (26, 88), (-26, 88), scale=0.62, col=(150, 140, 124))
    f.ban((240, 330), 166)
    out["flip"] = f.finish("DO NOT\nFLIP ABOUT", "ONE WAY UP ONLY.", "63", 14)
    # volt drums
    f = Fig()
    f.rect(296, 276, 420, 470, MUSTC, 18)
    f.rect(288, 300, 428, 324, INKC, 8)
    f.rect(288, 420, 428, 444, INKC, 8)
    f.poly([(366, 334), (336, 382), (356, 382), (344, 414), (384, 364), (362, 364), (376, 334)], INKC)
    f.man((130, 420), -6, (112, -14), (-34, 50), (34, 94), (-44, 94))
    f.rect(230, 322, 276, 342, INKC, 4)
    for s in range(6):
        a = s * math.pi / 3
        f.line([(358 + 92 * math.cos(a), 372 + 112 * math.sin(a)), (358 + 118 * math.cos(a), 372 + 142 * math.sin(a))], 9, REDC)
    f.ban((240, 340), 166)
    out["volt"] = f.finish("DO NOT SHOOT\nTHE BATTERIES", "THEY SHOOT BACK.", "64", 15)
    return out


def advert(lines, w, h, bg, fg, sub=None, seed=3):
    """An advert screen: flat, three-colour, in FOINT's low print colours."""
    S = 2
    W, H = w * S, h * S
    im = Image.new("RGBA", (W, H), (*bg, 255))
    d = ImageDraw.Draw(im)
    cx, cy = W * 0.5, H * 0.46
    for k in range(22):
        a0 = math.tau * k / 22
        a1 = math.tau * (k + 0.5) / 22
        d.polygon([(cx, cy), (cx + W * math.cos(a0), cy + W * math.sin(a0)), (cx + W * math.cos(a1), cy + W * math.sin(a1))], fill=(*[int(v * 0.82) for v in bg], 255))
    n = len(lines)
    for i, t in enumerate(lines):
        bh = H * 0.62 / n
        y = H * 0.14 + bh * (i + 0.5)
        ft = fit(t, W * 0.9, bh * 0.84)
        d.text((W / 2 + 4 * S, y + 4 * S), t, font=ft, fill=(20, 10, 16, 255), anchor="mm")
        d.text((W / 2, y), t, font=ft, fill=(*fg, 255), anchor="mm")
    if sub:
        d.rectangle([0, int(H * 0.84), W, H], fill=(20, 12, 20, 255))
        d.text((W / 2, H * 0.92), sub, font=fit(sub, W * 0.92, H * 0.09), fill=(214, 204, 186, 255), anchor="mm")
    a = np.asarray(im.resize((w, h), Image.LANCZOS)).astype(np.float32)
    a[::3, :, :3] *= 0.82
    return Image.fromarray(a.astype(np.uint8))


def main():
    A = Atlas(2048)
    word, rd = brand_crops()
    A.put("foint_word", word.convert("RGBA").resize((448, 178), Image.LANCZOS))
    A.put("roundel", rd.resize((256, 256), Image.LANCZOS))
    for n in "1234":
        A.put("num" + n, stencil(n, 220, 300, CREAMC, k=0.26, seed=ord(n), bridge=False))
    A.put("dispatch", stencil("DISPATCH", 900, 190, CREAMC, k=0.24, seed=3))
    A.put("parcel", stencil("PARCEL LINE", 900, 170, CREAMC, k=0.24, seed=4))
    A.put("sorting", stencil("SORTING", 700, 180, CREAMC, k=0.24, seed=5))
    A.put("same_minute", board("SAME-MINUTE DELIVERY", 960, 126, REDC, CREAMC, (40, 34, 36)))
    A.put("to_parcel", board("PARCEL LINE", 620, 120, (14, 40, 48), CYANC, (30, 32, 36)))
    A.put("to_sorting", board("SORTING", 480, 120, (14, 40, 48), CYANC, (30, 32, 36)))
    A.put("to_dispatch", board("DISPATCH", 480, 120, (14, 40, 48), CYANC, (30, 32, 36)))
    A.put("complaints", board("COMPLAINTS", 480, 110, CREAMC, REDC, (60, 50, 44)))
    A.put("serving", board("NOW SERVING 4,112,906", 620, 90, INKC, (214, 136, 72), (60, 50, 44)))
    for i, t in enumerate(["SECURITY 1", "SECURITY 2", "SECURITY 3", "SECURITY 4"]):
        A.put("sec%d" % (i + 1), board(t, 340, 84, INKC, (206, 150, 84), (70, 62, 56)))
    A.put("keep_clear", stencil("KEEP CLEAR", 520, 90, MUSTC, k=0.28, seed=11))
    A.put("launch", stencil("LAUNCH TUBE", 520, 90, CREAMC, k=0.28, seed=12))
    A.put("arrow", chevron(128, 128, CYANC))
    A.put("arrow_w", chevron(128, 128, CREAMC))
    A.put("arrow_y", chevron(128, 128, MUSTC))
    A.put("lab1", label(("FRAGILE*", "*probably"), 220, 150, 1))
    A.put("lab2", label(("THIS WAY UP?", "ask"), 220, 150, 2))
    A.put("lab3", label(("LIVE GOODS", "for now"), 220, 150, 3))
    A.put("lab4", label(("DO NOT OPEN", "you paid"), 220, 150, 4))
    A.put("unit", stencil("FOINT", 260, 90, CREAMC, k=0.26, seed=21))
    A.put("hazard_tri", _tri())
    A.put("line", _line())
    A.put("skid", _skid())
    A.put("stain", _stain(192, 5))
    A.put("stain2", _stain(192, 8))
    A.save(OUT + "/decals.png")
    P = Atlas(2048)
    for k, im in posters().items():
        P.put("p_" + k, im)
    P.put("ad1", advert(["SAME-", "MINUTE", "DELIVERY"], 640, 420, (112, 22, 28), (222, 208, 184), "IT IS ALREADY ON YOUR ROOF."))
    P.put("ad2", advert(["YOU", "ORDERED", "IT"], 640, 420, (42, 33, 62), (206, 178, 120), "FOINT. BECAUSE SOMEONE HAS TO OWN EVERYTHING."))
    P.put("ad3", advert(["RETURNS", "ARE", "ILLEGAL"], 640, 420, (26, 54, 62), (216, 208, 190), "WE VALUE EVERY CUSTOMER. TERMS APPLY."))
    P.save(OUT + "/posters.png")
    A2, P2 = second()
    json.dump({"decals": A.at, "posters": P.at, "decals2": A2.at, "posters2": P2.at}, open(OUT + "/atlas.json", "w"), indent=1)
    print("decals", len(A.at), "posters", len(P.at), "second", len(A2.at), len(P2.at))
    third()


def second():
    """The second stretch's own two sheets (the first's are baked into finished rooms: nothing in them may move)."""
    A = Atlas(2048)
    real = A.put
    todo = []
    A.put = lambda name, im: todo.append((name, im))
    for n in "345":
        A.put("num" + n, stencil(n, 220, 300, CREAMC, k=0.26, seed=ord(n), bridge=False))
    A.put("machine", stencil("MACHINE HALL", 900, 160, CREAMC, k=0.24, seed=31))
    A.put("freight", stencil("FREIGHT", 700, 180, CREAMC, k=0.24, seed=32))
    for i, n in enumerate(("B1", "B2", "B3", "B4")):
        A.put(n, stencil(n, 360, 260, CREAMC, k=0.24, seed=41 + i, bridge=False))
    A.put("to_machine", board("MACHINE HALL", 620, 120, (14, 40, 48), CYANC, (30, 32, 36)))
    A.put("to_freight", board("FREIGHT", 480, 120, (14, 40, 48), CYANC, (30, 32, 36)))
    A.put("to_carriage", board("CARRIAGE  DOWN", 700, 120, (14, 40, 48), CYANC, (30, 32, 36)))
    A.put("to_scrap", board("SCRAP CRANES", 620, 120, (48, 24, 14), (222, 148, 86), (30, 32, 36)))
    A.put("gold", board("GOLD CUSTOMERS", 620, 110, (46, 36, 20), (214, 178, 108), (34, 30, 26)))
    A.put("standard", board("CUSTOMERS", 480, 110, CREAMC, TEALC, (60, 50, 44)))
    A.put("late", board("LATE PAYERS", 480, 110, (44, 26, 18), (210, 140, 84), (34, 30, 28)))
    A.put("lost", board("LOST PROPERTY", 620, 110, (36, 8, 10), (226, 96, 74), (28, 22, 24)))
    A.put("quality", board("QUALITY ASSURANCE", 700, 110, CREAMC, REDC, (60, 50, 44)))
    A.put("accuracy", board("TODAY'S ACCURACY  4%", 620, 90, INKC, (150, 214, 226), (46, 50, 56)))
    A.put("dock_office", board("DOCK OFFICE", 480, 110, CREAMC, REDC, (60, 50, 44)))
    A.put("days", board("0 DAYS SINCE LAST DELAY", 700, 90, INKC, (214, 136, 72), (60, 50, 44)))
    A.put("returns", board("B1  RETURNS", 480, 110, INKC, (214, 190, 150), (70, 62, 56)))
    A.put("complaints2", board("B2  COMPLAINTS", 520, 110, INKC, (214, 190, 150), (70, 62, 56)))
    A.put("hr", board("B3  HUMAN RESOURCES", 640, 110, INKC, (214, 190, 150), (70, 62, 56)))
    for i, t in enumerate(["SECURITY 5", "SECURITY 6", "SECURITY 7", "SECURITY 8", "DOCK 1", "DOCK 2", "DOCK 3", "DOCK 4", "DOCK 5", "DOCK 6"]):
        A.put("s%d" % (i + 1), board(t, 340, 84, INKC, (206, 150, 84), (70, 62, 56)))
    A.put("press_line", stencil("PRESS LINE", 620, 120, CREAMC, k=0.28, seed=35))
    A.put("caution", stencil("MIND YOUR HEAD", 620, 90, MUSTC, k=0.28, seed=36))
    A.put("volt", stencil("VOLT", 260, 100, INKC, k=0.22, seed=37))
    A.put("bolt", _volt())
    A.put("max_load", stencil("MAX LOAD 400 STAFF", 700, 90, CREAMC, k=0.28, seed=38))
    A.put("keep_clear", stencil("KEEP CLEAR", 520, 90, MUSTC, k=0.28, seed=11))
    A.put("foint_big", stencil("FOINT", 620, 220, CREAMC, k=0.2, seed=39))
    A.put("lane", chevron(128, 128, MUSTC))
    for name, im in sorted(todo, key=lambda q: -q[1].size[1]):      # tallest first: they pack tighter
        real(name, im)
    A.save(OUT + "/decals2.png")
    P = Atlas(2048)
    for k, im in posters2().items():
        P.put("p_" + k, im)
    P.put("ad4", advert(["GOLD", "IS A", "FEELING"], 640, 420, (78, 58, 28), (222, 208, 176), "FROM 900 A MONTH."))
    P.put("ad5", advert(["YOU ARE", "BEING", "SORTED"], 640, 420, (28, 50, 58), (210, 220, 222), "PLEASE HOLD STILL."))
    P.put("ad6", advert(["WE PRESS", "SO YOU", "DON'T"], 640, 420, (32, 40, 66), (212, 188, 138), "FOINT. PUT YOUR WEIGHT BEHIND IT."))
    P.put("ad7", advert(["LOST", "IS A", "PLACE"], 640, 420, (86, 18, 22), (220, 204, 180), "FOINT LOST PROPERTY. FINDERS PAY."))
    P.put("ad8", advert(["IT CAME", "BY SEA", "PROBABLY"], 640, 420, (24, 44, 60), (214, 206, 188), "FOINT FREIGHT."))
    P.save(OUT + "/posters2.png")
    return A, P


def third():
    """The third stretch's own two sheets: python tools/fwh/decals.py third (only these are painted again)."""
    A = Atlas(2048)
    real = A.put
    todo = []
    A.put = lambda name, im: todo.append((name, im))
    PALE, DEEP = (208, 222, 226), (12, 34, 44)
    for n in "6789":
        A.put("num" + n, stencil(n, 220, 300, PALE, k=0.26, seed=60 + ord(n), bridge=False))
    A.put("num10", stencil("10", 340, 300, PALE, k=0.26, seed=70, bridge=False))
    for i, (k, t, w) in enumerate((("scrap", "SCRAP CRANES", 900), ("reclaim", "RECLAMATION", 900), ("vault", "CONTAINMENT", 900), ("outbound", "OUTBOUND", 700), ("yard", "EXPORT", 560))):
        A.put(k, stencil(t, w, 160, PALE, k=0.24, seed=80 + i))
    for (k, t, w) in (("to_reclaim", "RECLAMATION", 620), ("to_contain", "CONTAINMENT", 620), ("to_outbound", "OUTBOUND", 520), ("to_yard", "THE YARD", 480)):
        A.put(k, board(t, w, 120, DEEP, CYANC, (30, 32, 36)))
    A.put("inspect", board("INSPECTION", 480, 110, (196, 206, 208), DEEP, (60, 66, 72)))
    A.put("all_final", board("ALL DECISIONS ARE FINAL", 700, 90, INKC, (150, 214, 226), (46, 50, 56)))
    A.put("custody", board("CUSTODY", 420, 110, (196, 206, 208), DEEP, (60, 66, 72)))
    A.put("shh", board("QUIET PLEASE", 480, 90, INKC, (150, 214, 226), (46, 50, 56)))
    A.put("batch", stencil("BATCH 07", 520, 140, PALE, k=0.16, seed=90))
    A.put("jaws", stencil("KEEP OUT OF JAWS", 620, 90, PALE, k=0.28, seed=91))
    A.put("max", stencil("MAX 9 T", 360, 90, PALE, k=0.28, seed=92))
    A.put("no_up", stencil("STAFF GO DOWN ONLY", 700, 90, PALE, k=0.28, seed=93))
    A.put("compact", stencil("WE MAKE ROOM", 620, 110, PALE, k=0.24, seed=94))
    A.put("foint", stencil("FOINT", 620, 220, PALE, k=0.2, seed=95))
    for i in range(6):
        A.put("s%d" % (i + 1), board("SECURITY %d" % (9 + i), 340, 84, INKC, (150, 214, 226), (46, 50, 56)))
    for name, im in sorted(todo, key=lambda q: -q[1].size[1]):
        real(name, im)
    A.save(OUT + "/decals3.png")
    P = Atlas(2048)
    P.put("ad9", advert(["EVERYTHING", "COMES", "BACK"], 640, 420, (18, 52, 64), (214, 224, 226), "FOINT RECLAMATION. SO DO YOU."))
    P.put("ad10", advert(["WHAT WE", "KEEP", "KEEPS US"], 640, 420, (14, 38, 52), (196, 214, 220), "FOINT CONTAINMENT."))
    P.put("ad11", advert(["UP IS", "A", "PRIVILEGE"], 640, 420, (52, 74, 42), (222, 226, 208), "APPLY WITHIN. WAIT BELOW."))
    P.put("ad12", advert(["BREAK IT", "BUY IT", "AGAIN"], 640, 420, (18, 44, 60), (214, 206, 188), "FOINT SCRAP. ONE CAREFUL OWNER."))
    P.save(OUT + "/posters3.png")
    at = json.load(open(OUT + "/atlas.json"))
    at["decals3"], at["posters3"] = A.at, P.at
    json.dump(at, open(OUT + "/atlas.json", "w"), indent=1)
    print("third", len(A.at), len(P.at))


def _volt():
    S = 3
    im = Image.new("RGBA", (160 * S, 200 * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(100 * S, 4 * S), (20 * S, 112 * S), (74 * S, 112 * S), (52 * S, 196 * S), (140 * S, 78 * S), (86 * S, 78 * S), (124 * S, 4 * S)], fill=(*INKC, 255))
    return im.resize((160, 200), Image.LANCZOS)


def _tri():
    S = 3
    im = Image.new("RGBA", (200 * S, 180 * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(100 * S, 4 * S), (196 * S, 174 * S), (4 * S, 174 * S)], fill=(*INKC, 255))
    d.polygon([(100 * S, 26 * S), (176 * S, 162 * S), (24 * S, 162 * S)], fill=(*MUSTC, 255))
    d.polygon([(90 * S, 66 * S), (110 * S, 66 * S), (105 * S, 120 * S), (95 * S, 120 * S)], fill=(*INKC, 255))
    d.ellipse([90 * S, 128 * S, 110 * S, 148 * S], fill=(*INKC, 255))
    return im.resize((200, 180), Image.LANCZOS)


def _line():
    # the painted route line, a tile 128 wide (across) by 512 long: cyan paint with a dark border, chevrons, worn
    S = 2
    w, h = 128 * S, 512 * S
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([int(w * 0.1), 0, int(w * 0.9), h], fill=(18, 40, 48, 255))
    d.rectangle([int(w * 0.17), 0, int(w * 0.83), h], fill=(70, 172, 198, 255))
    for k in range(2):
        y = h * (0.25 + 0.5 * k)
        t = h * 0.06
        d.polygon([(w * 0.24, y + h * 0.07), (w * 0.5, y - h * 0.03), (w * 0.76, y + h * 0.07), (w * 0.76, y + h * 0.07 + t), (w * 0.5, y - h * 0.03 + t), (w * 0.24, y + h * 0.07 + t)], fill=(16, 44, 54, 255))
    im = im.resize((128, 512), Image.LANCZOS)
    return worn(im, 0.24, 31)


def _stain(n, seed):
    r = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:n, 0:n] / n - 0.5
    a = np.zeros((n, n), np.float32)
    for _ in range(9):
        cx, cy, rr = r.uniform(-0.2, 0.2), r.uniform(-0.2, 0.2), r.uniform(0.06, 0.2)
        a = np.maximum(a, np.clip(1 - np.hypot(xx - cx, yy - cy) / rr, 0, 1))
    a = np.clip(a * 1.6, 0, 1) * 0.55
    return Image.fromarray(np.dstack([np.full((n, n), 14), np.full((n, n), 12), np.full((n, n), 12), a * 255]).astype(np.uint8))


def _skid():
    w, h = 64, 512
    r = np.random.default_rng(4)
    xx = np.linspace(-1, 1, w)[None, :]
    yy = np.linspace(0, 1, h)[:, None]
    a = np.clip(1 - np.abs(xx) / 0.75, 0, 1) * np.sin(np.pi * yy) * (0.6 + 0.4 * r.random((h, 1)))
    return Image.fromarray(np.dstack([np.full((h, w), 12), np.full((h, w), 12), np.full((h, w), 13), a * 150]).astype(np.uint8))


if __name__ == "__main__":
    third() if sys.argv[1:] == ["third"] else main()
