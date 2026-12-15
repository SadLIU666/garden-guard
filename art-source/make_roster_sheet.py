# -*- coding: utf-8 -*-
# 21 个角色的总览图：renders/contact_sheet.png（每张下方写中文名）
import os
from PIL import Image, ImageDraw, ImageFont
R = "/workspace/garden-guard-3d/renders"
GROUPS = [("植物", [("dew", "晨露花"), ("burr", "刺球藤"), ("shell", "石壳瓜"), ("frost", "冰霜蕨"), ("chili", "辣椒炮"), ("puff", "蒲公英炮手"),
                   ("vine", "藤鞭草"), ("bell", "雷铃花"), ("bubble", "泡泡莲"), ("hive", "蜂巢树")]),
          ("害虫", [("snail", "慢吞蜗牛"), ("ant", "疾行蚂蚁"), ("beetle", "硬壳甲虫"), ("hopper", "跳跳蝗虫"), ("weevil", "铁甲象鼻虫"),
                   ("caterpillar", "分裂毛虫"), ("moth", "夜蛾"), ("ladybug", "盾甲瓢虫"), ("spider", "织网蜘蛛")]),
          ("首领与道具", [("king", "蝗虫大王"), ("cart", "喷水小车")])]
FONT = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
def font(sz):
    for idx in (2, 0):
        try: return ImageFont.truetype(FONT, sz, index=idx)
        except Exception: pass
    return ImageFont.load_default()
CW, CH_, LAB, PAD, COLS = 360, 360, 56, 18, 5
rows = []
for g, items in GROUPS:
    rows.append(("title", g))
    for i in range(0, len(items), COLS): rows.append(("items", items[i:i+COLS]))
H = 120 + sum(70 if k == "title" else CH_ + LAB + PAD for k, _ in rows)
W = PAD + COLS*(CW + PAD)
sheet = Image.new("RGB", (W, H), (34, 44, 36)); d = ImageDraw.Draw(sheet)
d.text((PAD + 6, 22), "花园守卫战 · 21 个原创角色", font=font(60), fill=(255, 244, 200))
y = 120
for kind, data in rows:
    if kind == "title":
        d.text((PAD + 6, y + 8), data, font=font(40), fill=(255, 215, 120)); y += 70; continue
    for i, (key, cn) in enumerate(data):
        x = PAD + i*(CW + PAD)
        im = Image.open(os.path.join(R, key + ".png")).convert("RGB").resize((CW, CH_), Image.LANCZOS)
        sheet.paste(im, (x, y)); d.rectangle((x - 1, y - 1, x + CW, y + CH_), outline=(235, 225, 185), width=2)
        f = font(34); tw = d.textlength(cn, font=f); d.text((x + (CW - tw)/2, y + CH_ + 8), cn, font=f, fill=(255, 244, 214))
    y += CH_ + LAB + PAD
out = os.path.join(R, "contact_sheet.png"); sheet.save(out); print("saved", out, sheet.size)
