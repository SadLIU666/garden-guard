#!/usr/bin/env python3
# 精灵后处理：轻微锐化 + 1~2 像素（游戏内）柔和深色描边，让角色在草地上更清楚
# 用法: post_sprites.py SRC_DIR DST_DIR [文件...]
import sys, os, glob
from PIL import Image, ImageFilter, ImageChops
SRC, DST = sys.argv[1], sys.argv[2]
files = sys.argv[3:] or [os.path.basename(f) for f in glob.glob(os.path.join(SRC, "*.png"))]
SKIP = ("proj_", "cart")      # 子弹/小车本身很小，不描边
def post(im):
    im = im.convert("RGBA")
    r, g, b, a = im.split()
    rgb = Image.merge("RGB", (r, g, b)).filter(ImageFilter.UnsharpMask(radius=1.2, percent=70, threshold=2))
    # 描边：alpha 膨胀 3 像素再稍微模糊（精灵按 0.45 绘制 → 游戏里约 1.3 像素）
    grow = a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.0))
    ol = Image.new("RGBA", im.size, (28, 22, 16, 0))
    ol.putalpha(grow.point(lambda v: int(v * 0.6)))
    body = Image.merge("RGBA", (*rgb.split(), a))
    return Image.alpha_composite(ol, body)
os.makedirs(DST, exist_ok=True)
for f in files:
    im = Image.open(os.path.join(SRC, f))
    out = im.convert("RGBA") if f.startswith(SKIP) else post(im)
    out.save(os.path.join(DST, f), optimize=True)
print("post", len(files))
