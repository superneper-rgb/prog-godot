"""THE DOZING HILLS' dialogue skin (ui/skins/dozing_skin.gd): the Tenders' own quilted talk panel and its little moon -> assets/ui/skins/dozing/*.png

The level's talk does not come out of a foint-tech terminal: nobody owns the valley. Its box is something the Tenders would have sewn: a cream quilt with a peach
cord round it, on a lilac band with a scalloped edge and a running stitch, and a round peach patch with a sleeping moon sewn over one corner. No rust, no rivets,
no phosphor green, no company name. Everything is painted here from distance fields (soft edges, no outlines), at twice the size it is shown at.
  panel.png   the box (ui/skins/dozing_skin.gd shows it 900 px wide; PANEL below is where its parts are, in this picture's pixels)
  moon.png    the continue mark: the little moon that bobs once a line has been said

Run:  python -I tools/dozing_ui/build.py [preview.png]      then  node tools/import.mjs
(with a path, it also writes a mock-up of the box with a line of text on it there: for looking at, never into the project)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(PROJECT, "assets", "ui", "skins", "dozing")

W, H = 1800, 440                    # the picture: shown at half this
BAND = (40, 60, 1760, 396)          # the lilac band's rectangle (the scallops stand out of it)
BAND_R = 62.0
QUILT_IN = 30.0                     # the cream quilt sits this far inside the band
SCALLOP_R = 15.0
PATCH = (1640.0, 62.0, 44.0)        # the moon patch: centre, radius


def hexc(s):
    s = s.lstrip("#")
    return np.array([int(s[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


LILAC_HI = hexc("d6c6f6")
LILAC_LO = hexc("b39ce2")
LILAC_EDGE = hexc("8a72c8")
CREAM_HI = hexc("fff9ea")
CREAM_LO = hexc("ffeed6")
QUILT_LINE = hexc("e8cfae")
PEACH = hexc("f9c0a4")
PEACH_LO = hexc("e39c80")
PEACH_PATCH = hexc("ffd8c0")
THREAD = hexc("fffaee")
THREAD_LILAC = hexc("b7a2e8")
GOLD = hexc("f7cd62")
GOLD_LO = hexc("d79e3c")
SHADOW = hexc("3a205c")


def sd_round_rect(X, Y, x0, y0, x1, y1, r):
    """signed distance to a rounded rectangle (negative inside)"""
    cx, cy, hx, hy = (x0 + x1) * 0.5, (y0 + y1) * 0.5, (x1 - x0) * 0.5, (y1 - y0) * 0.5
    qx = np.abs(X - cx) - (hx - r)
    qy = np.abs(Y - cy) - (hy - r)
    return np.hypot(np.maximum(qx, 0.0), np.maximum(qy, 0.0)) + np.minimum(np.maximum(qx, qy), 0.0) - r


def cover(d, soft=1.0):
    """how much of a pixel a shape covers, from its signed distance"""
    return np.clip(0.5 - d / soft, 0.0, 1.0)


def round_rect_path(x0, y0, x1, y1, r, step):
    """points round a rounded rectangle, evenly spaced close to `step`, each with the direction it runs in: [(x, y, tx, ty)]"""
    segs = []      # (kind, ...) clockwise from the top edge's left end
    segs.append(("line", x0 + r, y0, x1 - r, y0))
    segs.append(("arc", x1 - r, y0 + r, -np.pi / 2, 0.0))
    segs.append(("line", x1, y0 + r, x1, y1 - r))
    segs.append(("arc", x1 - r, y1 - r, 0.0, np.pi / 2))
    segs.append(("line", x1 - r, y1, x0 + r, y1))
    segs.append(("arc", x0 + r, y1 - r, np.pi / 2, np.pi))
    segs.append(("line", x0, y1 - r, x0, y0 + r))
    segs.append(("arc", x0 + r, y0 + r, np.pi, np.pi * 1.5))
    lens = [np.hypot(s[3] - s[1], s[4] - s[2]) if s[0] == "line" else r * (s[4] - s[3]) for s in segs]
    total = sum(lens)
    n = max(4, int(round(total / step)))
    out = []
    for i in range(n):
        d = total * i / n
        for s, L in zip(segs, lens):
            if d <= L or s is segs[-1]:
                u = d / max(L, 1e-9)
                if s[0] == "line":
                    tx, ty = (s[3] - s[1]) / L, (s[4] - s[2]) / L
                    out.append((s[1] + (s[3] - s[1]) * u, s[2] + (s[4] - s[2]) * u, tx, ty))
                else:
                    a = s[3] + (s[4] - s[3]) * u
                    out.append((s[1] + np.cos(a) * r, s[2] + np.sin(a) * r, -np.sin(a), np.cos(a)))
                break
            d -= L
    return out


def sd_capsules(X, Y, pts, half_len, half_w):
    """signed distance to a row of stitches: a short capsule at each point, lying along its direction"""
    d = np.full(X.shape, 1e9)
    m = int(half_len + half_w + 4)
    for (x, y, tx, ty) in pts:
        xa, xb = max(0, int(x) - m), min(X.shape[1], int(x) + m + 1)
        ya, yb = max(0, int(y) - m), min(X.shape[0], int(y) + m + 1)
        if xa >= xb or ya >= yb:
            continue
        px = X[ya:yb, xa:xb] - x
        py = Y[ya:yb, xa:xb] - y
        along = np.clip(px * tx + py * ty, -half_len, half_len)
        dd = np.hypot(px - along * tx, py - along * ty) - half_w
        d[ya:yb, xa:xb] = np.minimum(d[ya:yb, xa:xb], dd)
    return d


def sd_circles(X, Y, pts, r):
    d = np.full(X.shape, 1e9)
    m = int(r + 4)
    for p in pts:
        x, y = p[0], p[1]
        xa, xb = max(0, int(x) - m), min(X.shape[1], int(x) + m + 1)
        ya, yb = max(0, int(y) - m), min(X.shape[0], int(y) + m + 1)
        if xa >= xb or ya >= yb:
            continue
        dd = np.hypot(X[ya:yb, xa:xb] - x, Y[ya:yb, xa:xb] - y) - r
        d[ya:yb, xa:xb] = np.minimum(d[ya:yb, xa:xb], dd)
    return d


def blur(a, sigma):
    """a float array blurred by a gaussian (two passes of one row of weights; the edges repeat)"""
    n = max(1, int(sigma * 3.0 + 0.5))
    k = np.exp(-0.5 * (np.arange(-n, n + 1) / sigma) ** 2)
    k /= k.sum()
    out = a.astype(np.float64)
    for axis in (0, 1):
        pad = [(0, 0), (0, 0)]
        pad[axis] = (n, n)
        src = np.pad(out, pad, mode="edge")
        acc = np.zeros_like(out)
        for i, wgt in enumerate(k):
            sl = [slice(None), slice(None)]
            sl[axis] = slice(i, i + out.shape[axis])
            acc += src[tuple(sl)] * wgt
        out = acc
    return out


def over(dst, rgb, a):
    """paint a colour (or a picture of colours) over dst with coverage a; dst is (h, w, 4) straight alpha"""
    a = np.clip(a, 0.0, 1.0)
    rgb = np.broadcast_to(rgb, dst[..., :3].shape)
    out_a = a + dst[..., 3] * (1.0 - a)
    keep = dst[..., 3] * (1.0 - a)
    safe = np.maximum(out_a, 1e-9)
    dst[..., :3] = (rgb * a[..., None] + dst[..., :3] * keep[..., None]) / safe[..., None]
    dst[..., 3] = out_a


def grain(shape, seed, sigma):
    r = np.random.default_rng(seed).standard_normal(shape)
    g = blur(r * 0.15 + 0.5, sigma) - 0.5
    return g / max(np.abs(g).max(), 1e-9)


def crescent(X, Y, cx, cy, r):
    """a crescent moon's signed distance (a disc with a smaller one bitten out of its upper right), opening to the right"""
    a = np.hypot(X - cx, Y - cy) - r
    b = np.hypot(X - (cx + r * 0.46), Y - (cy - r * 0.18)) - r * 0.86
    return np.maximum(a, -b)


