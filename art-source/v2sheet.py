import sys, os
from PIL import Image, ImageDraw
d = "/workspace/garden-guard-3d/game_assets/test_v2"
keys = sys.argv[2:]; out = sys.argv[1]
ims = []
for k in keys:
    p = os.path.join(d, k + "_0.png")
    if os.path.exists(p): ims.append((k, Image.open(p).convert("RGBA")))
cols = 5; cw = max(i.width for _, i in ims); ch = max(i.height for _, i in ims) + 16
rows = (len(ims) + cols - 1) // cols
sheet = Image.new("RGBA", (cols * cw, rows * ch), (118, 168, 88, 255))
dr = ImageDraw.Draw(sheet)
for n, (k, im) in enumerate(ims):
    x, y = (n % cols) * cw, (n // cols) * ch
    sheet.alpha_composite(im, (x + (cw - im.width) // 2, y + ch - 16 - im.height))
    dr.text((x + 4, y + ch - 14), k, fill=(0, 0, 0, 255))
sheet.convert("RGB").save(out, quality=88)
print(sheet.size)
