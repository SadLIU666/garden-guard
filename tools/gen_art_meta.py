#!/usr/bin/env python3
# 从 garden-guard-3d 的 sprites.json 生成 scripts/art_meta.gd（含 body_w / bbox）
import json, os
from PIL import Image
SRC = "/workspace/garden-guard-3d/game_assets/sprites"
OUT = "/workspace/garden-guard/scripts/art_meta.gd"
d = json.load(open(os.path.join(SRC, "sprites.json")))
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
    lines.append('\t"%s": {"frames": [%s], "atk": [%s], "anchor": Vector2(%.1f, %.1f), "size": Vector2(%d, %d), "body_w": %d, "bbox": Rect2(%d, %d, %d, %d)},' % (
        k, fr, at, v["anchor"][0], v["anchor"][1], v["size"][0], v["size"][1], w, bb[0], bb[1], w, h))
lines.append("}")
lines.append('const BGS := ["level1_morning", "level2_afternoon", "level3_dusk", "level4_greenhouse", "level5_boss"]')
open(OUT, "w").write("\n".join(lines) + "\n")
print("wrote", len(d), "sprites")
