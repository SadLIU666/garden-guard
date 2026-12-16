# -*- coding: utf-8 -*-
# ======================= v2.0：第四批新角色（20 植物 + 20 害虫 + 2 首领，全部原创）=======================
# 坐标约定同前：v(x,y,d) 像素单位（y 向下，40 为地面），植物正面朝 -Y，害虫朝 -X。

def _leafpair(tag, x, y, d, L, W, m, spread=0.5, up=0.25):
    for sg in (-1, 1):
        blade(tag, v(x, y, d), (sg, -0.15, up + spread*0.2), L*S, W*S, 1.4*S, m)

def _face(tag, c, R, look=(0.5, -1, 0), smile=True, mo=None, g=6, u=2, r=4.2, angry=False, fwd=None, side=None):
    eyes(tag, c, R*S, fwd or FRONT, side or XAX, g*S, u*S, r*S, look=look, angry=angry)
    if smile and mo is not None:
        p = c + (fwd or FRONT)*R*S*0.93 + Vector((0, 0, -R*S*0.38))
        sph(tag + "_mouth", p, (R*S*0.22, R*S*0.08, R*S*0.12), mo, seg=(14, 8))

# ---------------- 1 蜜罐花 honey：经济（大露珠，慢）----------------
def b_honey():
    st = mat("hon_stem", (0.34, 0.58, 0.22), 0.6); lf = mat("hon_leaf", (0.45, 0.72, 0.26), 0.5)
    wax = mat("hon_wax", (0.95, 0.68, 0.2), 0.35, coat=0.6); band = mat("hon_band", (0.72, 0.42, 0.1), 0.45)
    hon = glass("hon_honey", (1.0, 0.62, 0.08), 0.05); pet = mat("hon_petal", (1.0, 0.86, 0.3), 0.45)
    mo = mat("hon_mouth", (0.35, 0.12, 0.05), 0.5); cell_m = mat("hon_cell", (0.85, 0.55, 0.12), 0.4)
    tube("stem", [(0, 40, 0), (1, 30, 0), (0, 20, 0)], 2.6, st)
    _leafpair("leaf", 0, 34, 0, 17, 9, lf)
    lathe("pot", [(3, -30), (10, -27), (14, -24), (19, -15), (21, -4), (20, 6), (15, 15), (6, 20), (0.5, 21)], 0, 0, wax)
    for y in (-18, 2):
        lathe("band", [(0.1, y - 1.2), (19.6 if y < 0 else 21.3, y - 1.2), (19.8 if y < 0 else 21.5, y + 1.2), (0.1, y + 1.2)], 0, 0, band)
    for i in range(14):
        a = 2*math.pi*i/14
        if math.sin(a) < -0.45: continue
        q = Vector((math.cos(a)*20.6*S, math.sin(a)*20.6*S, (40 + 8)*S))
        o = cyl("cell", q, (math.cos(a), math.sin(a), 0), 3.2*S, 1.2*S, cell_m, seg=6)
    sph("honey_top", v(0, -29, 0), (10*S, 10*S, 4*S), hon)
    for k, (x, d) in enumerate(((7, -6), (-8, -4), (2, -9))):
        tube("drip", [(x, -27, d), (x*1.15, -20 - k*3, d*1.6), (x*1.2, -14 - k*4, d*1.9)], 1.8, hon)
        sph("drip", v(x*1.2, -13 - k*4, d*1.9), 2.4*S, hon)
    for i in range(9):
        a = 2*math.pi*i/9
        blade("petal", v(math.cos(a)*9, -30, math.sin(a)*9), (math.cos(a), math.sin(a), 0.55), 12*S, 8*S, 1.4*S, pet)
    c = v(0, 0, 0)
    _face("honey", c, 20, mo=mo, g=6.5, u=1, r=4.4)
    for sg in (-1, 1):
        sph("cheek", c + Vector((sg*10*S, -19.0*S, -5*S)), (3.2*S, 1*S, 2*S), mat("hon_cheek", (1.0, 0.5, 0.35), 0.5))

# ---------------- 2 萤光苔 moss：夜间便宜经济 ----------------
def b_moss():
    m1 = mat("moss_a", (0.28, 0.55, 0.3), 0.85); m2 = mat("moss_b", (0.35, 0.65, 0.33), 0.85); rock = mat("moss_rock", (0.55, 0.55, 0.58), 0.8)
    st = mat("moss_stalk", (0.55, 0.75, 0.5), 0.5); gl = mat("moss_glow", (0.35, 0.95, 0.8), 0.2, emit=1.0); mo = mat("moss_mouth", (0.1, 0.2, 0.12), 0.5)
    sph("rock", v(0, 30, 0), (22*S, 18*S, 13*S), rock)
    c = v(0, 22, 0)
    sph("head", c, (21*S, 17*S, 14*S), m1)
    for i, dv in enumerate(fib_dirs(40)):
        if dv.z < -0.1 or dv.dot(FRONT) > 0.55: continue
        sph("tuft", c + Vector((dv.x*20*S, dv.y*16*S, dv.z*13*S)), (4.6*S, 4.6*S, 3.4*S), m1 if i % 2 else m2, seg=(12, 8))
    for k, (x, d, h) in enumerate(((-10, 4, 26), (-2, 8, 34), (7, 3, 30), (13, 7, 22), (-14, 9, 18))):
        tube("stalk", [(x, 14, d), (x + 1, 14 - h*0.5, d), (x - 1, 14 - h, d)], 0.9, st)
        sph("spore_ball", v(x - 1, 12 - h, d), 3.4*S, gl, seg=(12, 8))
    _face("moss", c, 17, look=(0.4, -1, 0.1), mo=mo, g=6, u=1, r=3.8)

# ---------------- 3 冰晶果 crystal：即时冻结全场 ----------------
def b_crystal():
    ice = glass("cry_ice", (0.7, 0.92, 1.0), 0.05); core = mat("cry_core", (0.4, 0.75, 1.0), 0.15, emit=0.8, coat=1.0)
    st = mat("cry_stem", (0.35, 0.55, 0.62), 0.5); lf = mat("cry_leaf", (0.55, 0.8, 0.9), 0.4, coat=0.5); mo = mat("cry_mouth", (0.1, 0.25, 0.45), 0.4)
    tube("stem", [(0, 40, 0), (-2, 30, 0), (0, 20, 0)], 2.4, st)
    _leafpair("leaf", 0, 33, 0, 15, 8, lf)
    c = v(0, 2, 0)
    sph("berry", c, (18*S, 17*S, 18*S), core)
    for dv in fib_dirs(22):
        if dv.dot(FRONT) > 0.55 or dv.z < -0.35: continue
        cone("spike", c + dv*15*S, dv, 4.5*S, 0.2*S, 13*S, ice, seg=6, smooth=False)
    for p in ((-16, 8, -10), (15, 10, -9), (0, -18, -6)):
        sph("berry_s", v(*p), 6*S, core)
    for p in ((-24, -14, -6), (22, -18, -6), (-3, -32, -4)):
        star("spark", v(*p), 5*S, 1.6*S, 6, 1.2*S, mat("cry_spark", (0.85, 0.97, 1.0), 0.1, emit=2.0), rot=0.2)
    _face("crystal", c, 18, mo=mo, g=6.5, u=1.5, r=4.4)

# ---------------- 4 蒲扇叶 fan：即时吹走飞虫 ----------------
def b_fan():
    st = mat("fan_stem", (0.4, 0.55, 0.22), 0.6); leaf = mat("fan_leaf", (0.42, 0.74, 0.3), 0.5, coat=0.3); rib = mat("fan_rib", (0.62, 0.84, 0.4), 0.5)
    bulb = mat("fan_bulb", (0.58, 0.8, 0.36), 0.45); mo = mat("fan_mouth", (0.12, 0.25, 0.08), 0.5)
    tube("stem", [(0, 30, 0), (2, 10, 1), (3, -8, 3)], 2.2, st)
    fc = v(3, -16, 5)
    o = sph("leaf", fc, (26*S, 2*S, 22*S), leaf, seg=(36, 14)); o.rotation_euler = (math.radians(-12), 0, 0)
    for i in range(11):
        a = math.pi*(0.08 + 0.84*i/10)
        tube("rib", [(3, -8, 3.5), (3 + math.cos(a)*14, -8 - math.sin(a)*12, 2), (3 + math.cos(a)*25, -8 - math.sin(a)*21, 0.5)], 0.7, rib)
    for i in range(12):
        a = math.pi*(0.05 + 0.9*i/11)
        sph("leaf_edge", v(3 + math.cos(a)*25.5, -10 - math.sin(a)*21, 3), (3.4*S, 1.6*S, 3.4*S), leaf, seg=(10, 6))
    c = v(0, 26, 0)
    sph("head", c, (15*S, 13*S, 12*S), bulb)
    _leafpair("leaf_l", 0, 34, 2, 13, 7, leaf)
    _face("fan", c, 13, look=(0.3, -1, 0.2), mo=mo, g=5, u=1, r=3.6)
    for k in range(3):
        tube("wind", [(-30 - k*3, -24 + k*12, -12), (-22, -27 + k*12, -12), (-14 - k*2, -24 + k*12, -12)], 0.8, mat("fan_wind", (0.85, 1.0, 0.95), 0.2, emit=0.8))

# ---------------- 5 石榴炮 pome：抛射溅射 ----------------
def b_pome():
    st = mat("pom_stem", (0.36, 0.5, 0.2), 0.6); lf = mat("pom_leaf", (0.32, 0.6, 0.22), 0.5)
    skin = mat("pom_skin", (0.85, 0.2, 0.2), 0.35, coat=0.6); hi = mat("pom_hi", (1.0, 0.45, 0.4), 0.4)
    aril = glass("pom_aril", (0.95, 0.15, 0.25), 0.05); pith = mat("pom_pith", (1.0, 0.9, 0.75), 0.6); mo = mat("pom_mouth", (0.3, 0.05, 0.05), 0.5)
    tube("stem", [(0, 40, 0), (-3, 28, 0), (0, 14, 0)], 2.8, st)
    for k, (x, y) in enumerate(((-12, 30), (12, 26), (-8, 18))):
        blade("leaf", v(x*0.3, y, 0), ((1 if x > 0 else -1), -0.2, 0.3), 15*S, 6*S, 1.4*S, lf)
    c = v(0, -4, 0)
    sph("body", c, (20*S, 19*S, 19*S), skin)
    for i in range(6):
        a = 2*math.pi*i/6
        cone("crown", v(math.cos(a)*4, -21, math.sin(a)*4), (math.cos(a)*0.5, math.sin(a)*0.5, 1), 2.6*S, 0.4*S, 8*S, skin, seg=8)
    # 侧面裂口露出石榴籽
    oc = c + Vector((16*S, -7*S, 5*S))
    sph("pith", oc, (7*S, 4*S, 8*S), pith)
    for dv in fib_dirs(14):
        if dv.x < 0.1: continue
        sph("aril", oc + Vector((dv.x*3*S, dv.y*3*S - 1.5*S, dv.z*5*S)), 2.2*S, aril, seg=(10, 6))
    sph("pom_hi", v(-8, -14, fd(19, -8, -10)*0.94), (5*S, 2*S, 4*S), hi, rot=(0.5, 0, 0))
    _face("pome", c, 19, mo=mo, g=6.5, u=0, r=4.3)

