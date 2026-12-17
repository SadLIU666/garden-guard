# v2.1 天气图标（趣味模式「天气大乱斗」）：Blender 程序化建模 + Cycles 渲染，256x256 透明 PNG
import bpy, math, os, sys
from mathutils import Vector
OUT = "/workspace/garden-guard/art/ui"
os.makedirs(OUT, exist_ok=True)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 48
    sc.cycles.device = 'CPU'
    sc.render.resolution_x = 256
    sc.render.resolution_y = 256
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.9, 0.95, 1.0, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.35
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    cam = bpy.data.cameras.new("C"); cam.type = 'ORTHO'; cam.ortho_scale = 2.75
    co = bpy.data.objects.new("C", cam); sc.collection.objects.link(co)
    co.location = (0, -6, 0.4); co.rotation_euler = (math.radians(90), 0, 0); sc.camera = co
    for name, loc, en, rot in [("Key", (2, -3, 4), 3.2, (math.radians(40), math.radians(20), math.radians(30))), ("Rim", (-3, 3, 3), 2.0, (math.radians(-50), math.radians(-30), 0))]:
        l = bpy.data.lights.new(name, 'SUN'); l.energy = en
        o = bpy.data.objects.new(name, l); o.rotation_euler = rot; sc.collection.objects.link(o)
    return sc

def mat(name, col, rough=0.45, emit=0.0, alpha=1.0, trans=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Roughness"].default_value = rough
    if emit > 0:
        b.inputs["Emission Color"].default_value = (*col, 1)
        b.inputs["Emission Strength"].default_value = emit
    if trans > 0:
        b.inputs["Transmission Weight"].default_value = trans
    return m

def put(o, m):
    o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    return o

def sph(loc, sc, m, seg=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, location=loc)
    o = bpy.context.object; o.scale = sc
    return put(o, m)

def cone(loc, rot, r, h, m):
    bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=r, radius2=0.02, depth=h, location=loc, rotation=rot)
    return put(bpy.context.object, m)

def cyl(a, b, r, m):
    a = Vector(a); b = Vector(b); d = b - a
    bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=r, depth=d.length, location=(a + b) / 2)
    o = bpy.context.object
    o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = d.to_track_quat('Z', 'Y')
    bpy.ops.object.modifier_add(type='BEVEL'); o.modifiers[-1].width = r * 0.4; o.modifiers[-1].segments = 3
    return put(o, m)

def face(c, s, m_eye, m_blush):
    for dx in (-0.16, 0.16):
        sph((c[0] + dx * s, c[1] - 0.5 * s, c[2] + 0.05 * s), (0.055 * s, 0.03 * s, 0.075 * s), m_eye, 16)
        sph((c[0] + dx * 1.75 * s, c[1] - 0.47 * s, c[2] - 0.1 * s), (0.08 * s, 0.02 * s, 0.045 * s), m_blush, 16)

