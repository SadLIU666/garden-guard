# -*- coding: utf-8 -*-
# 《花园守卫战》5 个关卡的精致 3D 场景（原创）：透视镜头 + Cycles 路径追踪 + Nishita 天空。
# 用法: blender -b -P gg_scenes.py -- [level1_morning ...]
# 环境变量: GG_FAST=1 (半分辨率+低采样预览), GG_NORENDER=1 (只存 .blend)
import bpy, bmesh, math, sys, os, random
from mathutils import Vector

OUT = "/workspace/garden-guard-3d"
SCENE_DIR = os.path.join(OUT, "scenes")
REND_DIR = os.path.join(OUT, "renders", "scenes")
FAST = os.environ.get("GG_FAST") == "1"

# ---- 复用角色建模脚本（只取函数定义，不执行其末尾的命令行逻辑）----
_src = open(os.path.join(OUT, "scripts", "gg_models.py"), encoding="utf-8").read()
_src = _src[:_src.index("argv = sys.argv")]
GM = {"__name__": "gg_models_lib"}
exec(compile(_src, "gg_models.py", "exec"), GM)

# ---------------- 坐标 / 颜色 ----------------
CW, CH = 2.5, 2.8          # 一格大小（对应游戏 100x112 像素）
COLS, ROWS = 9, 5
def cell(c, r):
    return ((c - 4.0) * CW, (2.0 - r) * CH)
LAWN_X0, LAWN_X1 = -4.5 * CW, 4.5 * CW   # -11.25 .. 11.25
LAWN_Y0, LAWN_Y1 = -2.5 * CH, 2.5 * CH   # -7 .. 7

def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def srgb(rgb):
    return tuple(lin(x) for x in rgb)

