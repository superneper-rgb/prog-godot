# FOINT WAREHOUSE slice: turns a bake (F:/prog-godot-cache/fwh/out/<zone>.pkl and its lightmaps) into what the game loads: assets/fwh/<zone>.bin (meshes) and assets/fwh/<zone>_lm.png (the lightmap:
# rgb the light, alpha the alarm's, both square-rooted over 0..LMAX).
#   python tools/fwh/pack.py avg            the colours surfaces bounce (before a bake), and the textures' import settings
#   python tools/fwh/pack.py roof dispatch  (after it)
import json, os, pickle, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

OUT = "F:/prog-godot-cache/fwh/out/"
DST = "F:/prog-godot/assets/fwh/"
TEX = DST + "tex/"
LMAX = 4.0

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/fwh/%s"

[params]

compress/mode=%d
compress/high_quality=true
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=%s
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""


def write_import(rel, mode, mips):
    p = DST + rel + ".import"
    if os.path.exists(p):
        s = open(p, encoding="utf-8").read()
        want = {"compress/mode=": "compress/mode=%d" % mode, "mipmaps/generate=": "mipmaps/generate=%s" % ("true" if mips else "false"), "process/fix_alpha_border=": "process/fix_alpha_border=false",
                "compress/high_quality=": "compress/high_quality=true", "detect_3d/compress_to=": "detect_3d/compress_to=0"}
        lines = []
        for l in s.split("\n"):
            for k, v in want.items():
                if l.startswith(k):
                    l = v
            lines.append(l)
        n = "\n".join(lines)
        if n != s:
            open(p, "w", encoding="utf-8", newline="\n").write(n)
        return
    open(p, "w", encoding="utf-8", newline="\n").write(IMPORT % (rel, mode, "true" if mips else "false"))


def avg():
    os.makedirs(OUT, exist_ok=True)
    out = {}
    for f in os.listdir(TEX):
        if f.endswith(".png"):
            a = np.asarray(Image.open(TEX + f).convert("RGB"), np.float32) / 255.0
            lin = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
            out[f[:-4]] = [float(v) for v in lin.reshape(-1, 3).mean(0)]
            write_import("tex/" + f, 2, True)
    json.dump(out, open(OUT + "avg.json", "w"))
    print("avg", len(out))


def enc(v):
    return np.sqrt(np.clip(v / LMAX, 0, 1))


def soft(v):
    """A lamp's own housing can bake far past white: bend what is over 1.4 down."""
    m = v.max(-1, keepdims=True)
    k = np.where(m > 1.4, (1.4 + (m - 1.4) * 0.22) / np.maximum(m, 1e-4), 1.0)
    return v * k


def denoise(a):
    """The bake's grain: fireflies out by a median, then an edge-stopping wavelet (a-trous) that smooths flat light and keeps shadows' edges. How far apart two neighbours may be and still mix follows how
    grainy the light is round there (dark corners have the most); the black gaps between faces are nobody's neighbour."""
    med = np.stack([ndi.median_filter(a[..., k], 3) for k in range(3)], 2)
    fire = a.max(2, keepdims=True) > med.max(2, keepdims=True) * 1.5 + 0.03
    c = np.where(fire, med, a).astype(np.float32)
    ok = (a.max(2) > 1e-4).astype(np.float32)                       # texels of a face

    def around(v, r):
        return ndi.gaussian_filter(v * ok, r) / np.maximum(ndi.gaussian_filter(ok, r), 1e-3)
    l0 = np.sqrt(np.maximum(c.mean(2), 0.0))
    grain = np.sqrt(np.maximum(around((l0 - around(l0, 1.6)) ** 2, 4.0), 0.0))
    kern = [1 / 16, 1 / 4, 3 / 8, 1 / 4, 1 / 16]
    for step, sig, gr in ((1, 0.22, 3.2), (2, 0.17, 2.4), (4, 0.13, 1.6), (8, 0.09, 1.0)):
        l0 = np.sqrt(np.maximum(c.mean(2), 0.0))
        tol = sig * (0.12 + l0) + gr * grain
        acc = np.zeros_like(c)
        wsum = np.full(c.shape[:2], 1e-6, np.float32)
        for dy in range(-2, 3):
            for dx in range(-2, 3):
                o = (dy * step, dx * step)
                q = np.roll(c, o, (0, 1))
                l1 = np.roll(l0, o, (0, 1))
                w = kern[dy + 2] * kern[dx + 2] * np.exp(-((l1 - l0) / tol) ** 2) * np.roll(ok, o, (0, 1))
                acc += q * w[..., None]
                wsum += w
        c = np.where(ok[..., None] > 0, acc / wsum[..., None], c)
    return c


