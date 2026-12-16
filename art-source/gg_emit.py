# -*- coding: utf-8 -*-
# 计算每个角色每一帧的“发射点/挂点”在精灵图里的像素位置（不渲染，只做几何投影）
# 用法: blender -b -P gg_emit.py -- list            列出各植物部件
#       blender -b -P gg_emit.py -- emit             输出 game_assets/sprites/emit.json
import bpy, os, sys, math, json
from mathutils import Vector, Matrix
_src = open("/workspace/garden-guard-3d/scripts/gg_game_assets.py", encoding="utf-8").read()
_cut = _src.find("\nargv")
if _cut < 0: _cut = _src.find("\nif __name__")
A = {"__name__": "gg_assets_lib"}
exec(compile(_src[:_cut], "gg_game_assets.py", "exec"), A)
GM = A["GM"]
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

def setup(key):
    root = GM["build"](key, (0, 0, 0), 0.0)
    A["prep"](root, key)
    s = root.scale[0] * A["CHAR_SCALE"]; root.scale = (s, s, s)
    bpy.context.view_layer.update()
    return root

if args and args[0] == "list":
    GM["reset"]()
    for key in A["PLANTS"] + tuple(A["WALKERS"].keys()):
        root = setup(key)
        out = []
        for o in A["parts_of"](root):
            ws = [o.matrix_world @ v.co for v in o.data.vertices]
            c = sum(ws, Vector()) / max(1, len(ws))
            out.append("%s(%.2f,%.2f,%.2f)" % (A["short"](o, key), c.x, c.y, c.z))
        print("PARTS", key, " ".join(sorted(set(out))))
        for o in list(root.children_recursive) + [root]:
            bpy.data.objects.remove(o, do_unlink=True)


# 每个角色的挂点：名字 -> (部件, 方式)  方式: c=部件中心  f=部件最前端(屏幕最右)  b=最左  t=最上
EMIT = {
    "burr": {"muzzle": ("snout_hole", "f")}, "frost": {"muzzle": ("crystal_core", "c")},
    "puff": {"muzzle": ("seedball", "c")}, "thistle": {"muzzle": ("tuft", "c")},
    "reed": {"muzzle": ("lance_tip", "f")}, "glow": {"muzzle": ("cap", "f")},
    "cone": {"muzzle": ("pinecone", "c")}, "bubble": {"muzzle": ("bubble", "c")},
    "bell": {"muzzle": ("bell_inner", "c")}, "hive": {"muzzle": ("hive_entrance", "c")},
    "vine": {"muzzle": ("head", "f"), "tip": ("whip_tip", "c")}, "aloe": {"muzzle": ("heart", "c")},
    "mint": {"muzzle": ("head", "c")}, "dew": {"muzzle": ("dewdrop", "c")}, "twin": {"muzzle": ("dewdrop", "c")},
    "chili": {"muzzle": ("muzzle", "c")}, "thump": {"muzzle": ("fist", "c")}, "berry": {"muzzle": ("fuse_glow", "c")},
    "bamboo": {"muzzle": ("bam_eye", "c")}, "shell": {"muzzle": ("mouth", "c")},
    "spider": {"mouth": ("mouth", "c")}, "thief": {"carry": ("leaf", "c"), "mouth": ("mandible", "b")},
    "medic": {"mouth": ("cross", "c")}, "ladybug": {"shield": ("shield", "c")}, "leafbug": {"shield": ("umbrella", "c")},
}
EMIT.update(GM.get("V2_EMIT", {}))
LIMBS = ("leg", "antenna", "antenna_tip", "wing", "wing_vein", "thread", "web_ring", "web_spoke", "shin", "thigh", "leg_f", "leg_m",
         "tail", "umbrella", "umbrella_tip", "stick", "cape", "fore", "hind", "fore_edge", "hind_edge", "cercus", "claw", "digit", "arm", "hand",
         "shield", "shield_boss", "shield_rim", "shield_star", "proleg", "baby", "baby_eye", "baby_pupil", "baby_shine", "leaf", "leaf_stem", "leaf_vein")

