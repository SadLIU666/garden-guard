# 花园守卫战 v1.2：Blender 渲染的逐帧特效（爆炸 / 爆浆 / 跺地冲击波 / 闪电）
# 用法：blender -b -P gg_fx.py -- [boom berry stomp zap]
import bpy, bmesh, math, random, os, sys
from mathutils import Vector, Matrix

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "game_assets", "fx")
os.makedirs(OUT, exist_ok=True)
SAMPLES = int(os.environ.get("GG_SAMPLES", "32"))

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = SAMPLES
    sc.cycles.use_denoising = True
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    try:
        sc.view_settings.view_transform = "Standard"
    except Exception:
        pass
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.55, 0.6, 0.65, 1)
    bg.inputs[1].default_value = 0.6
    sc.world = w
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.0
    so = bpy.data.objects.new("sun", sun)
    so.rotation_euler = (math.radians(40), math.radians(-25), math.radians(20))
    sc.collection.objects.link(so)
    return sc

def camera(sc, res, ortho, tilt=68.0, z=0.0):
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = ortho
    co = bpy.data.objects.new("cam", cam)
    a = math.radians(tilt)
    co.rotation_euler = (a, 0, 0)
    co.location = Vector((0, -20 * math.sin(a), 20 * math.cos(a) + z))
    sc.collection.objects.link(co)
    sc.camera = co
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100