# ---------------- 6 棱镜花 prism：穿透光束 ----------------
def b_prism():
    st = mat("pri_stem", (0.35, 0.6, 0.35), 0.55); lf = mat("pri_leaf", (0.42, 0.72, 0.45), 0.5)
    pet = mat("pri_petal", (0.78, 0.72, 1.0), 0.4); pet2 = mat("pri_petal2", (0.6, 0.55, 0.95), 0.4)
    gl = mat("pri_glass", (0.78, 0.9, 1.0), 0.05, emit=0.35, coat=1.0); core = mat("pri_core", (1.0, 0.95, 0.75), 0.3, emit=0.5); face = mat("pri_face", (0.95, 0.92, 1.0), 0.4)
    mo = mat("pri_mouth", (0.2, 0.1, 0.3), 0.5); rb = [mat("pri_rb%d" % i, c_, 0.3, emit=1.0) for i, c_ in enumerate(((1, 0.4, 0.4), (1, 0.85, 0.3), (0.4, 1, 0.5), (0.4, 0.7, 1)))]
    tube("stem", [(0, 40, 0), (2, 28, 0), (0, 16, 0)], 2.4, st)
    _leafpair("leaf", 0, 32, 0, 16, 8, lf)
    c = v(0, 6, 0)
    for i in range(10):
        a = 2*math.pi*i/10 + 0.2
        blade("petal", c + Vector((math.cos(a)*8*S, 5*S, math.sin(a)*8*S)), (math.cos(a), 0.55, math.sin(a)), 14*S, 8*S, 1.4*S, pet if i % 2 else pet2)
    sph("head", c, (13*S, 11*S, 12*S), face)
    _face("prism", c, 11, mo=mo, g=4.4, u=1, r=3.4)
    pr = poly_extrude("prism", [(-11, 8), (11, 8), (0, -12)], 12, gl, 0, -16, 0)
    sph("prism_core", v(0, -16, 0), 3.4*S, core)
    for i, m_ in enumerate(rb):
        cyl("rainbow", v(14 + i*0.1, -20 + i*2.4, -1), (1, 0, -0.08), 1.0*S, 10*S, m_, seg=8)

# ---------------- 7 橡果投手 acorn：便宜抛射 ----------------
def b_acorn():
    st = mat("aco_stem", (0.45, 0.33, 0.18), 0.6); lf = mat("aco_leaf", (0.4, 0.65, 0.22), 0.5)
    nut = mat("aco_nut", (0.72, 0.45, 0.2), 0.35, coat=0.5); cap = mat("aco_cap", (0.5, 0.34, 0.18), 0.85); mo = mat("aco_mouth", (0.25, 0.1, 0.05), 0.5)
    tube("stem", [(0, 40, 0), (1, 30, 0), (0, 22, 0)], 3.0, st)
    for i in range(5):
        a = 2*math.pi*i/5 + 0.3
        blade("leaf", v(math.cos(a)*3, 36, math.sin(a)*3), (math.cos(a), math.sin(a), 0.25), 14*S, 7*S, 1.4*S, lf)
    c = v(0, 8, 0)
    sph("head", c, (15*S, 14*S, 17*S), nut)
    sph("cap", v(0, -3, 0), (16.5*S, 16.5*S, 8*S), cap)
    for dv in fib_dirs(30):
        if dv.z < 0.05: continue
        sph("cap_scale", v(0, -3, 0) + Vector((dv.x*16*S, dv.y*16*S, dv.z*8*S)), 2.2*S, cap, seg=(8, 5))
    cyl("cap_stalk", v(0, -12, 0), (0, 0, 1), 1.6*S, 6*S, st)
    # 弹弓臂 + 待发射的小橡果
    tube("arm", [(8, 4, 4), (18, -6, 6), (24, -20, 6)], 1.4, st)
    sph("acorn_ammo", v(25, -25, 6), (5*S, 5*S, 6*S), nut)
    sph("acorn_ammo_cap", v(25, -29, 6), (5.4*S, 5.4*S, 2.8*S), cap)
    blade("leaf_r", v(18, -6, 6), (1, -0.2, 0.6), 9*S, 5*S, 1.2*S, lf)
    _face("acorn", c, 15, mo=mo, g=5.5, u=1, r=3.9)

# ---------------- 8 孢雾菇 puffball：夜间范围孢子云 ----------------
def b_puffball():
    cap = mat("pfb_cap", (0.85, 0.78, 0.92), 0.6); spot = mat("pfb_spot", (0.62, 0.5, 0.78), 0.6); stem = mat("pfb_stem", (0.95, 0.92, 0.85), 0.6)
    vent = mat("pfb_vent", (0.4, 0.3, 0.5), 0.6); spore = mat("pfb_spore", (0.75, 1.0, 0.6), 0.3, emit=1.2); mo = mat("pfb_mouth", (0.25, 0.15, 0.3), 0.5)
    lathe("stem", [(9, 18), (10, 26), (12, 34), (13, 40)], 0, 0, stem)
    c = v(0, 4, 0)
    sph("cap", c, (22*S, 21*S, 18*S), cap)
    for dv in fib_dirs(26):
        if dv.dot(FRONT) > 0.6 or dv.z < -0.1: continue
        surf = c + Vector((dv.x*22*S, dv.y*21*S, dv.z*18*S))
        o = sph("spot", surf, (2.6*S, 2.6*S, 1.2*S), spot, seg=(10, 6)); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = dv.to_track_quat('Z', 'Y')
    cyl("vent", v(4, -13, -2), (0.2, -0.1, 1), 4.5*S, 3*S, vent)
    for k, (x, y) in enumerate(((7, -22), (2, -29), (10, -33), (-3, -36))):
        sph("puff_spore", v(x, y, -3), (2.2 + k*0.5)*S, spore, seg=(10, 6))
    _face("puffball", c, 20, look=(0.5, -1, -0.1), mo=mo, g=7, u=-1, r=4.2)

