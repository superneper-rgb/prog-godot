"""THE DOZING HILLS' textures (levels/dozing_hills): small tileable pixel-art tiles in the PS1 Spyro manner -> assets/dozing_hills/tex/*.png

What the research said the originals were (docs/dozing_hills.md "The look"): soft, painterly, pastel textures with simple decorative motifs; no hard outlines, no high
contrast, not much detail in one tile, kept a little desaturated because the coloured vertex shading adds the colour and the light on top; repeatable shapes that
are not on a grid, so a big area never looks like wallpaper; about 64 x 64 texels; few colours (the PlayStation's 4-bit textures had 16 colours each).
So each tile here is painted from soft tileable noise and irregular shapes, then cut down to 16 colours with no dithering. The game samples them point-filtered.

Run:  python -I tools/dozing_tex/build.py
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(PROJECT, "assets", "dozing_hills", "tex")
N = 64


def rng(seed):
    return np.random.default_rng(seed)


def soft_noise(size, sigma, seed):
    """tileable smooth noise in 0..1 (white noise blurred on the torus by FFT)"""
    w = rng(seed).standard_normal((size, size))
    fy = np.fft.fftfreq(size)[:, None]
    fx = np.fft.fftfreq(size)[None, :]
    g = np.exp(-2.0 * (np.pi ** 2) * (sigma ** 2) * (fx ** 2 + fy ** 2))
    v = np.real(np.fft.ifft2(np.fft.fft2(w) * g))
    v -= v.min()
    return v / max(v.max(), 1e-9)


def voronoi(size, n, seed, squash=(1.0, 1.0)):
    """tileable Voronoi: distance to the nearest and second nearest point, and the nearest cell's index"""
    r = rng(seed)
    pts = r.random((n, 2)) * size
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float64)
    d1 = np.full((size, size), 1e9)
    d2 = np.full((size, size), 1e9)
    idx = np.zeros((size, size), dtype=np.int32)
    for i, (px, py) in enumerate(pts):
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                d = np.sqrt(((xx - px - ox) * squash[0]) ** 2 + ((yy - py - oy) * squash[1]) ** 2)
                closer = d < d1
                d2 = np.where(closer, d1, np.minimum(d2, d))
                idx = np.where(closer, i, idx)
                d1 = np.where(closer, d, d1)
    return d1, d2, idx


def ramp(v, stops):
    """map 0..1 through colour stops [(t, (r, g, b)), ...] (sRGB 0..255)"""
    ts = np.array([s[0] for s in stops])
    cs = np.array([s[1] for s in stops], dtype=np.float64)
    out = np.zeros(v.shape + (3,))
    for k in range(3):
        out[..., k] = np.interp(v, ts, cs[:, k])
    return out


def hexc(h):
    return ((h >> 16) & 255, (h >> 8) & 255, h & 255)


