## Sunmeadow Keep — Soft, velvety painterly PS1/PS2 Spyro texture generator (256x256 seamless tiles).
## Modeled after Insomniac's Artisans, Stone Hill, Summer Forest, Autumn Plains & Magic Crafters:
## organic mottled stonework, soft mossy grass, weathered scalloped slate & gold roofs, Gothic arch relief,
## lush painted leaf canopies, gnarled bark, dark lancet windows, and translucent rippled water.
import os
import math
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "sunmeadow", "tex")
os.makedirs(OUT, exist_ok=True)

N = 256


def hexc(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float32) / 255.0


def fbm_tile(base_grid: int, seed: int, octaves: int = 4, persistence: float = 0.55) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((N, N), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    for o in range(octaves):
        g = max(2, base_grid * (1 << o))
        pts = rng.random((g, g), dtype=np.float32)
        yy = np.linspace(0.0, float(g), N, endpoint=False)
        xx = np.linspace(0.0, float(g), N, endpoint=False)
        yi = np.floor(yy).astype(np.int32)
        xi = np.floor(xx).astype(np.int32)
        yf = (yy - yi)[:, None]
        xf = (xx - xi)[None, :]
        yf = yf * yf * (3.0 - 2.0 * yf)
        xf = xf * xf * (3.0 - 2.0 * xf)
        y0 = yi[:, None] % g
        y1 = (yi[:, None] + 1) % g
        x0 = xi[None, :] % g
        x1 = (xi[None, :] + 1) % g
        top = pts[y0, x0] * (1.0 - xf) + pts[y0, x1] * xf
        bot = pts[y1, x0] * (1.0 - xf) + pts[y1, x1] * xf
        acc += (top * (1.0 - yf) + bot * yf) * amp
        norm += amp
        amp *= persistence
    return acc / max(norm, 1e-6)


def voronoi_stones(n_pts: int, seed: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Tileable soft irregular cobblestone / fieldstone Voronoi map -> (edge_dist, cell_shade, slope_y)."""
    rng = np.random.default_rng(seed)
    px = rng.random(n_pts)
    py = rng.random(n_pts)
    shades = rng.uniform(0.84, 1.12, n_pts).astype(np.float32)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / float(N)
    d1 = np.full((N, N), 9.0, dtype=np.float32)
    d2 = np.full((N, N), 9.0, dtype=np.float32)
    best_s = np.ones((N, N), dtype=np.float32)
    best_dy = np.zeros((N, N), dtype=np.float32)
    for i in range(n_pts):
        dx = xx - px[i]
        dy = yy - py[i]
        dx -= np.round(dx)
        dy -= np.round(dy)
        dist = np.sqrt(dx * dx + dy * dy)
        m1 = dist < d1
        d2 = np.where(m1, d1, np.minimum(d2, dist))
        d1 = np.where(m1, dist, d1)
        best_s = np.where(m1, shades[i], best_s)
        best_dy = np.where(m1, dy, best_dy)
    edge = np.clip((d2 - d1) * 14.0, 0.0, 1.0)
    return edge, best_s, best_dy


def save_rgb(name: str, img: np.ndarray) -> None:
    rgb = np.clip(img * 255.0, 0.0, 255.0).astype(np.uint8)
    Image.fromarray(rgb, mode="RGB").save(os.path.join(OUT, f"{name}.png"))
    print(f"wrote {name}.png ({N}x{N})")


def meadow_grass() -> None:
    # Velvety, soft mottled Spyro grass (Artisans / Summer Forest) — gentle texture so vertex lighting sings!
    base = hexc("469c34")
    warm = hexc("78c83c")
    cool = hexc("2a7232")
    n1 = fbm_tile(4, 101, 4, 0.56)
    n2 = fbm_tile(10, 102, 3, 0.52)
    fine = fbm_tile(24, 103, 2, 0.5)
    col = base[None, None, :] * (0.85 + 0.30 * fine[..., None])
    col = col * (1.0 - n1[..., None] * 0.45) + warm[None, None, :] * (n1[..., None] * 0.45)
    col = col * (1.0 - (1.0 - n2[..., None]) * 0.35) + cool[None, None, :] * ((1.0 - n2[..., None]) * 0.35)
    # Soft sunlit buttercup/clover blooms baked subtly into grass (like Summer Forest / Magic Crafters)
    bloom = np.clip((fbm_tile(16, 104, 2, 0.5) - 0.76) * 4.5, 0.0, 1.0)
    col = col * (1.0 - bloom[..., None] * 0.55) + hexc("e8d85c")[None, None, :] * (bloom[..., None] * 0.55)
    save_rgb("meadow_grass", col)


def castle_sandstone() -> None:
    # Organic warm irregular river-stone & carved limestone masonry (Autumn Plains / Summer Forest towers!)
    edge, shade, dy = voronoi_stones(46, 201)
    n = fbm_tile(8, 202, 4, 0.55)
    base = hexc("d9caa8")
    warm = hexc("e8d3a2")
    mortar = hexc("7d6f62")
    moss = hexc("6c8a62")
    stone = (base[None, None, :] * 0.65 + warm[None, None, :] * 0.35) * shade[..., None] * (0.88 + 0.24 * n[..., None])
    # Soft sunlit top bevel on each irregular stone
    bevel = np.clip(-dy * 9.0, -0.14, 0.16)[..., None]
    stone = stone * (1.0 + bevel)
    m_blend = np.clip(edge, 0.0, 1.0)
    m_blend = m_blend * m_blend * (3.0 - 2.0 * m_blend)
    col = mortar[None, None, :] * (1.0 - m_blend[..., None]) + stone * m_blend[..., None]
    # Subtle soft painterly lichen/weathering blotches
    m_n = np.clip((fbm_tile(5, 203, 3, 0.5) - 0.64) * 2.4, 0.0, 0.32)
    col = col * (1.0 - m_n[..., None]) + moss[None, None, :] * m_n[..., None]
    save_rgb("castle_sandstone", col)


def gothic_trim() -> None:
    # Artisans / Summer Forest carved pale stone band with soft pointed Gothic arch recesses!
    base = hexc("cfc2a8")
    shadow = hexc("6c6368")
    gold = hexc("d6ae62")
    n = fbm_tile(8, 211, 4, 0.55)
    col = base[None, None, :] * (0.88 + 0.24 * n[..., None])
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / float(N)
    # 4 repeating pointed Gothic arches across width
    u = (xx * 4.0) % 1.0
    dx = np.abs(u - 0.5) * 2.0
    # Pointed arch silhouette
    arch_top = 0.20 + 0.42 * (dx ** 1.6)
    inside_arch = (yy > arch_top) & (yy < 0.86) & (dx < 0.72)
    rim_arch = (np.abs(yy - arch_top) < 0.045) & (dx < 0.76) | ((np.abs(dx - 0.72) < 0.05) & (yy >= arch_top) & (yy < 0.86))
    col = np.where(inside_arch[..., None], col * 0.76 + shadow[None, None, :] * 0.24, col)
    col = np.where(rim_arch[..., None], col * 0.55 + gold[None, None, :] * 0.45, col)
    # Top & bottom carved cornice molding
    top_trim = (yy < 0.12) | (yy > 0.90)
    col = np.where(top_trim[..., None], col * 0.65 + gold[None, None, :] * 0.35, col)
    groove = (np.abs(yy - 0.12) < 0.02) | (np.abs(yy - 0.90) < 0.02)
    col = np.where(groove[..., None], shadow[None, None, :], col)
    save_rgb("gothic_trim", col)


def turret_roof() -> None:
    # Weathered scalloped teal-slate & emerald-turquoise Spyro castle shingles (Artisans / Summer Forest!)
    teal_a = hexc("35867d")
    teal_b = hexc("2a6c72")
    hi = hexc("78c4b0")
    seam = hexc("1d404c")
    n = fbm_tile(6, 301, 4, 0.55)
    col = np.zeros((N, N, 3), dtype=np.float32)
    rows = 8
    cols = 8
    rh = N // rows
    cw = N // cols
    for r in range(rows):
        y0 = r * rh
        off = (r % 2) * (cw // 2)
        for yy in range(rh):
            v = yy / float(rh)
            for xx in range(N):
                lx = (xx - off) % cw
                u = (lx - cw * 0.5) / (cw * 0.5)
                curve = 0.78 + 0.18 * (1.0 - u * u)
                cid = ((xx - off) // cw + r) % 2
                sh = teal_a if cid == 0 else teal_b
                if v > curve:
                    c = seam
                elif v > curve - 0.16:
                    c = sh * 0.45 + hi * 0.55
                else:
                    c = sh * (0.86 + 0.22 * (1.0 - v))
                col[y0 + yy, xx] = c
    col = col * (0.84 + 0.32 * n[..., None])
    save_rgb("turret_roof", col)


def gold_roof() -> None:
    # Warm honey-gold / autumn terracotta scalloped castle roof shingles (Autumn Plains / Dream Weavers!)
    gold_a = hexc("d89a3c")
    gold_b = hexc("c27d32")
    hi = hexc("f5cf72")
    seam = hexc("7a4924")
    n = fbm_tile(6, 311, 4, 0.55)
    col = np.zeros((N, N, 3), dtype=np.float32)
    rows = 8
    cols = 8
    rh = N // rows
    cw = N // cols
    for r in range(rows):
        y0 = r * rh
        off = (r % 2) * (cw // 2)
        for yy in range(rh):
            v = yy / float(rh)
            for xx in range(N):
                lx = (xx - off) % cw
                u = (lx - cw * 0.5) / (cw * 0.5)
                curve = 0.78 + 0.18 * (1.0 - u * u)
                sh = gold_a if ((xx - off) // cw + r) % 2 == 0 else gold_b
                if v > curve:
                    c = seam
                elif v > curve - 0.16:
                    c = sh * 0.45 + hi * 0.55
                else:
                    c = sh * (0.86 + 0.22 * (1.0 - v))
                col[y0 + yy, xx] = c
    col = col * (0.86 + 0.28 * n[..., None])
    save_rgb("gold_roof", col)


def cobble_path() -> None:
    # Soft organic flagstone paving (Summer Forest / Artisans) — muted warm cream/grey stones, no harsh grid!
    edge, shade, dy = voronoi_stones(34, 241)
    n = fbm_tile(8, 242, 4, 0.55)
    stone_c = hexc("d6cdb8")
    moss_seam = hexc("6c8266")
    st = stone_c[None, None, :] * shade[..., None] * (0.88 + 0.22 * n[..., None])
    st *= (1.0 + np.clip(-dy * 6.0, -0.10, 0.12)[..., None])
    m_blend = np.clip(edge * 1.1, 0.0, 1.0)
    m_blend = m_blend * m_blend * (3.0 - 2.0 * m_blend)
    col = moss_seam[None, None, :] * (1.0 - m_blend[..., None]) + st * m_blend[..., None]
    save_rgb("cobble_path", col)


def cliff_rock() -> None:
    # Painterly Spyro earthy brown-lavender cliff rock (Image 1 top-right, Image 6, Image 7, Image 8)
    base = hexc("8c746e")
    warm = hexc("b39074")
    deep = hexc("5c4c64")
    n1 = fbm_tile(4, 401, 4, 0.58)
    n2 = fbm_tile(10, 402, 3, 0.55)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / float(N)
    # Soft striated vertical/diagonal crag shading
    crag = 0.5 + 0.5 * np.sin((xx * 6.0 + n1 * 2.2) * math.pi)
    col = base[None, None, :] * (0.82 + 0.34 * n2[..., None])
    col = col * (1.0 - crag[..., None] * 0.38) + warm[None, None, :] * (crag[..., None] * 0.38)
    col = col * (1.0 - (1.0 - n1[..., None]) * 0.38) + deep[None, None, :] * ((1.0 - n1[..., None]) * 0.38)
    save_rgb("cliff_rock", col)


def tree_foliage() -> None:
    # Lush Summer Forest painted clustered leaf canopy (Image 3 top-right! Olive-gold & emerald leaf clusters)
    edge, shade, dy = voronoi_stones(85, 501)
    n = fbm_tile(8, 502, 3, 0.55)
    leaf_hi = hexc("b6b834")
    leaf_mid = hexc("6c8a28")
    leaf_lo = hexc("355422")
    c_blend = np.clip((shade - 0.84) / 0.28, 0.0, 1.0)
    col = leaf_mid[None, None, :] * (1.0 - c_blend[..., None]) + leaf_hi[None, None, :] * c_blend[..., None]
    col *= (0.88 + 0.24 * n[..., None])
    # Dark leafy depth between clusters
    m = np.clip(edge * 1.2, 0.0, 1.0)
    col = leaf_lo[None, None, :] * (1.0 - m[..., None] * 0.72) + col * (0.28 + 0.72 * m[..., None])
    save_rgb("tree_foliage", col)


def tree_bark() -> None:
    # Warm gnarled painterly wood bark
    base = hexc("6e4a32")
    hi = hexc("996e4c")
    deep = hexc("3f281c")
    n1 = fbm_tile(6, 511, 4, 0.58)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / float(N)
    grain = 0.5 + 0.5 * np.sin((xx * 18.0 + n1 * 3.5) * math.pi)
    col = base[None, None, :] * (1.0 - grain[..., None] * 0.35) + hi[None, None, :] * (grain[..., None] * 0.35)
    col = col * (0.7 + 0.3 * n1[..., None]) + deep[None, None, :] * (0.3 * (1.0 - n1[..., None]))
    save_rgb("tree_bark", col)


def wood_chest() -> None:
    # Storybook woven wicker & banded warm oak planks
    plank_a = hexc("b37338")
    plank_b = hexc("965b28")
    hi = hexc("d69a54")
    seam = hexc("543018")
    brass = hexc("dfb248")
    n = fbm_tile(10, 521, 3, 0.55)
    col = np.zeros((N, N, 3), dtype=np.float32)
    for y in range(N):
        pid = y // 32
        base = plank_a if pid % 2 == 0 else plank_b
        col[y, :] = base * (0.88 + 0.24 * n[y, :, None])
        if y % 32 < 2:
            col[y, :] = seam
        elif y % 32 < 5:
            col[y, :] = hi
    for bx in range(10, 22):
        col[:, bx] = brass * (0.85 + 0.25 * math.sin((bx - 10) / 12.0 * math.pi))
    for bx in range(N - 22, N - 10):
        col[:, bx] = brass * (0.85 + 0.25 * math.sin((bx - (N - 22)) / 12.0 * math.pi))
    save_rgb("wood_chest", col)


def waterfall() -> None:
    # Soft painterly Summer Forest cerulean-emerald translucent caustics & silky waterfall foam
    deep = hexc("1e6f94")
    mid = hexc("3ab6cc")
    foam = hexc("c8f7ff")
    n1 = fbm_tile(6, 601, 4, 0.58)
    n2 = fbm_tile(12, 602, 3, 0.55)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / float(N)
    # Soft organic caustic web instead of cartoon zigzags!
    web = np.abs(np.sin((xx * 6.0 + n1 * 2.6) * math.pi) * np.cos((yy * 4.0 + n2 * 2.2) * math.pi))
    caustic = np.clip((1.0 - web) ** 2.6, 0.0, 1.0)
    col = deep[None, None, :] * (1.0 - n1[..., None] * 0.65) + mid[None, None, :] * (n1[..., None] * 0.65)
    col = col * (1.0 - caustic[..., None] * 0.58) + foam[None, None, :] * (caustic[..., None] * 0.58)
    save_rgb("waterfall", col)


def supercharge_strip() -> None:
    # Glowing cyan-and-gold Spyro chevron runestone strip on deep indigo carved stone
    bg = hexc("2a2f6e")
    trim = hexc("e8bd4a")
    cyan = hexc("52f0ff")
    white = hexc("e6ffff")
    n = fbm_tile(8, 701, 3, 0.5)
    col = bg[None, None, :] * (0.85 + 0.28 * n[..., None])
    col[:, 0:16] = trim
    col[:, N - 16:N] = trim
    yy, xx = np.mgrid[0:N, 0:N]
    dx = np.abs(xx - (N * 0.5))
    cy = (yy + (dx * 0.85).astype(np.int32)) % 64
    chev = (cy >= 18) & (cy <= 38) & (xx >= 18) & (xx < N - 18)
    core = (cy >= 24) & (cy <= 32) & (xx >= 22) & (xx < N - 22)
    col = np.where(chev[..., None], cyan[None, None, :], col)
    col = np.where(core[..., None], white[None, None, :], col)
    save_rgb("supercharge_strip", col)


def crystal_facet() -> None:
    # Translucent shimmering Spyro crystal facet texture
    base = hexc("28c2c8")
    hi = hexc("9cfcf8")
    n = fbm_tile(6, 711, 3, 0.5)
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / float(N)
    diag = np.abs(((xx + yy) * 4.0) % 1.0 - 0.5) * 2.0
    glint = np.clip((1.0 - diag) ** 3.0, 0.0, 1.0)
    col = base[None, None, :] * (0.82 + 0.34 * n[..., None])
    col = col * (1.0 - glint[..., None] * 0.65) + hi[None, None, :] * (glint[..., None] * 0.65)
    save_rgb("crystal_facet", col)


if __name__ == "__main__":
    meadow_grass()
    castle_sandstone()
    gothic_trim()
    turret_roof()
    gold_roof()
    cobble_path()
    cliff_rock()
    tree_foliage()
    tree_bark()
    wood_chest()
    waterfall()
    supercharge_strip()
    crystal_facet()
    print("Painterly PS1 Spyro 256x256 textures generated cleanly.")