def build_panel():
    Y, X = np.mgrid[0:H, 0:W].astype(np.float64)
    X += 0.5
    Y += 0.5
    img = np.zeros((H, W, 4))
    x0, y0, x1, y1 = BAND
    d_band = sd_round_rect(X, Y, x0, y0, x1, y1, BAND_R)
    scallops = round_rect_path(x0, y0, x1, y1, BAND_R, SCALLOP_R * 1.84)
    d_sil = np.minimum(d_band, sd_circles(X, Y, scallops, SCALLOP_R))      # the band with its scalloped edge
    pcx, pcy, pr = PATCH
    d_patch = np.hypot(X - pcx, Y - pcy) - pr
    d_all = np.minimum(d_sil, d_patch)

    # the shadow it throws on the valley: soft and violet, a little below
    sh = blur(cover(d_all), 13.0)
    sh = np.roll(sh, 9, axis=0)
    sh[:9] = 0.0
    over(img, SHADOW, sh * 0.42)

    # the lilac band: lighter at the top, a soft pillow across each scallop and along the band, a darker edge
    t = np.clip((Y - y0) / (y1 - y0), 0.0, 1.0)[..., None]
    band = LILAC_HI * (1.0 - t) + LILAC_LO * t
    edge = np.clip(1.0 + d_sil / 7.0, 0.0, 1.0)                        # 0 well inside .. 1 at the edge
    band = band * (1.0 - 0.16 * edge[..., None] ** 2) + LILAC_EDGE * 0.16 * edge[..., None] ** 2
    dip = np.exp(-((d_band + 1.0) / 3.2) ** 2)                         # the seam where the scallops are sewn on
    band = band * (1.0 - 0.2 * dip[..., None]) + LILAC_EDGE * 0.2 * dip[..., None]
    band = band * (1.0 + 0.02 * grain((H, W), 3, 1.2)[..., None])
    over(img, np.clip(band, 0.0, 1.0), cover(d_sil))

    # the running stitch along the band
    qx0, qy0, qx1, qy1 = x0 + QUILT_IN, y0 + QUILT_IN, x1 - QUILT_IN, y1 - QUILT_IN
    quilt_r = BAND_R - QUILT_IN + 4.0
    st = round_rect_path(x0 + 13.5, y0 + 13.5, x1 - 13.5, y1 - 13.5, BAND_R - 13.5, 25.0)
    d_st = sd_capsules(X, Y, st, 7.0, 2.3)
    over(img, LILAC_EDGE, cover(np.roll(d_st, 2, axis=0), 1.6) * 0.5)
    over(img, THREAD, cover(d_st, 1.2))

    # the quilt: cream, puffed in diamonds, darker in the seams and under the cord
    d_q = sd_round_rect(X, Y, qx0, qy0, qx1, qy1, quilt_r)
    t = np.clip((Y - qy0) / (qy1 - qy0), 0.0, 1.0)[..., None]
    quilt = CREAM_HI * (1.0 - t) + CREAM_LO * t
    u = X / 132.0 + Y / 66.0
    v = X / 132.0 - Y / 66.0
    du = np.abs((u % 1.0) - 0.5) * 2.0                                 # 0 in the middle of a diamond .. 1 on its seam
    dv = np.abs((v % 1.0) - 0.5) * 2.0
    seam = np.maximum(du, dv)
    puff = 1.0 - seam ** 3.0
    quilt = quilt * (0.972 + 0.028 * puff[..., None])
    line = np.clip((seam - 0.955) / 0.045, 0.0, 1.0) ** 1.5
    quilt = quilt * (1.0 - 0.3 * line[..., None]) + QUILT_LINE * 0.3 * line[..., None]
    under = np.exp(d_q / 14.0)                                         # (d_q is negative inside)
    quilt = quilt * (1.0 - 0.2 * under[..., None]) + PEACH_LO * 0.2 * under[..., None]
    quilt = quilt * (1.0 + 0.012 * grain((H, W), 7, 0.9)[..., None])
    over(img, np.clip(quilt, 0.0, 1.0), cover(d_q))

    # its own hem: a finer lilac stitch just inside
    hem = round_rect_path(qx0 + 15.0, qy0 + 15.0, qx1 - 15.0, qy1 - 15.0, quilt_r - 15.0, 21.0)
    over(img, THREAD_LILAC, cover(sd_capsules(X, Y, hem, 5.5, 1.5), 1.2) * 0.85)

    # the peach cord round the quilt: lit from the upper left
    ring = np.abs(d_q) - 3.6
    gy, gx = np.gradient(d_q)
    lit = np.clip(-(gx * 0.45 + gy * 0.9) * (d_q / 3.6), -1.0, 1.0)[..., None]      # a round cord: its outer side faces the light along the top, its inner side along the bottom
    cord = np.where(lit < 0.0, PEACH * (1.0 + lit * 0.14), PEACH + (1.0 - PEACH) * lit * 0.45)
    over(img, SHADOW, cover(np.abs(np.roll(d_q, 2, axis=0)) - 4.2, 2.5) * 0.16)
    over(img, np.clip(cord, 0.0, 1.0), cover(ring, 1.2))

    # the moon patch sewn over the corner
    over(img, SHADOW, blur(cover(np.roll(d_patch, 4, axis=0)), 5.0) * 0.3 * cover(d_sil))
    t = np.clip((Y - (pcy - pr)) / (2.0 * pr), 0.0, 1.0)[..., None]
    patch = PEACH_PATCH * (1.0 - 0.07 * t)
    pe = np.clip(1.0 + d_patch / 6.0, 0.0, 1.0)[..., None]
    patch = patch * (1.0 - 0.22 * pe ** 2) + PEACH_LO * 0.22 * pe ** 2
    over(img, np.clip(patch, 0.0, 1.0), cover(d_patch))
    ring_pts = []
    n = 16
    for i in range(n):
        a = 2.0 * np.pi * (i + 0.5) / n
        ring_pts.append((pcx + np.cos(a) * (pr - 8.5), pcy + np.sin(a) * (pr - 8.5), -np.sin(a), np.cos(a)))
    d_rs = sd_capsules(X, Y, ring_pts, 4.2, 1.6)
    over(img, PEACH_LO, cover(np.roll(d_rs, 1, axis=0), 1.4) * 0.5)
    over(img, THREAD, cover(d_rs, 1.2))
    d_m = crescent(X, Y, pcx - 4.0, pcy + 1.0, 20.0)
    over(img, GOLD_LO, cover(d_m - 1.6, 1.4) * 0.85)
    tm = np.clip((Y - (pcy - 20.0)) / 40.0, 0.0, 1.0)[..., None]
    over(img, GOLD * (1.0 - 0.1 * tm) + (1.0 - GOLD) * 0.25 * (1.0 - tm), cover(d_m, 1.2))
    for (sx, sy, sr) in ((pcx + 15.0, pcy - 13.0, 3.4), (pcx + 19.0, pcy + 9.0, 2.4)):      # two small stars
        d_s = (np.abs(X - sx) ** 0.62 + np.abs(Y - sy) ** 0.62) ** (1.0 / 0.62) - sr * 1.9
        over(img, GOLD_LO, cover(d_s - 1.0, 1.4) * 0.5)
        over(img, GOLD, cover(d_s, 1.2))
    return img


