# -*- coding: utf-8 -*-
# 把 3D 模型/场景渲染成游戏用的素材（背景 + 角色精灵帧）。
# 用法:
#   blender -b -P gg_game_assets.py -- bg level1_morning [...]
#   blender -b -P gg_game_assets.py -- sprites [key ...]
#   blender -b -P gg_game_assets.py -- test key rotz [...]
import bpy, os, sys, math, json
from mathutils import Vector, Matrix

OUT = "/workspace/garden-guard-3d"
GA = os.path.join(OUT, "game_assets")
_src = open(os.path.join(OUT, "scripts", "gg_models.py"), encoding="utf-8").read()
_src = _src[:_src.index("argv = sys.argv")]
GM = {"__name__": "gg_models_lib"}
exec(compile(_src, "gg_models.py", "exec"), GM)

# ---- 游戏布局（必须和 game.gd 保持一致）----
PPU = 40.0                 # 游戏里 1 世界单位 = 40 像素
CWU, CHU = 2.5, 2.8        # 场景一格大小（世界单位）
CH_PX = 80.0               # 游戏一行高度（像素）
LAWN_X, LAWN_Y = 250.0, 215.0
VW, VH = 1280.0, 720.0
SIN_E = CH_PX / (CHU * PPU)            # 地面纵向压缩 = sin(仰角)
ELEV = math.asin(SIN_E)                # 相机仰角
PHI = math.pi / 2 - ELEV               # 相对竖直向下的俯仰
COSP, SINP = math.cos(PHI), math.sin(PHI)
UP = Vector((0, COSP, SINP)); FWD = Vector((0, SINP, -COSP))
TILE_TOP = 0.06
CHAR_SCALE = 1.45

def v_of(p):
    return p[1] * COSP + p[2] * SINP

def ortho_cam(name, cx, vc, ortho_scale, res):
    sc = bpy.context.scene
    cd = bpy.data.cameras.new(name); cd.type = 'ORTHO'; cd.ortho_scale = ortho_scale
    cd.clip_start = 0.1; cd.clip_end = 2000
    cam = bpy.data.objects.new(name, cd); sc.collection.objects.link(cam); sc.camera = cam
    cam.rotation_euler = (PHI, 0, 0)
    cam.location = Vector((cx, 0, 0)) + UP * vc - FWD * 120.0
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    return cam

# ---------------- 背景 ----------------
BG_EXPO_ADJ = {"level1_morning": 0.3, "level2_afternoon": 0.55, "level6_pond": 0.3, "level8_roof": 0.35, "level9_snow": 0.45}   # 白天两关稍微压暗，让格子更分明
def render_bg(level, scale=1.5, samples=48):
    bpy.ops.wm.open_mainfile(filepath=os.path.join(OUT, "scenes", level + ".blend"))
    sc = bpy.context.scene
    hidden = 0
    for o in sc.objects:
        r = o
        while r.parent: r = r.parent
        hide = r.name.startswith("GG_")
        n = o.name
        if n.startswith("fx_dew") or n.startswith("fx_seed") or n.startswith("fx_ice") or n.startswith("fx_blast"):
            hide = True
        if n.startswith("fx_") and o.type == 'MESH':
            p = o.matrix_world.translation
            if -12.0 < p.x < 12.0 and -7.8 < p.y < 7.8:
                hide = True
        if hide:
            o.hide_render = True; o.hide_viewport = True; hidden += 1
    print("hidden", hidden)
    # 板子后方/左侧的物体不投影到格子上，保证格子清晰
    for o in sc.objects:
        if o.type != 'MESH' or o.hide_render or o.name.startswith("gnd_"): continue
        bb = [o.matrix_world @ Vector(c) for c in o.bound_box]
        cy_ = sum(p.y for p in bb) / 8; cx_ = sum(p.x for p in bb) / 8
        if cy_ > 7.25 or cx_ < -11.45 or cx_ > 11.45:
            try: o.visible_shadow = False
            except Exception: pass
    sc.view_settings.exposure = sc.view_settings.exposure - 0.2 - BG_EXPO_ADJ.get(level, 0.0)
    # 相机：正交，网格与游戏像素坐标一一对应
    cx = (-4.5 * CWU) - (LAWN_X - VW / 2) / PPU          # x=-11.25 -> LAWN_X
    v_edge = 2.5 * CHU * COSP + TILE_TOP * SINP
    vc = v_edge - (VH / 2 - LAWN_Y) / PPU
    old = sc.camera
    cam = ortho_cam("GameCam", cx, vc, VW / PPU, (int(VW * scale), int(VH * scale)))
    if old: old.hide_render = True
    sc.cycles.samples = samples
    bpy.context.view_layer.update()
    # 校验格子中心投影
    from bpy_extras.object_utils import world_to_camera_view
    cells = []
    for r in range(5):
        row = []
        for c in range(9):
            p = Vector(((c - 4.0) * CWU, (2.0 - r) * CHU, TILE_TOP))
            q = world_to_camera_view(sc, cam, p)
            row.append([round(q.x * VW, 2), round((1 - q.y) * VH, 2)])
        cells.append(row)
    print("cell00", cells[0][0], "cell48", cells[4][8], "expect", LAWN_X + 50, LAWN_Y + 40, LAWN_X + 850, LAWN_Y + 360)
    os.makedirs(os.path.join(GA, "bg"), exist_ok=True)
    json.dump({"cells": cells}, open(os.path.join(GA, "bg", level + "_cells.json"), "w"))
    sc.render.filepath = os.path.join(GA, "bg", level + ".png")
    sc.render.image_settings.file_format = 'PNG'
    bpy.ops.render.render(write_still=True)