# ---------------- 关卡参数 ----------------
# sky: Nishita 天空参数 (太阳高度°, 方位°, 灰尘, 空气, 强度) ; cam: (位置, 目标, 焦距)
LEVELS = {
 "level1_morning": dict(cn="清晨菜园", tile=(1.05,0.58), a=(0.42,0.72,0.30), b=(0.37,0.66,0.27), bg=(0.40,0.66,0.28),
        sky=dict(elev=24, rot=-35, dust=1.6, air=1.0, strength=1.0, sun_size=2.0), exposure=-1.85, glow=2.0,
        hill=(0.42,0.62,0.50), leaves=[(0.30,0.55,0.22),(0.38,0.62,0.25),(0.25,0.48,0.24)], bloom=0.1,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
 "level2_afternoon": dict(cn="午后花圃", tile=(1.05,0.58), a=(0.48,0.72,0.28), b=(0.42,0.65,0.25), bg=(0.42,0.64,0.25),
        sky=dict(elev=38, rot=-50, dust=0.8, air=1.0, strength=1.0, sun_size=2.0), exposure=-1.75, glow=2.0,
        hill=(0.45,0.64,0.5), leaves=[(0.32,0.58,0.22),(0.95,0.62,0.72),(0.98,0.8,0.85)], bloom=0.1,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
 "level3_dusk": dict(cn="黄昏果园", a=(0.5,0.66,0.28), b=(0.43,0.58,0.24), bg=(0.45,0.52,0.22),
        sky=dict(elev=7, rot=-55, dust=3.5, air=1.3, strength=1.0, sun_size=3.0), exposure=-1.35, glow=3.0,
        hill=(0.5,0.4,0.32), leaves=[(0.55,0.55,0.15),(0.8,0.45,0.12),(0.5,0.5,0.18)], bloom=0.2,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
 "level4_greenhouse": dict(cn="月夜温室", tile=(1.7,0.95), a=(0.25,0.45,0.35), b=(0.21,0.40,0.31), bg=(0.12,0.22,0.22),
        sky=None, exposure=0.55, glow=6.0,
        hill=(0.07,0.12,0.2), leaves=[(0.1,0.25,0.2),(0.08,0.2,0.22),(0.12,0.28,0.2)], bloom=0.6,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
 "level5_boss": dict(cn="蝗虫大王", a=(0.42,0.55,0.28), b=(0.36,0.48,0.24), bg=(0.30,0.26,0.20),
        sky=dict(elev=1.5, rot=-70, dust=14.0, air=2.5, strength=0.55, sun_size=4.0), grass_out=(0.55,0.42,0.2), exposure=-0.8, glow=4.0,
        hill=(0.28,0.14,0.2), leaves=[(0.25,0.14,0.18),(0.33,0.16,0.22),(0.2,0.12,0.16)], bloom=0.5,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
}
CUR = {}   # 当前关卡参数

# ---------------- 材质（Principled，Cycles 真实光照）----------------
MY = {}
def _principled(m, col, rough=0.7, spec=0.35, alpha=1.0, emit=None, strength=1.0, metal=0.0, coat=0.0):
    m.use_nodes = True
    nt = m.node_tree; b = nt.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*col, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    try: b.inputs["Specular IOR Level"].default_value = spec
    except Exception: pass
    if coat > 0:
        b.inputs["Coat Weight"].default_value = coat
    if alpha < 0.99: b.inputs["Alpha"].default_value = alpha
    if emit is not None:
        b.inputs["Emission Color"].default_value = (*emit, 1.0); b.inputs["Emission Strength"].default_value = strength
    m.diffuse_color = (*col, 1.0)
    return b

def T(name, rgb, tint=True, rough=0.7, metal=0.0, coat=0.0):
    key = ("T", name)
    if key in MY: return MY[key]
    m = bpy.data.materials.new(name); _principled(m, tuple(lin(x) for x in rgb), rough, metal=metal, coat=coat); MY[key] = m
    return m

def TA(name, rgb, alpha, tint=True):
    key = ("TA", name)
    if key in MY: return MY[key]
    m = bpy.data.materials.new(name)
    b = _principled(m, tuple(lin(x) for x in rgb), 0.08, spec=0.8, alpha=alpha)
    try: m.surface_render_method = 'BLENDED'
    except Exception: pass
    MY[key] = m
    return m

def E(name, rgb, strength=1.0):
    key = ("E", name)
    if key in MY: return MY[key]
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    e = nt.nodes.new("ShaderNodeEmission"); o = nt.nodes.new("ShaderNodeOutputMaterial")
    c = [lin(x) for x in rgb]
    e.inputs["Color"].default_value = (*c, 1.0); e.inputs["Strength"].default_value = strength * CUR.get("glow", 2.0)
    nt.links.new(e.outputs[0], o.inputs["Surface"]); m.diffuse_color = (*c, 1.0)
    MY[key] = m
    return m

def noise_mat(name, c1, c2, scale=6.0, rough=0.95, bump=0.3, detail=8.0):
    """带程序噪声起伏的地面/泥土/草坪材质（按世界坐标，不会重复）。"""
    key = ("N", name)
    if key in MY: return MY[key]
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    n1 = nt.nodes.new("ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = scale; n1.inputs["Detail"].default_value = detail
    n2 = nt.nodes.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = scale * 7; n2.inputs["Detail"].default_value = 3.0
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*[lin(x) for x in c1], 1); ramp.color_ramp.elements[1].color = (*[lin(x) for x in c2], 1)
    ramp.color_ramp.elements[0].position = 0.35; ramp.color_ramp.elements[1].position = 0.65
    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = bump; bp.inputs["Distance"].default_value = 0.05
    nt.links.new(geo.outputs["Position"], n1.inputs["Vector"]); nt.links.new(geo.outputs["Position"], n2.inputs["Vector"])
    nt.links.new(n1.outputs["Fac"], ramp.inputs["Fac"]); nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    nt.links.new(n2.outputs["Fac"], bp.inputs["Height"]); nt.links.new(bp.outputs["Normal"], b.inputs["Normal"])
    b.inputs["Roughness"].default_value = rough
    m.diffuse_color = (*[lin(x) for x in c1], 1)
    MY[key] = m
    return m

def blade_mat(name, base, tip):
    key = ("B", name)
    if key in MY: return MY[key]
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord"); sp = nt.nodes.new("ShaderNodeSeparateXYZ"); ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*[lin(x) for x in base], 1); ramp.color_ramp.elements[1].color = (*[lin(x) for x in tip], 1)
    nt.links.new(tc.outputs["Generated"], sp.inputs[0]); nt.links.new(sp.outputs["Z"], ramp.inputs["Fac"]); nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.55
    try: b.inputs["Subsurface Weight"].default_value = 0.15
    except Exception: pass
    m.diffuse_color = (*[lin(x) for x in tip], 1)
    MY[key] = m
    return m

def convert_char_materials():
    pass   # 角色材质保持原样（Principled），不做改动

# ---------------- 基础造型（沿用 gg_models 的形状函数）----------------
box, sph, cyl, cone = GM["box"], GM["sph"], GM["cyl"], GM["cone"]
def Bx(n, p, s, m, bevel=0.0, rot=(0, 0, 0)): return box(n, p, s, m, bevel, rot)
def Sp(n, p, s, m, rot=(0, 0, 0), seg=(20, 12)): return sph(n, p, s, m, rot, seg=seg)
def Cy(n, p, r, h, m, dirv=(0, 0, 1), seg=20): return cyl(n, p, dirv, r, h, m, seg=seg)
def Co(n, p, r1, r2, h, m, dirv=(0, 0, 1), seg=16): return cone(n, p, dirv, r1, r2, h, m, seg=seg)

def prism(name, pts, y0, y1, m):
    """沿 y 轴拉伸的多边形棱柱，pts 是 (x,z) 顶点列表（逆时针）。"""
    bm = bmesh.new()
    a = [bm.verts.new((x, y0, z)) for x, z in pts]
    b = [bm.verts.new((x, y1, z)) for x, z in pts]
    n = len(pts)
    bm.faces.new(a[::-1]); bm.faces.new(b)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return GM["mesh_obj"](name, bm, m, False)

def rnd_in(rng, x0, x1, y0, y1): return (rng.uniform(x0, x1), rng.uniform(y0, y1))

# ---------------- 通用场景部件 ----------------
def ground_and_lawn():
    a, b, bg = CUR["a"], CUR["b"], CUR["bg"]
    dk = lambda c, f: tuple(max(0, x * f) for x in c)
    Bx("gnd_world", (0, 10, -0.72), (260, 220, 1.2), noise_mat("g_bg", dk(bg, 0.85), dk(bg, 1.12), scale=0.35, bump=0.6))
    Bx("gnd_soil", (0, 0, -0.45), (22.9, 14.4, 0.7), noise_mat("g_soil", (0.26, 0.16, 0.09), (0.42, 0.28, 0.16), scale=2.5, bump=1.0))
    tl, td = CUR.get('tile', (1.0, 0.72)); lite = tuple(min(1.0, x * tl) for x in a); dark = tuple(x * td for x in b)
    for r in range(ROWS):
        for c in range(COLS):
            x, y = cell(c, r)
            col = lite if (r + c) % 2 == 0 else dark
            Bx("gnd_tile", (x, y, -0.12), (CW - 0.2, CH - 0.2, 0.36), noise_mat("g_tile%d" % ((r + c) % 2), tuple(x_ * 0.96 for x_ in col), tuple(min(1, x_ * 1.04) for x_ in col), scale=1.2, bump=0.08, rough=0.8), bevel=0.12)
    wood, wood2 = T("g_wood", (0.55, 0.36, 0.19), rough=0.8), T("g_wood2", (0.42, 0.27, 0.14), rough=0.85)
    Bx("prop_edge_front", (0, LAWN_Y0 - 0.3, 0.05), (23.6, 0.55, 0.75), wood, bevel=0.07)
    Bx("prop_edge_back", (0, LAWN_Y1 + 0.3, 0.05), (23.6, 0.55, 0.75), wood, bevel=0.07)
    Bx("prop_edge_l", (LAWN_X0 - 0.3, 0, 0.05), (0.55, 14.6, 0.75), wood, bevel=0.07)
    Bx("prop_edge_r", (LAWN_X1 + 0.3, 0, 0.05), (0.55, 14.6, 0.75), wood, bevel=0.07)
    for i in range(-5, 6):
        Bx("prop_plank_line", (i * 2.2, LAWN_Y0 - 0.59, 0.05), (0.07, 0.04, 0.7), wood2)

def _tuft_mesh(name, mat, h, seed, blades=7):
    rng = random.Random(seed)
    bm = bmesh.new()
    for k in range(blades):
        ang = rng.uniform(0, 6.28); lean = rng.uniform(0.1, 0.45); hh = h * rng.uniform(0.6, 1.1); w = 0.035 * rng.uniform(0.8, 1.3)
        ox, oy = rng.uniform(-0.07, 0.07), rng.uniform(-0.07, 0.07)
        dx, dy = math.cos(ang), math.sin(ang); px, py = -dy, dx
        pts = [(0.0, 1.0), (0.45, 0.85), (0.8, 0.5), (1.0, 0.0)]
        rows = []
        for t, wf in ((0.0, 1.0), (0.45, 0.8), (0.8, 0.45)):
            cx = ox + dx * lean * hh * t * t; cy = oy + dy * lean * hh * t * t
            rows.append((bm.verts.new((cx - px * w * wf, cy - py * w * wf, hh * t)), bm.verts.new((cx + px * w * wf, cy + py * w * wf, hh * t))))
        tx, ty = ox + dx * lean * hh, oy + dy * lean * hh
        tip = bm.verts.new((tx, ty, hh))
        bm.faces.new((rows[0][0], rows[0][1], rows[1][1], rows[1][0])); bm.faces.new((rows[1][0], rows[1][1], rows[2][1], rows[2][0]))
        bm.faces.new((rows[2][0], rows[2][1], tip))
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    for poly in me.polygons: poly.use_smooth = True
    return me

def scatter_grass(seed=1, n_lawn=0, n_out=650):
    a, b = CUR["a"], CUR["b"]
    meshes = []
    for i, (bc, tc, h) in enumerate(((tuple(x * 0.55 for x in a), tuple(min(1, x * 1.15 + 0.05) for x in a), 0.5),
                                   (tuple(x * 0.5 for x in b), tuple(min(1, x * 1.1 + 0.08) for x in b), 0.42),
                                   (tuple(x * 0.6 for x in a), (min(1, a[0] * 1.3 + .1), min(1, a[1] * 1.2 + .1), a[2] * 0.9), 0.62))):
        meshes.append(_tuft_mesh("tuft%d" % i, blade_mat("blade%d" % i, bc, tc), h, seed + i))
    out_meshes = meshes
    if CUR.get("grass_out"):
        go = CUR["grass_out"]
        out_meshes = [_tuft_mesh("otuft%d" % i, blade_mat("oblade%d" % i, tuple(x * 0.5 for x in go), tuple(min(1, x * (1.0 + 0.1 * i)) for x in go)), 0.5 + 0.1 * i, seed + 9 + i) for i in range(3)]
    rng = random.Random(seed)
    sc = bpy.context.scene
    def add(x, y, z, sm, lst=None):
        o = bpy.data.objects.new("deco_grass", rng.choice(lst or meshes))
        o.location = (x, y, z); o.rotation_euler = (0, 0, rng.uniform(0, 6.28)); s_ = sm * rng.uniform(0.7, 1.4); o.scale = (s_, s_, s_ * rng.uniform(0.8, 1.3))
        sc.collection.objects.link(o)
    for i in range(n_lawn):
        add(rng.uniform(LAWN_X0 + 0.15, LAWN_X1 - 0.15), rng.uniform(LAWN_Y0 + 0.15, LAWN_Y1 - 0.15), 0.0, 1.0)
    placed = 0
    while placed < n_out:
        x = rng.uniform(-45, 45); y = rng.uniform(-24, 34)
        if -11.8 < x < 11.8 and -7.6 < y < 7.6: continue
        if -21 < x < -11.3 and -7.6 < y < 7.6: continue
        if 11.3 < x < 18.4 and -7.6 < y < 7.6: continue
        add(x, y, -0.12, rng.uniform(0.5, 0.9), out_meshes); placed += 1
    fcols = [(1.0, 1.0, 1.0), (1.0, 0.85, 0.25), (0.95, 0.45, 0.6), (0.7, 0.55, 0.95)]
    for i in range(0):
        x = rng.uniform(-24, 27); y = rng.uniform(-22, -10.5)
        if rng.random() < 0.25:
            x = rng.uniform(19, 30); y = rng.uniform(-8, 14)
        flower_plant(x, y, fcols[i % 4], rng.uniform(0.9, 1.5))

def small_tufts(seed, n=70, flower=True):
    rng = random.Random(seed)
    pet = T("tuft_flower", (1.0, 0.96, 0.75), rough=0.6)
    yel = T("tuft_flower_y", (1.0, 0.85, 0.2), rough=0.6)
    for i in range(0):
        x = rng.uniform(LAWN_X0 + 0.4, LAWN_X1 - 0.4); y = rng.uniform(LAWN_Y0 + 0.4, LAWN_Y1 - 0.4)
        Cy("deco_dstem", (x, y, 0), 0.015, 0.28, T("dstem", (0.3, 0.55, 0.2)), seg=4)
        for k in range(5):
            a = k * 1.2566
            Sp("deco_dpet", (x + math.cos(a) * 0.05, y + math.sin(a) * 0.05, 0.3), (0.045, 0.045, 0.015), pet, seg=(6, 4))
        Sp("deco_dc", (x, y, 0.31), (0.035, 0.035, 0.02), yel, seg=(6, 4))
    scatter_grass(seed)

def tree(x, y, s, mats, trunk=None, kind="round"):
    tr = trunk or T("tree_trunk_bd", (0.36, 0.25, 0.16), rough=0.9)
    Co("prop_btrunk", (x, y, -0.2), 0.42 * s, 0.24 * s, 5.2 * s, tr, seg=8)
    rng = random.Random(int(x * 13 + y * 7) & 0xffff)
    for i in range(6):
        r = rng.uniform(1.3, 2.0) * s
        Sp("prop_bcanopy", (x + rng.uniform(-1.8, 1.8) * s, y + rng.uniform(-1.0, 1.0) * s, (4.6 + rng.uniform(-0.3, 1.9)) * s),
           (r, r, r * 0.85), mats[i % len(mats)], seg=(14, 10))

def backdrop():
    rng = random.Random(77)
    hill = CUR["hill"]
    for i in range(-5, 6):
        w = rng.uniform(20, 30); h = rng.uniform(8, 16)
        Sp("gnd_hill", (i * 22 + rng.uniform(-6, 6), 92 + rng.uniform(-5, 12), -3.0), (w, 20, h), noise_mat("hill%d" % (i % 3), tuple(x * 0.9 for x in hill), tuple(min(1, x * 1.08) for x in hill), scale=0.1, bump=0.3), seg=(24, 14))
    ms = [T("bd_leaf%d" % i, c, rough=0.85) for i, c in enumerate(CUR["leaves"])]
    for i in range(30):
        x = rng.uniform(-70, 70); y = rng.uniform(34, 75)
        if CUR["cn"] == "蝗虫大王": continue
        tree(x, y, rng.uniform(1.0, 1.9), ms)

def cottage():
    wall = T("c_wall", (0.78, 0.60, 0.40)); wall2 = T("c_wall2", (0.62, 0.46, 0.30))
    roof = T("c_roof", (0.72, 0.30, 0.22)); stone = T("c_stone", (0.72, 0.68, 0.6)); stone2 = T("c_stone2", (0.6, 0.57, 0.5))
    glass = T("c_glass", (0.6, 0.85, 1.0)); frame = T("c_frame", (0.45, 0.3, 0.18)); door = T("c_door", (0.5, 0.32, 0.18))
    Bx("prop_path", (-12.9, 0, -0.1), (3.5, 14.6, 0.3), stone, bevel=0.05)
    rng = random.Random(7)
    for i in range(10):
        Sp("deco_flag", (rng.uniform(-14.2, -11.7), rng.uniform(-6.5, 6.5), 0.08), (0.55, 0.38, 0.1), stone2)
    # 小屋主体：+x 面朝向草坪
    Bx("prop_cottage", (-17.3, 0, 2.1), (4.4, 15.0, 4.4), wall, bevel=0.05)
    for k in range(-7, 8):
        Bx("prop_plank", (-15.05, k * 0.95, 2.1), (0.06, 0.07, 4.3), wall2)
    prism("prop_roof", [(-14.1, 4.2), (-17.3, 6.4), (-20.5, 4.2)], -7.9, 7.9, roof)
    Bx("prop_eave", (-14.0, 0, 4.25), (0.5, 16.0, 0.22), T("c_eave", (0.55, 0.22, 0.17)))
    Bx("prop_door", (-15.02, -2.2, 1.5), (0.12, 1.9, 3.0), door, bevel=0.03)
    Sp("prop_knob", (-14.92, -1.55, 1.5), (0.1, 0.1, 0.1), T("c_knob", (0.95, 0.8, 0.3)), seg=(8, 6))
    for yy in (3.2, -5.6):
        Bx("prop_window", (-15.02, yy, 2.5), (0.12, 2.0, 1.7), frame, bevel=0.03)
        Bx("prop_pane", (-14.95, yy, 2.5), (0.1, 1.7, 1.4), glass)
        Bx("prop_mullion", (-14.93, yy, 2.5), (0.12, 0.1, 1.45), frame)
    # 小车起跑线前的小台阶

def dirt_path():
    dirt = T("d_dirt", (0.55, 0.42, 0.28)); pebble = T("d_peb", (0.45, 0.34, 0.22)); stone = T("d_stone", (0.62, 0.58, 0.52))
    Bx("prop_dirt", (14.6, 0, -0.12), (6.8, 14.6, 0.3), dirt, bevel=0.05)
    rng = random.Random(11)
    for i in range(22):
        Sp("deco_peb", (rng.uniform(11.9, 17.2), rng.uniform(-6.6, 6.6), 0.05), (0.42, 0.3, 0.12), pebble)
    for i in range(6):
        Sp("deco_rock", (rng.uniform(12.5, 17.0), rng.uniform(-6.5, 6.5), 0.25), (0.5, 0.42, 0.34), stone)

def hedge(y=8.0, x0=-12.0, x1=12.0, col=(0.25, 0.5, 0.22), n_rows=2):
    m = T("hedge", col); m2 = T("hedge_hi", tuple(min(1, x + 0.1) for x in col))
    rng = random.Random(21)
    x = x0
    while x <= x1:
        for k in range(n_rows):
            Sp("prop_hedge", (x + rng.uniform(-0.15, 0.15), y + k * 0.6, 0.8 + 0.15 * k), (0.95, 0.95, 0.95), m if k == 0 else m2)
        x += 1.35

def sun_world(fill=True):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("World"); sc.world = w; w.use_nodes = True
    nt = w.node_tree; bg = nt.nodes["Background"]; out = nt.nodes["World Output"]
    sk = CUR["sky"]
    if sk:
        n = nt.nodes.new("ShaderNodeTexSky"); n.sky_type = 'MULTIPLE_SCATTERING'
        n.sun_elevation = math.radians(sk["elev"]); n.sun_rotation = math.radians(sk["rot"])
        n.aerosol_density = sk["dust"]; n.air_density = sk["air"]; n.ozone_density = 1.0
        n.sun_size = math.radians(sk["sun_size"]); n.sun_intensity = 1.0; n.altitude = 0.0
        nt.links.new(n.outputs["Color"], bg.inputs["Color"]); bg.inputs["Strength"].default_value = sk["strength"]
    else:
        # 夜空：渐变 + 星星
        tc = nt.nodes.new("ShaderNodeTexCoord"); sep = nt.nodes.new("ShaderNodeSeparateXYZ"); ramp = nt.nodes.new("ShaderNodeValToRGB")
        nt.links.new(tc.outputs["Generated"], sep.inputs[0]); nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
        ramp.color_ramp.elements[0].position = 0.45; ramp.color_ramp.elements[0].color = (0.05, 0.08, 0.2, 1)
        ramp.color_ramp.elements[1].position = 0.95; ramp.color_ramp.elements[1].color = (0.004, 0.008, 0.04, 1)
        vor = nt.nodes.new("ShaderNodeTexVoronoi"); vor.inputs["Scale"].default_value = 220
        nt.links.new(tc.outputs["Generated"], vor.inputs["Vector"])
        sr = nt.nodes.new("ShaderNodeValToRGB"); sr.color_ramp.elements[0].position = 0.0; sr.color_ramp.elements[0].color = (4, 4, 4.5, 1)
        sr.color_ramp.elements[1].position = 0.03; sr.color_ramp.elements[1].color = (0, 0, 0, 1)
        nt.links.new(vor.outputs["Distance"], sr.inputs["Fac"])
        mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = 'RGBA'; mx.blend_type = 'ADD'; mx.inputs[0].default_value = 1.0
        nt.links.new(ramp.outputs["Color"], mx.inputs[6]); nt.links.new(sr.outputs["Color"], mx.inputs[7])
        nt.links.new(mx.outputs[2], bg.inputs["Color"]); bg.inputs["Strength"].default_value = 1.0
        # 月光 + 暖色灯
        L = Vector((-0.45, 0.55, 0.65))
        sun = bpy.data.lights.new("Moonlight", 'SUN'); sun.energy = 1.6; sun.angle = math.radians(1.5); sun.color = (0.62, 0.74, 1.0)
        so = bpy.data.objects.new("Moonlight", sun); sc.collection.objects.link(so); so.rotation_euler = (-L).to_track_quat('-Z', 'Y').to_euler()
        for x in (-8, 0, 8):
            pl = bpy.data.lights.new("Bulb", 'POINT'); pl.energy = 1400; pl.color = (1.0, 0.78, 0.45); pl.shadow_soft_size = 0.5
            po = bpy.data.objects.new("Bulb", pl); po.location = (x, 8.6, 4.2); sc.collection.objects.link(po)
        fl = bpy.data.lights.new("GlowFill", 'AREA'); fl.energy = 900; fl.size = 18; fl.color = (0.4, 0.6, 1.0)
        fo = bpy.data.objects.new("GlowFill", fl); fo.location = (0, -18, 14); fo.rotation_euler = (math.radians(-30), 0, 0); sc.collection.objects.link(fo)
        # 月亮
        mo = E("moon", (1.0, 0.96, 0.8), 3.0); Sp("prop_moon", (-34, 150, 30), (7, 1.0, 7), mo, seg=(32, 16))

# ---------------- 角色摆放 ----------------
def place(key, x, y, rotz, scale=1.45, z=0.0):
    root = GM["build"](key, (x, y, z), math.radians(rotz))
    s = root.scale[0] * scale
    root.scale = (s, s, s)
    return root

def plant(key, c, r, scale=1.45):
    x, y = cell(c, r); return place(key, x, y - 0.1, 32, scale)
def pest(key, c, r, rot=58, scale=1.45, z=0.0, dy=0.0):
    x, y = cell(c, r); return place(key, x, y + dy, rot, scale, z)
def carts():
    for r in range(ROWS):
        x, y = cell(0, r); place("cart", -12.75, y, CART_ROT, 1.6)
CART_ROT = 0

def dew_drop(x, y, z, s=1.0):
    m = E("dew_core", (0.55, 0.85, 1.0), 1.0); hi = E("dew_hi", (0.95, 1.0, 1.0), 1.0)
    Sp("fx_dew", (x, y, z), (0.32 * s, 0.32 * s, 0.34 * s), m, seg=(14, 10))
    Co("fx_dew_tip", (x, y, z + 0.18 * s), 0.3 * s, 0.0, 0.5 * s, m, seg=14)
    Sp("fx_dew_hi", (x - 0.1 * s, y - 0.2 * s, z + 0.05 * s), (0.08 * s, 0.05 * s, 0.14 * s), hi, seg=(8, 6))

def seed_shot(x, y, z=1.1):
    m = E("seed", (0.9, 0.35, 1.0), 1.0); t = T("seed_t", (0.55, 0.2, 0.7))
    Sp("fx_seed", (x, y, z), (0.24, 0.24, 0.24), m, seg=(12, 8))
    for i in range(3):
        Sp("fx_seed_trail", (x - 0.5 - i * 0.4, y, z), (0.17 - i * 0.04,) * 3, t, seg=(10, 6))

def ice_shot(x, y, z=1.2):
    m = E("ice", (0.7, 0.95, 1.0), 1.0)
    GM["star"]("fx_ice", (x, y, z), 0.32, 0.12, 6, 0.1, m, euler=(math.radians(90), 0, 0))
    for i in range(2):
        Sp("fx_ice_t", (x - 0.55 - i * 0.4, y, z), (0.12 - i * 0.03,) * 3, m, seg=(8, 6))

def blast(x, y, z=1.0, s=1.0):
    m1 = E("blast1", (1.0, 0.55, 0.12), 1.0); m2 = E("blast2", (1.0, 0.9, 0.3), 1.0); m3 = E("blast3", (1.0, 0.98, 0.8), 1.0)
    GM["star"]("fx_blast", (x, y, z), 2.1 * s, 1.0 * s, 9, 0.35, m1, euler=(math.radians(60), 0, 0))
    GM["star"]("fx_blast", (x, y - 0.1, z), 1.4 * s, 0.7 * s, 9, 0.35, m2, rot=0.2, euler=(math.radians(60), 0, 0))
    GM["star"]("fx_blast", (x, y - 0.2, z), 0.8 * s, 0.4 * s, 7, 0.3, m3, euler=(math.radians(60), 0, 0))

# ---------------- 各关卡布景 ----------------
def veggie_cabbage(x, y, s=1.0):
    g1, g2 = T("cab1", (0.45, 0.72, 0.3)), T("cab2", (0.68, 0.86, 0.45))
    Sp("prop_cab", (x, y, 0.55 * s), (0.75 * s, 0.75 * s, 0.6 * s), g1)
    Sp("prop_cab_in", (x, y - 0.05, 0.75 * s), (0.5 * s, 0.5 * s, 0.45 * s), g2)

def carrot(x, y):
    o, g = T("carrot", (0.98, 0.55, 0.12)), T("carrot_g", (0.3, 0.65, 0.22))
    Co("prop_carrot", (x, y, 0.35), 0.28, 0.02, 0.7, o, dirv=(0.05, 0, -1.0))
    for a in (-0.35, 0, 0.35):
        Co("prop_carrot_leaf", (x, y, 0.3), 0.07, 0.0, 0.9, g, dirv=(a, 0.1, 1.0), seg=6)

def tomato_stake(x, y):
    st, red, g = T("stake", (0.7, 0.55, 0.32)), T("tomato", (0.92, 0.2, 0.15)), T("tom_leaf", (0.3, 0.6, 0.2))
    Cy("prop_stake", (x, y, 0), 0.08, 3.0, st, seg=8)
    Sp("prop_tleaf", (x, y, 1.6), (0.65, 0.65, 0.9), g)
    for dx, dz in ((0.45, 1.0), (-0.4, 1.7), (0.3, 2.1)):
        Sp("prop_tomato", (x + dx, y - 0.4, dz), (0.26, 0.26, 0.26), red, seg=(12, 8))

def scarecrow(x, y):
    wood, hay, hat, cloth = T("sc_wood", (0.55, 0.38, 0.2)), T("sc_hay", (0.95, 0.82, 0.4)), T("sc_hat", (0.4, 0.3, 0.2)), T("sc_cloth", (0.3, 0.5, 0.85))
    Cy("prop_sc_pole", (x, y, 0), 0.12, 4.2, wood, seg=8)
    Cy("prop_sc_arm", (x - 1.6, y, 2.8), 0.1, 3.2, wood, dirv=(1, 0, 0), seg=8)
    Sp("prop_sc_body", (x, y, 2.3), (0.8, 0.5, 0.95), cloth)
    Sp("prop_sc_head", (x, y - 0.1, 3.6), (0.55, 0.5, 0.55), hay)
    Cy("prop_sc_brim", (x, y - 0.1, 3.95), 0.95, 0.1, hat, seg=20)
    Co("prop_sc_hat", (x, y - 0.1, 4.0), 0.55, 0.3, 0.7, hat, seg=16)
    for sx in (-1.6, 1.6): Sp("prop_sc_hand", (x + sx, y, 2.8), (0.25, 0.2, 0.2), hay)
    for ex in (-0.15, 0.15): Sp("prop_sc_eye", (x + ex, y - 0.55, 3.65), (0.07, 0.04, 0.07), T("sc_eye", (0.1, 0.07, 0.05), tint=False), seg=(8, 6))

def watering_can(x, y, rot=0):
    m, d = T("can", (0.35, 0.65, 0.85)), T("can_d", (0.25, 0.5, 0.7))
    Cy("prop_can", (x, y, 0), 0.55, 0.9, m, seg=20)
    Cy("prop_can_top", (x, y, 0.9), 0.5, 0.08, d, seg=20)
    Cy("prop_can_spout", (x + 0.4, y - 0.2, 0.5), 0.1, 1.3, m, dirv=(1, -0.4, 0.8), seg=10)
    Cy("prop_can_rose", (x + 1.35, y - 0.55, 1.15), 0.25, 0.18, d, dirv=(1, -0.4, 0.8), seg=14)
    Cy("prop_can_handle", (x - 0.55, y, 0.85), 0.07, 0.8, d, dirv=(0, 0, 1), seg=8)

def crate(x, y, fruit=None, rot=0.0):
    w = T("crate", (0.72, 0.5, 0.27)); w2 = T("crate2", (0.55, 0.37, 0.19))
    Bx("prop_crate", (x, y, 0.45), (1.5, 1.1, 0.9), w, bevel=0.04, rot=(0, 0, math.radians(rot)))
    Bx("prop_crate_band", (x, y - 0.01, 0.55), (1.52, 1.12, 0.1), w2, rot=(0, 0, math.radians(rot)))
    if fruit:
        for dx in (-0.4, 0, 0.4):
            for dy in (-0.25, 0.25):
                Sp("prop_fruit", (x + dx, y + dy, 1.0), (0.3, 0.3, 0.3), fruit, seg=(12, 8))

def fence(x0, x1, y, n_h=0.0, col=(0.88, 0.8, 0.65)):
    wood, rail = T("fence_p", col), T("fence_r", tuple(x * 0.9 for x in col))
    x = x0
    while x <= x1:
        Bx("prop_picket", (x, y, 0.95), (0.42, 0.14, 1.9), wood, bevel=0.03)
        Co("prop_picket_tip", (x, y, 1.9), 0.21, 0.0, 0.35, wood, seg=4)
        x += 0.75
    for z in (0.55, 1.35):
        Bx("prop_rail", ((x0 + x1) / 2, y + 0.16, z), (x1 - x0 + 0.5, 0.1, 0.18), rail)

def build_level1():
    hedge(8.0, -12, 12)
    # 背后菜地：卷心菜、胡萝卜、番茄架、稻草人
    soil = T("veg_soil", (0.4, 0.27, 0.16))
    for k, y in enumerate((11.2, 13.8)):
        Bx("prop_ridge", (-4.5, y, 0.1), (21, 1.4, 0.5), soil, bevel=0.08)
    for i in range(10): veggie_cabbage(-14 + i * 2.2 + (0.3 if i % 2 else 0), 11.2, 1.0)
    for i in range(9): carrot(-13 + i * 2.2 + 0.6, 13.8)
    for x in (4.5, 8.5, 12.5): tomato_stake(x, 11.2)
    scarecrow(-4.2, 15.5)
    fence(-20, 20, 17.8)
    # 前景：水壶、木箱、小苗
    watering_can(-10.0, -9.8)
    crate(-7.2, -9.8, T("f_tomato", (0.92, 0.22, 0.16)), 4)
    crate(-5.3, -10.2, T("f_pump", (0.98, 0.65, 0.15)), -6)
    crate(10.5, -9.8, T("f_cab", (0.5, 0.78, 0.35)), 3)
    # 一束阳光般的黄花
    for x, y in ((-18.5, -9.5), (17.5, -9.0), (18.5, 5.0)):
        flower_plant(x, y, (1.0, 0.85, 0.2), 1.0)
    # 角色
    for (c, r) in [(0, 0), (0, 1), (0, 2), (0, 4), (1, 3)]: plant("dew", c, r)
    for (c, r) in [(1, 1), (1, 2), (2, 4), (2, 0), (2, 3)]: plant("burr", c, r)
    for (c, r) in [(4, 1), (4, 3)]: plant("shell", c, r)
    seed_shot(cell(3.2, 1)[0], cell(3, 1)[1] - 0.1); seed_shot(cell(3.0, 4)[0], cell(3, 4)[1] - 0.1); seed_shot(cell(3.4, 3)[0], cell(3, 3)[1] - 0.1)
    pest("snail", 5.2, 1); pest("ant", 6.2, 3); pest("caterpillar", 7.1, 0); pest("ant", 7.8, 2); pest("snail", 5.4, 4); pest("ant", 8.3, 4)
    dew_drop(*cell(0.6, 0.5), 1.8); dew_drop(*cell(2.8, 2.0), 2.4, 1.2); dew_drop(*cell(1.4, 3.7), 1.2, 1.0)
    carts()

def flower_plant(x, y, col, s=1.0, petals=6):
    st, pm, ct = T("fl_stem", (0.3, 0.62, 0.22)), T("fl_p%d%d%d" % tuple(int(c * 9) for c in col), col), T("fl_c", (0.98, 0.75, 0.15))
    h = 1.1 * s
    Cy("deco_stem", (x, y, 0), 0.05 * s, h, st, seg=6)
    Sp("deco_leaf", (x + 0.2 * s, y, 0.4 * s), (0.28 * s, 0.07 * s, 0.1 * s), st, rot=(0, -0.5, 0), seg=(8, 6))
    for i in range(petals):
        a = 2 * math.pi * i / petals
        Sp("deco_petal", (x + math.cos(a) * 0.3 * s, y - 0.12 * s + math.sin(a) * 0.05, h + math.sin(a) * 0.3 * s * 0.5 + 0.1 * s),
           (0.2 * s, 0.07 * s, 0.2 * s), pm, seg=(8, 6))
    Sp("deco_center", (x, y - 0.18 * s, h + 0.1 * s), (0.17 * s, 0.1 * s, 0.17 * s), ct, seg=(10, 8))

def butterfly(x, y, z, col, rot=0):
    w = T("bf_%d" % int(col[0] * 9 + col[1] * 90), col, tint=False); b = T("bf_body", (0.2, 0.12, 0.1), tint=False)
    for sx in (-1, 1):
        Sp("fx_bfw", (x + sx * 0.28, y, z + 0.1), (0.3, 0.03, 0.3), w, rot=(0, sx * 0.4, rot), seg=(10, 6))
        Sp("fx_bfw2", (x + sx * 0.2, y, z - 0.18), (0.18, 0.03, 0.16), w, rot=(0, -sx * 0.3, rot), seg=(10, 6))
    Sp("fx_bfb", (x, y, z), (0.07, 0.07, 0.3), b, seg=(8, 6))

def bee(x, y, z):
    ye, bk, wh = T("bee_y", (1.0, 0.82, 0.15), tint=False), T("bee_k", (0.15, 0.1, 0.08), tint=False), T("bee_w", (0.9, 0.97, 1.0), tint=False)
    Sp("fx_bee", (x, y, z), (0.38, 0.28, 0.28), ye)
    for dx in (-0.08, 0.1): Sp("fx_bee_s", (x + dx, y, z), (0.05, 0.3, 0.29), bk)
    for sx in (-1, 1): Sp("fx_bee_w", (x - 0.05, y + sx * 0.15, z + 0.3), (0.2, 0.1, 0.03), wh, rot=(sx * 0.5, 0, 0), seg=(8, 6))

def build_level2():
    hedge(8.0, -12, 12, col=(0.3, 0.55, 0.25), n_rows=1)
    fence(-20, 20, 9.4)
    # 花圃：成排的彩色花
    cols = [(0.95, 0.4, 0.55), (1.0, 0.85, 0.25), (0.7, 0.5, 0.95), (1.0, 1.0, 1.0), (1.0, 0.55, 0.2), (0.4, 0.7, 1.0)]
    soil = T("fb_soil", (0.42, 0.28, 0.17))
    for y in (11.2, 13.6):
        Bx("prop_bed", (-3.0, y, 0.05), (23, 1.5, 0.4), soil, bevel=0.07)
    rng = random.Random(5)
    for i in range(22):
        flower_plant(-14 + i * 1.25, 11.2 + rng.uniform(-0.2, 0.2), cols[i % len(cols)], rng.uniform(1.3, 1.7))
    for i in range(20):
        flower_plant(-13.4 + i * 1.3, 13.6 + rng.uniform(-0.2, 0.2), cols[(i + 3) % len(cols)], rng.uniform(1.5, 2.0))
    # 鸟浴盆
    st = T("bb_stone", (0.78, 0.75, 0.7)); wat = T("bb_water", (0.45, 0.8, 1.0))
    Cy("prop_bb_base", (13.0, 11.8, 0), 0.8, 0.35, st); Cy("prop_bb_stem", (13.0, 11.8, 0.3), 0.35, 1.4, st)
    Cy("prop_bb_bowl", (13.0, 11.8, 1.6), 1.4, 0.4, st); Cy("prop_bb_water", (13.0, 11.8, 1.95), 1.2, 0.05, wat)
    # 长椅（前景左）
    wood = T("bench_w", (0.7, 0.45, 0.25)); met = T("bench_m", (0.25, 0.25, 0.3))
    Bx("prop_bench_seat", (-8.0, -10.0, 1.0), (4.2, 1.1, 0.2), wood, bevel=0.04)
    Bx("prop_bench_back", (-8.0, -10.5, 1.8), (4.2, 0.15, 0.9), wood, bevel=0.04)
    for sx in (-1.8, 1.8): Bx("prop_bench_leg", (-8.0 + sx, -10.0, 0.5), (0.2, 1.0, 1.0), met)
    # 前景花盆
    pot = T("pot", (0.85, 0.42, 0.28))
    for x, c in ((-1.5, 0), (1.5, 2), (9.5, 4)):
        Co("prop_pot", (x, -9.8, 0), 0.6, 0.8, 0.9, pot, seg=14)
        flower_plant(x, -9.8, cols[c], 1.3)
        Sp("deco_pf", (x, -9.8, 0.95), (0.5, 0.5, 0.2), T("pot_soil", (0.35, 0.22, 0.12)))
    for x, y, z, c in ((-6, 3.5, 4.0, (1.0, 0.6, 0.7)), (4.5, -2.0, 4.8, (1.0, 0.8, 0.3)), (11, 6, 3.5, (0.6, 0.7, 1.0))):
        butterfly(x, y, z, c)
    bee(-2.5, 6.0, 3.3); bee(7.0, -4.5, 3.8)
    for (c, r) in [(0, 0), (0, 1), (0, 2), (0, 4)]: plant("dew", c, r)
    for (c, r) in [(1, 0), (1, 4), (2, 2)]: plant("burr", c, r)
    for (c, r) in [(1, 1), (1, 3)]: plant("vine", c, r)
    plant("bell", 3, 2)
    for (c, r) in [(2, 1), (2, 3), (3, 0), (3, 4)]: plant("frost", c, r)
    for (c, r) in [(4, 2), (4, 4)]: plant("shell", c, r)
    seed_shot(*cell(3.3, 1)); ice_shot(*cell(3.6, 3), 1.3); ice_shot(cell(4.8, 0)[0], cell(4.8, 0)[1], 1.2)
    pest("beetle", 5.7, 1); pest("moth", 6.6, 3, z=0.9); pest("ladybug", 7.7, 0); pest("snail", 5.9, 4); pest("ant", 7.9, 2); pest("ant", 5.0, 2)
    dew_drop(*cell(0.6, 0.5), 1.8); dew_drop(*cell(1.8, 2.8), 2.2, 1.1)
    carts()

def apple_tree(x, y, s=1.0, seed=0):
    rng = random.Random(seed)
    tr, lf, lf2, ap = T("tree_trunk", (0.5, 0.33, 0.2)), T("tree_leaf", (0.38, 0.6, 0.2)), T("tree_leaf2", (0.5, 0.7, 0.25)), T("apple", (0.9, 0.2, 0.12))
    Cy("prop_trunk", (x, y, 0), 0.5 * s, 3.6 * s, tr, seg=10)
    Co("prop_trunk_base", (x, y, 0), 0.8 * s, 0.5 * s, 0.8 * s, tr, seg=10)
    for dx, dz in ((-0.35, 0.3), (0.4, 0.2)):
        Cy("prop_branch", (x + dx * 1.2 * s, y, 3.1 * s), 0.18 * s, 1.5 * s, tr, dirv=(dx * 2, 0, 1), seg=8)
    blobs = [(0, 0, 5.2, 2.3), (-1.7, 0.2, 4.6, 1.8), (1.8, -0.1, 4.7, 1.9), (0.1, 0.5, 6.4, 1.6), (-0.8, -0.5, 5.7, 1.6), (1.0, -0.4, 5.9, 1.5)]
    for i, (dx, dy, dz, r) in enumerate(blobs):
        Sp("prop_canopy", (x + dx * s, y + dy * s, dz * s), (r * s, r * s, r * s * 0.9), lf if i % 2 == 0 else lf2, seg=(18, 12))
    for i in range(9):
        a = rng.uniform(0, 6.28); r = rng.uniform(1.2, 2.2)
        Sp("prop_apple", (x + math.cos(a) * r * s, y - 1.3 * s - abs(math.sin(a)) * 0.4, (4.2 + rng.uniform(-0.4, 1.4)) * s), (0.26 * s,) * 3, ap, seg=(10, 8))

def lantern(x, y):
    p, g = T("lan_pole", (0.3, 0.22, 0.16)), E("lan_glow", (1.0, 0.75, 0.3), 1.0)
    Cy("prop_lan_pole", (x, y, 0), 0.1, 3.2, p, seg=8)
    Bx("prop_lan_cap", (x, y, 3.65), (0.75, 0.75, 0.15), p)
    Bx("prop_lan_body", (x, y, 3.35), (0.5, 0.5, 0.55), g)

def build_level3():
    hedge(8.0, -12, 12, col=(0.3, 0.45, 0.2), n_rows=1)
    fence(-20, 20, 9.3, col=(0.75, 0.55, 0.38))
    for i, x in enumerate((-12, -6, 0, 6, 12)):
        apple_tree(x + (1.0 if i % 2 else 0), 12.5 + (0.8 if i % 2 else 0), 1.15, seed=i)
    apple_tree(-17.5, 6.5, 1.0, seed=9); apple_tree(18.5, 7.5, 1.1, seed=11)
    # 落地的苹果和果篮
    ap = T("apple", (0.9, 0.2, 0.12)); gold = T("apple_y", (0.95, 0.75, 0.2))
    rng = random.Random(3)
    for i in range(14):
        x, y = rnd_in(rng, -14, 14, -11, -8)
        Sp("deco_apple", (x, y, 0.27), (0.3, 0.3, 0.3), ap if i % 3 else gold, seg=(12, 8))
        Co("deco_stem", (x, y, 0.5), 0.03, 0.02, 0.18, T("stem", (0.4, 0.28, 0.15)), seg=5)
    crate(-9, -9.7, ap, 5); crate(-6.8, -10.4, gold, -4)
    # 梯子
    wood = T("ladder", (0.78, 0.55, 0.3))
    for sx in (-0.45, 0.45): Cy("prop_ladder", (-15.5 + sx, 11.0, 0), 0.09, 5.0, wood, dirv=(0, 0.25, 1), seg=8)
    for k in range(8): Cy("prop_rung", (-15.95, 11.0 + k * 0.1, 0.55 + k * 0.55), 0.06, 0.95, wood, dirv=(1, 0, 0), seg=8)
    lantern(-11.9, 9.0); lantern(11.9, 9.0); lantern(-12.6, -7.9)
    # 飘落的叶子
    lf = T("fall_leaf", (0.95, 0.55, 0.15)); lf2 = T("fall_leaf2", (0.85, 0.3, 0.12))
    for i in range(16):
        x, y = rnd_in(rng, -16, 18, -9, 8)
        Sp("deco_leaf", (x, y, rng.uniform(0.15, 0.4)), (0.28, 0.16, 0.03), lf if i % 2 else lf2, rot=(0, 0, rng.uniform(0, 3)), seg=(8, 6))
    for (c, r) in [(0, 0), (0, 2), (0, 4), (1, 1)]: plant("dew", c, r)
    for (c, r) in [(2, 0), (2, 2), (2, 4)]: plant("burr", c, r)
    plant("bubble", 1, 3); plant("hive", 3, 0); plant("vine", 3, 4)
    for (c, r) in [(2, 1), (3, 3)]: plant("frost", c, r)
    for (c, r) in [(4, 1), (4, 3)]: plant("shell", c, r)
    plant("chili", 3, 2); 
    cx, cy = cell(5.2, 2); blast(cx, cy - 0.3, 1.3, 1.1)
    seed_shot(*cell(3.5, 0)); seed_shot(*cell(3.4, 4)); ice_shot(*cell(4.6, 1), 1.3)
    pest("hopper", 5.6, 0, z=2.3, dy=0.0); pest("hopper", 7.4, 3, z=0.0); pest("spider", 6.3, 4); pest("ant", 4.9, 4)
    pest("caterpillar", 7.6, 1); pest("snail", 8.4, 4); pest("ant", 8.2, 2)
    dew_drop(*cell(0.8, 0.7), 2.0); dew_drop(*cell(2.2, 3.0), 2.5, 1.1)
    carts()

def mushroom(x, y, s=1.0):
    st, cap, sp = T("mu_stem", (0.9, 0.95, 0.9), tint=False), E("mu_cap", (0.45, 1.0, 0.85), 1.0), E("mu_spot", (0.9, 1.0, 1.0), 1.0)
    Cy("deco_mu_stem", (x, y, 0), 0.16 * s, 0.6 * s, st, seg=8)
    Sp("deco_mu_cap", (x, y, 0.65 * s), (0.5 * s, 0.5 * s, 0.32 * s), cap)
    for dx, dy in ((0.2, -0.2), (-0.2, -0.15), (0.0, -0.3)):
        Sp("deco_mu_spot", (x + dx * s, y + dy * s, 0.8 * s), (0.08 * s,) * 3, sp, seg=(8, 6))

def firefly(x, y, z):
    g, c = E("ff_glow", (0.95, 1.0, 0.35), 1.0), E("ff_core", (1.0, 1.0, 0.85), 1.0)
    Sp("fx_ff", (x, y, z), (0.16, 0.16, 0.16), g, seg=(10, 8)); Sp("fx_ffc", (x, y - 0.05, z), (0.09, 0.09, 0.09), c, seg=(8, 6))

def glass_wall(x0, x1, y, h=7.0, axis="x"):
    fr, gl = T("gh_frame", (0.82, 0.88, 0.92)), TA("gh_glass", (0.55, 0.75, 1.0), 0.28, tint=False)
    n = int(round(abs(x1 - x0) / 2.4))
    step = (x1 - x0) / n
    for i in range(n):
        xc = x0 + step * (i + 0.5)
        if axis == "x": Bx("prop_pane", (xc, y, h / 2 + 0.4), (step - 0.12, 0.08, h - 0.2), gl)
        else: Bx("prop_pane", (y, xc, h / 2 + 0.4), (0.08, step - 0.12, h - 0.2), gl)
    for i in range(n + 1):
        xc = x0 + step * i
        if axis == "x": Bx("prop_gh_post", (xc, y, h / 2 + 0.3), (0.2, 0.2, h + 0.2), fr)
        else: Bx("prop_gh_post", (y, xc, h / 2 + 0.3), (0.2, 0.2, h + 0.2), fr)
    for z in (0.4, h * 0.55, h + 0.4):
        if axis == "x": Bx("prop_gh_rail", ((x0 + x1) / 2, y, z), (abs(x1 - x0) + 0.2, 0.22, 0.2), fr)
        else: Bx("prop_gh_rail", (y, (x0 + x1) / 2, z), (0.22, abs(x1 - x0) + 0.2, 0.2), fr)

def build_level4():
    rng = random.Random(8)
    glass_wall(-14.5, 14.5, 9.5, 7.0)
    glass_wall(-3, 9.5, -14.5 + 0, 7.0, axis="y") if False else None
    # 温室背面展架 + 盆栽
    bench = T("gh_bench", (0.55, 0.42, 0.3)); pot = T("gh_pot", (0.75, 0.4, 0.3)); lf = T("gh_leaf", (0.3, 0.62, 0.4))
    Bx("prop_shelf", (-3.0, 8.4, 1.0), (24, 1.0, 0.25), bench, bevel=0.04)
    for sx in range(-6, 7, 3): Bx("prop_shelf_leg", (sx * 2 - 2.5, 8.4, 0.5), (0.2, 0.8, 1.0), bench)
    for i in range(10):
        x = -13 + i * 2.5
        Co("prop_pot", (x, 8.4, 1.1), 0.5, 0.65, 0.8, pot, seg=12)
        Sp("prop_pot_leaf", (x, 8.4, 2.2), (0.8, 0.7, 0.9), lf)
    # 发光蘑菇、萤火虫
    for x, y, s in ((-13.5, -7.5, 1.3), (-12.4, -8.1, 0.8), (13.5, 8.0, 1.2), (14.5, -7.3, 1.4), (13.8, -7.9, 0.8), (-16.2, 9.5, 1.5)):
        mushroom(x, y, s)
    for i in range(22):
        firefly(rng.uniform(-14, 15), rng.uniform(-8, 8), rng.uniform(1.8, 5.5))
    # 挂灯
    ch, bu = T("hl_chain", (0.4, 0.4, 0.45), tint=False), E("hl_bulb", (1.0, 0.85, 0.45), 1.0)
    for x in (-8, 0, 8):
        Cy("prop_chain", (x, 9.0, 4.5), 0.04, 3.0, ch, seg=6)
        Sp("prop_bulb", (x, 9.0, 4.3), (0.35, 0.35, 0.35), bu)
    # 地面水洼 / 前景盆栽
    for x in (12.8, 16.8):
        Co("prop_pot", (x, -9.8, 0), 0.7, 0.9, 1.0, pot, seg=14)
        Sp("prop_pot_leaf", (x, -9.8, 1.7), (1.0, 0.9, 1.0), lf)
        Sp("prop_pot_leaf2", (x + 0.5, -9.9, 2.2), (0.6, 0.55, 0.6), T("gh_leaf2", (0.4, 0.75, 0.5)))
    Cy("deco_rim", (15.5, -9.5, 0), 0.0, 0.0, bench, seg=3) if False else None
    for (c, r) in [(0, 0), (0, 2), (0, 3), (0, 4)]: plant("dew", c, r)
    for (c, r) in [(1, 0), (1, 3), (2, 2)]: plant("puff", c, r)
    plant("bell", 1, 1); plant("bubble", 1, 4)
    for (c, r) in [(1, 2), (2, 0)]: plant("burr", c, r)
    plant("hive", 2, 4)
    plant("frost", 3, 1); plant("frost", 3, 3); plant("shell", 4, 2); plant("shell", 4, 4)
    for dx in (0.0,):
        seed_shot(*cell(3.2, 0)); ice_shot(*cell(4.2, 1), 1.3)
    pest("weevil", 6.0, 2); pest("spider", 7.8, 4); pest("ladybug", 6.9, 0); pest("moth", 5.2, 3, z=0.9); pest("ant", 7.6, 1); pest("snail", 8.3, 3)
    dew_drop(*cell(0.6, 0.5), 1.8); dew_drop(*cell(2.5, 3.2), 2.1, 1.0)
    carts()

def boss_fx():
    sc = bpy.context.scene
    rl = bpy.data.lights.new("BossGlow", 'AREA'); rl.energy = 9000; rl.size = 10; rl.color = (1.0, 0.25, 0.12)
    ro = bpy.data.objects.new("BossGlow", rl); ro.location = (13.4, 8.5, 9.0); sc.collection.objects.link(ro)
    ro.rotation_euler = (Vector((13.4, -1.2, 3.0)) - Vector((13.4, 8.5, 9.0))).to_track_quat('-Z', 'Y').to_euler()
    rl2 = bpy.data.lights.new("BossFill", 'AREA'); rl2.energy = 2500; rl2.size = 12; rl2.color = (0.55, 0.3, 0.9)
    r2 = bpy.data.objects.new("BossFill", rl2); r2.location = (-14, -12, 12); sc.collection.objects.link(r2)
    r2.rotation_euler = (Vector((0, 0, 0)) - Vector((-14, -12, 12))).to_track_quat('-Z', 'Y').to_euler()
    em = E("ember", (1.0, 0.5, 0.15), 1.0)
    rng = random.Random(4)
    for i in range(70):
        Sp("fx_ember", (rng.uniform(-6, 20), rng.uniform(-6, 9), rng.uniform(0.8, 9)), (0.07, 0.07, 0.07), em, seg=(8, 6))

def build_level5():
    # 暗红天空光 + 破败的围栏、枯树、尖刺藤蔓、巨石
    dead = T("b_dead", (0.3, 0.2, 0.2)); dead2 = T("b_dead2", (0.42, 0.3, 0.3)); rock = T("b_rock", (0.45, 0.38, 0.42)); rock2 = T("b_rock2", (0.58, 0.5, 0.54))
    rng = random.Random(33)
    # 草坪上的焦痕和裂缝
    scorch = T("b_scorch", (0.18, 0.12, 0.12)); crack = T("b_crack", (0.1, 0.06, 0.07), tint=False); lava = E("b_lava", (1.0, 0.35, 0.2), 1.0)
    for (x, y, rx, ry) in ((2.0, -3.5, 1.7, 1.0), (-5.5, 2.5, 1.4, 0.9), (6.5, 4.0, 1.5, 1.0), (-1.5, -5.5, 1.1, 0.8)):
        Sp("deco_scorch", (x, y, 0.03), (rx, ry, 0.03), scorch, seg=(16, 6))
    for (x, y, a) in ((9.2, -2.5, 0.5), (8.4, 1.2, -0.4), (9.6, 4.8, 0.8), (-7.0, -4.0, 0.2)):
        for k in range(4):
            Bx("deco_crack", (x + k * 0.55 * math.cos(a), y + k * 0.55 * math.sin(a), 0.03), (0.7, 0.09, 0.03), crack, rot=(0, 0, a + (k % 2) * 0.5))
        Bx("deco_lava", (x + 0.5, y + 0.05, 0.035), (0.9, 0.04, 0.03), lava, rot=(0, 0, a))
    # 背景：枯树 + 破篱笆 + 石柱 + 红旗
    for i, x in enumerate((-17, -9.5, -3.0, 3.5, 9.5, 17, -24, 24)):
        h = 6.5 + (i % 3) * 1.6; y = 12.5 + (i % 2) * 3.0
        Co("prop_deadtree", (x, y, -0.2), 0.75, 0.22, h, dead, seg=8)
        for k in range(4):
            sgn = -1 if (k + i) % 2 else 1
            z0 = h * (0.45 + 0.13 * k); ln = 3.2 - 0.5 * k
            Co("prop_deadbranch", (x, y, z0), 0.24 - 0.03 * k, 0.03, ln, dead2, dirv=(sgn * 1.0, 0.15 * k - 0.2, 0.8 + 0.2 * k), seg=6)
            Co("prop_deadtwig", (x + sgn * ln * 0.55, y, z0 + ln * 0.5), 0.1, 0.02, ln * 0.55, dead2, dirv=(sgn * 0.5, 0.2, 1.0), seg=5)
    x = -18
    while x <= 18:
        h = rng.uniform(0.9, 1.9); lean = rng.uniform(-0.25, 0.25)
        Bx("prop_brokenfence", (x, 9.0, h / 2), (0.42, 0.14, h), dead2, bevel=0.03, rot=(0, lean, 0))
        x += 0.85 if rng.random() > 0.2 else 1.7
    Bx("prop_brokenrail", (-5, 9.18, 0.9), (9, 0.1, 0.18), dead, rot=(0, 0, 0.0)); Bx("prop_brokenrail", (9, 9.18, 1.1), (7, 0.1, 0.18), dead, rot=(0, 0.1, 0))
    for sx in (-13.5, 13.5):
        Bx("prop_pillar", (sx, 8.6, 2.0), (1.3, 1.3, 4.0), rock2, bevel=0.1)
        Bx("prop_pillar_cap", (sx, 8.6, 4.15), (1.8, 1.8, 0.35), rock, bevel=0.08)
        Cy("prop_flagpole", (sx, 8.6, 4.2), 0.07, 3.0, dead, seg=6)
        Bx("prop_flag", (sx + 0.7, 8.6, 6.3), (1.3, 0.05, 1.0), T("b_flag", (0.75, 0.12, 0.2)))
        GM["star"]("prop_flag_emblem", (sx + 0.7, 8.55, 6.3), 0.32, 0.14, 5, 0.04, E("flag_e", (1.0, 0.85, 0.3), 1.0), euler=(math.radians(90), 0, 0))
    # 巨大的虫咬叶子和岩石
    leaf = T("b_leaf", (0.4, 0.5, 0.25))
    Sp("prop_bigleaf", (-9.5, -10.0, 0.5), (2.4, 1.6, 0.12), leaf, rot=(0.1, 0.05, 0.4))
    for k in range(3): Sp("prop_bite", (-9.5 + k * 0.9 - 0.4, -9.2 + k * 0.1, 0.55), (0.45, 0.45, 0.14), T("b_bg", CUR["bg"]), seg=(10, 6))
    for x, y, s in ((-6.0, -10.3, 1.0), (-4.5, -9.8, 0.6), (7.5, -10.5, 1.3), (16.5, -9.0, 1.6), (-18.5, -10.0, 1.4), (18.5, 6.5, 1.2)):
        Sp("prop_rock", (x, y, 0.5 * s), (0.95 * s, 0.8 * s, 0.7 * s), rock, seg=(8, 6))
        Sp("prop_rock2", (x + 0.7 * s, y + 0.1, 0.3 * s), (0.55 * s, 0.5 * s, 0.4 * s), rock2, seg=(8, 6))
    # 尖刺藤蔓
    th = T("b_thorn", (0.35, 0.18, 0.3)); thc = T("b_thorn2", (0.9, 0.85, 0.7))
    for x in (-14.2, -12.6, 12.8, 14.4):
        Cy("prop_vine", (x, 7.9, 0), 0.22, 1.2, th, dirv=(0.2, 0, 1), seg=8)
        for k in range(5): Co("prop_thorn", (x + 0.1, 7.9 - 0.2, 0.2 + k * 0.25), 0.1, 0.0, 0.5, thc, dirv=(math.sin(k * 2), -1, 0.3), seg=5)
    # 蝗虫大王的巢坑（路面）
    pit = T("b_pit", (0.2, 0.12, 0.1))
    Cy("deco_pit", (15.0, 0, -0.04), 3.3, 0.05, pit, seg=32); Cy("deco_pit_rim", (15.0, 0, -0.06), 3.7, 0.04, T("b_rim", (0.4, 0.3, 0.25)), seg=32)
    # 角色
    for (c, r) in [(0, 0), (0, 3), (0, 4)]: plant("dew", c, r)
    plant("bubble", 0, 1); plant("bell", 0, 2); plant("hive", 3, 2)
    for (c, r) in [(1, 1), (1, 3)]: plant("burr", c, r)
    plant("vine", 1, 2)
    for (c, r) in [(2, 0), (2, 2), (2, 4)]: plant("puff", c, r)
    plant("frost", 3, 1); plant("frost", 3, 3)
    for r in (1, 2, 3): plant("shell", 4, r)
    seed_shot(*cell(3.2, 1)); seed_shot(*cell(3.4, 2)); ice_shot(*cell(3.9, 3), 1.3); ice_shot(*cell(5.0, 3), 1.3)
    pest("moth", 5.7, 0, z=0.9); pest("weevil", 6.0, 3); pest("caterpillar", 5.4, 4); pest("ladybug", 7.6, 0); pest("spider", 6.4, 1); pest("hopper", 7.4, 3); pest("beetle", 7.6, 4)
    k = pest("king", 8.3, 2, rot=52, scale=1.0)
    s = k.scale[0] * 2.2; k.scale = (s, s, s)
    k.location = (12.8, -0.5, 0)
    boss_fx()
    dew_drop(*cell(0.6, 0.5), 1.8)
    carts()

BUILDERS = {"level1_morning": build_level1, "level2_afternoon": build_level2, "level3_dusk": build_level3,
            "level4_greenhouse": build_level4, "level5_boss": build_level5}

# ---------------- 摄像机 / 渲染 ----------------
def setup_camera(loc, target, lens):
    sc = bpy.context.scene
    cd = bpy.data.cameras.new("Camera"); cd.type = 'PERSP'; cd.lens = lens; cd.clip_start = 0.5; cd.clip_end = 1000
    cam = bpy.data.objects.new("Camera", cd); sc.collection.objects.link(cam); sc.camera = cam
    cam.location = Vector(loc)
    d = Vector(target) - Vector(loc)
    cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    cd.shift_y = CUR.get('shift', 0.04)
    cd.dof.use_dof = False; cd.dof.focus_distance = d.length * 0.95; cd.dof.aperture_fstop = 0.45
    return cam

def organize():
    sc = bpy.context.scene
    cols = {n: bpy.data.collections.new(n) for n in ("Chars", "Props", "Ground", "Deco")}
    for c in cols.values(): sc.collection.children.link(c)
    for o in list(sc.objects):
        if o.type in ('CAMERA', 'LIGHT'): continue
        r = o
        while r.parent: r = r.parent
        if r.name.startswith("GG_"): tgt = "Chars"
        elif o.name.startswith("gnd_"): tgt = "Ground"
        elif o.name.startswith("deco_") or o.name.startswith("fx_"): tgt = "Deco"
        else: tgt = "Props"
        for c in list(o.users_collection): c.objects.unlink(o)
        cols[tgt].objects.link(o)
    return cols

def compositor_bloom(strength):
    sc = bpy.context.scene
    try:
        ng = bpy.data.node_groups.new("GG_Comp", "CompositorNodeTree")
        ng.interface.new_socket("Image", in_out='OUTPUT', socket_type='NodeSocketColor')
        rl = ng.nodes.new("CompositorNodeRLayers"); gl = ng.nodes.new("CompositorNodeGlare"); go = ng.nodes.new("NodeGroupOutput")
        try: gl.inputs["Type"].default_value = 'Bloom'
        except Exception as e: print("glare type", e)
        gl.inputs["Threshold"].default_value = 1.6
        try: gl.inputs["Strength"].default_value = strength
        except Exception: pass
        try: gl.inputs["Size"].default_value = 0.6
        except Exception: pass
        ng.links.new(rl.outputs["Image"], gl.inputs["Image"]); ng.links.new(gl.outputs["Image"], go.inputs[0])
        sc.compositing_node_group = ng
        return True
    except Exception as e:
        print("compositor bloom failed:", e)
        return False

def render_setup(cols):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    cy = sc.cycles
    cy.device = 'CPU'
    cy.samples = 24 if FAST else int(os.environ.get("GG_SAMPLES", "40"))
    cy.use_adaptive_sampling = True; cy.adaptive_threshold = 0.02
    cy.use_denoising = True
    try: cy.denoiser = 'OPENIMAGEDENOISE'
    except Exception: pass
    cy.max_bounces = 6; cy.diffuse_bounces = 3; cy.glossy_bounces = 3; cy.transmission_bounces = 4; cy.transparent_max_bounces = 8
    cy.sample_clamp_indirect = 8.0; cy.caustics_reflective = False; cy.caustics_refractive = False
    sc.render.resolution_x, sc.render.resolution_y = (1920, 1080)
    sc.render.resolution_percentage = 50 if FAST else 100
    for vt in ("Khronos PBR Neutral", "AgX", "Standard"):
        try: sc.view_settings.view_transform = vt; break
        except Exception: pass
    sc.view_settings.exposure = CUR["exposure"]
    sc.render.use_freestyle = False
    sc.render.film_transparent = False
    compositor_bloom(CUR["bloom"])

def build_scene(key):
    CUR.clear(); CUR.update(LEVELS[key]); MY.clear()
    GM["reset"]()
    GM["MATS"].clear(); GM["ROOT"] = None
    random.seed(1)
    ground_and_lawn(); cottage(); dirt_path(); small_tufts(sum(map(ord, key)) % 1000)
    backdrop()
    BUILDERS[key]()
    sun_world()
    loc, target, lens = CUR["cam"]
    setup_camera(loc, target, lens)
    cols = organize()
    render_setup(cols)
    bpy.context.scene["gg_level"] = CUR["cn"]
    os.makedirs(SCENE_DIR, exist_ok=True); os.makedirs(REND_DIR, exist_ok=True)
    fp = os.path.join(SCENE_DIR, key + ".blend")
    bpy.ops.wm.save_as_mainfile(filepath=fp)
    if os.environ.get("GG_NORENDER") != "1":
        bpy.context.scene.render.filepath = os.path.join(REND_DIR, ("fast_" if FAST else "") + key + ".png")
        bpy.ops.render.render(write_still=True)

exec(open(os.path.join(OUT, "scripts", "gg_scenes_v2.py"), encoding="utf-8").read())
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for k in (argv or list(LEVELS)):
    build_scene(k)

if not argv and os.environ.get("GG_NORENDER") != "1":
    import subprocess
    subprocess.run(["python3", os.path.join(OUT, "scripts", "make_contact_sheet.py"), "fast_" if FAST else ""], check=False)
