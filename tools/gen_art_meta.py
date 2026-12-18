#!/usr/bin/env python3
# 从 garden-guard-3d 的 sprites.json 生成 scripts/art_meta.gd（含 body_w / bbox）
import json, os
from PIL import Image
SRC = "/workspace/garden-guard-3d/game_assets/sprites"
OUT = "/workspace/garden-guard/scripts/art_meta.gd"
d = json.load(open(os.path.join(SRC, "sprites.json")))
# emit.json：由 garden-guard-3d/scripts/gg_emit.py 从 3D 模型投影得到的每帧挂点（发射口/身体中心/头顶），精灵像素坐标
E = json.load(open(os.path.join(SRC, "emit.json"))) if os.path.exists(os.path.join(SRC, "emit.json")) else {}
E["ladybug_noshield"] = E.get("ladybug", {})
# v2.0：第四批植物 / 害虫（单独的 sprites_v2.json / emit_v2.json）
if os.path.exists(os.path.join(SRC, "sprites_v2.json")):
    d.update(json.load(open(os.path.join(SRC, "sprites_v2.json"))))
if os.path.exists(os.path.join(SRC, "emit_v2.json")):
    E.update(json.load(open(os.path.join(SRC, "emit_v2.json"))))
if os.path.exists(os.path.join(SRC, "sprites_v3.json")):
    d.update(json.load(open(os.path.join(SRC, "sprites_v3.json"))))
if os.path.exists(os.path.join(SRC, "emit_v3.json")):
    E.update(json.load(open(os.path.join(SRC, "emit_v3.json"))))
for var, base in (("dung_noball", "dung"), ("tortoise_nodome", "tortoise"), ("longhorn_noarmor", "longhorn")):
    if var not in E and base in E:
        E[var] = E[base]
def pts_of(k):
    e = E.get(k)
    if not e: return "{}"
    out = []
    for nm in e["frames"][0]:
        if nm == "top":
            out.append('"top": [%s]' % ", ".join("%.1f" % f["top"] for f in e["frames"]))
            continue
        out.append('"%s": [%s]' % (nm, ", ".join("Vector2(%.1f, %.1f)" % tuple(f[nm]) for f in e["frames"] if nm in f)))
        if e["atk"]:
            out.append('"%s_atk": [%s]' % (nm, ", ".join("Vector2(%.1f, %.1f)" % tuple(f[nm]) for f in e["atk"] if nm in f)))
    return "{" + ", ".join(out) + "}"
lines = ["extends RefCounted",
         "# 由 garden-guard-3d/scripts/gg_game_assets.py 渲染的 3D 精灵信息（自动生成）",
         "# body_w: 不透明部分宽度；bbox: 不透明部分的外框（精灵像素）",
         "const SPRITES := {"]
for k, v in d.items():
    im = Image.open(os.path.join(SRC, v["frames"][0])).convert("RGBA")
    a = im.getchannel("A").point(lambda p: 255 if p > 40 else 0)
    bb = a.getbbox() or (0, 0, im.width, im.height)
    w = bb[2] - bb[0]; h = bb[3] - bb[1]
    fr = ", ".join('"%s"' % f for f in v["frames"])
    at = ", ".join('"%s"' % f for f in v["atk"])
    lines.append('\t"%s": {"frames": [%s], "atk": [%s], "anchor": Vector2(%.1f, %.1f), "size": Vector2(%d, %d), "body_w": %d, "bbox": Rect2(%d, %d, %d, %d), "pts": %s},' % (
        k, fr, at, v["anchor"][0], v["anchor"][1], v["size"][0], v["size"][1], w, bb[0], bb[1], w, h, pts_of(k)))
lines.append("}")
lines.append('const BGS := ["level1_morning", "level2_afternoon", "level3_dusk", "level4_greenhouse", "level5_boss", "level6_pond", "level7_bamboo", "level8_roof", "level9_snow", "level10_lair", "level11_starlight", "level12_coral", "level13_cloud"]')
open(OUT, "w").write("\n".join(lines) + "\n")
print("wrote", len(d), "sprites")