# ---------------- 9 水葫芦 hyacinth：水面射手 ----------------
def b_hyacinth():
    bulb = mat("hya_bulb", (0.42, 0.75, 0.35), 0.35, coat=0.6); lf = mat("hya_leaf", (0.35, 0.65, 0.3), 0.45, coat=0.4)
    fl = mat("hya_flower", (0.72, 0.58, 0.95), 0.4); dot = mat("hya_dot", (1.0, 0.85, 0.3), 0.4); wat = glass("hya_water", (0.6, 0.85, 1.0), 0.05)
    mo = mat("hya_mouth", (0.25, 0.1, 0.35), 0.5); root = mat("hya_root", (0.4, 0.3, 0.45), 0.7)
    o = sph("ripple", v(0, 39, 0), (30*S, 22*S, 1.5*S), wat, seg=(32, 6))
    for i in range(5):
        a = 2*math.pi*i/5 + 0.2
        x, d = math.cos(a)*13, math.sin(a)*9
        sph("bulb", v(x, 32, d), (7*S, 7*S, 8*S), bulb)
        blade("leaf", v(x, 26, d), (math.cos(a)*0.6, math.sin(a)*0.6, 1), 18*S, 13*S, 1.6*S, lf)
    for k in range(4):
        tube("root", [(-6 + k*4, 39, 2), (-8 + k*5, 44, 2)], 0.7, root)
    tube("stem", [(0, 32, 0), (1, 14, 0), (0, -4, 0)], 2.6, lf)
    c = v(0, -6, 0)
    sph("head", c, (12*S, 11*S, 12*S), bulb)
    for i in range(16):
        a = 2*math.pi*i/8; y = -16 - (i//8)*8
        p = v(math.cos(a)*9, y - (i % 8)*0.4, math.sin(a)*9)
        sph("flower", p, (5.5*S, 4.5*S, 4*S), fl, seg=(12, 8))
        if i % 3 == 0: sph("flower_dot", p + Vector((0, -4.2*S, 0)), 1.4*S, dot, seg=(8, 5))
    cyl("flower_mouth", v(12, -6, -2), (1, -0.3, 0), 3.5*S, 4*S, mo)
    _face("hyacinth", c, 12, mo=None, smile=False, g=4.6, u=1, r=3.4)

# ---------------- 10 菱刺 caltrop：水面陷阱 ----------------
def b_caltrop():
    lf = mat("cal_leaf", (0.38, 0.62, 0.3), 0.45, coat=0.4); lf2 = mat("cal_leaf2", (0.55, 0.32, 0.3), 0.5)
    nut = mat("cal_nut", (0.35, 0.22, 0.18), 0.4, coat=0.4); horn = mat("cal_horn", (0.22, 0.14, 0.12), 0.45)
    wat = glass("cal_water", (0.6, 0.85, 1.0), 0.05); mo = mat("cal_mouth", (0.6, 0.3, 0.3), 0.5)
    sph("ripple", v(0, 39, 0), (30*S, 22*S, 1.5*S), wat, seg=(32, 6))
    for i in range(10):
        a = 2*math.pi*i/10
        o = blade("leaf", v(math.cos(a)*6, 37, math.sin(a)*6), (math.cos(a), math.sin(a), 0.05), 15*S, 10*S, 1.4*S, lf if i % 2 else lf2)
    c = v(0, 26, 0)
    sph("head", c, (14*S, 12*S, 10*S), nut)
    for sg in (-1, 1):
        tube("horn", [(sg*10, 26, 0), (sg*20, 22, -1), (sg*24, 13, -2), (sg*21, 8, -2)], 2.2, horn, radii=[2.4, 1.8, 1.0, 0.3])
    cone("horn_top", v(0, 16, 0), (0, 0, 1), 3*S, 0.3*S, 8*S, horn, seg=8)
    _face("caltrop", c, 12, look=(0, -1, 0.3), mo=mo, g=4.5, u=0, r=3.4, angry=True)

# ---------------- 11 粘网蕨 netfern：对空（把飞虫网下来）----------------
def b_netfern():
    fr = mat("net_frond", (0.3, 0.62, 0.32), 0.5); fr2 = mat("net_frond2", (0.45, 0.75, 0.4), 0.5)
    web = mat("net_web", (0.95, 0.97, 1.0), 0.3, emit=0.3); bulb = mat("net_bulb", (0.5, 0.72, 0.4), 0.45); mo = mat("net_mouth", (0.1, 0.22, 0.08), 0.5)
    c = v(0, 22, 0)
    sph("head", c, (15*S, 13*S, 13*S), bulb)
    tips = []
    for i in range(5):
        a = math.pi*(0.15 + 0.7*i/4)
        x0, y0 = math.cos(a)*6, 14
        pts = [(x0, y0, 3), (math.cos(a)*14, -2, 3), (math.cos(a)*18, -18, 3)]
        tube("frond", pts, 1.3, fr)
        for j in range(5):
            k = j/5; px = x0 + (math.cos(a)*18 - x0)*k; py = 12 - 30*k
            for sg in (-1, 1):
                blade("leaflet", v(px, py, 3), (sg*0.8 + math.cos(a)*0.3, -0.1, 0.4), (7 - j)*S, 3*S, 1*S, fr2)
        cx, cy = math.cos(a)*18, -20
        tube("fiddle", [(cx + math.cos(t)*4*(1 - t/7), cy - math.sin(t)*4*(1 - t/7), 3) for t in [i2*0.6 for i2 in range(12)]], 1.1, fr)
        tips.append((cx, cy))
    for i in range(len(tips) - 1):
        (x1, y1), (x2, y2) = tips[i], tips[i + 1]
        tube("thread", [(x1, y1 + 4, 2), ((x1 + x2)/2, (y1 + y2)/2 + 8, 2), (x2, y2 + 4, 2)], 0.35, web)
        tube("thread", [(x1, y1 + 12, 2), ((x1 + x2)/2, (y1 + y2)/2 + 15, 2), (x2, y2 + 12, 2)], 0.35, web)
    _face("netfern", c, 13, look=(0.2, -1, 0.4), mo=mo, g=5, u=1, r=3.6)

# ---------------- 12 鼓舞金盏 marigold：攻速光环 ----------------
def b_marigold():
    st = mat("mar_stem", (0.34, 0.58, 0.24), 0.6); lf = mat("mar_leaf", (0.36, 0.64, 0.26), 0.5)
    p1 = mat("mar_p1", (1.0, 0.45, 0.06), 0.5); p2 = mat("mar_p2", (0.95, 0.3, 0.05), 0.5); face = mat("mar_face", (1.0, 0.62, 0.2), 0.45)
    mo = mat("mar_mouth", (0.45, 0.12, 0.05), 0.5); pom = mat("mar_pom", (1.0, 0.85, 0.2), 0.6); band = mat("mar_band", (0.9, 0.2, 0.25), 0.5)
    tube("stem", [(0, 40, 0), (-1, 28, 0), (0, 18, 0)], 2.6, st)
    c = v(0, 0, 0)
    sph("head", c, (17*S, 16*S, 16*S), face)
    for i, dv in enumerate(fib_dirs(70)):
        if dv.dot(FRONT) > 0.62: continue
        p = c + Vector((dv.x*16*S, dv.y*15*S, dv.z*15*S))
        blade("petal_in", p, (dv + Vector((0, 0, 0.25))).normalized(), 7*S, 6.5*S, 1.6*S, p1 if i % 3 else p2, seg=(10, 6))
    _face("marigold", c, 16, mo=mo, g=5.6, u=1, r=3.8)
    lathe("band", [(0.5, 12), (13, 12), (13.5, 15), (0.5, 15)], 0, 0, band)
    for sg in (-1, 1):
        tube("arm", [(sg*3, 26, 0), (sg*14, 20, -2), (sg*22, 10, -4)], 1.3, st)
        blade("leaf_l", v(sg*3, 32, 0), (sg, -0.1, 0.3), 12*S, 6*S, 1.3*S, lf)
        for dv in fib_dirs(14):
            sph("pom", v(sg*23, 8, -4) + dv*4*S, 2.4*S, pom, seg=(8, 6))

# ---------------- 13 刺梨盾 pear：带刺护墙 ----------------
def b_pear():
    pad = mat("pear_pad", (0.36, 0.64, 0.32), 0.5, coat=0.3); pad2 = mat("pear_pad2", (0.44, 0.72, 0.36), 0.5)
    spine = mat("pear_spine", (0.98, 0.95, 0.82), 0.4); areole = mat("pear_areole", (0.85, 0.8, 0.55), 0.7)
    fruit = mat("pear_fruit", (0.95, 0.35, 0.5), 0.4, coat=0.4); mo = mat("pear_mouth", (0.15, 0.25, 0.1), 0.5)
    pads = [((0, 12, 0), (24, 9, 27), 0.0, pad), ((-17, -14, 2), (13, 6, 15), 0.5, pad2), ((16, -16, 2), (13, 6, 15), -0.45, pad2)]
    for (x, y, d), (rx, rd, ry), rot, m in pads:
        o = sph("pad", v(x, y, d), (rx*S, rd*S, ry*S), m); o.rotation_euler = (0, rot, 0)
        for dv in fib_dirs(18):
            if dv.y > -0.2: continue
            p = Vector((dv.x*rx, dv.z*ry))
            q = Vector((p.x*math.cos(rot) + p.y*math.sin(rot), -p.x*math.sin(rot) + p.y*math.cos(rot)))
            base = v(x + q.x*0.92, y - q.y*0.92, d - rd*0.85)
            sph("areole", base, 1.4*S, areole, seg=(8, 5))
            cone("spike", base, (dv.x*0.4, -1, dv.z*0.4), 0.7*S, 0.05*S, 6*S, spine, seg=6)
    for x, y in ((-20, -29), (19, -31), (-8, -26)):
        sph("fruit", v(x, y, 2), (4.5*S, 4*S, 5.5*S), fruit)
    _face("pear", v(0, 10, 0), 13, mo=mo, g=6, u=1, r=4.4, fwd=FRONT)

# ---------------- 14 藤编甲 armor：套在植物外面的护甲 ----------------
def b_armor():
    w1 = mat("arm_wicker", (0.72, 0.52, 0.28), 0.7); w2 = mat("arm_wicker2", (0.6, 0.42, 0.22), 0.7)
    lf = mat("arm_leaf", (0.38, 0.68, 0.28), 0.5); fl = mat("arm_flower", (1.0, 0.85, 0.95), 0.4); fc = mat("arm_fc", (1.0, 0.8, 0.2), 0.4)
    R = 30
    for ring in range(4):
        y = 38 - ring*7
        pts = []
        for i in range(36):
            a = 2*math.pi*i/36
            pts.append((math.cos(a)*R, y + math.sin(a*6 + ring*math.pi/2)*1.6, math.sin(a)*R*0.72))
        tube("wicker", pts, 1.9, w1 if ring % 2 else w2, cyclic=True)
    for i in range(18):
        a = 2*math.pi*i/18
        x, d = math.cos(a)*R, math.sin(a)*R*0.72
        tube("post", [(x, 41, d), (x*1.02, 26, d*1.02), (x*0.98, 15, d*0.98)], 1.3, w2)
    for i in range(7):
        a = math.pi*(1.15 + 0.7*i/6)
        x, d = math.cos(a)*R, math.sin(a)*R*0.72
        blade("leaf", v(x, 17, d), (math.cos(a)*0.4, math.sin(a)*0.4, 0.8), 10*S, 6*S, 1.3*S, lf)
    for x, d in ((-22, -18), (20, -19)):
        for i in range(5):
            a = 2*math.pi*i/5
            blade("petal", v(x + math.cos(a)*2, 20 + math.sin(a)*2, d - 1), (math.cos(a), -0.3, math.sin(a)), 5*S, 3.4*S, 1*S, fl)
        sph("flower_c", v(x, 20, d - 2), 1.8*S, fc, seg=(8, 6))

# ---------------- 15 刺球王 burrking：种在刺球藤上，三行齐射 ----------------
def b_burrking():
    vine = mat("bk_vine", (0.28, 0.52, 0.2), 0.6); leaf = mat("bk_leaf", (0.4, 0.68, 0.25), 0.55)
    pod = mat("bk_pod", (0.6, 0.28, 0.78), 0.4, coat=0.3); spk = mat("bk_spike", (0.4, 0.16, 0.5), 0.45)
    mo = mat("bk_mouth", (0.28, 0.08, 0.3), 0.5); mi = mat("bk_mouth_in", (0.1, 0.03, 0.1), 0.6)
    gold = mat("bk_gold", (1.0, 0.78, 0.2), 0.25, metal=0.8); gem = mat("bk_gem", (0.3, 0.8, 1.0), 0.1, emit=0.6)
    tube("vine", [(0, 40, 0), (-2, 28, 0), (0, 16, 0)], 4.0, vine)
    _leafpair("leaf_l", 0, 34, 0, 16, 7, leaf)
    for k, (hx, hy, R, d) in enumerate(((0, -8, 16, 0), (-19, 6, 11, 4), (19, 8, 11, 4))):
        c = v(hx, hy, d)
        if k: tube("vine", [(0, 18, 0), (hx*0.5, hy + 8, d*0.5), (hx, hy + R*0.7, d)], 2.2, vine)
        sph("pod", c, R*S, pod)
        mdir = Vector((0.9, -0.42, -0.08)).normalized()
        for dv in fib_dirs(22):
            if dv.dot(FRONT) > 0.45 or dv.dot(mdir) > 0.7: continue
            cone("spike", c + dv*(R - 2)*S, dv, 3.4*S, 0.3*S, (R*0.55)*S, spk, seg=8, smooth=False)
        cyl("snout", c + mdir*(R + 1)*S, mdir, R*0.38*S, R*0.5*S, mo)
        cyl("snout_hole" if k == 0 else "snout_hole2", c + mdir*(R + R*0.3)*S, mdir, R*0.24*S, 1*S, mi)
        eyes("bk%d" % k, c, R*S, FRONT, XAX, R*0.33*S, R*0.15*S, R*0.23*S, look=(0.6, -1, 0), angry=(k == 0))
    for i in range(5):
        a = 2*math.pi*i/5
        cone("crown", v(math.cos(a)*7, -22, math.sin(a)*6), (0, 0, 1), 2.4*S, 0.3*S, 7*S, gold, seg=6)
    lathe("crown_band", [(0.5, -23), (8, -23), (8.3, -20), (0.5, -20)], 0, 0, gold)
    sph("crown_gem", v(0, -22, -7.6), 1.8*S, gem, seg=(10, 6))

# ---------------- 16 荨麻毯 nettle：地面陷阱 ----------------
def b_nettle():
    lf = mat("net_leaf", (0.3, 0.55, 0.26), 0.55); lf2 = mat("net_leaf2", (0.4, 0.66, 0.3), 0.55)
    hair = mat("net_hair", (0.92, 1.0, 0.8), 0.3, emit=0.3); vein = mat("net_vein", (0.55, 0.8, 0.4), 0.5); mo = mat("nettle_mouth", (0.1, 0.2, 0.06), 0.5)
    for i in range(12):
        a = 2*math.pi*i/12
        L = 22 if i % 2 else 17
        base = v(math.cos(a)*3, 37, math.sin(a)*3)
        dv = Vector((math.cos(a), math.sin(a)*0.8, 0.12))
        blade("leaf", base, dv, L*S, 9*S, 1.6*S, lf if i % 2 else lf2)
        for j in range(3):
            p = base + dv.normalized()*(L*(0.3 + 0.22*j))*S + Vector((0, 0, 1*S))
            cone("needle", p, (0.1, 0, 1), 0.45*S, 0.05*S, 6*S, hair, seg=5)
    c = v(0, 31, 0)
    sph("head", c, (11*S, 9*S, 6*S), lf2)
    _face("nettle", c, 8, look=(0, -1, 0.4), mo=mo, g=3.6, u=1.5, r=2.8, angry=True)

# ---------------- 17 灯笼果 lantern：照亮浓雾 ----------------
def b_lantern():
    st = mat("lan_stem", (0.4, 0.55, 0.22), 0.6); lf = mat("lan_leaf", (0.45, 0.7, 0.3), 0.5)
    husk = mat("lan_husk", (1.0, 0.55, 0.15), 0.6, emit=0.35); rib = mat("lan_rib", (0.85, 0.35, 0.08), 0.6)
    berry = mat("lan_berry", (1.0, 0.65, 0.2), 0.2, emit=2.0); mo = mat("lan_mouth", (0.4, 0.12, 0.02), 0.5)
    tube("stem", [(-8, 40, 0), (-10, 18, 0), (-4, -14, 0), (6, -24, 0), (10, -20, 0)], 2.0, st)
    _leafpair("leaf", -9, 26, 0, 14, 8, lf)
    blade("leaf_l", v(-4, -14, 0), (-1, 0, 0.4), 12*S, 7*S, 1.3*S, lf)
    sph("glow", v(10, 2, 0), 7*S, berry)
    prof = [(0.5, -20), (5, -17), (11, -10), (15, -2), (16, 5), (13, 12), (7, 17), (2, 20), (0.5, 21)]
    o = lathe("husk", prof, 10, 0, husk, seg=40)
    for i in range(5):
        a = 2*math.pi*i/5 + 0.3
        tube("husk_rib", [(10 + math.cos(a)*r, y, math.sin(a)*r) for r, y in prof[1:-1]], 0.9, rib)
    c = v(10, 2, 0)
    eyes("lantern", c, 16*S, FRONT, XAX, 5*S, 2*S, 3.6*S, look=(0.3, -1, 0))
    sph("lantern_mouth", c + Vector((0, -15.4*S, -5*S)), (3*S, 1*S, 2*S), mo)

# ---------------- 18 炭火菊 ember：火种射手 + 暖意光环 ----------------
def b_ember():
    st = mat("emb_stem", (0.36, 0.5, 0.22), 0.6); lf = mat("emb_leaf", (0.4, 0.6, 0.24), 0.5)
    body = mat("emb_body", (0.85, 0.22, 0.1), 0.4, coat=0.4); f1 = mat("emb_f1", (1.0, 0.42, 0.08), 0.4, emit=0.6); f2 = mat("emb_f2", (1.0, 0.75, 0.2), 0.3, emit=1.2)
    hot = mat("emb_hot", (1.0, 0.5, 0.12), 0.3, emit=2.0); mo = mat("emb_mouth", (0.3, 0.05, 0.02), 0.5); crack = mat("emb_crack", (1.0, 0.6, 0.15), 0.3, emit=1.5)
    tube("stem", [(0, 40, 0), (2, 28, 0), (0, 16, 0)], 2.6, st)
    _leafpair("leaf", 0, 32, 0, 15, 7, lf)
    c = v(0, 2, 0)
    sph("head", c, (16*S, 15*S, 15*S), body)
    for k in range(4):
        a = -0.6 + k*0.45
        tube("crack", [(math.sin(a)*13, 2 + math.cos(a)*6, 9), (math.sin(a)*15, 6 + math.cos(a)*9, 6)], 0.6, crack)
    for i in range(7):
        a = 2*math.pi*i/7
        r0 = 9
        base = v(math.cos(a)*r0, -9, math.sin(a)*r0*0.8)
        h = 18 if i % 2 else 13
        pts = [(math.cos(a)*r0, -9, math.sin(a)*r0*0.8), (math.cos(a)*(r0 + 3), -9 - h*0.5, math.sin(a)*(r0 + 2)*0.8), (math.cos(a)*(r0 - 4), -9 - h, math.sin(a)*(r0 - 4)*0.8)]
        tube("flame", pts, 3.6, f1 if i % 2 else f2, radii=[1.0, 0.75, 0.05])
    sph("ember_core", v(0, -14, 0), 5*S, hot)
    for k, (x, y) in enumerate(((6, -32), (-5, -36), (9, -40))):
        sph("spark", v(x, y, -3), (1.6 + k*0.3)*S, hot, seg=(8, 5))
    _face("ember", c, 15, mo=mo, g=5.4, u=1, r=3.8)

# ---------------- 19 缠根草 snare：定身控制 ----------------
def b_snare():
    root = mat("snr_root", (0.55, 0.38, 0.22), 0.7); root2 = mat("snr_root2", (0.45, 0.3, 0.18), 0.7)
    lf = mat("snr_leaf", (0.38, 0.62, 0.25), 0.5); knot = mat("snr_knot", (0.62, 0.45, 0.26), 0.6); mo = mat("snr_mouth", (0.2, 0.1, 0.05), 0.5)
    c = v(0, 14, 0)
    sph("head", c, (16*S, 15*S, 14*S), knot)
    for i in range(7):
        a = 2*math.pi*i/7
        tube("root", [(math.cos(a)*8, 24, math.sin(a)*6), (math.cos(a)*16, 34, math.sin(a)*12), (math.cos(a)*22, 40, math.sin(a)*16)], 2.2, root2, radii=[2.4, 1.6, 0.4])
    for sg in (-1, 1):
        pts = [(sg*10, 6, 0), (sg*20, -6, -2), (sg*14, -20, -3), (sg*4, -18, -3), (sg*7, -10, -3)]
        tube("root_arm", pts, 2.0, root, radii=[2.2, 1.8, 1.4, 1.0, 0.5])
    tube("root_tip", [(20, 10, -2), (30, 4, -3), (36, 8, -3), (34, 14, -3)], 1.6, root, radii=[1.8, 1.4, 0.9, 0.3])
    for x, y in ((-6, -2), (6, -3), (0, -4)):
        blade("leaf", v(x, y, 0), (x*0.15, -0.1, 1), 12*S, 6*S, 1.3*S, lf)
    _face("snare", c, 15, mo=mo, g=5.5, u=1, r=3.8, angry=True)

# ---------------- 20 日冕花 corona：蓄力重炮 ----------------
def b_corona():
    st = mat("cor_stem", (0.35, 0.55, 0.25), 0.6); lf = mat("cor_leaf", (0.42, 0.68, 0.3), 0.5)
    cup = mat("cor_cup", (1.0, 0.85, 0.4), 0.35, coat=0.6); cup2 = mat("cor_cup2", (1.0, 0.68, 0.25), 0.35, coat=0.6)
    orb = mat("cor_orb", (1.0, 0.7, 0.2), 0.1, emit=1.4); halo = mat("cor_halo", (1.0, 0.85, 0.45), 0.2, emit=0.8); mo = mat("cor_mouth", (0.4, 0.2, 0.05), 0.5)
    tube("stem", [(0, 40, 0), (-2, 30, 0), (0, 18, 0)], 3.2, st)
    for i in range(4):
        a = 2*math.pi*i/4 + 0.4
        blade("leaf", v(math.cos(a)*3, 36, math.sin(a)*3), (math.cos(a), math.sin(a), 0.2), 18*S, 9*S, 1.5*S, lf)
    c = v(0, 8, 0)
    sph("head", c, (14*S, 12*S, 12*S), cup)
    for layer in range(2):
        for i in range(10):
            a = 2*math.pi*i/10 + layer*0.31
            blade("petal" if layer else "petal_in", c + Vector((math.cos(a)*8*S, 0, math.sin(a)*6*S + 6*S)), (math.cos(a)*0.8, math.sin(a)*0.4, 0.9 - layer*0.35), (18 - layer*3)*S, 9*S, 1.6*S, cup2 if (i + layer) % 2 else cup)
    o = v(0, -26, 0)
    sph("orb", o, 7.5*S, orb)
    pts = [o + Vector((math.cos(a)*12*S, math.sin(a)*4*S, math.sin(a)*3*S)) for a in [2*math.pi*i/32 for i in range(32)]]
    tube("halo", pts, 1.0, halo, cyclic=True)
    for i in range(8):
        a = 2*math.pi*i/8
        cone("spark", o + Vector((math.cos(a)*9*S, 0, math.sin(a)*9*S)), (math.cos(a), 0, math.sin(a)), 1.4*S, 0.1*S, 5*S, halo, seg=5)
    _face("corona", c, 12, mo=mo, g=4.6, u=1, r=3.4)

CHARS.update({
    "honey": ("蜜罐花", b_honey, "plant"), "moss": ("萤光苔", b_moss, "plant"), "crystal": ("冰晶果", b_crystal, "plant"),
    "fan": ("蒲扇叶", b_fan, "plant"), "pome": ("石榴炮", b_pome, "plant"), "prism": ("棱镜花", b_prism, "plant"),
    "acorn": ("橡果投手", b_acorn, "plant"), "puffball": ("孢雾菇", b_puffball, "plant"), "hyacinth": ("水葫芦", b_hyacinth, "plant"),
    "caltrop": ("菱刺", b_caltrop, "plant"), "netfern": ("粘网蕨", b_netfern, "plant"), "marigold": ("鼓舞金盏", b_marigold, "plant"),
    "pear": ("刺梨盾", b_pear, "plant"), "armor": ("藤编甲", b_armor, "plant"), "burrking": ("刺球王", b_burrking, "plant"),
    "nettle": ("荨麻毯", b_nettle, "plant"), "lantern": ("灯笼果", b_lantern, "plant"), "ember": ("炭火菊", b_ember, "plant"),
    "snare": ("缠根草", b_snare, "plant"), "corona": ("日冕花", b_corona, "plant"),
})
V2_PLANTS = ["honey", "moss", "crystal", "fan", "pome", "prism", "acorn", "puffball", "hyacinth", "caltrop",
             "netfern", "marigold", "pear", "armor", "burrking", "nettle", "lantern", "ember", "snare", "corona"]


# ======================= v2.0 害虫（朝 -X）=======================
def _pest_eyes(tag, hc, R, g=None, u=1.5, r=None, angry=False, look=(-1, -0.35, 0)):
    eyes(tag, hc, R*S, LEFT, YAX, (g or R*0.45)*S, u*S, (r or R*0.36)*S, look=look, angry=angry)

def _wings(tag, x, y, L, W, m, vein=None, n=2, up=0.55, back=0.35):
    for sg in (-1, 1):
        for k in range(n):
            dv = Vector((back + k*0.25, sg*0.55, up - k*0.12)).normalized()
            blade("wing", v(x + k*3, y, sg*3), dv, (L - k*5)*S, (W - k*2)*S, 0.8*S, m, seg=(18, 8))
            if vein is not None:
                p0 = v(x + k*3, y, sg*3)
                tube("wing_vein", [p0, p0 + dv*(L - k*5)*0.5*S + Vector((0, 0, 0.3*S)), p0 + dv*(L - k*5)*0.92*S], 0.3, vein)

# ---------------- 1 踏水黾 strider：水面快速滑行 ----------------
def b_strider():
    body = mat("str_body", (0.3, 0.32, 0.4), 0.35, coat=0.6); leg = mat("str_leg", (0.2, 0.2, 0.26), 0.5)
    belly = mat("str_belly", (0.75, 0.8, 0.88), 0.4); wat = glass("str_water", (0.7, 0.9, 1.0), 0.05); foot = mat("str_foot", (0.85, 0.95, 1.0), 0.2, emit=0.3)
    ell("body", 6, 24, 0, 22, 6, 5, body, -0.05); ell("belly", 6, 27, 0, 18, 5, 2.5, belly)
    hc = v(-18, 22, 0); sph("head", hc, (7*S, 6*S, 6*S), body)
    for sg in (-1, 1):
        tube("leg", [(-6, 26, sg*4), (-16, 18, sg*16), (-30, 38, sg*22)], 1.0, leg)
        tube("leg", [(6, 26, sg*4), (14, 14, sg*20), (36, 39, sg*26)], 1.0, leg)
        tube("leg", [(14, 26, sg*4), (24, 16, sg*16), (44, 39, sg*18)], 1.0, leg)
        tube("antenna", [(-23, 18, sg*2), (-30, 12, sg*5), (-35, 13, sg*7)], 0.6, leg)
        for fx, fd_ in ((-30, 22), (36, 26), (44, 18)):
            sph("ripple", v(fx, 39.5, sg*fd_), (6*S, 6*S, 0.6*S), wat, seg=(16, 4))
            sph("foot", v(fx, 39, sg*fd_), 1.4*S, foot, seg=(8, 5))
    _pest_eyes("strider", hc, 6.5, g=3.4, r=3.0)

# ---------------- 2 潜水龙虱 diver：潜在水下 ----------------
def b_diver():
    sh = mat("div_shell", (0.22, 0.3, 0.18), 0.2, coat=1.0); rim = mat("div_rim", (0.95, 0.78, 0.25), 0.35); leg = mat("div_leg", (0.4, 0.32, 0.15), 0.5)
    bub = glass("div_bubble", (0.85, 0.95, 1.0), 0.02); hd = mat("div_head", (0.26, 0.34, 0.2), 0.25, coat=0.8)
    c = v(6, 20, 0)
    sph("body", c, (24*S, 17*S, 11*S), sh)
    pts = [c + Vector((math.cos(a)*24.2*S, math.sin(a)*17.2*S, -1.5*S)) for a in [2*math.pi*i/40 for i in range(40)]]
    tube("rim", pts, 1.3, rim, cyclic=True)
    tube("seam", [(-14, 9, 0), (6, 7.5, 0), (28, 12, 0)], 0.5, mat("div_seam", (0.1, 0.14, 0.08), 0.3))
    hc = v(-19, 22, 0); sph("head", hc, (9*S, 9*S, 7*S), hd)
    for sg in (-1, 1):
        tube("leg", [(-8, 26, sg*8), (-14, 32, sg*16), (-20, 38, sg*18)], 1.1, leg)
        tube("leg", [(4, 27, sg*9), (6, 33, sg*20), (2, 39, sg*24)], 1.1, leg)
        tube("leg_h", [(18, 26, sg*9), (32, 30, sg*22), (44, 32, sg*28)], 1.4, leg)
        o = sph("paddle", v(42, 32, sg*27), (7*S, 3*S, 1.2*S), leg); o.rotation_euler = (0, 0.3, 0)
        tube("antenna", [(-25, 18, sg*3), (-30, 14, sg*6), (-33, 16, sg*8)], 0.6, leg)
    for k, (x, y, r) in enumerate(((32, 12, 5), (38, 4, 3.4), (34, -2, 2.2))):
        sph("bubble", v(x, y, 0), r*S, bub)
    _pest_eyes("diver", hc, 8.5, g=4, r=3.4)

# ---------------- 3 地老虎 cutworm：地下啃根 ----------------
def b_cutworm():
    sk = mat("cut_skin", (0.55, 0.48, 0.4), 0.55); sk2 = mat("cut_skin2", (0.45, 0.38, 0.32), 0.55); dot = mat("cut_dot", (0.25, 0.2, 0.18), 0.6)
    hd = mat("cut_head", (0.42, 0.3, 0.2), 0.4, coat=0.4); jaw = mat("cut_jaw", (0.2, 0.12, 0.08), 0.4)
    n = 8
    for i in range(n):
        a = math.pi*(0.15 + 0.6*i/(n - 1))
        x = 18 - math.cos(a)*30; y = 34 - math.sin(a)*14
        r = 9 - abs(i - 3.5)*0.6
        sph("body", v(x, y, 0), (r*S, r*S, r*0.95*S), sk if i % 2 else sk2)
        sph("spot", v(x, y - r*0.6, -r*0.75), 1.3*S, dot, seg=(8, 5))
        sph("spot", v(x, y - r*0.6, r*0.75), 1.3*S, dot, seg=(8, 5))
    hc = v(-14, 30, 0); sph("head", hc, (8.5*S, 8*S, 8*S), hd)
    for sg in (-1, 1):
        cone("jaw", v(-21, 35, sg*3), (-1, -sg*0.5, -0.5), 2*S, 0.3*S, 5*S, jaw, seg=8)
    _pest_eyes("cutworm", hc, 8, g=3.8, r=3.2, angry=True)

# ---------------- 4 大胡蜂 hornet：俯冲蜇植物的飞虫 ----------------
def b_hornet():
    yl = mat("hor_yellow", (1.0, 0.72, 0.12), 0.35, coat=0.5); bk = mat("hor_black", (0.12, 0.1, 0.1), 0.35, coat=0.4)
    wing = glass("hor_wing", (0.85, 0.92, 1.0), 0.05); vein = mat("hor_vein", (0.4, 0.3, 0.2), 0.5); leg = mat("hor_leg", (0.3, 0.2, 0.08), 0.5)
    sting = mat("hor_sting", (0.15, 0.1, 0.1), 0.3)
    c = v(14, 22, 0)
    for k in range(4):
        ell("abdomen", 10 + k*6, 22 + k*1.2, 0, 7 - k*0.6, 8.5 - k*0.8, 8.5 - k*0.8, yl if k % 2 == 0 else bk)
    cone("sting", v(32, 26, 0), (1, 0, -0.3), 2*S, 0.1*S, 8*S, sting, seg=8)
    ell("thorax", -2, 18, 0, 8, 7, 7, bk)
    hc = v(-14, 16, 0); sph("head", hc, (8.5*S, 8*S, 8.5*S), yl)
    legs("leg", [-6, 0, 6], leg, 1.0, 22, 10, knee_y=28)
    for sg in (-1, 1):
        tube("antenna", [(-18, 9, sg*3), (-22, 1, sg*6), (-28, -2, sg*7)], 0.7, bk)
        cone("mandible", v(-21, 21, sg*2.5), (-1, -sg*0.4, -0.2), 2*S, 0.3*S, 4*S, bk, seg=6)
    _wings("hornet", -2, 10, 24, 10, wing, vein, n=2, up=0.7, back=0.5)
    _pest_eyes("hornet", hc, 8.5, g=4, r=3.2, angry=True)

# ---------------- 5 播卵飞蝇 eggfly：空中下蛋召唤蛆宝宝 ----------------
def b_eggfly():
    body = mat("egf_body", (0.15, 0.55, 0.4), 0.25, metal=0.4, coat=0.8); eye = mat("egf_eye", (0.85, 0.15, 0.12), 0.25, coat=0.6)
    wing = glass("egf_wing", (0.8, 0.88, 1.0), 0.05); vein = mat("egf_vein", (0.3, 0.3, 0.35), 0.5); leg = mat("egf_leg", (0.12, 0.12, 0.12), 0.5)
    egg = mat("egf_egg", (0.98, 0.95, 0.85), 0.4); sack = mat("egf_sack", (0.85, 0.82, 0.65), 0.6)
    ell("abdomen", 10, 20, 0, 13, 10, 9, body); ell("thorax", -4, 18, 0, 9, 8, 8, body)
    hc = v(-16, 18, 0); sph("head", hc, (7*S, 8*S, 8*S), body)
    for sg in (-1, 1):
        sph("compound", hc + Vector((-1*S, sg*6*S, 1.5*S)), (5*S, 4.5*S, 6*S), eye)
    legs("leg", [-6, 0, 6], leg, 0.9, 24, 10, knee_y=30)
    _wings("eggfly", -2, 11, 22, 11, wing, vein, n=1, up=0.6, back=0.6)
    tube("sack_str", [(8, 28, 0), (9, 34, 0)], 0.5, sack)
    sph("sack", v(9, 38, 0), (7*S, 6*S, 5*S), sack)
    for p in ((6, 36, -3), (11, 37, -3), (9, 34, -4)):
        sph("egg", v(*p), (2.2*S, 2.2*S, 3*S), egg, seg=(10, 6))
    eyes("eggfly", hc, 7*S, LEFT, YAX, 3*S, -2*S, 2.4*S, look=(-1, -0.3, 0))

# ---------------- 蛆宝宝 maggot（播卵飞蝇的孩子）----------------
def b_maggot():
    sk = mat("mag_skin", (0.98, 0.92, 0.78), 0.5); sk2 = mat("mag_skin2", (0.92, 0.85, 0.7), 0.5); mo = mat("mag_mouth", (0.4, 0.2, 0.2), 0.5)
    for i in range(6):
        sph("body", v(-8 + i*6, 32 - math.sin(i*0.6)*1.5, 0), ((7 - i*0.6)*S, (7 - i*0.6)*S, (7 - i*0.6)*S), sk if i % 2 else sk2)
    hc = v(-11, 31, 0)
    _pest_eyes("maggot", hc, 7, g=3.2, r=2.8)
    sph("maggot_mouth", hc + Vector((-6.6*S, 0, -2.5*S)), (1*S, 2*S, 1.2*S), mo)

# ---------------- 6 叩头虫 clicker：连跳两株植物 ----------------
def b_clicker():
    sh = mat("clk_shell", (0.42, 0.26, 0.14), 0.3, coat=0.8); sh2 = mat("clk_shell2", (0.55, 0.36, 0.2), 0.3, coat=0.8); leg = mat("clk_leg", (0.25, 0.15, 0.08), 0.5)
    spring = mat("clk_spring", (0.85, 0.85, 0.9), 0.2, metal=0.9)
    ell("abdomen", 14, 24, 0, 18, 9, 7, sh, -0.06)
    tube("elytra_line", [(-2, 17, 0), (14, 16.5, 0), (31, 22, 0)], 0.5, sh2)
    ell("thorax", -8, 22, 0, 9, 8, 7, sh2, 0.15)
    hc = v(-19, 22, 0); sph("head", hc, (6.5*S, 6.5*S, 6*S), sh)
    legs("leg", [-8, 4, 16], leg, 1.1, 27, 10, knee_y=33)
    pts = [v(-1 + math.cos(t)*2.5, 30 + t*0.4, math.sin(t)*2.5) for t in [i*0.7 for i in range(14)]]
    tube("spring", pts, 0.6, spring)
    for sg in (-1, 1):
        tube("antenna", [(-24, 18, sg*2), (-30, 13, sg*4), (-36, 12, sg*6)], 0.6, leg)
    _pest_eyes("clicker", hc, 6.5, g=3, r=2.7)

# ---------------- 7 龟甲虫 tortoise：透明穹顶吸收一切伤害 ----------------
def b_tortoise():
    dome = glass("tor_dome", (1.0, 0.85, 0.4), 0.04); body = mat("tor_body", (0.95, 0.65, 0.15), 0.3, coat=0.6)
    spot = mat("tor_spot", (0.35, 0.15, 0.08), 0.5); leg = mat("tor_leg", (0.4, 0.25, 0.08), 0.5); rim = mat("tor_rim", (1.0, 0.92, 0.6), 0.2, emit=0.25)
    c = v(4, 24, 0)
    sph("body", c, (14*S, 11*S, 9*S), body)
    for p in ((0, 18, -7), (8, 18, 6), (10, 20, -4)):
        sph("spot", v(*p), 2.2*S, spot, seg=(10, 6))
    o = sph("dome", v(4, 26, 0), (27*S, 23*S, 15*S), dome, seg=(36, 18))
    pts = [v(4 + math.cos(a)*27, 34, math.sin(a)*23) for a in [2*math.pi*i/40 for i in range(40)]]
    tube("dome_rim", pts, 1.2, rim, cyclic=True)
    hc = v(-14, 28, 0); sph("head", hc, (6*S, 6*S, 6*S), body)
    legs("leg", [-4, 4, 12], leg, 1.0, 30, 12, knee_y=35)
    _pest_eyes("tortoise", hc, 6, g=2.8, r=2.6)

# ---------------- 8 大蛞蝓 slug：被打倒分裂两次 ----------------
def b_slug():
    sk = mat("slug_skin", (0.95, 0.55, 0.25), 0.15, coat=1.0); sk2 = mat("slug_skin2", (0.88, 0.45, 0.2), 0.2, coat=1.0)
    mantle = mat("slug_mantle", (0.98, 0.68, 0.35), 0.2, coat=1.0); slime = glass("slug_slime", (0.8, 1.0, 0.85), 0.03); dot = mat("slug_dot", (0.7, 0.3, 0.12), 0.4)
    for i in range(7):
        r = 10 - abs(i - 2.2)*1.1
        sph("body", v(-10 + i*6.5, 31 - (3 if i < 3 else 0) + i*0.3, 0), (r*1.1*S, r*S, r*0.95*S), sk if i % 2 else sk2)
    sph("mantle", v(-2, 23, 0), (14*S, 10*S, 8*S), mantle)
    for p in ((-6, 17, -6), (2, 16, -5), (6, 20, -7), (-1, 20, 7)):
        sph("spot", v(*p), 1.6*S, dot, seg=(8, 5))
    hc = v(-16, 27, 0)
    sph("head", hc, (8*S, 7.5*S, 7.5*S), sk)
    for sg in (-1, 1):
        tube("stalk", [(-18, 22, sg*3), (-22, 12, sg*5), (-24, 6, sg*6)], 1.1, sk)
        e = v(-24.5, 5, sg*6)
        sph("stalk_eye", e, 2.8*S, mat("eye_white", (0.97, 0.97, 0.95), 0.3), seg=(14, 8))
        sph("stalk_pupil", e + Vector((-2*S, -0.6*S*sg*0, -0.5*S)), 1.5*S, mat("eye_dark", (0.06, 0.05, 0.06), 0.2), seg=(10, 6))
        tube("feeler", [(-22, 30, sg*3), (-27, 31, sg*5)], 0.8, sk)
    sph("slime", v(14, 39.5, 0), (22*S, 9*S, 0.7*S), slime, seg=(24, 6))
    sph("smile", hc + Vector((-7.2*S, 0, -2*S)), (0.8*S, 2.6*S, 1.0*S), mat("slug_mouth", (0.45, 0.15, 0.08), 0.5))

# ---------------- 9 鼓舞蟋蟀 cricket：鸣叫让周围害虫加速 ----------------
def b_cricket():
    body = mat("cri_body", (0.35, 0.25, 0.14), 0.35, coat=0.6); wingm = mat("cri_wing", (0.5, 0.38, 0.22), 0.4, coat=0.5)
    leg = mat("cri_leg", (0.28, 0.2, 0.1), 0.5); drum = mat("cri_drum", (0.85, 0.25, 0.22), 0.4); skin_ = mat("cri_skin", (0.98, 0.94, 0.85), 0.6)
    note = mat("cri_note", (1.0, 0.85, 0.3), 0.3, emit=0.8)
    ell("abdomen", 12, 24, 0, 16, 9, 8, body, -0.08)
    o = sph("wing_cover", v(10, 18, 0), (16*S, 9.5*S, 4*S), wingm); o.rotation_euler = (0, -0.1, 0)
    ell("thorax", -6, 21, 0, 8, 8, 7.5, body)
    hc = v(-16, 19, 0); sph("head", hc, (8*S, 8*S, 8.5*S), body)
    legs("leg", [-8, -2], leg, 1.0, 26, 10, knee_y=32)
    for sg in (-1, 1):
        tube("leg_h", [(14, 22, sg*8), (24, 8, sg*12), (30, 38, sg*13)], 1.8, leg, radii=[2.2, 1.6, 0.6])
        tube("antenna", [(-21, 12, sg*3), (-24, -10, sg*8), (-14, -26, sg*12)], 0.5, leg)
    cyl("drum", v(10, 8, 0), (0, 0, 1), 7*S, 5*S, drum, seg=24)
    cyl("drum_skin", v(10, 5.4, 0), (0, 0, 1), 6.6*S, 0.4*S, skin_, seg=24)
    for x, y in ((24, -6), (32, -14)):
        sph("note", v(x, y, -2), (2.4*S, 2*S, 2*S), note, seg=(10, 6))
        tube("note_stem", [(x + 2, y, -2), (x + 2, y - 8, -2)], 0.5, note)
    _pest_eyes("cricket", hc, 8, g=3.8, r=3.2)

# ---------------- 10 牧蚜蚁 shepherd：召唤蚜虫 ----------------
def b_shepherd():
    body = mat("shp_body", (0.55, 0.25, 0.18), 0.35, coat=0.5); leg = mat("shp_leg", (0.3, 0.14, 0.1), 0.5)
    hat = mat("shp_hat", (0.95, 0.82, 0.45), 0.7); band = mat("shp_band", (0.3, 0.55, 0.85), 0.5); staff = mat("shp_staff", (0.6, 0.42, 0.22), 0.6)
    ell("abdomen", 18, 20, 0, 12, 10, 10, body, -0.2); ell("petiole", 8, 22, 0, 4, 3, 3, body); ell("thorax", -1, 20, 0, 8, 6, 6, body)
    hc = v(-14, 14, 0); sph("head", hc, (10*S, 10*S, 10*S), body)
    legs("leg", [-6, 2, 10], leg, 1.2, 23, 12)
    lathe("hat", [(0.5, 1.0), (7, 0.8), (8, 1.6), (12.5, 3.0), (13, 3.8), (0.5, 4.2)], -11, 0, hat)
    lathe("hat_top", [(0.5, -5), (5.5, -4.6), (6.3, 1), (0.5, 1.2)], -11, 0, hat)
    lathe("hat_band", [(0.5, -1), (6.4, -1), (6.6, 0.8), (0.5, 0.8)], -11, 0, band)
    tube("staff", [(-24, 40, -10), (-26, 10, -10), (-26, -6, -10), (-20, -12, -10), (-15, -8, -10)], 1.3, staff)
    tube("arm", [(-6, 20, -6), (-16, 22, -10), (-24, 18, -10)], 1.0, leg)
    for sg in (-1, 1):
        tube("antenna", [(-20, 8, sg*4), (-24, 0, sg*7), (-30, -2, sg*9)], 0.8, leg)
    _pest_eyes("shepherd", hc, 10, g=4.6, u=2, r=3.8)

# ---------------- 11 虎甲 tiger：冲刺 ----------------
def b_tiger():
    sh = mat("tig_shell", (0.15, 0.62, 0.35), 0.15, metal=0.6, coat=1.0); sh2 = mat("tig_shell2", (0.2, 0.45, 0.65), 0.2, metal=0.6, coat=1.0)
    spot = mat("tig_spot", (0.98, 0.95, 0.8), 0.4); leg = mat("tig_leg", (0.55, 0.45, 0.35), 0.4, metal=0.3); jaw = mat("tig_jaw", (0.95, 0.92, 0.8), 0.3)
    ell("abdomen", 12, 20, 0, 16, 10, 8, sh, -0.05)
    for p in ((8, 13, -6), (16, 14, 6), (20, 18, -8), (4, 16, 8)):
        sph("spot", v(*p), 2*S, spot, seg=(10, 6))
    ell("thorax", -6, 20, 0, 7, 6.5, 6, sh2)
    hc = v(-17, 18, 0); sph("head", hc, (8*S, 9*S, 7.5*S), sh2)
    for i, lx in enumerate((-8, 2, 12)):
        for sg in (-1, 1):
            tube("leg", [(lx, 23, sg*5), (lx + (i - 1)*6, 18, sg*18), (lx + (i - 1)*10 - 4, 40, sg*22)], 1.0, leg)
    for sg in (-1, 1):
        tube("jaw", [(-23, 21, sg*4), (-30, 20, sg*5), (-33, 22, sg*1)], 1.3, jaw, radii=[1.4, 1.0, 0.3])
        tube("antenna", [(-21, 11, sg*4), (-26, 2, sg*8), (-32, -1, sg*10)], 0.6, leg)
    _pest_eyes("tiger", hc, 8.5, g=4.8, r=3.6, angry=True)

# ---------------- 12 犀牛甲 rhino：重装坦克，冲撞 ----------------
def b_rhino():
    sh = mat("rhi_shell", (0.22, 0.14, 0.1), 0.2, coat=1.0); hi = mat("rhi_hi", (0.45, 0.3, 0.22), 0.3, coat=1.0)
    horn = mat("rhi_horn", (0.3, 0.2, 0.14), 0.25, coat=0.8); leg = mat("rhi_leg", (0.16, 0.1, 0.08), 0.5)
    c = v(10, 18, 0)
    sph("abdomen", c, (24*S, 19*S, 16*S), sh)
    tube("elytra_line", [(-6, 3, 0), (10, 1.5, 0), (32, 10, 0)], 0.7, hi)
    sph("abdomen_hi", v(6, 6, -8), (8*S, 3*S, 3*S), hi, rot=(0.6, 0, 0))
    ell("thorax", -14, 18, 0, 13, 15, 13, sh)
    hc = v(-27, 24, 0); sph("head", hc, (11*S, 11*S, 10*S), sh)
    tube("horn", [(-32, 20, 0), (-42, 8, 0), (-44, -6, 0), (-40, -14, 0)], 5.0, mat("rhi_horn2", (0.55, 0.38, 0.26), 0.25, coat=0.8), radii=[1.0, 0.8, 0.5, 0.1])
    tube("horn", [(-14, 6, 0), (-22, -2, 0), (-26, -4, 0)], 3.0, horn, radii=[1.0, 0.6, 0.1])
    legs("leg", [-14, 0, 14], leg, 2.2, 28, 18, knee_y=33)
    _pest_eyes("rhino", hc, 11, g=6.0, u=0, r=3.6, angry=True, look=(-1, -0.6, 0))

# ---------------- 13 鸣蝉 cicada：尖鸣定住植物 ----------------
def b_cicada():
    body = mat("cic_body", (0.3, 0.45, 0.25), 0.35, coat=0.6); body2 = mat("cic_body2", (0.2, 0.3, 0.16), 0.4)
    wing = glass("cic_wing", (0.85, 0.95, 0.9), 0.04); vein = mat("cic_vein", (0.35, 0.5, 0.3), 0.4); eye = mat("cic_eye", (0.75, 0.2, 0.15), 0.25, coat=0.8)
    leg = mat("cic_leg", (0.3, 0.3, 0.2), 0.5); ring = mat("cic_ring", (1.0, 0.95, 0.6), 0.3, emit=0.8)
    for k in range(5):
        ell("abdomen", 8 + k*5, 24 + k*0.4, 0, 6, 10 - k*1.2, 9 - k*1.1, body if k % 2 == 0 else body2)
    ell("thorax", -6, 20, 0, 9, 10, 9, body)
    hc = v(-17, 20, 0); sph("head", hc, (6*S, 11*S, 7*S), body)
    for sg in (-1, 1):
        sph("compound", hc + Vector((-1*S, sg*10*S, 1*S)), (4*S, 4*S, 4*S), eye, seg=(12, 8))
    legs("leg", [-6, 2, 10], leg, 1.0, 28, 10, knee_y=34)
    for sg in (-1, 1):
        dv = Vector((1, sg*0.25, 0.22)).normalized()
        blade("wing", v(-4, 14, sg*6), dv, 34*S, 13*S, 0.7*S, wing, seg=(18, 8))
        p0 = v(-4, 14, sg*6)
        for k in range(3):
            tube("wing_vein", [p0, p0 + (dv*16 + Vector((0, sg*(k - 1)*3, 1)))*S, p0 + (dv*31 + Vector((0, sg*(k - 1)*4, 1.5)))*S], 0.3, vein)
    for r in (8, 12):
        pts = [v(-28 + math.cos(a)*r*0.4, 14 + math.sin(a)*r, 0) for a in [-1.0 + 2.0*i/10 for i in range(11)]]
        tube("sound", [(-28 - r*0.6 + math.cos(a)*r*0.5, 16 + math.sin(a)*r, 0) for a in [math.pi - 1.0 + 2.0*i/10 for i in range(11)]], 0.6, ring)
    eyes("cicada", hc, 6.5*S, LEFT, YAX, 3*S, 0.5*S, 2.6*S, look=(-1, -0.3, 0))

# ---------------- 14 白蚁 termite：专啃护墙 ----------------
def b_termite():
    body = mat("ter_body", (0.98, 0.92, 0.8), 0.45); seg_ = mat("ter_seg", (0.88, 0.8, 0.66), 0.45)
    hd = mat("ter_head", (0.92, 0.55, 0.2), 0.35, coat=0.6); jaw = mat("ter_jaw", (0.35, 0.18, 0.08), 0.35); leg = mat("ter_leg", (0.9, 0.78, 0.6), 0.5)
    for k in range(4):
        ell("abdomen", 10 + k*5.5, 26 - k*0.2, 0, 6.5, 9 - k*0.6, 8 - k*0.5, body if k % 2 == 0 else seg_)
    ell("thorax", -4, 26, 0, 6, 6, 5.5, body)
    hc = v(-15, 23, 0); sph("head", hc, (10*S, 9*S, 8.5*S), hd)
    legs("leg", [-6, 0, 6], leg, 1.0, 29, 10, knee_y=34)
    for sg in (-1, 1):
        tube("jaw", [(-23, 25, sg*4), (-31, 23, sg*5), (-33, 26, sg*1)], 1.6, jaw, radii=[1.4, 1.0, 0.3])
        tube("antenna", [(-21, 16, sg*4), (-26, 10, sg*7), (-31, 9, sg*9)], 0.6, leg)
    _pest_eyes("termite", hc, 9, g=4.2, r=3.2, angry=True)

# ---------------- 15 竹节虫 stick：撑身跃过第一株植物 ----------------
def b_stick():
    tw = mat("stk_twig", (0.48, 0.62, 0.25), 0.55); tw2 = mat("stk_twig2", (0.4, 0.52, 0.2), 0.55); knot = mat("stk_knot", (0.36, 0.45, 0.18), 0.6)
    lf = mat("stk_leaf", (0.5, 0.75, 0.3), 0.5)
    tube("body", [(-14, 14, 0), (4, 16, 0), (24, 18, 0), (44, 20, 0)], 3.2, tw, radii=[1.0, 1.1, 0.9, 0.5])
    for x in (0, 14, 28):
        sph("knot", v(x, 16 + x*0.05, 0), 3.6*S, knot, seg=(12, 8))
    hc = v(-19, 13, 0); sph("head", hc, (6*S, 5*S, 5*S), tw2)
    for i, lx in enumerate((-6, 8, 22)):
        for sg in (-1, 1):
            tube("leg", [(lx, 17, sg*2), (lx + (i - 1)*5, 12, sg*14), (lx + (i - 1)*8 - 3, 40, sg*16)], 0.9, tw2)
    tube("pole", [(-22, 14, 0), (-34, 12, 0), (-46, 14, 0)], 1.0, tw2)
    for sg in (-1, 1):
        tube("antenna", [(-23, 10, sg*2), (-30, 4, sg*4), (-36, 2, sg*5)], 0.5, tw2)
    blade("leaf", v(36, 18, 0), (0.6, 0, 1), 9*S, 6*S, 1*S, lf)
    _pest_eyes("stick", hc, 5.5, g=2.6, r=2.4)

# ---------------- 16 推雪球甲虫 dung：雪球挡伤害、碾压植物 ----------------
def b_dung():
    sh = mat("dng_shell", (0.2, 0.18, 0.28), 0.2, coat=1.0); leg = mat("dng_leg", (0.15, 0.13, 0.2), 0.5)
    snow = mat("dng_snow", (0.95, 0.97, 1.0), 0.75); snow2 = mat("dng_snow2", (0.82, 0.88, 0.98), 0.8); scarf = mat("dng_scarf", (0.9, 0.25, 0.3), 0.6)
    c = v(14, 22, 0)
    sph("abdomen", c, (14*S, 11*S, 10*S), sh)
    hc = v(2, 26, 0); sph("head", hc, (8*S, 8*S, 7.5*S), sh)
    pts = [hc + Vector((math.cos(a)*8.3*S + 3*S, math.sin(a)*8.3*S, -3.5*S)) for a in [2*math.pi*i/24 for i in range(24)]]
    tube("scarf", pts, 1.6, scarf, cyclic=True)
    tube("scarf", [(6, 31, 6), (12, 36, 8)], 1.4, scarf)
    legs("leg", [4, 12, 22], leg, 1.2, 27, 12, knee_y=33)
    for sg in (-1, 1):
        tube("leg_f", [(-2, 24, sg*6), (-10, 18, sg*8), (-16, 16, sg*7)], 1.2, leg)
    sb = v(-28, 22, 0)
    sph("snowball", sb, 17*S, snow)
    for dv in fib_dirs(12):
        if dv.x > 0.3: continue
        sph("snowball", sb + dv*15.5*S, (4*S, 4*S, 3*S), snow2, seg=(10, 6))
    eyes("dung", hc, 8*S, Vector((-0.6, -0.8, 0)), Vector((0.8, -0.6, 0)), 3.4*S, 1.5*S, 3.0*S, look=(-0.7, -0.7, 0))

# ---------------- 17 隐身螳螂 mantis：隐形，被照亮才能打到 ----------------
def b_mantis():
    body = mat("man_body", (0.5, 0.82, 0.55), 0.35, coat=0.5); body2 = mat("man_body2", (0.4, 0.7, 0.45), 0.4)
    wingm = glass("man_wing", (0.75, 0.95, 0.8), 0.05); eye = mat("man_eye", (0.35, 0.7, 0.45), 0.2, coat=1.0)
    ell("abdomen", 14, 22, 0, 16, 8, 7, body, -0.15)
    o = sph("wing_cover", v(14, 18, 0), (15*S, 7*S, 3*S), wingm); o.rotation_euler = (0, -0.15, 0)
    tube("thorax", [(2, 22, 0), (-8, 14, 0), (-12, 4, 0)], 3.2, body2, radii=[1.0, 0.8, 0.9])
    hc = v(-14, 0, 0)
    o = sph("head", hc, (5*S, 9*S, 6*S), body)
    for sg in (-1, 1):
        sph("compound", hc + Vector((-1*S, sg*7.5*S, 1.5*S)), (4*S, 4*S, 4.5*S), eye, seg=(12, 8))
        tube("arm", [(-10, 8, sg*4), (-20, 16, sg*6), (-16, 4, sg*6)], 1.6, body2)
        tube("arm", [(-16, 4, sg*6), (-24, 6, sg*6), (-26, 12, sg*5)], 1.2, body2)
        for k in range(3):
            cone("claw", v(-20 + k*2.5, 5.5, sg*6), (0, 0, -1), 0.6*S, 0.05*S, 3*S, mat("man_claw", (0.9, 0.95, 0.85), 0.3), seg=5)
        tube("antenna", [(-17, -6, sg*3), (-24, -14, sg*6), (-32, -16, sg*8)], 0.5, body2)
    legs("leg", [4, 14], body2, 1.0, 24, 12, knee_y=30)
    eyes("mantis", hc, 6.5*S, LEFT, YAX, 4.5*S, 0.5*S, 2.4*S, look=(-1, -0.2, 0))

# ---------------- 18 雪蛾 snowmoth：飞过时冻住植物 ----------------
def b_snowmoth():
    fluff = mat("snm_fluff", (0.95, 0.96, 1.0), 0.85); wing = mat("snm_wing", (0.82, 0.92, 1.0), 0.5, coat=0.4)
    pat = mat("snm_pat", (0.45, 0.72, 1.0), 0.3, emit=0.5); leg = mat("snm_leg", (0.6, 0.65, 0.75), 0.5); ant = mat("snm_ant", (0.7, 0.8, 0.95), 0.5)
    ell("body", 6, 22, 0, 13, 8, 8, fluff)
    ell("thorax", -5, 20, 0, 8, 8, 8, fluff)
    hc = v(-14, 19, 0); sph("head", hc, (7*S, 7*S, 7*S), fluff)
    for dv in fib_dirs(14):
        sph("fluff", v(-4, 18, 0) + Vector((dv.x*8*S, dv.y*8*S, dv.z*8*S)), 2.6*S, fluff, seg=(8, 6))
    for sg in (-1, 1):
        for k in range(2):
            dv = Vector((0.15 + k*0.5, sg*1.0, 0.35 - k*0.15)).normalized()
            p0 = v(-2 + k*6, 16, sg*4)
            o = blade("wing", p0, dv, (26 - k*7)*S, (19 - k*5)*S, 0.8*S, wing, seg=(18, 8))
            star("wing_vein", p0 + dv*(13 - k*3)*S + Vector((0, 0, 0.7*S)), 4*S, 1.5*S, 6, 0.6*S, pat, euler=(0, 0, 0))
        tube("antenna", [(-18, 13, sg*3), (-24, 4, sg*7), (-28, 0, sg*10)], 0.6, ant)
        for k in range(4):
            blade("feather", v(-24 + k*-0.5, 6 - k*1.5, sg*(7 + k*0.8)), (0, sg*0.3, 1), 3*S, 1.2*S, 0.4*S, ant, seg=(8, 4))
    legs("leg", [-6, 0, 6], leg, 0.8, 24, 8, knee_y=30)
    _pest_eyes("snowmoth", hc, 7, g=3.2, r=2.8)

# ---------------- 19 蒲公英蚜 balloon：挂着蒲公英种子飘过来 ----------------
def b_balloon():
    sk = mat("bal_skin", (0.62, 0.88, 0.42), 0.45, coat=0.3); leg = mat("bal_leg", (0.4, 0.6, 0.28), 0.5)
    seed = mat("bal_seed", (0.6, 0.45, 0.3), 0.5); fluff = mat("bal_fluff", (0.98, 0.98, 1.0), 0.6); stalk = mat("bal_stalk", (0.9, 0.88, 0.8), 0.5)
    c = v(4, 30, 0)
    sph("body", c, (11*S, 9*S, 9*S), sk)
    hc = v(-9, 28, 0); sph("head", hc, (6.5*S, 6.5*S, 6.5*S), sk)
    legs("leg", [-2, 4, 10], leg, 0.8, 32, 8, knee_y=36)
    tube("arm", [(-4, 26, -5), (-2, 10, -4), (0, -2, -2)], 0.8, leg)
    tube("arm", [(-4, 26, 5), (-2, 10, 4), (0, -2, 2)], 0.8, leg)
    sph("seed", v(0, -2, 0), (2*S, 2*S, 3*S), seed, seg=(10, 6))
    tube("stalk", [(0, -4, 0), (0, -22, 0), (0, -38, 0)], 0.5, stalk)
    for dv in fib_dirs(40):
        if dv.z < -0.15: continue
        p0 = v(0, -38, 0)
        tube("fluff", [p0, p0 + dv*14*S], 0.25, fluff)
        sph("fluff", p0 + dv*14*S, 0.9*S, fluff, seg=(6, 4))
    _pest_eyes("balloon", hc, 6.5, g=3, r=2.7)

# ---------------- 20 锹甲 stag：大颚剪断植物 ----------------
def b_stag():
    sh = mat("stg_shell", (0.45, 0.22, 0.12), 0.2, coat=1.0); jaw = mat("stg_jaw", (0.55, 0.28, 0.12), 0.25, coat=0.8)
    leg = mat("stg_leg", (0.25, 0.12, 0.06), 0.5); tooth = mat("stg_tooth", (0.32, 0.16, 0.08), 0.3)
    ell("abdomen", 12, 20, 0, 18, 14, 10, sh, -0.05)
    tube("elytra_line", [(-2, 10, 0), (12, 9, 0), (30, 15, 0)], 0.6, mat("stg_line", (0.25, 0.1, 0.05), 0.3))
    ell("thorax", -8, 21, 0, 9, 12, 8, sh)
    hc = v(-19, 22, 0); sph("head", hc, (8*S, 11*S, 7*S), sh)
    for sg in (-1, 1):
        tube("jaw", [(-24, 22, sg*7), (-36, 18, sg*12), (-46, 16, sg*8), (-48, 18, sg*2)], 3.2, jaw, radii=[1.2, 1.0, 0.7, 0.2])
        cone("tooth", v(-38, 18, sg*10.5), (0, -sg, 0.2), 1.2*S, 0.1*S, 3.5*S, tooth, seg=6)
        tube("antenna", [(-24, 15, sg*7), (-28, 10, sg*10), (-30, 6, sg*12)], 0.6, leg)
    legs("leg", [-8, 4, 16], leg, 1.4, 26, 14, knee_y=32)
    _pest_eyes("stag", hc, 8, g=5.2, u=1, r=3, angry=True)

# ======================= 首领 =======================
# 天牛将军 longhorn：一阶段重甲召唤，二阶段甲壳碎裂起飞轰炸，三阶段落地狂暴
def b_longhorn():
    sh = mat("lh_shell", (0.12, 0.12, 0.16), 0.2, coat=1.0); spot = mat("lh_spot", (0.95, 0.95, 1.0), 0.35)
    band = mat("lh_band", (0.3, 0.55, 0.9), 0.3); band2 = mat("lh_band2", (0.95, 0.95, 1.0), 0.4)
    armor = mat("lh_armor", (0.72, 0.7, 0.68), 0.25, metal=0.85); gold = mat("lh_gold", (1.0, 0.78, 0.25), 0.25, metal=0.9)
    leg = mat("lh_leg", (0.18, 0.18, 0.25), 0.4); cape = mat("lh_cape", (0.75, 0.15, 0.2), 0.6)
    ell("abdomen", 14, 18, 0, 24, 15, 11, sh, -0.05)
    for p in ((4, 9, -9), (14, 8, 8), (24, 12, -10), (20, 10, 2), (8, 11, 10), (30, 16, 6)):
        sph("spot", v(*p), 2.6*S, spot, seg=(10, 6))
    o = sph("armor", v(10, 12, 0), (21*S, 16*S, 6*S), armor); o.rotation_euler = (0, -0.06, 0)
    for k in range(4):
        tube("armor_rivet", [(0 + k*7, 6.5 + k*0.4, -12), (0 + k*7, 6.5 + k*0.4, 12)], 0.6, gold)
    tube("cape", [(-6, 14, -10), (10, 22, -15), (30, 30, -14)], 3.0, cape, radii=[1.0, 1.3, 0.6])
    tube("cape", [(-6, 14, 10), (10, 22, 15), (30, 30, 14)], 3.0, cape, radii=[1.0, 1.3, 0.6])
    ell("thorax", -12, 18, 0, 10, 12, 10, sh)
    for sg in (-1, 1):
        cone("spike", v(-12, 18, sg*11), (0, sg, 0.3), 2.4*S, 0.2*S, 6*S, gold, seg=8)
    hc = v(-24, 20, 0); sph("head", hc, (9*S, 10*S, 9*S), sh)
    lathe("helmet", [(0.5, 7), (9.5, 8), (10, 12), (0.5, 12.5)], -24, 0, armor)
    cone("helmet_crest", v(-24, 9, 0), (0, 0, 1), 3*S, 0.3*S, 9*S, gold, seg=8)
    for sg in (-1, 1):
        pts = [(-27, 12, sg*5), (-36, 0, sg*12), (-30, -12, sg*20), (-10, -16, sg*28), (14, -12, sg*34)]
        tube("antenna", pts, 1.4, leg, radii=[1.3, 1.1, 0.9, 0.7, 0.4])
        for k in range(1, 9):
            tt = k/9.0
            i0 = min(int(tt*4), 3); f = tt*4 - i0
            a, b = pts[i0], pts[i0 + 1]
            p = tuple(a[j] + (b[j] - a[j])*f for j in range(3))
            sph("antenna_band", v(*p), 1.7*S, band if k % 2 else band2, seg=(10, 6))
        cone("mandible", v(-31, 26, sg*3), (-1, -sg*0.5, -0.2), 3*S, 0.3*S, 7*S, gold, seg=8)
    legs("leg", [-10, 6, 22], leg, 2.0, 26, 18, knee_y=31)
    _pest_eyes("longhorn", hc, 9, g=4.6, u=1, r=3.2, angry=True)

# 白蚁女王 termqueen：巨大的腹部、王冠；召唤、钻地换行、狂暴
def b_termqueen():
    belly = mat("tq_belly", (0.98, 0.9, 0.82), 0.35, coat=0.4); band = mat("tq_band", (0.85, 0.65, 0.45), 0.45)
    hd = mat("tq_head", (0.75, 0.32, 0.15), 0.3, coat=0.8); jaw = mat("tq_jaw", (0.3, 0.12, 0.06), 0.3)
    leg = mat("tq_leg", (0.6, 0.4, 0.25), 0.5); gold = mat("tq_gold", (1.0, 0.8, 0.25), 0.2, metal=0.9); gem = mat("tq_gem", (0.85, 0.2, 0.6), 0.1, emit=0.8)
    robe = mat("tq_robe", (0.45, 0.15, 0.5), 0.6); fur = mat("tq_fur", (1.0, 0.98, 0.95), 0.8)
    sph("abdomen", v(28, 20, 0), (28*S, 17*S, 16*S), belly)
    for k in range(5):
        x = 12 + k*8
        rr = math.sqrt(max(0.0, 1 - ((x - 28)/28.0)**2))
        pts = [v(x, 20 + math.sin(a)*16*rr, math.cos(a)*17*rr) for a in [2*math.pi*i/32 for i in range(32)]]
        tube("abdomen_band", pts, 1.1, band, cyclic=True)
    ell("thorax", -12, 22, 0, 9, 10, 9, hd)
    tube("robe", [(-14, 12, -10), (-10, 14, 0), (-14, 12, 10)], 3.6, robe)
    for dv in fib_dirs(12):
        sph("fur", v(-12, 13, 0) + Vector((dv.x*7*S, dv.y*10*S, dv.z*3*S)), 2.4*S, fur, seg=(8, 6))
    hc = v(-25, 18, 0); sph("head", hc, (10*S, 10*S, 10*S), hd)
    for i in range(7):
        a = 2*math.pi*i/7
        cone("crown", v(-25 + math.cos(a)*6.5, 6, math.sin(a)*6.5), (math.cos(a)*0.2, math.sin(a)*0.2, 1), 1.8*S, 0.2*S, 7*S, gold, seg=6)
    lathe("crown_band", [(0.5, 6.5), (7.2, 6.5), (7.4, 9), (0.5, 9)], -25, 0, gold)
    sph("crown_gem", v(-31.8, 6.5, 0), 2*S, gem, seg=(10, 6))
    for sg in (-1, 1):
        tube("jaw", [(-33, 22, sg*4), (-41, 20, sg*5), (-43, 23, sg*1)], 1.8, jaw, radii=[1.4, 1.0, 0.3])
        tube("antenna", [(-30, 10, sg*5), (-36, 0, sg*9), (-44, -4, sg*12)], 0.8, leg)
    legs("leg", [-16, -6, 4], leg, 1.6, 27, 14, knee_y=33)
    _pest_eyes("termqueen", hc, 10, g=4.8, u=1, r=3.6, angry=True)

CHARS.update({
    "strider": ("踏水黾", b_strider, "pest"), "diver": ("潜水龙虱", b_diver, "pest"), "cutworm": ("地老虎", b_cutworm, "pest"),
    "hornet": ("大胡蜂", b_hornet, "pest"), "eggfly": ("播卵飞蝇", b_eggfly, "pest"), "maggot": ("蛆宝宝", b_maggot, "pest"),
    "clicker": ("叩头虫", b_clicker, "pest"), "tortoise": ("龟甲虫", b_tortoise, "pest"), "slug": ("大蛞蝓", b_slug, "pest"),
    "cricket": ("鼓舞蟋蟀", b_cricket, "pest"), "shepherd": ("牧蚜蚁", b_shepherd, "pest"), "tiger": ("虎甲", b_tiger, "pest"),
    "rhino": ("犀牛甲", b_rhino, "pest"), "cicada": ("鸣蝉", b_cicada, "pest"), "termite": ("白蚁", b_termite, "pest"),
    "stick": ("竹节虫", b_stick, "pest"), "dung": ("推雪球甲虫", b_dung, "pest"), "mantis": ("隐身螳螂", b_mantis, "pest"),
    "snowmoth": ("雪蛾", b_snowmoth, "pest"), "balloon": ("蒲公英蚜", b_balloon, "pest"), "stag": ("锹甲", b_stag, "pest"),
    "longhorn": ("天牛将军", b_longhorn, "boss"), "termqueen": ("白蚁女王", b_termqueen, "boss"),
})
V2_PESTS = ["strider", "diver", "cutworm", "hornet", "eggfly", "maggot", "clicker", "tortoise", "slug", "cricket", "shepherd",
            "tiger", "rhino", "cicada", "termite", "stick", "dung", "mantis", "snowmoth", "balloon", "stag", "longhorn", "termqueen"]
V2_SEGMENTS = {"clicker": ["abdomen"], "tiger": ["abdomen"], "stag": ["abdomen"], "eggfly": ["abdomen"], "cricket": ["abdomen"],
               "mantis": ["abdomen"], "longhorn": ["abdomen"], "shepherd": ["abdomen"]}
V2_ROT = {"hornet": 22, "eggfly": 22, "snowmoth": 18, "balloon": 22, "cicada": 26}
BOSS_SCALE = {"longhorn": 1.7, "termqueen": 1.7}


V2_VARIANTS = {"dung": [("_noball", ("snowball",))], "tortoise": [("_nodome", ("dome", "dome_rim"))],
               "longhorn": [("_noarmor", ("armor", "armor_rivet", "cape"))]}
V2_EMIT = {"honey": {"muzzle": ("honey_top", "c")}, "moss": {"muzzle": ("spore_ball", "t")}, "crystal": {"muzzle": ("berry", "c")},
    "fan": {"muzzle": ("leaf", "c")}, "pome": {"muzzle": ("crown", "c")}, "prism": {"muzzle": ("prism_core", "c")},
    "acorn": {"muzzle": ("acorn_ammo", "c")}, "puffball": {"muzzle": ("vent", "c")}, "hyacinth": {"muzzle": ("flower_mouth", "f")},
    "caltrop": {"muzzle": ("head", "c")}, "netfern": {"muzzle": ("fiddle", "t")}, "marigold": {"muzzle": ("head", "c")},
    "pear": {"muzzle": ("pad", "c")}, "armor": {"muzzle": ("wicker", "c")}, "burrking": {"muzzle": ("snout_hole", "f"), "m2": ("snout_hole2", "f")},
    "nettle": {"muzzle": ("head", "c")}, "lantern": {"muzzle": ("glow", "c")}, "ember": {"muzzle": ("ember_core", "c")},
    "snare": {"muzzle": ("root_tip", "f")}, "corona": {"muzzle": ("orb", "c")}}
for _k in V2_PESTS:
    V2_EMIT[_k] = {"mouth": ("head", "b")}

