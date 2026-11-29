# FOINT WAREHOUSE slice: the painter. A small raster paint box (numpy) for chunky, hand-painted-looking PS2-era surfaces: rounded panels with a lit and a shaded bevel, seams, rivets, vents, slots,
# hazard stripes, chips, drips and brushwork. tools/fwh/textures.py paints the level's set with it. Coordinates are in metres on a tile (x right, y down), painted at SS times the final size.
# A canvas is RGB in 0..1 (display values, not linear) plus `wear` (0..1, where paint is gone to bare metal: ends up in the texture's alpha) and it tiles: every stroke wraps.
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi

FONT = "F:/prog-godot/assets/fonts/Rajdhani-Bold.ttf"
LIGHT = np.array([-0.45, -0.89])      # where the painted light comes from (up and left), in tile space


def hexc(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], np.float32)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def tile_noise(n, cells, seed, octaves=4, gain=0.5, stretch=(1, 1)):
    """Seamless value noise n x n, 0..1, `cells` lattice cells across (stretch multiplies them per axis)."""
    rng = np.random.default_rng(seed)
    out = np.zeros((n, n), np.float32)
    amp, tot = 1.0, 0.0
    cx, cy = cells * stretch[0], cells * stretch[1]
    for _ in range(octaves):
        cxi, cyi = max(1, int(cx)), max(1, int(cy))
        lat = rng.random((cyi, cxi)).astype(np.float32)
        ys = np.arange(n) * cyi / n
        xs = np.arange(n) * cxi / n
        y0 = ys.astype(int)
        x0 = xs.astype(int)
        fy = ys - y0
        fx = xs - x0
        fy = fy * fy * (3 - 2 * fy)
        fx = fx * fx * (3 - 2 * fx)
        a = lat[y0 % cyi][:, x0 % cxi]
        b = lat[y0 % cyi][:, (x0 + 1) % cxi]
        c = lat[(y0 + 1) % cyi][:, x0 % cxi]
        d = lat[(y0 + 1) % cyi][:, (x0 + 1) % cxi]
        top = a + (b - a) * fx[None, :]
        bot = c + (d - c) * fx[None, :]
        out += amp * (top + (bot - top) * fy[:, None])
        tot += amp
        amp *= gain
        cx *= 2
        cy *= 2
    return out / tot