def pack(zone):
    d = pickle.load(open(OUT + zone + ".pkl", "rb"))
    res = d["res"]
    if res:
        base = np.load(OUT + zone + "_lm_base.npy").astype(np.float32)
        base = np.nan_to_num(base)
        hole = base.sum(2) <= 0.0
        base = soft(denoise(base))
        ap = OUT + zone + "_lm_alarm.npy"
        al = denoise(np.nan_to_num(np.load(ap).astype(np.float32))).mean(2) if os.path.exists(ap) else np.zeros((res, res), np.float32)
        rgb = enc(base)
        a = 0.25 + 0.75 * enc(al)
        im = np.concatenate([rgb, a[..., None]], 2)
        # Blender's rows run from the bottom; the uv2 written are Blender's too, so the picture keeps its way up and the game flips v
        im = im[::-1]
        Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8)).save(DST + zone + "_lm.png")
        write_import(zone + "_lm.png", 0, False)
        print(zone, "lightmap mean %.3f max %.2f" % (base[~hole].mean(), base.max()))
    B = d["blobs"]
    surf, data, off = [], [], 0

    def put(a):
        nonlocal off
        b = a.tobytes()
        data.append(b)
        o = off
        off += len(b)
        return [o, len(b)]
    tv = 0
    for s in d["surf"]:
        n = s["n"]
        pos = np.frombuffer(B[s["pos"]], np.float32).reshape(-1, 3)
        nor = np.frombuffer(B[s["nor"]], np.float32).reshape(-1, 3)
        uv = np.frombuffer(B[s["uv"]], np.float32).reshape(-1, 2)
        edge = np.frombuffer(B[s["edge"]], np.float32)
        col = np.frombuffer(B[s["col"]], np.float32).reshape(-1, 3)
        q = np.frombuffer(B[s["quads"]], np.int32).reshape(-1, 4)
        kind = s["kind"]
        if kind == "lm":
            uv2 = np.frombuffer(B[s["uv2"]], np.float32).reshape(-1, 2).copy()
            uv2[:, 1] = 1.0 - uv2[:, 1]
            c4 = np.concatenate([edge[:, None], np.ones((n, 3), np.float32)], 1)
            keep = np.arange(n)
            inv = keep
        else:
            if kind in ("glow", "sign"):
                c4 = np.concatenate([enc(col), np.ones((n, 1), np.float32)], 1)
            else:
                lit = soft(np.frombuffer(B[s["lit"]], np.float32).reshape(-1, 3))
                alarm = np.frombuffer(B[s["alarm"]], np.float32).reshape(-1, 3).mean(1)
                c4 = np.concatenate([lit, alarm[:, None]], 1)
            key = np.concatenate([np.round(pos * 500), np.round(nor * 60), np.round(uv * 2048), edge[:, None]], 1).astype(np.int64)
            _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
            inv = inv.reshape(-1)
            m = len(first)
            acc = np.zeros((m, 4), np.float64)
            cnt = np.bincount(inv, minlength=m)[:, None]
            np.add.at(acc, inv, c4)
            c4 = (acc / cnt).astype(np.float32)
            if kind not in ("glow", "sign"):
                c4 = enc(c4)
            pos, nor, uv, edge = pos[first], nor[first], uv[first], edge[first]
            uv2 = np.stack([edge, np.zeros(m, np.float32)], 1)
        qq = inv[q]
        # two triangles a quad, turned the way Godot wants them (clockwise from the front); a triangle's fourth corner repeats its third
        t = np.concatenate([qq[:, [0, 2, 1]], qq[:, [0, 3, 2]]], 0)
        t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
        tv += len(pos)
        surf.append({"model": s.get("model", ""), "mat": s["mat"], "kind": kind, "nv": int(len(pos)), "ni": int(t.size), "pos": put(pos.astype(np.float32)), "nor": put(nor.astype(np.float32)), "uv": put(uv.astype(np.float32)),
                     "uv2": put(uv2.astype(np.float32)), "col": put(c4.astype(np.float32)), "idx": put(t.astype(np.int32))})
    js = json.dumps({"zone": zone, "surf": surf}).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    with open(DST + zone + ".bin", "wb") as f:
        f.write(b"FWH2" + np.uint32(len(js)).tobytes() + js)
        for b in data:
            f.write(b)
    print(zone, "vertices", tv, "bytes", off)


def env(zone):
    """The room's panorama (bake.py --pano .../<zone>_pano.exr) as the little blurred picture its shiny surfaces reflect: +z in the middle, +x right of it."""
    a = np.load(OUT + zone + "_pano.npy")[:, ::-1]
    a = ndi.gaussian_filter(a, (3.0, 3.0, 0), mode=("nearest", "wrap", "nearest"))
    a = a * 1.1
    a = a / (1.0 + a * 0.45)                                       # lamps bend over, they do not clip
    im = Image.fromarray((np.clip(np.where(a <= 0.0031308, a * 12.92, 1.055 * np.maximum(a, 1e-6) ** (1 / 2.4) - 0.055), 0, 1) * 255 + 0.5).astype(np.uint8))
    im.resize((256, 128), Image.LANCZOS).save(DST + zone + "_env.png")
    write_import(zone + "_env.png", 3, True)
    print("wrote", zone + "_env.png", "mean", round(float(a.mean()), 3))


if __name__ == "__main__":
    for a in sys.argv[1:]:
        if a == "avg":
            avg()
        elif a.startswith("env:"):
            env(a[4:])
        else:
            pack(a)
