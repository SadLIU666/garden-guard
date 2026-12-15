#!/usr/bin/env python3
# 生成 v1.2 木纹+叶子风格的界面贴图（9 宫格木框、小木牌、叶子装饰）
import numpy as np, math, os, sys
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1] if len(sys.argv) > 1 else "art/ui"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
SS = 4

def grain(h, w, horiz=True, base=(150, 98, 52), seed=0):
    r = np.random.default_rng(seed)
    if not horiz:
        return grain(w, h, True, base, seed).transpose(1, 0, 2)
    y = np.arange(h)[:, None].astype(np.float32)
    x = np.arange(w)[None, :].astype(np.float32)
    n = r.normal(0, 1, (h // 8 + 2, w // 64 + 2)).astype(np.float32)
    n = np.array(Image.fromarray(n).resize((w, h), Image.BICUBIC))
    lines = np.sin(y * 0.09 + n * 2.2 + np.sin(x * 0.004) * 1.5)
    fine = r.normal(0, 1, (h, w // 16 + 1)).astype(np.float32)
    fine = np.array(Image.fromarray(fine).resize((w, h), Image.BILINEAR))
    k = 1.0 + 0.10 * lines + 0.05 * fine
    img = np.stack([base[0] * k, base[1] * k, base[2] * k], -1)
    return np.clip(img, 0, 255)

def rrect_mask(w, h, x0, y0, x1, y1, rad):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle([x0, y0, x1, y1], rad, fill=255)
    return np.array(m).astype(np.float32) / 255.0

def frame(name, S, B, R, inner=(248, 236, 200), base=(150, 98, 52), pegs=True, inner_r=None):
    W = S * SS; b = B * SS; r = R * SS
    gh = grain(W, W, True, base, 1)
    gv = grain(W, W, False, base, 2)
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
    dx = np.minimum(xx, W - 1 - xx); dy = np.minimum(yy, W - 1 - yy)
    use_h = (dy < dx)[..., None]
    wood = np.where(use_h, gh, gv)
    outer = rrect_mask(W, W, 0, 0, W - 1, W - 1, r)
    inn = rrect_mask(W, W, b, b, W - 1 - b, W - 1 - b, (inner_r if inner_r is not None else max(R - B + 6, 8)) * SS)
    # 木框立体感：外缘高光、内缘暗线
    d = np.minimum(dx, dy)
    shade = 1.0 + 0.22 * np.clip(1 - d / (b * 0.35), 0, 1) * (yy < W / 2) - 0.18 * np.clip(1 - d / (b * 0.35), 0, 1) * (yy >= W / 2)
    wood = wood * shade[..., None]
    edge_out = np.clip(1 - (d) / (3 * SS), 0, 1)
    wood = wood * (1 - 0.55 * edge_out[..., None])
    # 内衬：羊皮纸色 + 细噪点 + 内阴影
    pn = np.array(Image.fromarray(rng.normal(0, 1, (W // 6, W // 6)).astype(np.float32)).resize((W, W), Image.BICUBIC))
    paper = np.stack([inner[0] + pn * 3, inner[1] + pn * 3, inner[2] + pn * 3], -1)
    di = np.maximum(0, d - b)
    ish = np.clip(1 - di / (7 * SS), 0, 1)
    paper = paper * (1 - 0.18 * ish[..., None])
    img = np.where(inn[..., None] > 0.5, paper, wood)
    # 内缘深色描边
    ring = np.clip(inn * (1 - rrect_mask(W, W, b + 2 * SS, b + 2 * SS, W - 1 - b - 2 * SS, W - 1 - b - 2 * SS, max(R - B + 4, 6) * SS)), 0, 1)
    img = img * (1 - 0.5 * ring[..., None]) + np.array([90, 55, 25]) * 0.5 * ring[..., None]
    a = outer
    im = Image.fromarray(np.dstack([np.clip(img, 0, 255), a * 255]).astype(np.uint8), "RGBA")
    if pegs:
        dr = ImageDraw.Draw(im)
        for cx, cy in [(b * 0.55, b * 0.55), (W - b * 0.55, b * 0.55), (b * 0.55, W - b * 0.55), (W - b * 0.55, W - b * 0.55)]:
            rr = b * 0.2
            dr.ellipse([cx - rr, cy - rr + SS, cx + rr, cy + rr + SS], fill=(60, 35, 15, 160))
            dr.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(196, 140, 70, 255), outline=(95, 58, 25, 255), width=SS)
            dr.ellipse([cx - rr * 0.5, cy - rr * 0.6, cx - rr * 0.05, cy - rr * 0.15], fill=(235, 200, 140, 200))
    im = im.resize((S, S), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"))

def leaf_poly(cx, cy, L, Wd, ang):
    pts = []
    for i in range(41):
        t = i / 40.0
        w = math.sin(math.pi * t) ** 0.8 * Wd * (1 - 0.25 * t)
        pts.append((t * L, w))
    for i in range(40, -1, -1):
        t = i / 40.0
        w = math.sin(math.pi * t) ** 0.8 * Wd * (1 - 0.25 * t)
        pts.append((t * L, -w))
    ca, sa = math.cos(ang), math.sin(ang)
    return [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]

def leaves(name, W0, H0, specs, stem=None, flower=None):
    W = W0 * SS; H = H0 * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    if stem:
        dr.line([(x * SS, y * SS) for x, y in stem], fill=(70, 110, 40, 255), width=4 * SS, joint="curve")
    for (cx, cy, L, Wd, ang, col) in specs:
        cx *= SS; cy *= SS; L *= SS; Wd *= SS
        poly = leaf_poly(cx, cy, L, Wd, ang)
        # 阴影
        dr.polygon([(x + 2 * SS, y + 3 * SS) for x, y in poly], fill=(30, 50, 15, 90))
        lay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ld = ImageDraw.Draw(lay)
        ld.polygon(poly, fill=col + (255,), outline=tuple(int(c * 0.55) for c in col) + (255,), width=int(2.2 * SS))
        # 一侧亮一侧暗：叶脉两边的明暗
        ca, sa = math.cos(ang), math.sin(ang)
        half = [poly[i] for i in range(41)] + [(cx + L * ca, cy + L * sa), (cx, cy)]
        ld.polygon(half, fill=tuple(min(255, int(c * 1.16)) for c in col) + (255,))
        ld.line(poly + [poly[0]], fill=tuple(int(c * 0.55) for c in col) + (255,), width=int(2.2 * SS))
        # 主脉 + 侧脉
        vc = tuple(min(255, int(c * 1.35 + 30)) for c in col) + (255,)
        ld.line([(cx, cy), (cx + L * 0.92 * ca, cy + L * 0.92 * sa)], fill=vc, width=int(1.6 * SS))
        for k in range(1, 5):
            t = k / 5.5
            px, py = cx + L * t * ca, cy + L * t * sa
            w = math.sin(math.pi * t) ** 0.8 * Wd * (1 - 0.25 * t) * 0.75
            for s in (-1, 1):
                ex = px + (L * 0.12) * ca - s * w * sa
                ey = py + (L * 0.12) * sa + s * w * ca
                ld.line([(px, py), (ex, ey)], fill=vc, width=int(1.1 * SS))
        im.alpha_composite(lay)
    if flower:
        fx, fy, fr = [v * SS for v in flower]
        for i in range(5):
            a = i * math.tau / 5 - math.pi / 2
            px, py = fx + math.cos(a) * fr * 0.62, fy + math.sin(a) * fr * 0.62
            dr = ImageDraw.Draw(im)
            dr.ellipse([px - fr * 0.5, py - fr * 0.5, px + fr * 0.5, py + fr * 0.5], fill=(255, 236, 245, 255), outline=(200, 120, 150, 255), width=SS)
        dr.ellipse([fx - fr * 0.32, fy - fr * 0.32, fx + fr * 0.32, fy + fr * 0.32], fill=(255, 205, 60, 255), outline=(190, 130, 30, 255), width=SS)
    im = im.resize((W0, H0), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"))

frame("wood_panel", 192, 30, 34)
frame("wood_card", 96, 12, 18, inner=(250, 240, 208), base=(170, 116, 62), pegs=False, inner_r=8)
frame("wood_card_sel", 96, 12, 18, inner=(255, 246, 190), base=(214, 150, 50), pegs=False, inner_r=8)
frame("wood_card_off", 96, 12, 18, inner=(170, 165, 155), base=(120, 100, 80), pegs=False, inner_r=8)
frame("wood_bar", 96, 10, 16, inner=(120, 78, 40), base=(132, 84, 42), pegs=False, inner_r=8)
G1, G2, G3 = (96, 168, 64), (70, 140, 52), (122, 186, 80)
leaves("leaf_corner", 150, 110, [(30, 70, 105, 24, -0.55, G1), (34, 74, 80, 18, 0.25, G2), (26, 66, 62, 14, -1.25, G3)], stem=[(6, 96), (18, 84), (30, 72)], flower=(40, 66, 13))
leaves("leaf_single", 90, 50, [(6, 25, 80, 18, 0.0, G1)])

def log_disk(name, S=160):
    W = S * SS
    yy, xx = np.mgrid[0:W, 0:W].astype(np.float32)
    c = W / 2
    rr = np.sqrt((xx - c) ** 2 + (yy - c) ** 2)
    ang = np.arctan2(yy - c, xx - c)
    R = W * 0.47
    edge = R * (1 + 0.012 * np.sin(ang * 9) + 0.006 * np.sin(ang * 23))
    a = np.clip((edge - rr) / (1.5 * SS), 0, 1)
    bark = (rr > edge - 0.13 * R)
    wob = rr + 0.02 * R * np.sin(ang * 7) + 0.015 * R * np.sin(ang * 13 + 1)
    rings = 0.5 + 0.5 * np.sin(wob / R * 2 * math.pi * 6.5)
    base = np.array([226, 180, 118], np.float32)
    ringc = np.array([196, 142, 82], np.float32)
    wood = base[None, None] * (1 - rings[..., None] * 0.35) + ringc[None, None] * rings[..., None] * 0.35
    # 中心深色 + 高光
    wood *= (1 - 0.12 * np.clip(1 - rr / (0.12 * R), 0, 1))[..., None]
    hl = np.clip(1 - np.sqrt((xx - c * 0.75) ** 2 + (yy - c * 0.7) ** 2) / (0.6 * R), 0, 1)
    wood = wood + hl[..., None] * 25
    barkc = np.array([110, 70, 36], np.float32) * (1 + 0.15 * np.sin(ang * 40 + rr * 0.05))[..., None]
    img = np.where(bark[..., None], barkc, wood)
    ring_line = np.clip(1 - np.abs(rr - (edge - 0.13 * R)) / (1.2 * SS), 0, 1)
    img = img * (1 - 0.45 * ring_line[..., None])
    im = Image.fromarray(np.dstack([np.clip(img, 0, 255), a * 255]).astype(np.uint8), "RGBA").resize((S, S), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"))
log_disk("node_log")
print("ok")