def build_moon():
    """the continue mark: a gold crescent with a soft darker edge"""
    n = 72
    Y, X = np.mgrid[0:n, 0:n].astype(np.float64)
    X += 0.5
    Y += 0.5
    img = np.zeros((n, n, 4))
    d = crescent(X, Y, n * 0.44, n * 0.52, n * 0.36)
    over(img, SHADOW, blur(cover(np.roll(d, 2, axis=0)), 2.2) * 0.35)
    over(img, GOLD_LO, cover(d - 2.2, 1.4))
    t = np.clip(Y / n, 0.0, 1.0)[..., None]
    over(img, GOLD * (1.0 - 0.12 * t) + (1.0 - GOLD) * 0.35 * (1.0 - t), cover(d, 1.2))
    return img


def write_import(png):
    """ask for mipmaps before Godot first imports the file (the box is shown at half size and smaller); every other setting stays the default (as tools/build_ui_art.py does)"""
    rel = "res://assets/ui/skins/dozing/" + os.path.basename(png)
    lines = ['[remap]', '', 'importer="texture"', 'type="CompressedTexture2D"', '', '[deps]', '', 'source_file="%s"' % rel, '', '[params]', '',
             'compress/mode=0', 'mipmaps/generate=true', 'process/fix_alpha_border=true', 'detect_3d/compress_to=0', '']
    if not os.path.exists(png + ".import"):
        with open(png + ".import", "w", newline=chr(10)) as fh:
            fh.write(chr(10).join(lines))