# ---------------- 角色精灵 ----------------
SPR_PPU = 80.0   # 精灵 2 倍分辨率，游戏里按 0.5 绘制
ROT = {"plant": 15, "pest": 30, "boss": 28, "extra": 0}

def sprite_world(samples):
    GM["world_setup"]((256, 256), samples)
    sc = bpy.context.scene
    g = bpy.data.objects.get("Ground")
    if g: bpy.data.objects.remove(g, do_unlink=True)
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.view_settings.exposure = -0.45
    sun = bpy.data.objects.get("Sun")
    if sun: sun.rotation_euler = (math.radians(40), 0, math.radians(-30))
    rim = bpy.data.lights.get("Rim")
    if rim: rim.energy = 650   # 更亮的轮廓光，让角色和草地分开
    sc.cycles.adaptive_threshold = 0.02

def parts_of(root):
    return [o for o in root.children_recursive if o.type == 'MESH']

def local_verts(o):
    return [o.matrix_local @ v.co for v in o.data.vertices]

def short(o, key):
    return o.name[len(key) + 1:].split(".")[0]

def rot_about(o, pivot, axis, ang):
    M = Matrix.Translation(pivot) @ Matrix.Rotation(ang, 4, axis) @ Matrix.Translation(-pivot)
    o.matrix_local = M @ o.matrix_local

def nearest(o, cands):
    c = sum((o.matrix_local @ Vector(b) for b in o.bound_box), Vector()) / 8.0
    best, bd = None, 1e9
    for l in cands:
        d = min((c - v).length for v in local_verts(l))
        if d < bd: best, bd = l, d
    return best

