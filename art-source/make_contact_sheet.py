# -*- coding: utf-8 -*-
# 把 5 张关卡渲染拼成总览图，每张下面写中文关卡名。
import os, sys
from PIL import Image, ImageDraw, ImageFont
R = "/workspace/garden-guard-3d/renders/scenes"
PREFIX = sys.argv[1] if len(sys.argv) > 1 else ""
LEVELS = [("level1_morning", "第 1 关 · 清晨菜园"), ("level2_afternoon", "第 2 关 · 午后花圃"), ("level3_dusk", "第 3 关 · 黄昏果园"),
          ("level4_greenhouse", "第 4 关 · 月夜温室"), ("level5_boss", "第 5 关 · 蝗虫大王")]
FONT = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
def font(sz):
    for idx in (2, 0):
        try: return ImageFont.truetype(FONT, sz, index=idx)
        except Exception: pass
    return ImageFont.load_default()
W, H, PAD, LAB = 960, 540, 28, 84
COLS, ROWS = 2, 3
sheet = Image.new("RGB", (PAD + COLS * (W + PAD), 150 + ROWS * (H + LAB + PAD)), (30, 38, 30))
d = ImageDraw.Draw(sheet)
d.text((PAD, 34), "花园守卫战 · 关卡场景总览", font=font(64), fill=(255, 244, 200))
d.text((PAD + 6, 116), "Garden Guard · 3D Level Scenes (Blender 5.3.1, Cycles)", font=font(24), fill=(190, 210, 180))
f = font(46)
for i, (key, cn) in enumerate(LEVELS):
    c, r = i % COLS, i // COLS
    x = PAD + c * (W + PAD); y = 150 + r * (H + LAB + PAD)
    im = Image.open(os.path.join(R, PREFIX + key + ".png")).convert("RGB").resize((W, H), Image.LANCZOS)
    sheet.paste(im, (x, y))
    d.rectangle((x - 2, y - 2, x + W + 1, y + H + 1), outline=(240, 230, 190), width=2)
    tw = d.textlength(cn, font=f)
    d.text((x + (W - tw) / 2, y + H + 14), cn, font=f, fill=(255, 244, 210))
# 第 6 格放说明
x = PAD + 1 * (W + PAD); y = 150 + 2 * (H + LAB + PAD)
d.rounded_rectangle((x, y, x + W, y + H), radius=24, fill=(44, 56, 42), outline=(240, 230, 190), width=2)
lines = ["原创角色 · 原创场景", "21 个 3D 角色模型 (.glb 可导入 Godot)", "每关一个 Blender 场景 · 每条车道有喷水小车", "透视镜头 · 天空光 · 景深 · 柔和阴影"]
for k, t in enumerate(lines):
    d.text((x + 50, y + 80 + k * 96), t, font=font(40 if k else 52), fill=(255, 244, 210) if k else (255, 220, 120))
out = os.path.join(R, ("fast_" if PREFIX else "") + "scenes_contact_sheet.png")
sheet.save(out)
print("saved", out, sheet.size)