def save(name, img):
    os.makedirs(OUT, exist_ok=True)
    p = os.path.join(OUT, name)
    Image.fromarray(np.clip(img * 255.0 + 0.5, 0, 255).astype(np.uint8), "RGBA").save(p, optimize=True)
    write_import(p)
    print("wrote", p, img.shape[1], "x", img.shape[0])
    return p


def preview(path, panel_png, moon_png):
    """a mock-up at the size the game shows it (900 px wide), over a sunset-and-grass ground, with a name label and a line on it: for the eye only"""
    font_p = os.path.join(PROJECT, "assets", "fonts", "Fredoka-Variable.ttf")

    def font(size, weight):
        f = ImageFont.truetype(font_p, size)
        f.set_variation_by_axes([weight, 100])
        return f
    bw, bh = 1280, 720
    Y, X = np.mgrid[0:bh, 0:bw].astype(np.float64)
    t = (Y / bh)[..., None]
    bg = np.where(t < 0.55, hexc("b98fd0") * (1 - t / 0.55) + hexc("f2a98c") * (t / 0.55), hexc("6fa04a") * (1.0 - 0.25 * (t - 0.55) / 0.45))
    im = Image.fromarray((bg * 255).astype(np.uint8), "RGB").convert("RGBA")
    dr = ImageDraw.Draw(im)
    bar = int(bh * 0.09)
    dr.rectangle([0, 0, bw, bar], fill=(0, 0, 0, 255))
    dr.rectangle([0, bh - bar, bw, bh], fill=(0, 0, 0, 255))
    pan = Image.open(panel_png).resize((900, int(900 * H / W)), Image.LANCZOS)
    px, py = (bw - 900) // 2, bh - bar - 16 - pan.height
    im.alpha_composite(pan, (px, py))
    dr = ImageDraw.Draw(im)
    s = 0.5
    tx = px + int((BAND[0] + QUILT_IN + 44) * s)
    ty = py + int((BAND[1] + QUILT_IN + 30) * s)
    lines = ["Its bad dreams are out again, the grumpy little things. Pop one and it turns back",
             "into a good dream. See? Beads! The crusty ones won't feel that little gun of yours.",
             "Give 'em a spin, like a top!"]
    for i, ln in enumerate(lines):
        dr.text((tx, ty + i * 27), ln, font=font(20, 450), fill=(74, 48, 69, 255))
    # the sewn name label
    f = font(15, 600)
    name = "OLD WOBBIN"
    tw = dr.textlength(name, font=f) + 1.2 * len(name)
    lab = Image.new("RGBA", (int(tw) + 60, 60), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lab)
    ld.rounded_rectangle([10, 14, tw + 46, 46], radius=9, fill=(126, 99, 194, 255), outline=(98, 74, 164, 255), width=1)
    for xx in range(18, int(tw) + 38, 9):
        ld.line([xx, 18.5, xx + 5, 18.5], fill=(255, 250, 238, 230), width=1)
        ld.line([xx, 41.5, xx + 5, 41.5], fill=(255, 250, 238, 230), width=1)
    cx = 28
    for ch in name:
        ld.text((cx, 20), ch, font=f, fill=(255, 248, 232, 255))
        cx += ld.textlength(ch, font=f) + 1.2
    lab = lab.rotate(2.5, resample=Image.BICUBIC)
    im.alpha_composite(lab, (px + int(BAND[0] * s) + 34, py + int(BAND[1] * s) - 34))
    # the hint: a key, "Next", the moon
    hx = px + int((BAND[2] - QUILT_IN) * s) - 120
    hy = py + int((BAND[3] - QUILT_IN) * s) - 34
    dr.ellipse([hx, hy, hx + 22, hy + 22], fill=(127, 164, 232, 255), outline=(92, 124, 196, 255))
    dr.text((hx + 6.5, hy + 1.5), "X", font=font(14, 600), fill=(255, 255, 255, 255))
    dr.text((hx + 30, hy + 1), "Next", font=font(15, 500), fill=(140, 116, 184, 255))
    moon = Image.open(moon_png).resize((22, 22), Image.LANCZOS)
    im.alpha_composite(moon, (hx + 68, hy))
    im.save(path)
    print("preview", path)


if __name__ == "__main__":
    p_panel = save("panel.png", build_panel())
    p_moon = save("moon.png", build_moon())
    if len(sys.argv) > 1:
        preview(sys.argv[1], p_panel, p_moon)