def save(name, rgb, colours=16):
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    q = img.quantize(colors=colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    os.makedirs(OUT, exist_ok=True)
    p = os.path.join(OUT, name + ".png")
    q.save(p)
    print("wrote", p, q.size)


def strokes(base, n, length, colour, seed, alpha=0.5, angle=None, width=1):
    """soft short brush strokes scattered (not on a grid), wrapping round the tile"""
    r = rng(seed)
    out = base.copy()
    size = base.shape[0]
    for _ in range(n):
        x0, y0 = r.random() * size, r.random() * size
        a = angle if angle is not None else r.random() * np.pi
        a += r.normal(0.0, 0.25)
        ln = length * (0.6 + 0.8 * r.random())
        for t in np.linspace(0.0, 1.0, int(ln * 2) + 2):
            x = int(x0 + np.cos(a) * ln * t) % size
            y = int(y0 - np.sin(a) * ln * t) % size
            k = alpha * (1.0 - 0.6 * t)
            for wx in range(width):
                out[y, (x + wx) % size] = out[y, (x + wx) % size] * (1 - k) + np.array(colour) * k
    return out


# ---------------------------------------------------------------- the tiles

def grass():
    """Spyro's grass (user's references, 2026-11-30): a busy, saturated tile you can see the texels of. Tiny clumps of light and dark blades all over a mid
    green, no soft wash. Night tints it teal through the vertex colour."""
    r = rng(1)
    big = soft_noise(N, 6.0, 1)
    v = 0.45 + 0.25 * (big - 0.5) + 0.32 * (r.random((N, N)) - 0.5)
    c = ramp(np.clip(v, 0, 1), [(0.0, hexc(0x1e5a2c)), (0.3, hexc(0x2c7836)), (0.6, hexc(0x3e9640)), (1.0, hexc(0x62b450))])
    c = strokes(c, 140, 1.6, hexc(0x78c85a), 3, 0.7, angle=np.pi * 0.5)
    c = strokes(c, 120, 1.6, hexc(0x163e22), 4, 0.6, angle=np.pi * 0.5)
    save("grass", c)


def path():
    d1, d2, idx = voronoi(N, 14, 5, squash=(1.0, 1.15))
    edge = np.clip((d2 - d1) / 3.2, 0.0, 1.0)            # 0 at the gaps between stones
    r = rng(6)
    tone = r.random(idx.max() + 1)[idx]
    shade = soft_noise(N, 3.0, 7)
    v = 0.55 + 0.25 * (tone - 0.5) + 0.2 * (shade - 0.5)
    c = ramp(v, [(0.0, hexc(0x8c6e58)), (0.5, hexc(0xa88a6c)), (1.0, hexc(0xc0a280))])      # (a step darker for the night, 2026-11-30)
    gap = ramp(shade, [(0.0, hexc(0x5a4440)), (1.0, hexc(0x6e5448))])
    k = (edge ** 0.6)[..., None]
    c = gap * (1.0 - k) + c * k
    save("path", c)


def rock():
    """the cliffs: big chunky rock faces with dark cracks between them, near neutral grey-lilac (the vertex colour paints the moonlight and the violet shade),
    like the rock walls of the PS1 Spyro night levels (user's references, 2026-11-30): a few big shapes a tile, not fine strata"""
    d1, d2, idx = voronoi(N, 7, 8, squash=(0.8, 1.25))
    edge = np.clip((d2 - d1) / 2.6, 0.0, 1.0)
    r = rng(9)
    tone = r.random(idx.max() + 1)[idx]
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    shade = soft_noise(N, 3.0, 10)
    v = 0.52 + 0.22 * (tone - 0.5) + 0.18 * (shade - 0.5) + 0.08 * (r.random((N, N)) - 0.5)
    c = ramp(np.clip(v, 0, 1), [(0.0, hexc(0x4a4468)), (0.45, hexc(0x6c6690)), (0.8, hexc(0x8a84aa)), (1.0, hexc(0xa29cbc))])
    gap = np.array(hexc(0x26223e), dtype=np.float64)
    k = (edge ** 0.55)[..., None]
    c = gap * (1 - k) + c * k
    save("rock", c)


def sand():
    v = 0.6 * soft_noise(N, 5.0, 11) + 0.4 * soft_noise(N, 1.2, 12)
    c = ramp(v, [(0.0, hexc(0xd2bc84)), (0.5, hexc(0xe2cf98)), (1.0, hexc(0xf0e0b0))])
    save("sand", c, 12)


def brick():
    """soft cream stones in uneven courses: the Tenders' tower walls"""
    r = rng(13)
    c = np.zeros((N, N, 3))
    mortar = np.array(hexc(0x9a7454), dtype=np.float64)
    shade = soft_noise(N, 2.0, 14)
    y = 0
    rows = []
    while y < N:
        h = int(r.integers(8, 12))
        if y + h > N - 6:
            h = N - y
        rows.append((y, h))
        y += h
    for (y0, h) in rows:
        x = int(r.integers(0, 16))
        while x < N + 16:
            w = int(r.integers(11, 20))
            tone = r.random()
            col = np.array(hexc(0xf0d49c), dtype=np.float64) * (0.9 + 0.16 * tone)
            for yy in range(y0, y0 + h):
                for xx in range(x, x + w):
                    px = xx % N
                    py = yy % N
                    inner_x = min(xx - x, x + w - 1 - xx)
                    inner_y = min(yy - y0, y0 + h - 1 - yy)
                    e = min(inner_x, inner_y)
                    if e <= 0:
                        c[py, px] = mortar
                    else:
                        k = min(1.0, e / 2.0)
                        lit = 1.0 + 0.06 * (1.0 if (yy - y0) < 2 else 0.0) - 0.06 * (1.0 if (y0 + h - 1 - yy) < 2 else 0.0)
                        c[py, px] = (mortar * (1 - k) + col * k) * lit * (0.95 + 0.1 * shade[py, px])
            x += w
    save("brick", c)


def roof():
    """fish-scale shingles, pale and nearly grey: the vertex colour tints each tower's cap its own colour"""
    c = np.zeros((N, N, 3))
    shade = soft_noise(N, 2.0, 15)
    rowh = 8
    for y in range(N):
        r = y // rowh
        yl = y - r * rowh
        off = (r % 2) * 6
        for x in range(N):
            xl = ((x + off) % 12) - 6.0 + 0.5
            arc = 4.0 + 3.4 * np.sqrt(max(0.0, 1.0 - (xl / 6.0) ** 2))      # each scale's rounded lower edge
            if yl <= arc:
                v = 1.0 - yl / max(arc, 1e-3) * 0.75 - abs(xl) / 6.0 * 0.15
                if arc - yl < 1.0:
                    v = 0.08                                                   # the soft dark line under its edge
            else:
                v = 0.55 - (yl - arc) * 0.08                                   # the top of the scale behind it, in shadow
            c[y, x] = ramp(np.array([v]), [(0.0, hexc(0x77708f)), (0.3, hexc(0xa29bba)), (0.65, hexc(0xc8c3da)), (1.0, hexc(0xeae8f4))])[0] * (0.95 + 0.1 * shade[y, x])
    save("roof", c)


def wood():
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    plank = (xx // 16).astype(int)
    r = rng(16)
    tone = r.random(8)[plank % 8]
    grain = np.sin((xx + 3.0 * soft_noise(N, 4.0, 17)) * 1.6 + yy * 0.08)
    v = 0.5 + 0.15 * grain + 0.2 * (tone - 0.5)
    c = ramp(v, [(0.0, hexc(0x5a3624)), (0.5, hexc(0x7a4c30)), (1.0, hexc(0x9a6640))])
    gap = (xx % 16) < 1
    c[gap] = hexc(0x3a2218)
    save("wood", c, 12)


def leaf():
    """Spyro's tree crowns (user's references, 2026-11-30): rows of round scalloped leaf clumps, each with a lit top and a dark rim under it, near neutral so a
    tree's vertex colour gives it its own colour"""
    c = np.zeros((N, N, 3))
    r = rng(19)
    noise = r.random((N, N))
    rowh = 16
    for y in range(N):
        row = y // rowh
        yl = y - row * rowh
        off = (row % 2) * 8
        for x in range(N):
            xl = ((x + off) % 16) - 8.0 + 0.5
            arc = 6.0 + 8.0 * np.sqrt(max(0.0, 1.0 - (xl / 8.0) ** 2))
            if yl <= arc:
                v = 1.0 - (yl / max(arc, 1e-3)) * 0.6 - abs(xl) / 8.0 * 0.25
                if arc - yl < 1.6:
                    v = 0.12
            else:
                v = 0.42 - (yl - arc) * 0.06
            v += 0.1 * (noise[y, x] - 0.5)
            c[y, x] = ramp(np.array([np.clip(v, 0, 1)]), [(0.0, hexc(0x4a5040)), (0.35, hexc(0x8a9474)), (0.7, hexc(0xc8d0b0)), (1.0, hexc(0xf4f6e4))])[0]
    save("leaf", c)


def bark():
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    v = 0.5 + 0.3 * np.sin((xx + 5.0 * soft_noise(N, 5.0, 20)) * 0.9) + 0.1 * (soft_noise(N, 1.5, 21) - 0.5)
    c = ramp(v, [(0.0, hexc(0x4a3026)), (0.5, hexc(0x6a4634)), (1.0, hexc(0x8a6248))])
    save("bark", c, 12)


def water():
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    wob = soft_noise(N, 5.0, 22)
    w = np.sin((yy + 7.0 * (wob - 0.5)) * (2.0 * np.pi / N) * 4.0 + (xx / N) * 2.0 * np.pi)
    v = 0.5 + 0.35 * w + 0.15 * (soft_noise(N, 2.0, 23) - 0.5)
    c = ramp(v, [(0.0, hexc(0x2a7aa0)), (0.55, hexc(0x3c9cb8)), (0.85, hexc(0x6cc8d4)), (1.0, hexc(0xc8f0f0))])
    save("water", c, 12)


def stone():
    """the knolls' sides and the towers' feet: soft grey-violet rounded stones"""
    d1, d2, idx = voronoi(N, 10, 24)
    edge = np.clip((d2 - d1) / 4.0, 0.0, 1.0)
    r = rng(25)
    tone = r.random(idx.max() + 1)[idx]
    v = 0.5 + 0.25 * (tone - 0.5) + 0.15 * (soft_noise(N, 2.5, 26) - 0.5)
    c = ramp(v, [(0.0, hexc(0x8a7c94)), (0.5, hexc(0xa898b0)), (1.0, hexc(0xc4b6c8))])
    gap = np.array(hexc(0x6a5c78), dtype=np.float64)
    k = (edge ** 0.7)[..., None]
    c = gap * (1 - k) + c * k
    save("stone", c)


TILES = {"grass": grass, "path": path, "rock": rock, "sand": sand, "brick": brick, "roof": roof, "wood": wood, "leaf": leaf, "bark": bark,
         "water": water, "stone": stone}

if __name__ == "__main__":
    names = sys.argv[1:] or list(TILES)
    for n in names:
        TILES[n]()