class Canvas:
    def __init__(self, metres, px, color, seed=1, ss=2):
        self.m = float(metres)
        self.px = px
        self.ss = ss
        self.n = px * ss
        self.k = self.n / self.m           # pixels per metre
        self.rng = np.random.default_rng(seed)
        self.seed = seed
        self.c = np.ones((self.n, self.n, 3), np.float32) * np.asarray(color, np.float32)
        self.wear = np.zeros((self.n, self.n), np.float32)
        self.occ = np.zeros((self.n, self.n), np.float32)      # where dirt gathers (seams, under things)
        self.edge = np.zeros((self.n, self.n), np.float32)     # where paint chips (bevels)
        ys, xs = np.mgrid[0:self.n, 0:self.n]
        self.X = (xs + 0.5) / self.k
        self.Y = (ys + 0.5) / self.k
        self.ix = None                     # the window a shape is being drawn in (row and column indices, wrapped), or None for the whole tile
        self.wx = self.X
        self.wy = self.Y

    # ---- helpers
    def window(self, x0, y0, x1, y1):
        """Draw in this rectangle (metres) until done(): shapes cost what they cover."""
        ax, bx = int(np.floor(x0 * self.k)), int(np.ceil(x1 * self.k))
        ay, by = int(np.floor(y0 * self.k)), int(np.ceil(y1 * self.k))
        bx = min(bx, ax + self.n)
        by = min(by, ay + self.n)
        gx, gy = np.arange(ax, bx), np.arange(ay, by)
        self.ix = np.ix_(gy % self.n, gx % self.n)
        self.wx, self.wy = np.meshgrid((gx + 0.5) / self.k, (gy + 0.5) / self.k)

    def done(self):
        self.ix = None
        self.wx, self.wy = self.X, self.Y

    def rrect(self, x, y, w, h, r):
        """Signed distance to a rounded rect (metres, negative inside). x,y its top left."""
        dx, dy = self.wx - (x + w * 0.5), self.wy - (y + h * 0.5)
        if self.ix is None:
            dx = (dx + self.m * 0.5) % self.m - self.m * 0.5
            dy = (dy + self.m * 0.5) % self.m - self.m * 0.5
        qx = np.abs(dx) - (w * 0.5 - r)
        qy = np.abs(dy) - (h * 0.5 - r)
        out = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2) + np.minimum(np.maximum(qx, qy), 0) - r
        return out, dx, dy, qx, qy

    def circle(self, x, y, r):
        dx, dy = self.wx - x, self.wy - y
        return np.sqrt(dx * dx + dy * dy) - r, dx, dy

    def mix(self, mask, color, k=1.0):
        a = np.clip(mask * k, 0, 1)[..., None]
        col = np.asarray(color, np.float32)
        if self.ix is None:
            self.c = self.c * (1 - a) + col * a
        else:
            self.c[self.ix] = self.c[self.ix] * (1 - a) + col * a

    def mul(self, mask, f):
        """Multiply by f where mask (f < 1 darkens, > 1 lightens toward white softly)."""
        a = np.clip(mask, 0, 1)[..., None]
        c = self.c if self.ix is None else self.c[self.ix]
        c = c * (1 - a * (1 - f)) if f <= 1.0 else c + (1 - c) * a * (f - 1.0)
        if self.ix is None:
            self.c = c
        else:
            self.c[self.ix] = c

    def mark(self, what, m):
        arr = getattr(self, what)
        if self.ix is None:
            np.maximum(arr, m, out=arr)
        else:
            arr[self.ix] = np.maximum(arr[self.ix], m)

    def aa(self, d, soft=1.2):
        """Distance to coverage: 1 inside."""
        return np.clip(0.5 - d * self.k / soft, 0, 1)

    # ---- shapes
    def panel(self, x, y, w, h, r=0.06, bevel=0.05, color=None, raised=True, seam=0.018, hi=0.34, lo=0.4, grad=0.1, inset_dark=0.0):
        """A panel: a dark seam round it, a bevel lit from above left, a fill that lightens toward the top. raised False: pressed in (the bevel the other way)."""
        pad = seam * 4
        if h >= self.m - 1e-6:             # as tall as the tile: a sheet that runs on up and down
            self.window(x - pad, 0.0, x + w + pad, self.m)
            y, h = y - 20.0, h + 40.0
        elif w >= self.m - 1e-6:           # as wide as the tile: a strip that runs on, no ends
            self.window(0.0, y - pad, self.m, y + h + pad)
            x, w = x - 20.0, w + 40.0
        else:
            self.window(x - pad, y - pad, x + w + pad, y + h + pad)
        d, dx, dy, qx, qy = self.rrect(x, y, w, h, r)
        inside = self.aa(d)
        # dark halo outside the panel: the seam's shadow
        halo = np.clip(1 - np.maximum(d, 0) / (seam * 3.2), 0, 1) * (1 - inside)
        self.mul(halo * 0.55, 0.45)
        self.mark("occ", halo * 0.8)
        if color is not None:
            self.mix(inside, color)
        # fill gradient
        g = (dy / max(h, 1e-3))      # -0.5 top .. 0.5 bottom
        self.mul(inside * np.clip(-g * 2, 0, 1) * grad, 1.6)
        self.mul(inside * np.clip(g * 2, 0, 1) * grad * 1.6, 0.55)
        if inset_dark > 0:
            self.mul(inside, 1 - inset_dark)
        # bevel band: normal from the sdf gradient
        band = np.clip(1 + d / bevel, 0, 1) * inside      # 1 at the rim, 0 at depth `bevel`
        ex = np.where(qx > qy, np.sign(dx), 0.0)
        ey = np.where(qx > qy, 0.0, np.sign(dy))
        corner = (qx > 0) & (qy > 0)
        ln = np.sqrt(np.maximum(qx, 0) ** 2 + np.maximum(qy, 0) ** 2) + 1e-6
        ex = np.where(corner, np.maximum(qx, 0) / ln * np.sign(dx), ex)
        ey = np.where(corner, np.maximum(qy, 0) / ln * np.sign(dy), ey)
        lam = ex * LIGHT[0] + ey * LIGHT[1]
        if not raised:
            lam = -lam
        prof = smooth(0.0, 0.5, band)
        self.mul(prof * np.clip(lam, 0, 1) * hi * 2.0, 2.0)
        self.mul(prof * np.clip(-lam, 0, 1), 1 - lo)
        # the crisp rim line
        rim = np.clip(1 - np.abs(d + 0.35 * bevel) / (bevel * 0.35), 0, 1) * inside
        self.mul(rim * np.clip(lam, 0, 1) * 0.35, 2.0)
        # the seam itself
        line = np.clip(1 - np.abs(d - seam * 0.5) / (seam * 0.75), 0, 1)
        self.mul(line * 0.85, 0.12)
        self.mark("occ", line)
        self.mark("edge", band * (d > -bevel * 0.9))
        self.done()

    def rivet(self, x, y, r=0.022, hi=0.5):
        self.window(x - r * 2.4, y - r * 2.4, x + r * 2.4, y + r * 2.6)
        d, dx, dy = self.circle(x, y, r)
        sh, _, _ = self.circle(x + r * 0.35, y + r * 0.7, r * 1.15)
        self.mul(self.aa(sh, 3.0) * 0.5, 0.4)
        ins = self.aa(d)
        lam = (dx * LIGHT[0] + dy * LIGHT[1]) / (r + 1e-6)
        self.mul(ins * np.clip(lam, 0, 1) * hi * 2, 2.0)
        self.mul(ins * np.clip(-lam, 0, 1), 0.55)
        ring = np.clip(1 - np.abs(d) * self.k / 1.6, 0, 1)
        self.mul(ring * 0.55, 0.3)
        self.mark("occ", ring * 0.6)
        self.done()

    def rivets(self, x0, y0, x1, y1, n, r=0.022):
        for i in range(n):
            t = i / max(1, n - 1)
            self.rivet(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r)

    def bolt(self, x, y, r=0.05, color=None):
        """A big hex bolt on a washer."""
        self.window(x - r * 2.6, y - r * 2.6, x + r * 2.6, y + r * 2.8)
        d, dx, dy = self.circle(x, y, r * 1.45)
        sh, _, _ = self.circle(x + r * 0.3, y + r * 0.6, r * 1.6)
        self.mul(self.aa(sh, 4.0) * 0.45, 0.4)
        ins = self.aa(d)
        self.mul(ins * 0.3, 0.6)
        ang = np.arctan2(dy, dx)
        hexr = r / np.cos((ang + np.pi / 6) % (np.pi / 3) - np.pi / 6) * 0.9
        rad = np.sqrt(dx * dx + dy * dy)
        hd = rad - hexr
        hi = self.aa(hd)
        if color is not None:
            self.mix(hi, color)
        lam = (dx * LIGHT[0] + dy * LIGHT[1]) / (r + 1e-6)
        self.mul(hi * np.clip(lam, 0, 1) * 0.6, 2.0)
        self.mul(hi * np.clip(-lam, 0, 1) * 0.8, 0.5)
        line = np.clip(1 - np.abs(hd) * self.k / 1.8, 0, 1)
        self.mul(line * 0.7, 0.25)
        self.mark("occ", line * 0.7)
        self.done()

    def vent(self, x, y, w, h, n, horiz=True, depth=0.8):
        """Louvres: n dark slots with a lit lip."""
        for i in range(n):
            if horiz:
                sh = h / n
                self.slot(x, y + i * sh + sh * 0.22, w, sh * 0.56, depth)
            else:
                sw = w / n
                self.slot(x + i * sw + sw * 0.22, y, sw * 0.56, h, depth)

    def slot(self, x, y, w, h, depth=0.8):
        r = min(w, h) * 0.5
        self.window(x - 0.02, y - 0.02, x + w + 0.02, y + h + 0.02)
        d, dx, dy, _, _ = self.rrect(x, y, w, h, r)
        ins = self.aa(d)
        self.mul(ins * depth, 0.08)
        lip = np.clip(1 - np.abs(d) * self.k / 2.2, 0, 1)
        self.mul(lip * np.clip(dy / max(h, 1e-3) * 2, 0, 1) * 0.7, 1.7)
        self.mul(lip * np.clip(-dy / max(h, 1e-3) * 2, 0, 1) * 0.6, 0.3)
        self.mark("occ", ins)
        self.done()

    def rect(self, x, y, w, h, color, r=0.0, k=1.0):
        self.window(x - 0.02, y - 0.02, x + w + 0.02, y + h + 0.02)
        d, _, _, _, _ = self.rrect(x, y, w, h, r)
        self.mix(self.aa(d), color, k)
        self.done()

    def hazard(self, x, y, w, h, c1, c2, period=0.28, r=0.0, slant=1.0):
        self.window(x - 0.02, y - 0.02, x + w + 0.02, y + h + 0.02)
        d, dx, dy, _, _ = self.rrect(x, y, w, h, r)
        ins = self.aa(d)
        s = ((self.wx + self.wy * slant) / period) % 1.0
        t = np.clip((np.abs(s - 0.5) - 0.25) * period * self.k / 1.6 + 0.5, 0, 1)
        self.mix(ins, c1)
        self.mix(ins * t, c2)
        self.done()

    def text(self, s, x, y, size, color, k=1.0, anchor="mm", font=FONT, rot=0):
        im = Image.new("L", (self.n, self.n), 0)
        dr = ImageDraw.Draw(im)
        dr.text((x * self.k, y * self.k), s, fill=255, font=ImageFont.truetype(font, max(4, int(size * self.k))), anchor=anchor)
        if rot:
            im = im.rotate(rot, center=(x * self.k, y * self.k), resample=Image.BICUBIC)
        self.mix(np.asarray(im, np.float32) / 255.0, color, k)

    # ---- surface
    def brush(self, k=0.05, cells=10, stretch=(1, 5), seed=0):
        """Brushwork: soft directional value strokes."""
        n = tile_noise(self.n, cells, self.seed * 31 + seed, 3, 0.55, stretch)
        n = (n - n.mean()) / (n.std() + 1e-6)
        self.c = np.clip(self.c * (1.0 + k * n[..., None]), 0, 1)

    def blotch(self, k=0.06, cells=5, seed=3, tint=None):
        n = tile_noise(self.n, cells, self.seed * 17 + seed, 4, 0.5)
        n = (n - n.mean()) / (n.std() + 1e-6)
        if tint is None:
            self.c = np.clip(self.c * (1.0 + k * n[..., None]), 0, 1)
        else:
            self.mix(np.clip(n, 0, 2) * k, tint)

    def hue(self, k=0.03, cells=3, seed=9):
        """Warm and cool drift, the thing that stops a flat colour looking flat."""
        n = tile_noise(self.n, cells, self.seed * 13 + seed, 3, 0.5) - 0.5
        self.c[..., 0] = np.clip(self.c[..., 0] * (1 + k * 2 * n), 0, 1)
        self.c[..., 2] = np.clip(self.c[..., 2] * (1 - k * 2 * n), 0, 1)

    def grime(self, k=0.5, spread=0.1, color=(0.10, 0.08, 0.07)):
        """Dirt in and round the seams."""
        g = ndi.gaussian_filter(self.occ, spread * self.k * 0.5, mode="wrap")
        n = tile_noise(self.n, 9, self.seed * 7 + 1, 4, 0.55)
        self.mix(np.clip(g * 1.6 * smooth(0.25, 0.75, n) * k, 0, 0.85), color)

    def chips(self, k=0.5, metal=(0.44, 0.44, 0.46), scale=26, seed=5, thresh=0.68):
        """Paint chipped off the bevels to bare metal, with a dark lower lip."""
        n = tile_noise(self.n, scale, self.seed * 5 + seed, 3, 0.6)
        big = tile_noise(self.n, 4, self.seed * 3 + seed, 3, 0.5)
        m = smooth(thresh, thresh + 0.06, n * 0.75 + self.edge * 0.38 * smooth(0.35, 0.7, big)) * k * 2
        m = np.clip(m, 0, 1)
        lip = np.clip(np.roll(m, int(2 * self.ss), 0) - m, 0, 1)
        self.mul(lip * 0.6, 0.35)
        self.mix(m, metal)
        self.wear = np.maximum(self.wear, m)

    def drips(self, n=18, color=(0.12, 0.09, 0.07), k=0.35, length=(0.3, 1.1), width=(0.01, 0.035), seed=2):
        r = np.random.default_rng(self.seed * 11 + seed)
        acc = np.zeros((self.n, self.n), np.float32)
        for _ in range(n):
            x, y = r.random() * self.m, r.random() * self.m
            L, w = r.uniform(*length), r.uniform(*width)
            self.window(x - w * 2 - 0.02, y, x + w * 2 + 0.02, y + L)
            dx, dy = self.wx - x, self.wy - (y + L * 0.5)
            t = np.clip((dy + L * 0.5) / L, 0, 1)
            a = np.clip(1 - np.abs(dx + 0.01 * np.sin(dy * 9)) / (w * (1 - 0.6 * t)), 0, 1) * (1 - t)
            acc[self.ix] = np.maximum(acc[self.ix], a * r.uniform(0.4, 1.0))
            self.done()
        self.mix(acc, color, k)

    def scratches(self, n=20, k=0.4, length=(0.05, 0.35), seed=4, light=True):
        r = np.random.default_rng(self.seed * 23 + seed)
        im = Image.new("L", (self.n, self.n), 0)
        dr = ImageDraw.Draw(im)
        for _ in range(n):
            x, y = r.random() * self.n, r.random() * self.n
            a, L = r.uniform(-0.6, 0.6) + (0 if r.random() < 0.7 else 1.5), r.uniform(*length) * self.k
            dr.line([(x, y), (x + np.cos(a) * L, y + np.sin(a) * L)], fill=int(r.uniform(60, 200)), width=max(1, int(self.ss * r.uniform(0.6, 1.4))))
        m = ndi.gaussian_filter(np.asarray(im, np.float32) / 255.0, 0.6)
        if light:
            self.mul(m * k, 1.8)
        else:
            self.mul(m * k, 0.4)

    def save(self, path, keep_alpha=True):
        rgb = np.clip(self.c, 0, 1)
        a = 1.0 - np.clip(self.wear, 0, 1)        # 1 = paint, 0 = bare metal
        a = 0.2 + 0.8 * a                           # never near 0: Godot's "fix alpha border" import step repaints near-transparent pixels
        s = self.ss
        n = self.px
        out = np.concatenate([rgb, a[..., None]], 2) if keep_alpha else rgb
        out = out.reshape(n, s, n, s, out.shape[2]).mean((1, 3))
        Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path)
        return path