def tube(pts, r, m):
    cu = bpy.data.curves.new("T", 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = r; cu.bevel_resolution = 4; cu.use_fill_caps = True
    sp = cu.splines.new('POLY'); sp.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        sp.points[i].co = (*p, 1)
    o = bpy.data.objects.new("T", cu); bpy.context.scene.collection.objects.link(o)
    cu.materials.append(m)
    return o

def render(name):
    sc = bpy.context.scene
    sc.render.filepath = os.path.join(OUT, "weather_%s.png" % name)
    bpy.ops.render.render(write_still=True)

EYE = None
def sun():
    reset(); eye = mat("eye", (0.08, 0.05, 0.03), 0.3); bl = mat("bl", (1.0, 0.45, 0.4), 0.6)
    y = mat("y", (1.0, 0.72, 0.12), 0.4, 0.35); o = mat("o", (1.0, 0.5, 0.1), 0.4, 0.3)
    sph((0, 0, 0.4), (0.62, 0.5, 0.62), y)
    for k in range(10):
        a = k * math.tau / 10
        cone((math.cos(a) * 0.9, 0.05, 0.4 + math.sin(a) * 0.9), (0, math.pi / 2 - a, 0), 0.13, 0.32, o)
    face((0, 0, 0.4), 1.0, eye, bl)
    render("sun")

def wind():
    reset(); w = mat("w", (0.75, 0.9, 1.0), 0.35, 0.15); w2 = mat("w2", (0.55, 0.78, 0.98), 0.35, 0.1); lf = mat("lf", (0.35, 0.75, 0.3), 0.5)
    for i, (z, L, m) in enumerate([(0.95, 1.7, w), (0.4, 2.0, w2), (-0.15, 1.5, w)]):
        pts = []
        for k in range(40):
            x = -1.0 + L * k / 39
            pts.append((x, 0, z + 0.08 * math.sin(k * 0.3)))
        cx, cz, r0 = pts[-1][0], z + 0.18, 0.18
        for k in range(30):
            a = -math.pi / 2 + k * math.tau * 0.85 / 30
            rr = r0 * (1 - k / 45)
            pts.append((cx + math.cos(a) * rr, 0, cz + math.sin(a) * rr))
        tube(pts, 0.07, m)
    o = sph((0.85, -0.1, 0.05), (0.22, 0.05, 0.11), lf); o.rotation_euler = (0, math.radians(-30), 0)
    render("wind")

def storm():
    reset(); eye = mat("eye", (0.08, 0.05, 0.03), 0.3); bl = mat("bl", (0.95, 0.55, 0.6), 0.6)
    c = mat("c", (0.55, 0.6, 0.78), 0.6); bolt = mat("b", (1.0, 0.7, 0.05), 0.3, 0.6); rain = mat("r", (0.45, 0.7, 1.0), 0.1, 0.2)
    for p, s in [((-0.55, 0, 0.75), 0.42), ((0.0, 0, 0.95), 0.55), ((0.55, 0, 0.75), 0.42), ((-0.25, 0, 0.55), 0.4), ((0.3, 0, 0.55), 0.4)]:
        sph(p, (s, s * 0.8, s * 0.85), c)
    face((0, 0.05, 0.75), 0.9, eye, bl)
    pts = [(0.15, 0.25), (-0.2, -0.2), (0.05, -0.2), (-0.15, -0.7), (0.3, -0.1), (0.05, -0.1), (0.3, 0.25)]
    me = bpy.data.meshes.new("bolt"); me.from_pydata([(x, -0.45, z) for x, z in pts] + [(x, -0.25, z) for x, z in pts], [], [list(range(7)), list(range(13, 6, -1))] + [[i, (i + 1) % 7, (i + 1) % 7 + 7, i + 7] for i in range(7)])
    o = bpy.data.objects.new("bolt", me); bpy.context.scene.collection.objects.link(o); me.materials.append(bolt)
    for x, z in [(-0.6, -0.15), (-0.45, -0.6), (0.6, -0.3), (0.45, -0.75)]:
        sph((x, -0.2, z), (0.06, 0.06, 0.12), rain, 16)
    render("storm")

def cold():
    reset(); ice = mat("i", (0.7, 0.9, 1.0), 0.15, 0.25); ice2 = mat("i2", (0.9, 0.97, 1.0), 0.2, 0.3)
    c = (0, 0, 0.4)
    sph(c, (0.2, 0.2, 0.2), ice2)
    for k in range(6):
        a = k * math.tau / 6 + math.pi / 2
        d = (math.cos(a), 0, math.sin(a))
        tip = (c[0] + d[0] * 1.05, 0, c[2] + d[2] * 1.05)
        cyl(c, tip, 0.075, ice)
        for f in (0.55, 0.8):
            base = (c[0] + d[0] * f, 0, c[2] + d[2] * f)
            for s in (-1, 1):
                b = a + s * math.radians(45)
                L = 0.32 if f < 0.7 else 0.22
                cyl(base, (base[0] + math.cos(b) * L, 0, base[2] + math.sin(b) * L), 0.05, ice)
        sph(tip, (0.09, 0.09, 0.09), ice2, 16)
    render("cold")

def pollen():
    reset(); eye = mat("eye", (0.08, 0.05, 0.03), 0.3); bl = mat("bl", (1.0, 0.45, 0.4), 0.6)
    pk = mat("p", (1.0, 0.6, 0.72), 0.5); y = mat("y", (1.0, 0.8, 0.2), 0.6, 0.15); st = mat("s", (0.35, 0.7, 0.3), 0.5); pl = mat("pl", (1.0, 0.88, 0.3), 0.8, 0.4)
    cyl((0, 0.1, -0.9), (0, 0.1, 0.2), 0.06, st)
    lf = sph((0.25, 0.1, -0.45), (0.25, 0.06, 0.1), st); lf.rotation_euler = (0, math.radians(-30), 0)
    for k in range(8):
        a = k * math.tau / 8
        o = sph((math.cos(a) * 0.42, 0.05, 0.35 + math.sin(a) * 0.42), (0.26, 0.1, 0.16), pk)
        o.rotation_euler = (0, -a, 0)
    sph((0, -0.05, 0.35), (0.3, 0.2, 0.3), y)
    face((0, 0.05, 0.35), 0.6, eye, bl)
    for x, z, s in [(-0.85, 0.95, 0.1), (0.8, 1.0, 0.12), (-0.95, 0.1, 0.08), (0.95, 0.2, 0.09), (0.55, 1.15, 0.07), (-0.55, 1.15, 0.08)]:
        sph((x, -0.2, z), (s, s, s), pl, 16)
    render("pollen")

for f in (sun, wind, storm, cold, pollen):
    f()