def mat(name, col, emit=0.0, rough=0.6, alpha=1.0, ecol=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Roughness"].default_value = rough
    for k in ("Emission Color", "Emission"):
        if k in b.inputs:
            b.inputs[k].default_value = (*(ecol or col), 1)
            break
    b.inputs["Emission Strength"].default_value = emit
    b.inputs["Alpha"].default_value = alpha
    try:
        m.blend_method = "BLEND"
    except Exception:
        pass
    return m

def set_mat(m, col=None, emit=None, alpha=None, ecol=None):
    b = m.node_tree.nodes.get("Principled BSDF")
    if col is not None:
        b.inputs["Base Color"].default_value = (*col, 1)
    if ecol is not None or col is not None:
        for k in ("Emission Color", "Emission"):
            if k in b.inputs:
                b.inputs[k].default_value = (*(ecol or col), 1)
                break
    if emit is not None:
        b.inputs["Emission Strength"].default_value = emit
    if alpha is not None:
        b.inputs["Alpha"].default_value = alpha

def puff(name, m, sub=3, lump=0.18, seed=0):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    r = random.Random(seed)
    # 卡通云团：低频起伏
    ph = [r.uniform(0, 6.28) for _ in range(6)]
    for v in bm.verts:
        p = v.co
        n = (math.sin(p.x * 3 + ph[0]) + math.sin(p.y * 3.4 + ph[1]) + math.sin(p.z * 2.8 + ph[2])) / 3.0
        v.co = p * (1.0 + lump * n)
    bm.to_mesh(me)
    bm.free()
    for f in me.polygons:
        f.use_smooth = True
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o

def ease(u):
    return 1 - (1 - u) ** 3

def lerp3(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

def ramp(stops, t):
    t = max(0.0, min(1.0, t))
    for i in range(len(stops) - 1):
        t0, c0 = stops[i]
        t1, c1 = stops[i + 1]
        if t <= t1:
            return lerp3(c0, c1, (t - t0) / max(1e-6, t1 - t0))
    return stops[-1][1]

def render(sc, path):
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)

# ---------------- 爆炸（辣椒炮）/ 爆浆（爆浆莓） ----------------
def blast(kind, N=12):
    sc = reset()
    camera(sc, (384, 384), 5.6, tilt=72, z=1.1)
    r = random.Random(11 if kind == "boom" else 23)
    if kind == "boom":
        heat = [(0.0, (1.0, 0.86, 0.36)), (0.22, (1.0, 0.62, 0.12)), (0.5, (0.95, 0.32, 0.06)), (0.75, (0.5, 0.16, 0.07)), (1.0, (0.3, 0.26, 0.25))]
    else:
        heat = [(0.0, (1.0, 0.75, 0.9)), (0.3, (0.92, 0.22, 0.55)), (0.65, (0.62, 0.1, 0.42)), (1.0, (0.42, 0.12, 0.34))]
    puffs = []
    for i in range(11):
        m = mat("p%d" % i, (1, 1, 1), 0.0, rough=0.5 if kind == "boom" else 0.25)
        o = puff("puff%d" % i, m, 3, 0.3 if kind == "boom" else 0.16, seed=i + (0 if kind == "boom" else 50))
        # 均匀分布在上半球（左右对称一些）
        ga = i * 2.39996 + r.uniform(-0.2, 0.2)
        zz = 1.0 - (i + 0.5) / 11.0 * 1.15
        rr0 = math.sqrt(max(0.0, 1 - zz * zz))
        d = Vector((math.cos(ga) * rr0, math.sin(ga) * rr0 * 0.6, zz))
        if i == 0:
            d = Vector((0, 0, 0.2))
        puffs.append((o, m, d, r.uniform(0.55, 1.0), r.uniform(0.0, 0.12)))
    bits = []
    for i in range(14):
        if kind == "boom":
            m = mat("b%d" % i, (1.0, 0.55, 0.12), 3.0)
        else:
            m = mat("b%d" % i, (0.85, 0.15, 0.5), 0.6, rough=0.15)
        o = puff("bit%d" % i, m, 2, 0.1, seed=100 + i)
        a = r.uniform(0, math.tau)
        v = Vector((math.cos(a) * r.uniform(1.2, 2.4), math.sin(a) * r.uniform(0.3, 0.9), r.uniform(1.0, 2.6)))
        bits.append((o, m, v, r.uniform(0.05, 0.11)))
    ring_m = mat("ring", (1.0, 0.85, 0.45) if kind == "boom" else (1.0, 0.55, 0.8), 2.0)
    bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.06, major_segments=64, minor_segments=8)
    ring = bpy.context.active_object
    ring.data.materials.append(ring_m)
    splat = None
    if kind == "berry":
        sm = mat("splat", (0.6, 0.08, 0.38), 0.0, rough=0.2)
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=1.0, depth=0.02)
        splat = bpy.context.active_object
        bm = bmesh.new(); bm.from_mesh(splat.data)
        for v in bm.verts:
            a = math.atan2(v.co.y, v.co.x)
            if abs(v.co.x) + abs(v.co.y) > 0.01:
                v.co.x *= 1 + 0.18 * math.sin(a * 7) + 0.08 * math.sin(a * 13)
                v.co.y *= 1 + 0.18 * math.sin(a * 7) + 0.08 * math.sin(a * 13)
        bm.to_mesh(splat.data); bm.free()
        splat.data.materials.append(sm)
    for f in range(N):
        u = f / (N - 1)
        e = ease(min(1.0, u * 1.25))
        for (o, m, d, s, dl) in puffs:
            uu = max(0.0, (u - dl) / (1 - dl))
            ee = ease(min(1.0, uu * 1.3))
            rad = (0.42 + 0.85 * ee) * s * (1.0 - 0.25 * max(0.0, uu - 0.7) / 0.3)
            o.scale = (rad, rad, rad * 0.95)
            o.location = d * (0.25 + 1.15 * ee) + Vector((0, 0, 0.45 + 0.9 * uu * uu))
            c = ramp(heat, uu * 1.05)
            em = (2.6 * max(0.0, 1 - uu * 1.7) ** 1.3 + 0.1) if kind == "boom" else (1.2 * max(0.0, 1 - uu * 2.5) + 0.03)
            al = 1.0 if uu < 0.72 else max(0.0, 1 - (uu - 0.72) / 0.28)
            set_mat(m, c, em, al)
            o.hide_render = al <= 0.01 or (f == 0 and dl > 0.0)
        for (o, m, v, s) in bits:
            tt = u * 1.0
            o.location = Vector((v.x * tt, v.y * tt, 0.4 + v.z * tt - 3.2 * tt * tt))
            o.scale = (s, s, s)
            o.hide_render = f == 0 or o.location.z < -0.3 or u > 0.92
        rr = 0.3 + 2.2 * ease(min(1.0, u * 2.2))
        ring.scale = (rr, rr * 0.55, 1)
        ring.location = (0, 0, 0.15)
        set_mat(ring_m, emit=2.0 * max(0.0, 1 - u * 2.4), alpha=max(0.0, 1 - u * 2.4))
        ring.hide_render = u > 0.42
        if splat is not None:
            ss = 0.2 + 1.5 * ease(min(1.0, u * 1.6))
            splat.scale = (ss, ss * 0.8, 1)
            set_mat(splat.data.materials[0], alpha=1.0 if u < 0.7 else max(0.0, 1 - (u - 0.7) / 0.3))
            splat.hide_render = f == 0
        render(sc, os.path.join(OUT, "%s_%d.png" % (kind, f)))

