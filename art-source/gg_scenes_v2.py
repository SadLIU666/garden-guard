# -*- coding: utf-8 -*-
# v2.0 新增 5 个关卡场景（原创）：荷塘水园 / 雾夜竹林 / 温室屋顶 / 冬雪花园 / 虫后深巢
# 由 gg_scenes.py 在命令行逻辑之前 exec 进来，复用其中的材质与建模函数。
LEVELS.update({
 "level6_pond": dict(cn="荷塘水园", tile=(1.05,0.6), a=(0.42,0.70,0.32), b=(0.36,0.62,0.28), bg=(0.36,0.6,0.3),
        sky=dict(elev=30, rot=-40, dust=1.2, air=1.0, strength=1.0, sun_size=2.0), exposure=-1.8, glow=2.0,
        hill=(0.4,0.6,0.52), leaves=[(0.28,0.55,0.3),(0.35,0.62,0.32),(0.6,0.8,0.5)], bloom=0.1,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
 "level7_bamboo": dict(cn="雾夜竹林", tile=(1.5,0.9), a=(0.25,0.42,0.32), b=(0.21,0.37,0.28), bg=(0.1,0.18,0.16),
        sky=None, exposure=0.35, glow=5.0,
        hill=(0.06,0.1,0.14), leaves=[(0.12,0.25,0.18),(0.1,0.22,0.2),(0.14,0.3,0.2)], bloom=0.5,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
 "level8_roof": dict(cn="温室屋顶", tile=(1.0,0.82), a=(0.70,0.42,0.30), b=(0.6,0.35,0.25), bg=(0.3,0.36,0.33),
        sky=dict(elev=40, rot=-45, dust=0.6, air=0.9, strength=1.0, sun_size=2.0), grass_out=(0.45,0.6,0.35), exposure=-1.75, glow=2.0,
        hill=(0.55,0.68,0.75), leaves=[(0.35,0.58,0.3),(0.4,0.62,0.32),(0.3,0.5,0.26)], bloom=0.1,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
 "level9_snow": dict(cn="冬雪花园", tile=(1.0,0.9), a=(0.86,0.9,0.96), b=(0.76,0.82,0.9), bg=(0.82,0.86,0.92),
        sky=dict(elev=14, rot=-35, dust=2.0, air=1.2, strength=0.8, sun_size=2.5), grass_out=(0.85,0.88,0.94), exposure=-2.1, glow=2.0,
        hill=(0.85,0.88,0.95), leaves=[(0.92,0.95,1.0),(0.2,0.38,0.3),(0.85,0.9,0.96)], bloom=0.15,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
 "level10_lair": dict(cn="虫后深巢", tile=(1.1,0.85), a=(0.45,0.34,0.28), b=(0.38,0.28,0.24), bg=(0.22,0.14,0.12),
        sky=None, exposure=0.45, glow=5.0, grass_out=(0.35,0.22,0.18),
        hill=(0.12,0.06,0.08), leaves=[(0.2,0.1,0.12),(0.26,0.12,0.14),(0.18,0.1,0.1)], bloom=0.55,
        cam=((-1.0,-30.0,23.5),(-0.5,0.5,0.0),34)),
})

def _tiles_of_row(r):
    import bpy
    out = []
    y = cell(0, r)[1]
    for o in list(bpy.data.objects):
        if o.name.startswith("gnd_tile") and abs(o.location.y - y) < 0.5:
            out.append(o)
    return out

def _remove(objs):
    import bpy
    for o in objs:
        bpy.data.objects.remove(o, do_unlink=True)

def water_mat(name, deep=(0.12, 0.38, 0.55), shallow=(0.35, 0.68, 0.78)):
    key = "wm_" + name
    if key in MY: return MY[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; b = nt.nodes.get("Principled BSDF")
    b.inputs["Roughness"].default_value = 0.08
    try: b.inputs["Specular IOR Level"].default_value = 0.6
    except Exception: pass
    tc = nt.nodes.new("ShaderNodeTexCoord"); nz = nt.nodes.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.6
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].color = (*srgb(deep), 1); ramp.color_ramp.elements[1].color = (*srgb(shallow), 1)
    nt.links.new(nz.outputs["Fac"], ramp.inputs["Fac"]); nt.links.new(ramp.outputs["Color"], b.inputs["Base Color"])
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.25
    wv = nt.nodes.new("ShaderNodeTexWave"); wv.inputs["Scale"].default_value = 0.9; wv.inputs["Distortion"].default_value = 6.0
    nt.links.new(tc.outputs["Object"], wv.inputs["Vector"]); nt.links.new(wv.outputs["Fac"], bump.inputs["Height"]); nt.links.new(bump.outputs["Normal"], b.inputs["Normal"])
    m.diffuse_color = (*srgb(shallow), 1)
    MY[key] = m
    return m

def lily(x, y, s=1.0, flower=None):
    pad = T("lily_pad", (0.3, 0.62, 0.25), rough=0.5); pad2 = T("lily_pad2", (0.42, 0.72, 0.3), rough=0.5)
    Cy("deco_lily", (x, y, 0.02), 0.62 * s, 0.05, pad, seg=24)
    Bx("deco_lily_cut", (x + 0.35 * s, y + 0.1 * s, 0.03), (0.55 * s, 0.08 * s, 0.07), water_mat("pondw"), rot=(0, 0, 0.5))
    Sp("deco_lily_vein", (x, y, 0.05), (0.32 * s, 0.32 * s, 0.01), pad2, seg=(12, 4))
    if flower:
        pm = T("lily_pet_%d" % int(flower[0] * 10), flower, rough=0.5)
        for k in range(8):
            a = k * 0.785
            Sp("deco_lily_pet", (x + math.cos(a) * 0.18 * s, y + math.sin(a) * 0.18 * s, 0.16), (0.2 * s, 0.07 * s, 0.07 * s), pm, rot=(0, -0.5, a), seg=(10, 6))
        Sp("deco_lily_c", (x, y, 0.2), (0.09 * s, 0.09 * s, 0.07 * s), T("lily_c", (1.0, 0.85, 0.3)), seg=(8, 6))

def reed_clump(x, y, s=1.0):
    st = T("reed_st", (0.42, 0.6, 0.25)); hd = T("reed_hd", (0.45, 0.3, 0.18))
    rng = random.Random(int(x * 31 + y * 17) & 0xffff)
    for k in range(6):
        ox, oy = rng.uniform(-0.5, 0.5) * s, rng.uniform(-0.3, 0.3) * s
        h = rng.uniform(2.2, 3.4) * s
        lean = (rng.uniform(-0.15, 0.15), rng.uniform(-0.1, 0.1), 1)
        Cy("prop_reed", (x + ox, y + oy, 0), 0.04 * s, h, st, dirv=lean, seg=6)
        if k % 2 == 0:
            Cy("prop_reedhd", (x + ox + lean[0] * h, y + oy + lean[1] * h, h * 0.92), 0.11 * s, 0.6 * s, hd, dirv=lean, seg=8)

def build_level6():
    # 荷塘：第 2、4 行是水面（游戏里 rows 1、3），两侧是池塘岸边
    wm = water_mat("pondw")
    for r in (1, 3):
        _remove(_tiles_of_row(r))
        x0, y = cell(0, r)
        Bx("gnd_water", (0, y, -0.12), (22.4, CH - 0.05, 0.22), wm)
        Bx("gnd_water_bed", (0, y, -0.42), (22.6, CH + 0.1, 0.3), T("pond_bed", (0.2, 0.3, 0.25)))
        # 水边的石头
        rng = random.Random(r * 13)
        for k in range(16):
            xx = -11.0 + k * 1.45 + rng.uniform(-0.2, 0.2)
            for sy in (-1, 1):
                Sp("deco_bank", (xx, y + sy * (CH / 2 - 0.05), 0.0), (0.38, 0.16, 0.1), T("bank_st", (0.6, 0.58, 0.52)), seg=(8, 5))
    # 背后的大池塘 + 荷叶 + 小桥
    Bx("prop_bigpond", (0, 16, -0.2), (60, 14, 0.3), wm)
    rng = random.Random(61)
    for i in range(26):
        x = rng.uniform(-28, 28); y = rng.uniform(10.5, 22)
        lily(x, y, rng.uniform(0.9, 1.6), (1.0, 0.75, 0.85) if i % 4 == 0 else None)
    for i in range(10):
        x = rng.uniform(-26, 26); y = rng.uniform(11, 21)
        Cy("prop_lotus_st", (x, y, 0), 0.05, 2.2, T("lotus_st", (0.35, 0.55, 0.25)), seg=6)
        Sp("prop_lotus_leaf", (x, y, 2.2), (1.3, 1.3, 0.25), T("lotus_leaf", (0.3, 0.6, 0.3), rough=0.5), seg=(18, 8))
    for x in (-13.5, 13.2, -22, 22):
        reed_clump(x, 9.2, 1.0)
    # 木桥
    wood = T("bridge_w", (0.6, 0.42, 0.25), rough=0.8)
    for k in range(9):
        Bx("prop_bridge", (6 + k * 0.85, 14.5, 0.9 + math.sin(k / 8 * math.pi) * 0.9), (0.75, 2.6, 0.15), wood, bevel=0.03)
    for k in (0, 8):
        Cy("prop_bridge_post", (6 + k * 0.85, 13.3, -0.3), 0.12, 1.8, wood, seg=8)
    # 前景的芦苇和荷叶
    for x in (-18, -8, 2, 15, 22):
        reed_clump(x, -10.5, 0.8)
    for i in range(8):
        lily(rng.uniform(-24, 24), rng.uniform(-14, -11), rng.uniform(0.8, 1.2))
    carts()

def bamboo(x, y, h, s=1.0):
    st = T("bamboo_st", (0.32, 0.55, 0.3), rough=0.5); nd = T("bamboo_nd", (0.25, 0.45, 0.22)); lf = T("bamboo_lf", (0.22, 0.48, 0.22))
    seg_h = 1.4 * s
    n = int(h / seg_h)
    for k in range(n):
        Cy("prop_bamboo", (x, y, k * seg_h), 0.2 * s, seg_h - 0.05, st, seg=10)
        Cy("prop_bamboo_nd", (x, y, k * seg_h + seg_h - 0.08), 0.23 * s, 0.1, nd, seg=10)
        if k > n // 2 and k % 2 == 0:
            for j in range(3):
                a = (k * 2.1 + j * 2.0)
                Sp("prop_bamboo_lf", (x + math.cos(a) * 0.9 * s, y + math.sin(a) * 0.5 * s, k * seg_h + 0.3), (0.9 * s, 0.14 * s, 0.03), lf, rot=(0, -0.3, a), seg=(10, 4))

def stone_lantern(x, y, s=1.0, light=True):
    st = T("slant_st", (0.55, 0.55, 0.52)); st2 = T("slant_st2", (0.45, 0.45, 0.42))
    Cy("prop_sl_base", (x, y, 0), 0.5 * s, 0.4 * s, st2, seg=8)
    Cy("prop_sl_post", (x, y, 0.4 * s), 0.2 * s, 1.0 * s, st, seg=8)
    Bx("prop_sl_box", (x, y, 1.75 * s), (0.9 * s, 0.9 * s, 0.7 * s), st, bevel=0.05)
    Bx("prop_sl_glow", (x, y, 1.75 * s), (0.6 * s, 0.95 * s, 0.4 * s), E("slant_e", (1.0, 0.72, 0.35), 4.0))
    Co("prop_sl_roof", (x, y, 2.1 * s), 0.85 * s, 0.1 * s, 0.6 * s, st2, seg=6)
    if light:
        pl = bpy.data.lights.new("SL", 'POINT'); pl.energy = 220 * s; pl.color = (1.0, 0.7, 0.4); pl.shadow_soft_size = 0.4
        po = bpy.data.objects.new("SL", pl); po.location = (x, y - 0.7, 1.8 * s); bpy.context.scene.collection.objects.link(po)

def build_level7():
    rng = random.Random(71)
    # 竹林背景：层层竹子
    for i in range(60):
        x = rng.uniform(-40, 40); y = rng.uniform(9.5, 30)
        bamboo(x, y, rng.uniform(9, 16), rng.uniform(0.8, 1.2))
    for x in (-16, 17, -22, 23):
        bamboo(x, rng.uniform(-3, 5), 14, 1.1)
    # 石灯笼、石板路
    stone_lantern(-12.6, 8.8, 1.1); stone_lantern(12.6, 8.8, 1.1); stone_lantern(0, 9.2, 0.9)
    stn = T("flag7", (0.5, 0.5, 0.48))
    for i in range(10):
        Cy("deco_flag7", (rng.uniform(-10, 10), rng.uniform(-11.5, -9), -0.05), rng.uniform(0.5, 0.8), 0.12, stn, seg=10)
    # 萤火虫
    ff = E("ffly7", (0.95, 1.0, 0.55), 6.0)
    for i in range(40):
        Sp("fx_ffly", (rng.uniform(-30, 30), rng.uniform(8, 22), rng.uniform(1, 7)), (0.06, 0.06, 0.06), ff, seg=(6, 4))
    # 地面雾层（场景外），游戏内再叠动态雾
    # 竹篱笆
    bfm = T("bfence", (0.62, 0.55, 0.32))
    x = -12
    while x <= 12:
        Cy("prop_bfence", (x, 8.0, 0), 0.1, 1.4, bfm, seg=6); x += 0.45
    for z in (0.5, 1.1):
        Cy("prop_bfence_rail", (-12, 8.0, z), 0.06, 24, bfm, dirv=(1, 0, 0), seg=6)
    carts()

def build_level8():
    # v2.1 温室屋顶（重做）：整片玻璃温室的屋顶。格子是一块块磨砂玻璃屋面板（白色铝框），
    # 第 5 列左侧是屋脊（白色屋脊梁 + 通风帽）；板子外面是更多玻璃屋面，透过玻璃能看到温室里的绿植。
    import bpy
    rm = [o for o in bpy.data.objects if o.name.startswith(("deco_grass", "gnd_world", "prop_dirt", "deco_peb", "deco_d", "gnd_hill", "prop_path", "deco_flag"))]
    _remove(rm)
    rng = random.Random(81)
    alu = T("gh_alu", (0.93, 0.94, 0.92), rough=0.35, metal=0.3)
    alu2 = T("gh_alu2", (0.78, 0.8, 0.8), rough=0.4, metal=0.4)
    glass_out = TA("gh_glass_out", (0.72, 0.88, 0.95), 0.42, tint=False)
    # 温室内部（玻璃下面）：深色土床 + 一丛丛绿植 + 几朵花
    Bx("gnd_inside", (0, 10, -4.2), (260, 220, 1.0), noise_mat("gh_in_soil", (0.18, 0.24, 0.14), (0.26, 0.34, 0.2), scale=0.6, bump=0.4))
    leaf_ms = [T("gh_in_leaf%d" % i, c, rough=0.8) for i, c in enumerate([(0.22, 0.45, 0.2), (0.3, 0.55, 0.25), (0.18, 0.38, 0.2), (0.38, 0.6, 0.28)])]
    flo_ms = [T("gh_in_flo%d" % i, c, rough=0.6) for i, c in enumerate([(1.0, 0.75, 0.3), (0.95, 0.5, 0.6), (1.0, 0.95, 0.85)])]
    for i in range(260):
        x = rng.uniform(-48, 48); y = rng.uniform(-26, 40)
        if -11.6 < x < 11.6 and -7.4 < y < 7.4: continue
        s = rng.uniform(0.9, 2.2)
        Sp("deco_in_leaf", (x, y, -3.6 + s * 0.3), (s, s * rng.uniform(0.8, 1.1), s * 0.7), rng.choice(leaf_ms), seg=(10, 7))
        if rng.random() < 0.18:
            Sp("deco_in_flo", (x + rng.uniform(-0.5, 0.5), y + rng.uniform(-0.5, 0.5), -3.6 + s * 0.9), (0.35, 0.35, 0.25), rng.choice(flo_ms), seg=(8, 5))
    # 外围玻璃屋面：大玻璃板 + 铝框格栅
    Bx("prop_gh_glass", (0, 6, -0.35), (140, 90, 0.08), glass_out)
    for k in range(-24, 25):
        x = k * 2.5
        if -11.4 < x < 11.4:
            for y0, y1 in ((-40, -7.4), (7.4, 50)):
                Bx("prop_gh_bar", (x, (y0 + y1) / 2, -0.25), (0.14, y1 - y0, 0.16), alu)
        else:
            Bx("prop_gh_bar", (x, 5, -0.25), (0.14, 90, 0.16), alu)
    for k in range(-14, 19):
        y = k * 2.8
        for x0, x1 in ((-70, -11.4), (11.4, 70)):
            Bx("prop_gh_bar", ((x0 + x1) / 2, y, -0.24), (x1 - x0, 0.12, 0.14), alu)
        if not (-7.4 < y < 7.4):
            Bx("prop_gh_bar", (0, y, -0.24), (22.8, 0.12, 0.14), alu)
    # 格子：磨砂玻璃屋面板（两种浅色交替，格子分明）+ 每块的白色铝框
    ga = TA("gh_tile_a", (0.86, 0.95, 0.96), 0.93, tint=False)
    gb = TA("gh_tile_b", (0.70, 0.86, 0.88), 0.93, tint=False)
    for o in list(bpy.data.objects):
        if o.name.startswith("gnd_tile"):
            c = int(round(o.location.x / CW + 4.0)); r = int(round(2.0 - o.location.y / CH))
            o.data.materials.clear(); o.data.materials.append(ga if (r + c) % 2 == 0 else gb)
    for o in list(bpy.data.objects):
        if o.name.startswith("gnd_soil"):
            o.data.materials.clear(); o.data.materials.append(T("gh_deck", (0.55, 0.6, 0.62), rough=0.5, metal=0.2))
    for r in range(ROWS):
        for c in range(COLS):
            x, y = cell(c, r)
            Bx("deco_gh_fr", (x, y + CH / 2 - 0.12, 0.08), (CW - 0.1, 0.1, 0.06), alu)
            Bx("deco_gh_fr", (x, y - CH / 2 + 0.12, 0.08), (CW - 0.1, 0.1, 0.06), alu)
            Bx("deco_gh_fr", (x - CW / 2 + 0.12, y, 0.08), (0.1, CH - 0.1, 0.06), alu)
            Bx("deco_gh_fr", (x + CW / 2 - 0.12, y, 0.08), (0.1, CH - 0.1, 0.06), alu)
            # 玻璃上的一道高光
            Bx("deco_gh_glint", (x - 0.35, y + 0.5, 0.075), (0.08, 1.1, 0.01), E("gh_glint", (1.0, 1.0, 1.0), 0.6), rot=(0, 0, 0.6))
    # 板子四周：白色铝制檐沟
    for o in list(bpy.data.objects):
        if o.name.startswith(("prop_edge", "prop_plank_line")):
            o.data.materials.clear(); o.data.materials.append(alu2)
    # 屋脊：第 5 列左侧（和游戏里的屋脊一致）
    rx = cell(4, 0)[0] - CW / 2
    Bx("prop_ridge", (rx, 0.0, 0.32), (0.46, 14.6, 0.5), alu, bevel=0.06)
    Bx("prop_ridge_top", (rx, 0.0, 0.62), (0.22, 14.6, 0.12), alu2, bevel=0.03)
    for k in range(6):
        y = -5.6 + k * 2.24
        Co("prop_ridge_vent", (rx, y, 0.66), 0.32, 0.12, 0.35, alu2, seg=12)
    # 右边：害虫走过来的铝格栅走道
    grate = T("gh_grate", (0.5, 0.54, 0.56), rough=0.45, metal=0.5)
    Bx("prop_walk", (14.6, 0, -0.15), (6.8, 14.6, 0.2), grate, bevel=0.04)
    for k in range(30):
        Bx("deco_walk_slot", (14.6, -7.0 + k * 0.48, -0.03), (6.4, 0.08, 0.04), T("gh_slot", (0.32, 0.35, 0.37)))
    for y in (-7.6, 7.6):
        Bx("prop_walk_rail", (14.6, y, 0.6), (6.8, 0.1, 0.1), alu)
    # 板子上方的屋顶小景：打开的天窗、风向标、花箱、喷壶、水桶
    for i, x in enumerate((-8, -1, 6)):
        Bx("prop_vent_frame", (x, 10.2, 0.2), (3.0, 2.2, 0.16), alu)
        Bx("prop_vent_pane", (x, 10.6, 0.9), (2.8, 0.1, 1.8), glass_out, rot=(0.5, 0, 0))
    Cy("prop_vane_pole", (10, 9.6, 0), 0.06, 3.6, alu2)
    Co("prop_vane_arrow", (10.8, 9.6, 3.4), 0.18, 0.0, 0.9, T("gh_vane", (0.85, 0.35, 0.25)), dirv=(1, 0, 0), seg=8)
    Bx("prop_vane_tail", (9.4, 9.6, 3.4), (0.7, 0.04, 0.5), T("gh_vane", (0.85, 0.35, 0.25)))
    pot = T("pot8", (0.75, 0.42, 0.28)); box_m = T("gh_box", (0.62, 0.42, 0.25))
    for x in (-13.5, 13.8, 16.8):
        Co("prop_pot", (x, 8.8, 0), 0.5, 0.7, 1.0, pot, seg=14)
        Sp("prop_pot_pl", (x, 8.8, 1.3), (0.7, 0.7, 0.6), T("pot_pl", (0.35, 0.6, 0.3)), seg=(12, 8))
    for x in (-4.0, 2.6):
        Bx("prop_planter", (x, 8.6, 0.3), (3.0, 0.9, 0.7), box_m, bevel=0.05)
        for j in range(5):
            Sp("prop_planter_fl", (x - 1.2 + j * 0.6, 8.6, 0.85), (0.32, 0.32, 0.26), flo_ms[j % 3], seg=(8, 6))
    watering_can(-10.2, 8.9, rot=0.4)
    carts()

def pine(x, y, s=1.0, snow=True):
    tr = T("pine_tr", (0.35, 0.24, 0.16)); nd = T("pine_nd", (0.16, 0.36, 0.28)); sn = T("pine_sn", (0.95, 0.97, 1.0), rough=0.6)
    Cy("prop_pine_tr", (x, y, -0.2), 0.3 * s, 1.5 * s, tr, seg=8)
    for k in range(4):
        z = (1.0 + k * 1.25) * s; r = (2.0 - k * 0.42) * s
        Co("prop_pine", (x, y, z), r, 0.05, 1.9 * s, nd, seg=12)
        if snow:
            Co("prop_pine_sn", (x, y, z + 0.55 * s), r * 0.72, 0.05, 1.4 * s, sn, seg=12)

def snowman(x, y, s=1.0):
    sn = T("sman", (0.96, 0.97, 1.0), rough=0.5)
    Sp("prop_sman1", (x, y, 0.8 * s), (0.9 * s, 0.9 * s, 0.85 * s), sn)
    Sp("prop_sman2", (x, y, 2.0 * s), (0.62 * s, 0.62 * s, 0.6 * s), sn)
    Co("prop_sman_nose", (x, y - 0.6 * s, 2.05 * s), 0.08 * s, 0.0, 0.45 * s, T("carrot9", (1.0, 0.5, 0.15)), dirv=(0, -1, 0), seg=8)
    for sx in (-0.2, 0.2):
        Sp("prop_sman_eye", (x + sx * s, y - 0.52 * s, 2.25 * s), (0.07 * s, 0.05 * s, 0.07 * s), T("coal", (0.1, 0.1, 0.12)), seg=(8, 6))
    Cy("prop_sman_hat", (x, y, 2.55 * s), 0.42 * s, 0.1 * s, T("hat9", (0.75, 0.2, 0.25)), seg=14)
    Cy("prop_sman_hat2", (x, y, 2.6 * s), 0.3 * s, 0.5 * s, T("hat9", (0.75, 0.2, 0.25)), seg=14)
    Cy("prop_sman_scarf", (x, y, 1.55 * s), 0.55 * s, 0.22 * s, T("scarf9", (0.3, 0.55, 0.85)), seg=14)

def build_level9():
    rng = random.Random(91)
    sn = T("snowpile", (0.95, 0.97, 1.0), rough=0.6)
    # 格子边缘的积雪
    for r in range(ROWS):
        for c in range(COLS):
            x, y = cell(c, r)
            if rng.random() < 0.35:
                Sp("deco_snowlump", (x + rng.uniform(-1.0, 1.0), y + rng.uniform(-1.1, 1.1), 0.1), (rng.uniform(0.25, 0.45), rng.uniform(0.18, 0.3), 0.08), sn, seg=(10, 6))
    for k in range(40):
        Sp("prop_snowbank", (rng.uniform(-14, 14), rng.uniform(7.8, 9.5), 0.2), (rng.uniform(1.0, 1.8), 0.9, rng.uniform(0.4, 0.8)), sn, seg=(12, 8))
    for i in range(26):
        x = rng.uniform(-42, 42); y = rng.uniform(10, 30)
        pine(x, y, rng.uniform(1.0, 1.7))
    pine(-15.5, -9.5, 1.0); pine(16.5, 8.5, 1.1)
    snowman(14.0, -9.6, 1.0)
    # 结冰的小池塘、木栅栏
    Cy("prop_ice", (-6, 12, -0.05), 4.0, 0.1, TA("ice9", (0.75, 0.9, 1.0), 0.8, tint=False), seg=32)
    fm = T("fence9", (0.55, 0.4, 0.28))
    x = -12
    while x <= 12:
        Bx("prop_fence9", (x, 9.8, 0.7), (0.22, 0.14, 1.4), fm, bevel=0.03)
        Sp("prop_fence9_sn", (x, 9.8, 1.45), (0.2, 0.14, 0.1), sn, seg=(8, 5))
        x += 1.0
    Bx("prop_fence9_rail", (0, 9.85, 1.0), (24, 0.1, 0.16), fm)
    # 雪花（只在场景外）
    fl = E("flake9", (1.0, 1.0, 1.0), 1.2)
    for i in range(160):
        x = rng.uniform(-40, 40); y = rng.uniform(-20, 30)
        if -12 < x < 12 and -8 < y < 8: continue
        Sp("fx_flake", (x, y, rng.uniform(0.5, 9)), (0.07, 0.07, 0.07), fl, seg=(6, 4))
    carts()

def build_level10():
    rng = random.Random(101)
    dirt = T("lair_dirt", (0.4, 0.28, 0.2)); dirt2 = T("lair_dirt2", (0.3, 0.2, 0.15))
    # 白蚁丘
    for (x, y, s) in ((-16, 13, 1.6), (-6, 17, 2.2), (6, 15, 1.8), (17, 13, 1.5), (-26, 20, 2.5), (27, 21, 2.4), (0, 28, 3.0)):
        Co("prop_mound", (x, y, -0.2), 2.4 * s, 0.6 * s, 6 * s, dirt, seg=14)
        for k in range(4):
            a = k * 1.6 + s
            Co("prop_mound_sp", (x + math.cos(a) * 1.2 * s, y + math.sin(a) * 0.8 * s, 1.0 * s), 0.6 * s, 0.1, 3.0 * s, dirt2, seg=10)
        Sp("prop_mound_hole", (x, y - 1.6 * s, 1.2 * s), (0.5 * s, 0.3, 0.55 * s), T("hole", (0.05, 0.03, 0.03)), seg=(10, 6))
    # 盘根错节的树根
    root = T("root10", (0.35, 0.22, 0.16))
    for i in range(14):
        x0 = rng.uniform(-30, 30); y0 = rng.uniform(9, 24)
        Cy("prop_root", (x0, y0, 0.3), rng.uniform(0.25, 0.5), rng.uniform(4, 9), root, dirv=(rng.uniform(-1, 1), rng.uniform(-0.5, 0.3), rng.uniform(-0.1, 0.4)), seg=8)
    # 发光蘑菇、虫卵
    gl = E("glowshroom", (0.65, 0.4, 1.0), 4.0); egg = T("egg10", (0.96, 0.92, 0.82), rough=0.4)
    for i in range(22):
        x = rng.uniform(-24, 24); y = rng.uniform(8.6, 14)
        Cy("prop_gm_st", (x, y, 0), 0.06, 0.6, T("gm_st", (0.85, 0.82, 0.78)), seg=6)
        Sp("prop_gm_cap", (x, y, 0.65), (0.3, 0.3, 0.16), gl, seg=(10, 6))
    for i in range(18):
        x = rng.uniform(13, 18); y = rng.uniform(-6.5, 6.5)
        Sp("deco_egg", (x, y, 0.2), (0.22, 0.32, 0.22), egg, rot=(0, 0.3, rng.uniform(0, 6)), seg=(10, 8))
    # 隧道口（右侧路面）
    Cy("deco_tunnel", (15.0, 0, -0.04), 3.0, 0.05, T("tunnel", (0.08, 0.05, 0.05)), seg=32)
    Cy("deco_tunnel_rim", (15.0, 0, -0.06), 3.5, 0.04, dirt2, seg=32)
    # 紫红色的氛围灯
    sc = bpy.context.scene
    for (x, y, z, col, en) in ((14, 9, 8, (1.0, 0.3, 0.45), 5000), (-14, -12, 12, (0.55, 0.35, 0.95), 2600)):
        l = bpy.data.lights.new("LairL", 'AREA'); l.energy = en; l.size = 12; l.color = col
        o = bpy.data.objects.new("LairL", l); o.location = (x, y, z); sc.collection.objects.link(o)
        o.rotation_euler = (Vector((0, 0, 0)) - Vector((x, y, z))).to_track_quat('-Z', 'Y').to_euler()
    sp = E("spore10", (0.85, 0.6, 1.0), 3.0)
    for i in range(50):
        Sp("fx_spore", (rng.uniform(-30, 30), rng.uniform(8, 26), rng.uniform(0.5, 8)), (0.05, 0.05, 0.05), sp, seg=(6, 4))
    carts()

BUILDERS.update({"level6_pond": build_level6, "level7_bamboo": build_level7, "level8_roof": build_level8,
                 "level9_snow": build_level9, "level10_lair": build_level10})
