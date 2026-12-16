#!/usr/bin/env python3
# 中文字体子集：保留现有字符 + 脚本里出现的所有字符（v2.0 新植物/害虫名字等）
# 用法：tools/subset_fonts.py   （完整字体在 /workspace/garden-guard-fonts-full）
import glob, os, subprocess
from fontTools.ttLib import TTFont
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
FULL = "/workspace/garden-guard-fonts-full"
chars = set()
for f in glob.glob(os.path.join(ROOT, "scripts", "*.gd")) + glob.glob(os.path.join(ROOT, "*.md")):
    chars |= set(open(f, encoding="utf-8").read())
for name in ("NotoSansCJKsc-Regular.otf", "NotoSansCJKsc-Bold.otf"):
    cur = os.path.join(ROOT, "fonts", name)
    keep = set(TTFont(cur).getBestCmap().keys()) | {ord(c) for c in chars if ord(c) >= 32}
    uni = ",".join("U+%04X" % u for u in sorted(keep))
    tmp = cur + ".new"
    subprocess.run(["pyftsubset", os.path.join(FULL, name), "--unicodes=" + uni, "--output-file=" + tmp, "--layout-features=*", "--no-hinting"], check=True)
    os.replace(tmp, cur)
    print(name, len(keep), os.path.getsize(cur))