# ---------------- 跺地冲击波（跺跺菇） ----------------
def stomp(N=10):
    sc = reset()
    camera(sc, (448, 256), 5.6, tilt=64, z=0.2)
    r = random.Random(5)
    dm = mat("dust_ring", (0.82, 0.68, 0.46), 0.0, rough=0.9)
    bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.16, major_segments=72, minor_segments=12)
    ring = bpy.context.active_object
    bm = bmesh.new(); bm.from_mesh(ring.data)
    for v in bm.verts:
        a = math.atan2(v.co.y, v.co.x)
        v.co.z *= 1.0 + 0.6 * (0.5 + 0.5 * math.sin(a * 9))
    bm.to_mesh(ring.data); bm.free()
    for p in ring.data.polygons:
        p.use_smooth = True
    ring.data.materials.append(dm)
    puffs = []
    for i in range(16):
        m = mat("d%d" % i, (0.86, 0.74, 0.55), 0.0, rough=0.95)
        o = puff("dust%d" % i, m, 2, 0.25, seed=200 + i)
        a = i / 16 * math.tau + r.uniform(-0.15, 0.15)
        puffs.append((o, m, a, r.uniform(0.7, 1.1)))
    rocks = []
    rm = mat("rock", (0.45, 0.36, 0.26), 0.0, rough=0.8)
    for i in range(8):
        o = puff("rock%d" % i, rm, 1, 0.3, seed=300 + i)
        a = r.uniform(0, math.tau)
        rocks.append((o, Vector((math.cos(a) * r.uniform(0.8, 1.6), math.sin(a) * r.uniform(0.4, 1.0), r.uniform(1.4, 2.4))), r.uniform(0.06, 0.1)))
    for f in range(N):
        u = f / (N - 1)
        e = ease(u)
        R = 0.35 + 2.1 * e
        ring.scale = (R, R, max(0.05, 1.0 - u))
        ring.location = (0, 0, 0.05)
        set_mat(dm, alpha=1.0 if u < 0.6 else max(0.0, 1 - (u - 0.6) / 0.4))
        for (o, m, a, s) in puffs:
            rad = (0.18 + 0.32 * e) * s
            o.scale = (rad, rad, rad * 0.8)
            o.location = (math.cos(a) * R * 0.95, math.sin(a) * R * 0.95, 0.12 + 0.35 * u)
            set_mat(m, alpha=1.0 if u < 0.55 else max(0.0, 1 - (u - 0.55) / 0.45))
            o.hide_render = f == 0
        for (o, v, s) in rocks:
            tt = u * 0.9
            o.location = Vector((v.x * tt, v.y * tt, v.z * tt - 3.5 * tt * tt))
            o.scale = (s, s, s)
            o.hide_render = f == 0 or o.location.z < -0.1
        render(sc, os.path.join(OUT, "stomp_%d.png" % f))

# ---------------- 闪电（雷铃花） ----------------
def zap(N=6):
    sc = reset()
    sc.world.node_tree.nodes.get("Background").inputs[1].default_value = 0.0
    camera(sc, (512, 128), 4.0, tilt=90, z=0.0)
    core = mat("core", (0.85, 0.95, 1.0), 3.0)
    glow = mat("glow", (0.25, 0.55, 1.0), 1.4, alpha=0.5)
    for f in range(N):
        for o in list(bpy.data.objects):
            if o.name.startswith("bolt"):
                bpy.data.objects.remove(o)
        r = random.Random(900 + f)
        pts = [Vector((-2.0, 0, 0))]
        n = 11
        for i in range(1, n):
            x = -2.0 + 4.0 * i / n
            pts.append(Vector((x, 0, r.uniform(-0.4, 0.4) * math.sin(math.pi * i / n) ** 0.5)))
        pts.append(Vector((2.0, 0, 0)))
        def tube(name, P, rad, m):
            cu = bpy.data.curves.new(name, "CURVE")
            cu.dimensions = "3D"
            cu.bevel_depth = rad
            cu.bevel_resolution = 3
            sp = cu.splines.new("POLY")
            sp.points.add(len(P) - 1)
            for k, p in enumerate(P):
                sp.points[k].co = (p.x, p.y, p.z, 1)
            o = bpy.data.objects.new(name, cu)
            o.data.materials.append(m)
            sc.collection.objects.link(o)
        tube("bolt_core", pts, 0.03, core)
        tube("bolt_glow", pts, 0.085, glow)
        for b in range(3):
            st = r.randint(2, n - 3)
            p0 = pts[st]
            br = [p0]
            d = Vector((r.uniform(0.15, 0.3), 0, r.choice([-1, 1]) * r.uniform(0.12, 0.25)))
            for j in range(3):
                p0 = p0 + d + Vector((0, 0, r.uniform(-0.08, 0.08)))
                br.append(p0)
            tube("bolt_br%d" % b, br, 0.014, core)
        render(sc, os.path.join(OUT, "zap_%d.png" % f))

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
todo = argv or ["boom", "berry", "stomp", "zap"]
for k in todo:
    if k in ("boom", "berry"):
        blast(k)
    elif k == "stomp":
        stomp()
    elif k == "zap":
        zap()
print("FX DONE", todo)