def emit_char(key):
    root = setup(key)
    kind = GM["CHARS"][key][2]
    rotz = A["ROT_KEY"].get(key, A["ROT"].get(kind, 30))
    PPU = A["SPR_PPU"]; v_of = A["v_of"]; PL = A["PLANTS"]
    pts = []
    for o in A["parts_of"](root):
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    rot = Matrix.Rotation(math.radians(rotz), 4, 'Z')
    rp = [rot @ p for p in pts]
    us = [p.x for p in rp]; vs = [v_of(p) for p in rp]
    m = 0.6 if key in PL else 0.4
    u0, u1, v0, v1 = min(us) - m, max(us) + m, min(vs) - m, max(vs) + m
    if key == "vine": u1 += 0.8
    W = int(math.ceil((u1 - u0) * PPU / 2) * 2); H = int(math.ceil((v1 - v0) * PPU / 2) * 2)
    cu = (u0 + u1) / 2; cv = (v0 + v1) / 2
    root.rotation_euler = (0, 0, math.radians(rotz))
    base = {o.name: o.matrix_local.copy() for o in A["parts_of"](root)}
    def px(p):
        return (W / 2 + (p.x - cu) * PPU, H / 2 - (v_of(p) - cv) * PPU)
    def measure():
        bpy.context.view_layer.update()
        res = {}
        for nm, (part, mode) in EMIT.get(key, {}).items():
            vs2 = []
            for o in A["parts_of"](root):
                if A["short"](o, key) == part:
                    vs2 += [px(o.matrix_world @ v.co) for v in o.data.vertices]
            if not vs2: continue
            if mode == "c":
                q = (sum(a for a, b in vs2) / len(vs2), sum(b for a, b in vs2) / len(vs2))
            else:
                if mode == "f": vs2.sort(key=lambda a: -a[0])
                elif mode == "b": vs2.sort(key=lambda a: a[0])
                else: vs2.sort(key=lambda a: a[1])
                top = vs2[:max(1, len(vs2) // 12)]
                q = (sum(a for a, b in top) / len(top), sum(b for a, b in top) / len(top))
            res[nm] = [round(q[0], 1), round(q[1], 1)]
        body = []
        for o in A["parts_of"](root):
            if A["short"](o, key) in LIMBS and key not in PL: continue
            body += [px(o.matrix_world @ v.co) for v in o.data.vertices]
        xs = [a for a, b in body]; ys = [b for a, b in body]
        res["body"] = [round((min(xs) + max(xs)) / 2, 1), round((min(ys) + max(ys)) / 2, 1)]
        res["top"] = round(min(ys), 1)
        return res
    frames, atks = [], []
    n = A["IDLE_N"] if key in PL else (A["WALK_N"] if A["WALKERS"].get(key, 1) > 1 else 1)
    for f in range(n):
        for o in A["parts_of"](root): o.matrix_local = base[o.name].copy()
        if key in PL: A["plant_pose"](root, key, 2 * math.pi * f / n)
        elif n > 1: A["pose"](root, key, f, n)
        frames.append(measure())
    if key in A["SHOOTERS"]:
        for a in range(A["ATK_N"]):
            for o in A["parts_of"](root): o.matrix_local = base[o.name].copy()
            A["plant_pose"](root, key, 0.0, a)
            atks.append(measure())
    for o in list(root.children_recursive) + [root]:
        bpy.data.objects.remove(o, do_unlink=True)
    return {"size": [W, H], "anchor": [round(W / 2 + (0 - cu) * PPU, 1), round(H / 2 - (0 - cv) * PPU, 1)], "frames": frames, "atk": atks}

if args and args[0] == "emit":
    GM["reset"]()
    out = {}
    keys = args[1:] or (A["PLANTS"] + tuple(A["WALKERS"].keys()))
    for key in keys:
        out[key] = emit_char(key)
        print("EMIT", key, out[key]["size"], out[key]["anchor"], (out[key]["atk"] or out[key]["frames"])[-1], flush=True)
    json.dump(out, open(os.environ.get("GG_EMIT_OUT", "/workspace/garden-guard-3d/game_assets/sprites/emit.json"), "w"), indent=0)