def pose(root, key, frame, nframes):
    """在根节点局部坐标里摆姿势（模型朝 -x 方向前进，z 向上，y 为纵深）。"""
    ph = 2 * math.pi * frame / nframes
    ps = parts_of(root)
    by = {}
    for o in ps: by.setdefault(short(o, key), []).append(o)
    legs = []
    for n in ("leg", "leg_f", "leg_m"):
        legs += by.get(n, [])
    if key in ("ant", "beetle", "weevil", "ladybug", "spider", "moth", "hopper", "king", "aphid", "pillbug", "dragonfly", "medic", "thief", "leafbug", "mole") and legs:
        # 附属关节跟随最近的腿
        attach = {}
        for n in ("knee",):
            for o in by.get(n, []):
                attach.setdefault(nearest(o, legs), []).append(o)
        legs_sorted = sorted(legs, key=lambda o: min(v.x for v in local_verts(o)))
        for i, l in enumerate(legs_sorted):
            vs = local_verts(l)
            piv = max(vs, key=lambda v: v.z)
            side = 1 if piv.y > 0 else -1
            par = (i // 2 if key != "spider" else i // 2) % 2
            off = math.pi if ((par == 0) == (side > 0)) else 0.0
            amp = 0.32 if key != "spider" else 0.26
            a = amp * math.sin(ph + off)
            lift = max(0.0, math.sin(ph + off)) * 0.06
            for o in [l] + attach.get(l, []):
                rot_about(o, piv, Vector((0, 1, 0)), a)
                o.matrix_local = Matrix.Translation(Vector((0, 0, lift))) @ o.matrix_local
    if key == "moth":
        wings = [o for n in ("fore", "hind", "fore_edge", "hind_edge") for o in by.get(n, [])]
        spots = [o for n in ("eyespot", "eyespot_c") for o in by.get(n, [])]
        body = by["body"][0]
        bc = sum((body.matrix_local @ Vector(b) for b in body.bound_box), Vector()) / 8.0
        grp = {w: [w] for w in wings}
        for s in spots:
            grp[nearest(s, [w for w in wings if w in by.get("fore", []) + by.get("hind", [])])].append(s)
        flap = 0.4 * math.sin(ph)
        for w in wings:
            c = sum((w.matrix_local @ Vector(b) for b in w.bound_box), Vector()) / 8.0
            side = 1 if c.y > bc.y else -1
            piv = Vector((c.x, bc.y, bc.z))
            for o in grp[w]:
                rot_about(o, piv, Vector((1, 0, 0)), side * flap)
    if key == "dragonfly":
        wings = by.get("wing", []) + by.get("wing_vein", [])
        body = by["thorax"][0]; bc = center(body)
        flap = 0.35 * math.sin(ph)
        for w in wings:
            c = center(w)
            side = 1 if c.y > bc.y else -1
            rot_about(w, Vector((c.x, bc.y, bc.z)), Vector((1, 0, 0)), side * flap)
    if key == "caterpillar":
        for o in ps:
            c = sum((o.matrix_local @ Vector(b) for b in o.bound_box), Vector()) / 8.0
            dz = 0.09 * max(0.0, math.sin(ph - c.x * 3.2))
            o.matrix_local = Matrix.Translation(Vector((0, 0, dz))) @ o.matrix_local
    if key == "snail":
        k = 0.06 * math.sin(ph)
        for o in ps:
            n = short(o, key)
            if n in ("foot", "neck", "stalk", "eyeball", "pupil", "shine", "smile"):
                c = sum((o.matrix_local @ Vector(b) for b in o.bound_box), Vector()) / 8.0
                if n == "foot":
                    o.matrix_local = Matrix.Translation(Vector((0.4, 0, 0))) @ Matrix.Scale(1 + k, 4, Vector((1, 0, 0))) @ Matrix.Translation(Vector((-0.4, 0, 0))) @ o.matrix_local
                else:
                    o.matrix_local = Matrix.Translation(Vector((-k * 1.2, 0, 0))) @ o.matrix_local

def center(o):
    return sum((o.matrix_local @ Vector(b) for b in o.bound_box), Vector()) / 8.0

MOTH_SPREAD = float(os.environ.get("GG_MOTH_SPREAD", "0.8"))

def prep(root, key):
    """渲染前对模型做的固定调整（不影响 .blend 源文件）。"""
    ps = parts_of(root)
    by = {}
    for o in ps: by.setdefault(short(o, key), []).append(o)
    if key == "moth":
        # 翅膀向两侧张开成 V 形，从斜上方能看到完整的翅面；绒毛改成灰紫色，轮廓更清楚
        wings = [o for n in ("fore", "hind", "fore_edge", "hind_edge") for o in by.get(n, [])]
        spots = [o for n in ("eyespot", "eyespot_c") for o in by.get(n, [])]
        body = by["body"][0]; bc = center(body)
        grp = {w: [w] for w in wings}
        for sp in spots:
            grp[nearest(sp, [w for w in wings if w in by.get("fore", []) + by.get("hind", [])])].append(sp)
        for w in wings:
            c = center(w)
            side = 1 if c.y > bc.y else -1
            piv = Vector((c.x, bc.y, bc.z))
            for o in grp[w]:
                rot_about(o, piv, Vector((1, 0, 0)), -side * MOTH_SPREAD)
        fm = GM["mat"]("moth_fluff_game", (0.55, 0.47, 0.68), 0.8)
        for n in ("fluff", "head_fluff"):
            for o in by.get(n, []):
                o.data.materials.clear(); o.data.materials.append(fm)
        wm = GM["mat"]("moth_wing_game", (0.48, 0.3, 0.72), 0.55)
        for n in ("fore", "hind"):
            for o in by.get(n, []):
                o.data.materials.clear(); o.data.materials.append(wm)

FLUTTER = ("petal", "petal_in", "leaf", "leaf_l", "leaf_r", "frond", "leaflet", "fluff", "seedfluff", "canopy",
           "base_leaf", "stem_leaf", "whip_leaf", "pad", "crown", "spark", "bubble", "bubble_hi", "curl", "sprout", "spike", "tuft", "needle", "baby_cap")

# v1.2：几何细节（叶脉/花瓣层/茎节/关节/分节/触角），合并进各部件网格
exec(compile(open(os.path.join(OUT, "scripts", "gg_detail.py"), encoding="utf-8").read(), "gg_detail.py", "exec"))
_prep_v11 = prep
def prep(root, key):
    _prep_v11(root, key)
    if os.environ.get("GG_NO_DETAIL") != "1":
        detail_pass(root, key, PLANTS_ALL)

def bend(ps, ang, hmax, sx=1.0, sz=1.0):
    """整体弯曲：越高的部件绕脚下转得越多，再做挤压/拉伸。"""
    for o in ps:
        c = center(o)
        k = max(0.0, min(1.2, c.z / hmax))
        a = ang * (0.35 + 0.65 * k)
        M = Matrix.Rotation(a, 4, Vector((0, 1, 0)))
        S = Matrix.Diagonal(Vector((sx, (sx + 1) / 2, sz, 1.0)))
        o.matrix_local = M @ S @ o.matrix_local

# v1.1 动画：待机 IDLE_N 帧、攻击 ATK_N 帧（蓄力→发射→后坐→回正）、害虫行走 WALK_N 帧；游戏里按固定帧率逐帧切换，不再交叉淡化
IDLE_N = int(os.environ.get("GG_IDLE_N", "8"))
ATK_N = 8
WALK_N = int(os.environ.get("GG_WALK_N", "8"))
FIRE_FRAME = 3   # 第 4 帧是发射帧（子弹/闪电/蜜蜂从这一帧的发射口出来）
ATK_CURVE = [-0.05, -0.115, -0.16, 0.2, 0.13, -0.035, 0.015, 0.0]
WHIP_CURVE = [0.12, 0.3, 0.45, 1.0, 0.85, 0.45, 0.15, 0.0]

def plant_pose(root, key, ph, atk=-1):
    ps = parts_of(root)
    hmax = max(max(v.z for v in local_verts(o)) for o in ps)
    # 叶片/花瓣各自轻轻摆动
    for idx, o in enumerate(ps):
        n = short(o, key)
        if n in FLUTTER:
            c = center(o)
            amp = 0.12 if n not in ("spike", "bubble", "bubble_hi") else 0.05
            rot_about(o, c, Vector((0, 0, 1)), amp * math.sin(ph + idx * 1.7))
            rot_about(o, c, Vector((1, 0, 0)), amp * 0.6 * math.cos(ph + idx * 2.3))
    if atk < 0:
        bend(ps, 0.07 * math.sin(ph), hmax, 1.0 - 0.015 * math.sin(2 * ph), 1.0 + 0.025 * math.sin(2 * ph))
    else:
        amt = ATK_CURVE[atk]
        if amt < 0:   # 蓄力：后仰 + 压扁
            k = -amt / 0.16
            bend(ps, amt, hmax, 1.0 + 0.1 * k, 1.0 - 0.14 * k)
        else:         # 发射：前冲 + 拉长，然后回正
            k = amt / 0.2
            bend(ps, amt, hmax, 1.0 - 0.07 * k, 1.0 + 0.1 * k)
    if key == "vine" and atk >= 0:
        whip = [o for o in ps if short(o, key).startswith("whip")]
        head = [o for o in ps if short(o, key) == "head"]
        hc = center(head[0]) if head else Vector((0, 0, 1.5))
        for o in whip:
            rot_about(o, hc, Vector((0, 1, 0)), WHIP_CURVE[atk])

PLANTS_ALL = PLANTS = ("dew", "burr", "shell", "frost", "chili", "puff", "vine", "bell", "bubble", "hive",
          "bamboo", "berry", "thistle", "mint", "aloe", "reed", "glow", "twin", "cone", "thump")
SHOOTERS = ("burr", "frost", "puff", "bell", "bubble", "hive", "vine", "dew", "thistle", "mint", "aloe", "reed", "glow", "twin", "cone", "thump")

# v1.1 细节增强：所有材质加环境光遮蔽（凹处自然变暗，形体更清楚）+ 细微凹凸噪声；植物的叶/花瓣加次表面散射（透光感）
SKIP_BUMP = ("eye", "pupil", "shine", "smile", "mouth", "glow", "hi")
def enhance_mat(m, sss):
    if m is None or m.get("gg_enh"): return
    m["gg_enh"] = 1
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF") if nt else None
    if b is None: return
    if b.inputs["Emission Strength"].default_value > 0.01: return
    nm = m.name.lower()
    if not b.inputs["Base Color"].is_linked:
        base = tuple(b.inputs["Base Color"].default_value)
        ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.samples = 8; ao.inputs["Distance"].default_value = 0.3
        mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = 'RGBA'
        mx.inputs[6].default_value = (base[0] * 0.5, base[1] * 0.5, base[2] * 0.5, 1.0)
        mx.inputs[7].default_value = base
        nt.links.new(ao.outputs["AO"], mx.inputs[0]); nt.links.new(mx.outputs[2], b.inputs["Base Color"])
    if not any(k in nm for k in SKIP_BUMP) and not b.inputs["Normal"].is_linked:
        nz = nt.nodes.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 38.0; nz.inputs["Detail"].default_value = 4.0
        bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.12; bp.inputs["Distance"].default_value = 0.015
        nt.links.new(nz.outputs["Fac"], bp.inputs["Height"]); nt.links.new(bp.outputs["Normal"], b.inputs["Normal"])
    if sss and not any(k in nm for k in SKIP_BUMP):
        try:
            b.inputs["Subsurface Weight"].default_value = 0.18
            b.inputs["Subsurface Radius"].default_value = (0.9, 0.6, 0.3)
            b.inputs["Subsurface Scale"].default_value = 0.08
        except KeyError: pass

def render_char(key, rotz, frames, outdir, samples, variant="", hide_parts=(), attack=False):
    sc = bpy.context.scene
    root = GM["build"](key, (0, 0, 0), 0.0)
    for o in parts_of(root):
        if short(o, key) in hide_parts:
            o.hide_render = True
    prep(root, key)
    for o in parts_of(root):
        for ms in o.material_slots:
            enhance_mat(ms.material, key in PLANTS)
    s = root.scale[0] * CHAR_SCALE
    root.scale = (s, s, s)
    bpy.context.view_layer.update()
    pts = []
    for o in parts_of(root):
        if o.hide_render: continue
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    rot = Matrix.Rotation(math.radians(rotz), 4, 'Z')
    rp = [rot @ p for p in pts]
    us = [p.x for p in rp]; vs = [v_of(p) for p in rp]
    m = 0.6 if key in PLANTS else 0.4
    u0, u1, v0, v1 = min(us) - m, max(us) + m, min(vs) - m, max(vs) + m
    if key == "vine": u1 += 0.8
    W = int(math.ceil((u1 - u0) * SPR_PPU / 2) * 2); H = int(math.ceil((v1 - v0) * SPR_PPU / 2) * 2)
    cu = (u0 + u1) / 2; cv = (v0 + v1) / 2
    ow = max(W, H) / SPR_PPU
    cam = ortho_cam("SprCam", cu, cv, ow, (W, H))
    root.rotation_euler = (0, 0, math.radians(rotz))
    sc.cycles.samples = samples
    ax = W / 2 + (0 - cu) * SPR_PPU
    ay = H / 2 - (0 - cv) * SPR_PPU
    base = {o.name: o.matrix_local.copy() for o in parts_of(root)}
    def shot(fn):
        sc.render.filepath = os.path.join(outdir, fn)
        bpy.ops.render.render(write_still=True)
    names, atks = [], []
    for f in range(frames):
        for o in parts_of(root): o.matrix_local = base[o.name].copy()
        if key in PLANTS:
            plant_pose(root, key, 2 * math.pi * f / frames)
        elif frames > 1:
            pose(root, key, f, frames)
        fn = "%s%s_%d.png" % (key, variant, f); shot(fn); names.append(fn)
    if attack:
        for a in range(ATK_N):
            for o in parts_of(root): o.matrix_local = base[o.name].copy()
            plant_pose(root, key, 0.0, a)
            fn = "%s%s_atk%d.png" % (key, variant, a); shot(fn); atks.append(fn)
    bpy.data.objects.remove(cam, do_unlink=True)
    for o in list(root.children_recursive) + [root]:
        bpy.data.objects.remove(o, do_unlink=True)
    return {"frames": names, "atk": atks, "anchor": [round(ax, 1), round(ay, 1)], "size": [W, H]}

WALKERS = {"ant": 4, "beetle": 4, "weevil": 4, "ladybug": 4, "spider": 4, "moth": 4, "hopper": 4, "king": 4, "caterpillar": 4, "snail": 4,
           "aphid": 4, "pillbug": 4, "dragonfly": 4, "medic": 4, "thief": 4, "leafbug": 4, "mole": 4}
ROT_KEY = {"moth": 18}

def do_sprites(keys, samples=32):
    GM["reset"]()
    sprite_world(samples)
    outdir = os.path.join(GA, "sprites")
    os.makedirs(outdir, exist_ok=True)
    mf = os.path.join(outdir, os.environ.get("GG_META", "sprites.json"))
    meta = json.load(open(mf)) if os.path.exists(mf) else {}
    for key in keys:
        kind = GM["CHARS"][key][2]
        rz = ROT_KEY.get(key, ROT.get(kind, 30))
        n = IDLE_N if key in PLANTS else (WALK_N if WALKERS.get(key, 1) > 1 else 1)
        meta[key] = render_char(key, rz, n, outdir, samples, attack=(key in SHOOTERS))
        if key == "ladybug":
            meta["ladybug_noshield"] = render_char(key, rz, n, outdir, samples, variant="_noshield",
                hide_parts=("shield", "shield_boss", "shield_rim", "shield_star"))
        json.dump(meta, open(mf, "w"), indent=1)
        print("SPRITE", key, meta[key]["size"], flush=True)

# ---------------- 子弹 / 露珠等小道具 ----------------
def keep_only(root, key, names, near_first=None):
    ps = parts_of(root)
    keep = [o for o in ps if short(o, key) in names]
    if near_first:
        bpy.context.view_layer.update()
        wc = lambda o: sum((o.matrix_world @ Vector(b) for b in o.bound_box), Vector()) / 8.0
        firsts = [o for o in ps if short(o, key) == near_first]
        c0 = wc(firsts[0])
        keep = [o for o in keep if (wc(o) - c0).length < 0.3]
    for o in ps:
        if o not in keep: o.hide_render = True
    return keep

def render_prop(name, builder, outdir, samples, scale=1.0, rotz=0.0):
    sc = bpy.context.scene
    root = bpy.data.objects.new("PROP_" + name, None); sc.collection.objects.link(root)
    objs = builder(root)
    root.scale = (scale,) * 3
    bpy.context.view_layer.update()
    pts = []
    for o in objs:
        if o.type == 'MESH' and not o.hide_render:
            pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    rot = Matrix.Rotation(math.radians(rotz), 4, 'Z')
    rp = [rot @ p for p in pts]
    us = [p.x for p in rp]; vs = [v_of(p) for p in rp]
    m = 0.08
    u0, u1, v0, v1 = min(us) - m, max(us) + m, min(vs) - m, max(vs) + m
    W = int(math.ceil((u1 - u0) * SPR_PPU / 2) * 2); H = int(math.ceil((v1 - v0) * SPR_PPU / 2) * 2)
    cu = (u0 + u1) / 2; cv = (v0 + v1) / 2
    cam = ortho_cam("PropCam", cu, cv, max(W, H) / SPR_PPU, (W, H))
    root.rotation_euler = (0, 0, math.radians(rotz))
    sc.cycles.samples = samples
    sc.render.filepath = os.path.join(outdir, "proj_%s.png" % name)
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    for o in list(root.children_recursive) + [root]:
        bpy.data.objects.remove(o, do_unlink=True)
    return {"frames": ["proj_%s.png" % name], "atk": [], "anchor": [W / 2, H / 2], "size": [W, H]}

def do_props(samples=32):
    GM["reset"]()
    sprite_world(samples)
    outdir = os.path.join(GA, "sprites")
    mf = os.path.join(outdir, "sprites.json")
    meta = json.load(open(mf)) if os.path.exists(mf) else {}
    sph, cone, mat = GM["sph"], GM["cone"], GM["mat"]
    def parent(objs, root):
        for o in objs: o.parent = root
        return objs
    def seed(root):
        pm = mat("seed_p", (0.62, 0.3, 0.75), 0.35, coat=0.5); sp = mat("seed_s", (0.42, 0.18, 0.5), 0.5)
        objs = [sph("seed", (0, 0, 0), 0.24, pm)]
        for i in range(10):
            a = i * 2.39996; z = 1 - 2 * (i + 0.5) / 10; r = math.sqrt(1 - z * z)
            d = Vector((r * math.cos(a), r * math.sin(a), z))
            objs.append(cone("spk", d * 0.2, d, 0.07, 0.0, 0.16, sp, seg=8))
        return parent(objs, root)
    def ice(root):
        m1 = mat("ice_c", (0.35, 0.78, 1.0), 0.15, emit=0.25, coat=1.0); m2 = mat("ice_w", (0.85, 0.97, 1.0), 0.1, emit=0.8)
        objs = [GM["star"]("ice", (0, 0, 0), 0.34, 0.13, 6, 0.12, m1, euler=(math.radians(90), 0, 0)),
                sph("ice_core", (0, -0.06, 0), 0.1, m2)]
        return parent(objs, root)
    def dew(root):
        m = mat("dew_c", (0.45, 0.78, 1.0), 0.05, emit=0.35, coat=1.0); hi = mat("dew_h", (1, 1, 1), 0.1, emit=2.0)
        objs = [sph("dew", (0, 0, 0), (0.3, 0.3, 0.32), m), cone("dew_tip", (0, 0, 0.17), Vector((0, 0, 1)), 0.27, 0.0, 0.42, m, seg=20),
                sph("dew_hi", (-0.1, -0.24, 0.08), (0.06, 0.04, 0.11), hi)]
        return parent(objs, root)
    def puff(root):
        r = GM["build"]("puff", (0, 0, 0), 0.0)
        keep = keep_only(r, "puff", ("seedball", "seedfluff"))
        c = sum((center(o) for o in keep), Vector()) / len(keep)
        r.location = -c * r.scale[0]
        r.parent = root
        return keep
    def bee(root):
        r = GM["build"]("hive", (0, 0, 0), 0.0)
        keep = keep_only(r, "hive", ("bee_body", "bee_eye", "bee_sting", "bee_stripe", "bee_wing"), near_first="bee_body")
        bpy.context.view_layer.update()
        body = [o for o in keep if short(o, "hive") == "bee_body"][0]
        c = sum((body.matrix_world @ Vector(b) for b in body.bound_box), Vector()) / 8.0
        r.location = -c
        r.parent = root
        return keep
    def pcone(root):
        r = GM["build"]("cone", (0, 0, 0), 0.0)
        keep = keep_only(r, "cone", ("pinecone", "pinecone_d"))
        c = sum((center(o) for o in keep), Vector()) / len(keep)
        r.location = -c * r.scale[0]
        r.parent = root
        return keep
    only = os.environ.get("GG_PROPS", "")
    for name, b, sc_, rz in (("cone", pcone, 1.3, 0), ("seed", seed, 1.0, 0), ("ice", ice, 1.0, 0), ("dew", dew, 1.0, 0), ("puff", puff, 1.6, 0), ("bee", bee, 2.4, 180)):
        if only and name not in only.split(","): continue
        meta["proj_" + name] = render_prop(name, b, outdir, samples, sc_, rz)
        json.dump(meta, open(mf, "w"), indent=1)
        print("PROP", name, meta["proj_" + name]["size"], flush=True)

def do_test(pairs):
    GM["reset"]()
    sprite_world(16)
    outdir = os.path.join(GA, "test"); os.makedirs(outdir, exist_ok=True)
    for i in range(0, len(pairs), 2):
        k, rz = pairs[i], float(pairs[i + 1])
        r = render_char(k, rz, 1, outdir, 16, variant="_r%d" % int(rz))
        print("TEST", k, rz, r)

exec(compile(open(os.path.join(OUT, "scripts", "gg_assets_v2.py"), encoding="utf-8").read(), "gg_assets_v2.py", "exec"))

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if argv and argv[0] == "bg":
    for lv in argv[1:]: render_bg(lv, samples=int(os.environ.get("GG_SAMPLES", "48")))
elif argv and argv[0] == "sprites":
    do_sprites(argv[1:] or list(GM["CHARS"]), int(os.environ.get("GG_SAMPLES", "32")))
elif argv and argv[0] == "props":
    do_props(int(os.environ.get("GG_SAMPLES", "32")))
elif argv and argv[0] == "test":
    do_test(argv[1:])
