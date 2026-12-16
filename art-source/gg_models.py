
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix, Euler

OUT = "/workspace/garden-guard-3d"
S = 0.025
def v(x, y, d=0.0):
    return Vector((x*S, d*S, (40.0-y)*S))
def fd(R, dx, dy):
    return -math.sqrt(max(R*R-dx*dx-dy*dy, 0.0))

MATS = {}
def mat(name, col, rough=0.5, metal=0.0, emit=0.0, coat=0.0):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*col, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit > 0:
        b.inputs["Emission Color"].default_value = (*col, 1.0)
        b.inputs["Emission Strength"].default_value = emit
    if coat > 0:
        b.inputs["Coat Weight"].default_value = coat
    m.diffuse_color = (*col, 1.0)
    MATS[name] = m
    return m

ROOT = None
def link(o):
    bpy.context.scene.collection.objects.link(o)
    if ROOT is not None:
        o.parent = ROOT
    return o

def mesh_obj(name, bm, m, smooth=True):
    if smooth:
        for f in bm.faces: f.smooth = True
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    return link(o)

def sph(name, pos, scale, m, rot=(0,0,0), seg=(28,16), ico=0, smooth=True):
    bm = bmesh.new()
    if ico:
        bmesh.ops.create_icosphere(bm, subdivisions=ico, radius=1.0)
    else:
        bmesh.ops.create_uvsphere(bm, u_segments=seg[0], v_segments=seg[1], radius=1.0)
    o = mesh_obj(name, bm, m, smooth)
    o.location = pos
    o.scale = scale if isinstance(scale, (tuple, list, Vector)) else (scale,)*3
    o.rotation_euler = rot
    return o

def ell(name, x, y, d, rx, rd, ry, m, rot=0.0, extra=(0,0)):
    return sph(name, v(x, y, d), (rx*S, rd*S, ry*S), m, (extra[0], rot, extra[1]))

def orient(o, pos, direction):
    q = Vector(direction).normalized().to_track_quat('Z', 'Y')
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = q
    o.location = pos

def cone(name, pos, direction, r1, r2, length, m, seg=16, smooth=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r1, radius2=r2, depth=length)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, length/2))
    o = mesh_obj(name, bm, m, smooth)
    orient(o, pos, direction)
    return o

def cyl(name, pos, direction, r, length, m, seg=24, bevel=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r, radius2=r, depth=length)
    o = mesh_obj(name, bm, m, True)
    orient(o, pos, direction)
    if bevel:
        bv = o.modifiers.new("bevel", 'BEVEL'); bv.width = bevel; bv.segments = 2; bv.limit_method = 'ANGLE'
    o.data.shade_auto_smooth() if hasattr(o.data, "shade_auto_smooth") else None
    return o

def box(name, pos, size, m, bevel=0.0, rot=(0,0,0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    o = mesh_obj(name, bm, m, False)
    o.location = pos; o.scale = size; o.rotation_euler = rot
    if bevel:
        bv = o.modifiers.new("bevel", 'BEVEL'); bv.width = bevel; bv.segments = 3
        bv.affect = 'EDGES'
    return o

def tube(name, pts, r_px, m, radii=None, res=4, cyclic=False):
    cu = bpy.data.curves.new(name, 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = S * (1.0 if radii else r_px)
    cu.bevel_resolution = res
    cu.use_fill_caps = True
    cu.resolution_u = 8
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(pts)-1)
    for i, p in enumerate(pts):
        bp = sp.bezier_points[i]
        bp.co = p if isinstance(p, Vector) else v(*p)
        bp.handle_left_type = 'AUTO'; bp.handle_right_type = 'AUTO'
        if radii: bp.radius = radii[i]
    sp.use_cyclic_u = cyclic
    tmp = bpy.data.objects.new(name+"_tmp", cu)
    bpy.context.scene.collection.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp); bpy.data.curves.remove(cu)
    for poly in me.polygons: poly.use_smooth = True
    me.materials.clear(); me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    return link(o)

def star(name, pos, r1, r2, n, depth, m, rot=0.0, euler=(0,0,0)):
    bm = bmesh.new()
    front, back = [], []
    for i in range(n*2):
        r = r1 if i % 2 == 0 else r2
        a = rot + math.pi*i/n + math.pi/2
        x, z = math.cos(a)*r, math.sin(a)*r
        front.append(bm.verts.new((x, -depth/2, z)))
        back.append(bm.verts.new((x, depth/2, z)))
    cf = bm.verts.new((0, -depth/2 - depth*0.35, 0)); cb = bm.verts.new((0, depth/2 + depth*0.35, 0))
    N = n*2
    for i in range(N):
        j = (i+1) % N
        bm.faces.new((cf, front[j], front[i]))
        bm.faces.new((cb, back[i], back[j]))
        bm.faces.new((front[i], front[j], back[j], back[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = mesh_obj(name, bm, m, False)
    o.location = pos; o.rotation_euler = euler
    return o

WHITE = None; DARK = None
def eyes(tag, c, R, fwd, side, g, u, r, look=None, angry=False, white=None, iris=None):
    fwd = Vector(fwd).normalized(); side = Vector(side).normalized()
    up = Vector((0, 0, 1))
    look = (Vector(look).normalized() if look else fwd)
    wm = white or mat("eye_white", (0.97, 0.97, 0.95), 0.3)
    im = iris or mat("eye_dark", (0.06, 0.05, 0.06), 0.2)
    hm = mat("eye_shine", (1, 1, 1), 0.1, emit=0.5)
    bm_ = mat("brow", (0.15, 0.08, 0.05), 0.6)
    for s in (-1, 1):
        e = c + fwd*math.sqrt(max(R*R - g*g - u*u, 0)) + side*g*s + up*u - fwd*r*0.3
        sph(tag+"_eye", e, r, wm, seg=(20, 12))
        pp = e + (fwd*0.62 + look*0.28).normalized()*r*0.72
        sph(tag+"_pupil", pp, r*0.5, im, seg=(16, 10))
        sph(tag+"_shine", pp + fwd*r*0.42 + up*r*0.2 - side*r*0.15, r*0.16, hm, seg=(10, 6))
        if angry:
            b = box(tag+"_brow", e + up*r*1.15 + fwd*r*0.55, (r*2.3, r*0.4, r*0.4), bm_, bevel=r*0.1)
            basis = Matrix((side, fwd, up)).transposed()
            tilt = Matrix.Rotation(-0.45*s, 3, fwd)
            # inner end (towards centre) lower
            b.rotation_euler = (tilt @ basis).to_euler()

def fib_dirs(n):
    out = []
    ga = math.pi*(3 - math.sqrt(5))
    for i in range(n):
        z = 1 - 2*(i+0.5)/n
        r = math.sqrt(1 - z*z)
        out.append(Vector((math.cos(ga*i)*r, math.sin(ga*i)*r, z)))
    return out

FRONT = Vector((0, -1, 0)); LEFT = Vector((-1, 0, 0)); XAX = Vector((1, 0, 0)); YAX = Vector((0, 1, 0))

# ---------------- plants (front = -Y) ----------------
def b_dew():
    stem = mat("dew_stem", (0.25, 0.6, 0.3), 0.6); leaf = mat("dew_leaf", (0.35, 0.72, 0.35), 0.55)
    pet = mat("dew_petal", (0.55, 0.55, 0.95), 0.5); pet2 = mat("dew_petal_in", (0.75, 0.75, 1.0), 0.5)
    drop = mat("dew_drop", (0.55, 0.85, 1.0), 0.08, coat=1.0); dk = mat("dew_face", (0.1, 0.15, 0.3), 0.3)
    tube("stem", [(0, 40, 0), (1.5, 22, 0), (0, 4, 0)], 2.6, stem)
    ell("leaf_l", -12, 28, 0, 13, 2.5, 5, leaf, -0.5, (0.3, 0)); ell("leaf_r", 12, 24, 0, 13, 2.5, 5, leaf, 0.5, (-0.3, 0))
    hx, hy = 0, -6
    for i in range(7):
        a = 2*math.pi*i/7
        ell("petal", hx + math.cos(a)*16, hy + math.sin(a)*16, 1.5, 12, 4, 7, pet, a)
        ell("petal_in", hx + math.cos(a)*14, hy + math.sin(a)*14, -1.5, 7, 3, 4, pet2, a)
    sph("dewdrop", v(hx, hy, -3), (13*S, 11*S, 13*S), drop)
    sph("drop_shine", v(-4, -11, -3 + fd(13, -4, -5)*0.85 - 0.3), (4*S, 1.5*S, 4*S), mat("shine_soft", (1, 1, 1), 0.1, emit=0.3))
    for ex in (-4, 4):
        sph("eye", v(ex, -5, -3 + fd(13, ex, 1)*0.85), (2.2*S, 1.3*S, 2.7*S), dk)
    pts = []
    for i in range(9):
        a = 0.3 + (math.pi - 0.6)*i/8
        x, y = math.cos(a)*4, -3 + math.sin(a)*4
        pts.append((x, y, -3 + fd(13, x, y - hy)*0.85 - 0.2))
    tube("smile", pts, 0.8, dk)

def b_burr():
    vine = mat("burr_vine", (0.3, 0.55, 0.2), 0.6); leaf = mat("burr_leaf", (0.4, 0.68, 0.25), 0.55)
    pod = mat("burr_pod", (0.68, 0.35, 0.75), 0.4); spk = mat("burr_spike", (0.45, 0.2, 0.5), 0.45)
    hi = mat("burr_hi", (0.82, 0.55, 0.88), 0.4); mo = mat("burr_mouth", (0.3, 0.1, 0.3), 0.5); mi = mat("burr_mouth_in", (0.12, 0.04, 0.12), 0.6)
    pts = []
    for i in range(12):
        k = i/11
        pts.append((math.sin(k*7)*7*(1-k), 40 - k*38, math.cos(k*5)*3*(1-k)))
    tube("vine", pts, 3.0, vine)
    ell("leaf_l", -14, 34, 0, 14, 2.5, 5, leaf, -0.3, (0.4, 0)); ell("leaf_r", 14, 34, 0, 14, 2.5, 5, leaf, 0.3, (-0.4, 0))
    tube("curl", [(-9 + math.cos(a)*7, 16 + math.sin(a)*7, 0) for a in [i*0.3 for i in range(16)]], 1.4, vine)
    hx, hy, R = 0, -10, 18
    c = v(hx, hy, 0)
    sph("pod", c, R*S, pod)
    mdir = Vector((0.85, -0.5, -0.1)).normalized()
    for dvec in fib_dirs(30):
        if dvec.dot(FRONT) > 0.45 or dvec.dot(mdir) > 0.7: continue
        cone("spike", c + dvec*(R-2)*S, dvec, 4*S, 0.3*S, 11*S, spk, seg=10, smooth=False)
    sph("pod_hi", v(-6, -18, fd(R, -6, -8)*0.95), (6*S, 2.5*S, 5*S), hi, rot=(0.5, 0, 0))
    cyl("snout", c + mdir*(R+1)*S, mdir, 7*S, 9*S, mo)
    cyl("snout_hole", c + mdir*(R+5.6)*S, mdir, 4.2*S, 1*S, mi)
    eyes("burr", c, R*S, FRONT, XAX, 6*S, 3*S, 4.2*S, look=(0.6, -1, 0))

def b_shell():
    rock = mat("shell_rock", (0.62, 0.6, 0.5), 0.85); dark = mat("shell_plate", (0.5, 0.48, 0.4), 0.9)
    lite = mat("shell_light", (0.8, 0.78, 0.68), 0.8); grn = mat("shell_sprout", (0.35, 0.55, 0.25), 0.6); lf = mat("shell_leaf", (0.4, 0.65, 0.3), 0.55)
    ln = mat("shell_line", (0.2, 0.18, 0.15), 0.7)
    hx, hy = 0, 8
    c = v(hx, hy, 0)
    o = sph("melon", c, (34*S, 30*S, 32*S), rock, ico=3)
    import random; random.seed(3)
    for vert in o.data.vertices:
        vert.co *= 1.0 + random.uniform(-0.025, 0.025)
    for i, dvec in enumerate(fib_dirs(26)):
        if dvec.z < -0.35: continue
        if dvec.dot(FRONT) > 0.55 and dvec.z < 0.55: continue
        p = c + Vector((dvec.x*34*S, dvec.y*30*S, dvec.z*32*S))
        r = random.uniform(6, 9)*S
        pl = sph("plate", p, (r, r, r*0.45), lite if i == 3 else dark, ico=1, smooth=False)
        orient(pl, p, dvec); pl.scale = (r, r, r*0.45)
    tube("sprout", [(0, -22, 0), (0.5, -27, 0), (0, -31, 0)], 2.0, grn)
    ell("leaf", 7, -31, 0, 8, 1.8, 4, lf, 0.3, (0, 0.3))
    eyes("shell", c + Vector((4*S, 0, 0)), 30*S, FRONT, XAX, 9*S, 1*S, 5.5*S, look=(0.5, -1, 0))
    tube("mouth", [(x, 20 + 0.6*math.sin((x+2)/12*math.pi), fd(30, x, 12)*0.97 - 0.4) for x in (-2, 1, 4, 7, 10)], 1.0, ln)

def b_frost():
    st = mat("frost_stem", (0.2, 0.6, 0.6), 0.6); lf = mat("frost_leaf", (0.4, 0.85, 0.85), 0.5)
    ice = mat("frost_ice", (0.6, 0.9, 1.0), 0.08, emit=0.35, coat=1.0); ice2 = mat("frost_ice_core", (0.9, 1.0, 1.0), 0.08, emit=0.5)
    for j in range(6):
        th = math.radians(30 + 60*j)
        sa = 1.0 if j % 2 == 0 else 0.55
        L = 26 if j % 2 == 0 else 20
        pts = []
        for i in range(9):
            k = i/8
            rho = k*L; h = k*40 - k*k*16*sa
            pts.append((rho*math.cos(th), 40 - h, rho*math.sin(th)))
        tube("frond", pts, 1.6, st)
        perp = Vector((-math.sin(th), math.cos(th), 0))
        for i in range(2, 9, 2):
            p = v(*pts[i])
            for sgn in (-1, 1):
                sph("leaflet", p + perp*sgn*5*S, (6*S, 3*S, 1.3*S), lf, rot=(0.25*sgn, 0, th + math.pi/2))
    tube("stem", [(0, 40, 0), (0, 18, 0), (0, -4, 0)], 2.6, st)
    hx, hy = 0, -14
    star("crystal", v(hx, hy, 0), 23*S, 10*S, 6, 9*S, ice)
    star("crystal_core", v(hx, hy, -2), 13*S, 6.5*S, 6, 11*S, ice2, rot=math.pi/6)
    eyes("frost", v(hx, hy + 1, -7.5), 0, FRONT, XAX, 5*S, 0, 3.6*S, look=(0.6, -1, 0))

def b_chili():
    red = mat("chili_red", (0.9, 0.15, 0.1), 0.25, coat=0.6); grn = mat("chili_green", (0.2, 0.6, 0.2), 0.5)
    stem = mat("chili_stem", (0.2, 0.55, 0.2), 0.6); dk = mat("chili_muzzle", (0.25, 0.05, 0.05), 0.6)
    pts, radii = [], []
    for i in range(13):
        k = i/12
        w = math.sin(k*math.pi)*16*(1 - 0.4*k)
        y = 22 + k*8 - w*0.1 - (k**3)*9
        pts.append((-26 + 52*k, y, 0)); radii.append(max(w*0.9, 5.0 if k > 0.8 else 3.0))
    tube("pepper", pts, 1, red, radii=radii, res=6)
    star("calyx", v(-27, 20, 0), 10*S, 4.5*S, 5, 4*S, grn, euler=(0, 0, math.pi/2))
    tube("stem", [(-29, 18, 0), (-33, 11, 0), (-37, 5, 0)], 2.0, stem)
    p1, p0 = v(*pts[-1]), v(*pts[-2]); tdir = (p1 - p0).normalized()
    cyl("muzzle_ring", p1 + tdir*1*S, tdir, 6*S, 3*S, red)
    cyl("muzzle", p1 + tdir*2.2*S, tdir, 3.8*S, 1*S, dk)
    sph("chili_shine", v(-8, 15, -8.5), (9*S, 1.5*S, 2.5*S), mat("chili_hi", (1, 0.6, 0.5), 0.2), rot=(0.4, -0.1, 0))
    eyes("chili", v(-2, 24.5, 0), 11.5*S, FRONT, XAX, 6*S, 4*S, 4*S, look=(0.6, -1, 0), angry=True)

def b_puff():
    st = mat("puff_stem", (0.4, 0.6, 0.25), 0.6); arm = mat("puff_arm", (0.35, 0.65, 0.25), 0.6)
    lf = mat("puff_leaf", (0.45, 0.75, 0.3), 0.55); wh = mat("puff_white", (1, 1, 0.97), 0.9); fl = mat("puff_fluff", (0.95, 0.95, 0.9), 0.95)
    face = mat("puff_face", (0.95, 0.85, 0.4), 0.6); brn = mat("puff_mouth", (0.4, 0.25, 0.1), 0.6)
    tube("stem", [(0, 40, 0), (-1, 20, 0), (0, 0, 0)], 2.6, st)
    tube("arm", [(2, 18, 0), (12, 9, -2), (23.5, 3.3, -4)], 2.0, arm)
    ell("cup", 23.5, 3.3, -4, 9, 5, 3.5, lf, -0.6)
    tip = v(23.5, -3, -4)
    sph("seedball", tip, 6*S, wh)
    for dvec in fib_dirs(10):
        sph("seedfluff", tip + dvec*5*S, 3*S, fl, seg=(12, 8))
    ell("leaf", -12, 34, 0, 13, 2.5, 4, lf, -0.3, (0.4, 0))
    c = v(0, -12, 0)
    sph("head", c, 17*S, wh)
    for dvec in fib_dirs(46):
        if dvec.dot(FRONT) > 0.62: continue
        sph("fluff", c + dvec*17*S, 7.5*S, fl, seg=(14, 9))
    sph("face", v(0, -12, -14.5), (11.5*S, 5*S, 11.5*S), face)
    eyes("puff", v(0, -13, -19.2), 0, FRONT, XAX, 5*S, 0, 3.5*S, look=(0.7, -1, 0.3))
    tube("smile", [(math.cos(a)*3.5, -9 + math.sin(a)*3.5, -19.6) for a in [0.3 + (math.pi-0.6)*i/6 for i in range(7)]], 0.75, brn)

# ---------------- pests (face -X) ----------------
def legs(tag, xs, m, r, y0, spread, foot_dx=-4, knee_y=None):
    for i, lx in enumerate(xs):
        for sgn in (-1, 1):
            ky = knee_y if knee_y is not None else y0 - 6
            tube(tag, [(lx, y0, sgn*spread*0.45), (lx + (i-1)*2, ky, sgn*spread), (lx + foot_dx + (i-1)*3, 40, sgn*spread*1.25)], r, m)

def b_snail():
    body = mat("snail_body", (0.85, 0.75, 0.5), 0.5); body2 = mat("snail_stalk", (0.76, 0.66, 0.43), 0.5)
    sh = mat("snail_shell", (0.9, 0.55, 0.2), 0.3, coat=0.5); sp = mat("snail_spiral", (0.55, 0.28, 0.1), 0.5)
    rim = mat("snail_rim", (0.75, 0.4, 0.15), 0.4); mo = mat("snail_mouth", (0.3, 0.2, 0.1), 0.6)
    ell("foot", -4, 31, 0, 36, 13, 8.5, body)
    ell("neck", -28, 22, 0, 11, 9.5, 12, body, 0.25)
    hc = v(-30, 20, 0)
    for sgn in (-1, 1):
        base = (-32, 13, sgn*4); top = (-38, -7, sgn*8)
        tube("stalk", [base, (-34, 3, sgn*6), top], 1.6, body2)
        t = v(*top)
        sph("eyeball", t, 5*S, mat("eye_white", (0.97, 0.97, 0.95), 0.3), seg=(20, 12))
        lk = Vector((-0.8, -0.55, 0)).normalized()
        sph("pupil", t + lk*3.4*S, 2.6*S, mat("eye_dark", (0.06, 0.05, 0.06), 0.2), seg=(16, 10))
        sph("shine", t + lk*5.2*S + Vector((0, 0, 1.2*S)), 0.8*S, mat("eye_shine", (1, 1, 1), 0.1, emit=0.5), seg=(10, 6))
    tube("smile", [(-39.2 + abs(math.cos(a))*1.2, 25 + math.sin(a)*3, math.cos(a)*4.5) for a in [0.2 + (math.pi-0.4)*i/6 for i in range(7)]], 0.8, mo)
    sc = v(6, 6, 0)
    sph("shell", sc, (24*S, 18*S, 24*S), sh)
    cyl("shell_rim", v(6, 6, 0), YAX, 23*S, 30*S, rim)
    for sgn in (-1, 1):
        pts = []
        for i in range(52):
            a = i*0.3
            r = 2 + a*1.25
            if r > 21.5: break
            pts.append((6 + math.cos(a)*r, 6 + math.sin(a)*r, sgn*(math.sqrt(max(24*24 - r*r, 0))*0.75 + 0.5)))
        tube("spiral", pts, 1.6, sp)
    sph("shell_hi", v(-2, -6, -13), (4*S, 1.5*S, 3*S), mat("snail_hi", (1, 0.85, 0.6), 0.2))

def b_ant():
    red = mat("ant_red", (0.8, 0.2, 0.15), 0.3, coat=0.4); dred = mat("ant_leg", (0.5, 0.12, 0.08), 0.5)
    ell("abdomen", 18, 14, 0, 15, 11.5, 12, red, -0.2)
    ell("petiole", 9, 16, 0, 4, 3.5, 3.5, red)
    ell("thorax", 0, 16, 0, 9, 6.5, 7, red)
    hc = v(-16, 10, 0)
    sph("head", hc, 11*S, red)
    sph("abd_hi", v(15, 4, -6), (6*S, 2.5*S, 3*S), mat("ant_hi", (1, 0.6, 0.5), 0.2), rot=(0.6, 0, 0))
    legs("leg", [-8, 0, 8], dred, 1.4, 19, 13)
    for sgn in (-1, 1):
        tube("antenna", [(-20, 1, sgn*4), (-23, -8, sgn*8), (-32, -14, sgn*11)], 0.9, dred)
        sph("antenna_tip", v(-32, -14, sgn*11), 1.8*S, dred)
        cone("mandible", v(-25, 17, sgn*3), Vector((-1, -sgn*0.4, -0.5)), 2*S, 0.4*S, 5*S, dred, seg=8)
    eyes("ant", hc, 11*S, LEFT, YAX, 5*S, 2*S, 3.6*S, look=(-1, -0.3, 0))

def b_beetle():
    sh = mat("beetle_shell", (0.15, 0.4, 0.45), 0.18, metal=0.25, coat=1.0); under = mat("beetle_under", (0.1, 0.25, 0.28), 0.5)
    hd = mat("beetle_head", (0.1, 0.2, 0.22), 0.35); horn = mat("beetle_horn", (0.08, 0.15, 0.16), 0.3)
    leg = mat("beetle_leg", (0.1, 0.15, 0.15), 0.5); seam = mat("beetle_seam", (0.07, 0.2, 0.22), 0.4)
    legs("leg", [-12, 2, 16], leg, 1.8, 28, 20, knee_y=24)
    ell("under", 4, 28, 0, 27, 19, 8, under)
    ell("shell", 4, 15, 0, 30, 24, 22, sh)
    pts = []
    for i in range(12):
        t = -0.45 + 1.4*i/11
        t = min(t, 0.96)
        pts.append((4 + t*30, 15 - math.sqrt(max(1 - t*t, 0))*22 - 0.4, 0))
    tube("seam", pts, 0.9, seam)
    hl = mat("beetle_hi", (0.6, 0.9, 0.9), 0.15)
    sph("shell_hi", v(-6, 0, -15), (8*S, 2*S, 4.5*S), hl, rot=(0.5, 0.4, 0))
    sph("shell_hi2", v(14, -2, -14), (5*S, 2*S, 3*S), hl, rot=(0.5, -0.3, 0))
    hc = v(-28, 21, 0)
    sph("head", hc, 11*S, hd)
    cone("horn", v(-34, 14, 0), Vector((-10*S, 0, 14*S)), 4*S, 0.5*S, 16*S, horn, seg=14)
    eyes("beetle", hc, 11*S, LEFT, YAX, 4.5*S, 0, 3.2*S, angry=True)

def b_hopper():
    g = mat("hopper_body", (0.45, 0.75, 0.25), 0.45); w = mat("hopper_wing", (0.6, 0.85, 0.4), 0.4)
    gl = mat("hopper_head", (0.55, 0.82, 0.35), 0.45); gd = mat("hopper_leg", (0.34, 0.56, 0.19), 0.5)
    ey = mat("hopper_eye", (0.95, 0.85, 0.3), 0.3)
    ell("body", 4, 16, 0, 30, 10, 10, g)
    for sgn in (-1, 1):
        ell("wing", 10, 9, sgn*4, 24, 3, 6, w, -0.08, (sgn*0.35, 0))
        tube("thigh", [(12, 18, sgn*8), (16, 6, sgn*12), (18, -6, sgn*13)], 1, gd, radii=[3.6, 3.2, 2.4])
        tube("shin", [(18, -6, sgn*13), (24, 16, sgn*14), (28, 39, sgn*15)], 1.8, gd)
        tube("leg_f", [(-10, 22, sgn*5), (-14, 30, sgn*11), (-17, 40, sgn*13)], 1.2, gd)
        tube("leg_m", [(-2, 22, sgn*5), (0, 30, sgn*11), (2, 40, sgn*13)], 1.2, gd)
        tube("antenna", [(-31, 2, sgn*3), (-38, -12, sgn*7), (-40, -28, sgn*9)], 0.9, gd)
    hc = v(-28, 10, 0)
    ell("head", -28, 10, 0, 12, 10, 10, gl)
    eyes("hopper", hc, 10*S, LEFT, YAX, 6*S, 2*S, 5*S, white=ey, look=(-1, -0.3, 0))
    tube("mouth", [(-39.5, 16, -3), (-40, 17, 0), (-39.5, 16, 3)], 0.8, mat("hopper_mouth", (0.15, 0.25, 0.05), 0.6))

def b_weevil():
    metal = mat("weevil_bronze", (0.7, 0.5, 0.3), 0.35, metal=0.65); band = mat("weevil_band", (0.49, 0.35, 0.21), 0.4, metal=0.6)
    hm = mat("weevil_head", (0.56, 0.4, 0.24), 0.35, metal=0.6); riv = mat("weevil_rivet", (0.9, 0.8, 0.6), 0.25, metal=0.8)
    leg = mat("weevil_leg", (0.25, 0.2, 0.15), 0.5); vis = mat("weevil_visor", (0.2, 0.2, 0.25), 0.3, metal=0.4)
    eye = mat("weevil_eye", (1, 0.3, 0.2), 0.3, emit=3.0)
    legs("leg", [-10, 4, 18], leg, 2.0, 28, 20, knee_y=24)
    c = v(8, 9, 0)
    sph("body", c, (30*S, 24*S, 24*S), metal)
    for bx in (-12, 2, 16):
        f = math.sqrt(max(1 - ((bx - 8)/30)**2, 0))
        R = 24*f + 0.6
        pts = [Vector((bx*S, math.cos(a)*R*S, (40 - 9)*S + math.sin(a)*R*S)) for a in [2*math.pi*i/24 for i in range(24)]]
        tube("band", pts, 1.3, band, cyclic=True)
    for dvec in fib_dirs(30):
        if dvec.z < -0.2: continue
        p = c + Vector((dvec.x*30*S, dvec.y*24*S, dvec.z*24*S))
        if abs(p.x/S - (-12)) < 3 or abs(p.x/S - 2) < 3 or abs(p.x/S - 16) < 3: continue
        sph("rivet", p, 2.3*S, riv, seg=(12, 8))
    hc = v(-26, 13, 0)
    sph("head", hc, 12*S, hm)
    tube("snout", [(-34, 15, 0), (-44, 20, 0), (-52, 26, 0)], 1, hm, radii=[4, 3, 2.6])
    sph("snout_tip", v(-52, 26, 0), 4*S, band)
    vb = box("visor", v(-31, 6, 0), (10*S, 22*S, 6*S), vis, bevel=1.5*S, rot=(0, 0.35, 0))
    for sgn in (-1, 1):
        sph("eye_glow", v(-36.5, 8, sgn*5), 2.4*S, eye, seg=(12, 8))

def b_king():
    gold = mat("king_gold", (0.85, 0.7, 0.25), 0.3, metal=0.55); gd = mat("king_leg", (0.6, 0.48, 0.15), 0.35, metal=0.5)
    gl = mat("king_head", (0.93, 0.8, 0.4), 0.3, metal=0.4); cape = mat("king_cape", (0.7, 0.1, 0.15), 0.65)
    crown = mat("king_crown", (1.0, 0.85, 0.1), 0.2, metal=0.9); gem = mat("king_gem", (0.9, 0.1, 0.3), 0.1, emit=0.6)
    ell("body", 6, 14, 0, 30, 14, 13, gold)
    for sgn in (-1, 1):
        tube("thigh", [(14, 18, sgn*9), (18, 4, sgn*13), (20, -8, sgn*15)], 1, gd, radii=[4.2, 3.6, 2.8])
        tube("shin", [(20, -8, sgn*15), (26, 14, sgn*16), (30, 39, sgn*17)], 2.2, gd)
        tube("leg_f", [(-12, 22, sgn*5), (-16, 30, sgn*11), (-19, 40, sgn*13)], 1.6, gd)
        tube("leg_m", [(-2, 22, sgn*5), (0, 30, sgn*11), (2, 40, sgn*13)], 1.6, gd)
        tube("antenna", [(-30, -6, sgn*4), (-36, -20, sgn*8), (-34, -34, sgn*11)], 1.0, gd)
    # cape: curved sheet draped over the back
    bm = bmesh.new()
    NU, NV = 9, 13
    grid = []
    for iu in range(NU):
        x = -10 + 52*iu/(NU-1)
        rho = 15.5 + (x + 10)/52*8 + math.sin(x*0.25)*0.8
        row = []
        for iv in range(NV):
            ph = math.radians(-105 + 210*iv/(NV-1))
            yy = 12 - math.cos(ph)*rho*0.85 + (iu/(NU-1))**2*6
            row.append(bm.verts.new(v(x, yy, math.sin(ph)*rho)))
        grid.append(row)
    for iu in range(NU-1):
        for iv in range(NV-1):
            bm.faces.new((grid[iu][iv], grid[iu+1][iv], grid[iu+1][iv+1], grid[iu][iv+1]))
    co = mesh_obj("cape", bm, cape, True)
    so = co.modifiers.new("solidify", 'SOLIDIFY'); so.thickness = 1.2*S
    sd = co.modifiers.new("subsurf", 'SUBSURF'); sd.levels = 1; sd.render_levels = 2
    cyl("clasp", v(-10, 2, -13), Vector((0.3, -1, 0.3)), 2.6*S, 1.5*S, crown)
    hc = v(-26, 6, 0)
    ell("head", -26, 6, 0, 14, 12, 13, gl)
    cc = v(-25, -6.5, 0)
    cyl("crown_band", cc, Vector((0, 0, 1)), 9.5*S, 5*S, crown)
    for i in range(6):
        a = 2*math.pi*i/6
        p = cc + Vector((math.cos(a)*8.5*S, math.sin(a)*8.5*S, 2*S))
        cone("crown_spike", p, Vector((math.cos(a)*0.25, math.sin(a)*0.25, 1)), 2.8*S, 0.3*S, 8*S, crown, seg=10)
        sph("crown_ball", p + Vector((math.cos(a)*0.25, math.sin(a)*0.25, 1)).normalized()*8.5*S, 1.3*S, crown, seg=(10, 6))
    sph("gem", cc + Vector((-9.8*S, 0, 0)), (1.2*S, 2.2*S, 2.2*S), gem)
    eyes("king", hc, 13*S, LEFT, YAX, 5*S, 1*S, 4.6*S, angry=True)
    tube("mouth", [(-39.2, 13, -4), (-40, 14.5, 0), (-39.2, 13, 4)], 0.9, mat("king_mouth", (0.3, 0.15, 0.05), 0.6))

def b_cart():
    yel = mat("cart_yellow", (0.95, 0.75, 0.2), 0.4); yl = mat("cart_top", (1.0, 0.88, 0.45), 0.4)
    tank = mat("cart_tank", (0.35, 0.65, 0.95), 0.08, coat=1.0); grey = mat("cart_nozzle", (0.5, 0.5, 0.55), 0.3, metal=0.8)
    grey2 = mat("cart_nozzle_tip", (0.4, 0.4, 0.45), 0.3, metal=0.8); pan = mat("cart_panel", (0.2, 0.25, 0.3), 0.4)
    led = mat("cart_led", (0.6, 1.0, 0.6), 0.2, emit=3.0); tyre = mat("cart_tyre", (0.2, 0.2, 0.22), 0.85); hub = mat("cart_hub", (0.7, 0.7, 0.7), 0.3, metal=0.7)
    box("body", v(-4, 18, 0), (44*S, 28*S, 22*S), yel, bevel=2.5*S)
    box("top", v(-4, 8, 0), (46*S, 30*S, 5*S), yl, bevel=1.5*S)
    sph("tank", v(-6, -4, 0), 14*S, tank)
    sph("tank_hi", v(-10, -10, -10), (4*S, 1.5*S, 4*S), mat("shine_soft", (1, 1, 1), 0.1, emit=0.3))
    tube("nozzle", [(6, -2, 0), (16, -8, 0), (26, -12, 0)], 2.6, grey)
    sph("nozzle_tip", v(27, -12.5, 0), 4*S, grey2)
    for sgn in (-1, 1):
        box("panel", v(-14, 18, sgn*14.3), (12*S, 1*S, 8*S), pan, bevel=0.6*S)
        sph("led", v(-17, 18, sgn*15), 2*S, led, seg=(12, 8))
        sph("led", v(-11, 18, sgn*15), 2*S, led, seg=(12, 8))
        for wx in (-17, 9):
            cyl("wheel", v(wx, 32, sgn*15.5), YAX, 8*S, 5*S, tyre, bevel=1.2*S)
            cyl("hub", v(wx, 32, sgn*18.3), YAX, 3.2*S, 1.2*S, hub)

CHARS = {
    "dew": ("晨露花", b_dew, "plant"), "burr": ("刺球藤", b_burr, "plant"), "shell": ("石壳瓜", b_shell, "plant"),
    "frost": ("冰霜蕨", b_frost, "plant"), "chili": ("辣椒炮", b_chili, "plant"), "puff": ("蒲公英炮手", b_puff, "plant"),
    "snail": ("慢吞蜗牛", b_snail, "pest"), "ant": ("疾行蚂蚁", b_ant, "pest"), "beetle": ("硬壳甲虫", b_beetle, "pest"),
    "hopper": ("跳跳蝗虫", b_hopper, "pest"), "weevil": ("铁甲象鼻虫", b_weevil, "pest"), "king": ("蝗虫大王", b_king, "boss"),
    "cart": ("喷水小车", b_cart, "extra"),
}


# ======================= 第二批新角色（8 个，原创）=======================
# 每个模型的坐标约定与前面相同：v(x,y,d) 像素单位，植物正面朝 -Y，害虫朝 -X。
def lathe(name, prof, x, d, m, seg=32, smooth=True):
    """旋转成型：prof 为 [(半径px, y_px)]（自上而下），绕竖直轴。"""
    bm = bmesh.new(); rings = []
    for r, y in prof:
        r = max(r, 0.05)
        rings.append([bm.verts.new((math.cos(2*math.pi*i/seg)*r*S, math.sin(2*math.pi*i/seg)*r*S, (40 - y)*S)) for i in range(seg)])
    for k in range(len(rings) - 1):
        for i in range(seg):
            j = (i + 1) % seg
            bm.faces.new((rings[k][i], rings[k][j], rings[k+1][j], rings[k+1][i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = mesh_obj(name, bm, m, smooth)
    o.location = (x*S, d*S, 0)
    return o

def blade(name, p, dirv, L, W, T, m, seg=(16, 10)):
    """沿 dirv 方向伸出的扁椭球（叶、花瓣）。p 为世界坐标的根部，L 长、W 宽、T 厚（世界单位）。"""
    dirv = Vector(dirv).normalized()
    o = sph(name, Vector(p) + dirv*L*0.5, (W*0.5, T*0.5, L*0.5), m, seg=seg)
    o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = dirv.to_track_quat('Z', 'Y')
    return o

def poly_extrude(name, pts, depth, m, x, y, d, scale=1.0):
    """正面朝 -Y 的多边形挤出体。pts 为 (x_px, y_px)。"""
    bm = bmesh.new()
    a = [bm.verts.new((px*S*scale, -depth*S/2, -py*S*scale)) for px, py in pts]
    b = [bm.verts.new((px*S*scale, depth*S/2, -py*S*scale)) for px, py in pts]
    n = len(pts)
    bm.faces.new(a[::-1]); bm.faces.new(b)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = mesh_obj(name, bm, m, False)
    o.location = v(x, y, d)
    return o

def glass(name, col, rough=0.03, tint=0.0):
    m = mat(name, col, rough)
    b = m.node_tree.nodes.get("Principled BSDF")
    try:
        b.inputs["Transmission Weight"].default_value = 1.0
        b.inputs["IOR"].default_value = 1.15
    except Exception: pass
    b.inputs["Alpha"].default_value = 1.0
    return m

def surf_dot(name, c, rx, rd, ry, ox, od, r, m, flat=0.4, lift=0.99):
    """在椭球 (c, rx, rd, ry) 表面（ox, od 为 x/深度方向偏移，取上半球）放一个扁圆斑点。"""
    nx, nd = ox/rx, od/rd
    t = 1 - nx*nx - nd*nd
    if t <= 0: return None
    nz = math.sqrt(t)
    p = Vector((c.x + ox*lift*S*0 + ox*S*lift, c.y + od*S*lift, c.z + ry*S*nz*lift))
    n = Vector((nx/rx, nd/rd, nz/ry)).normalized()
    o = sph(name, p, (r*S, r*S, r*S*flat), m, seg=(14, 8))
    o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = n.to_track_quat('Z', 'Y')
    return o

# ---------------- 藤鞭草 vine ----------------
def b_vine():
    stem = mat("vine_stem", (0.2, 0.55, 0.2), 0.55); leaf = mat("vine_leaf", (0.36, 0.76, 0.26), 0.5); leaf2 = mat("vine_leaf2", (0.52, 0.85, 0.33), 0.5)
    head = mat("vine_head", (0.62, 0.86, 0.4), 0.45); bud = mat("vine_bud", (0.96, 0.45, 0.6), 0.4)
    dk = mat("vine_face", (0.08, 0.16, 0.06), 0.3); tipm = mat("vine_tip", (0.55, 0.28, 0.6), 0.4)
    for i in range(6):
        a = 2*math.pi*i/6 + 0.4
        ell("base_leaf", math.cos(a)*13, 37.5, math.sin(a)*13, 13, 4, 2.5, leaf if i % 2 else leaf2, 0.0, (0, a))
    tube("stem", [(0, 40, 0), (-4, 28, 0), (3, 14, 0), (0, 2, 0)], 3.2, stem)
    c = v(0, -10, 0)
    sph("head", c, 15*S, head)
    for i, (ang, L) in enumerate(((-65, 18), (-30, 22), (0, 24), (30, 22), (65, 18))):
        a = math.radians(ang)
        blade("crown", c + Vector((0, 0, 11*S)), (math.sin(a), 0.1, math.cos(a)), L*S, 8*S, 2.5*S, leaf if i % 2 else leaf2)
    sph("bud", c + Vector((0, -2*S, 18*S)), 4.5*S, bud, seg=(14, 10))
    eyes("vine", c, 15*S, FRONT, XAX, 5*S, 1*S, 3.8*S, look=(0.6, -1, 0))
    tube("smile", [(math.cos(a)*4, -3 + math.sin(a)*3.5, -10 + fd(15, math.cos(a)*4, 7 + math.sin(a)*3.5)*0.0 - 12.6) for a in [0.3 + (math.pi-0.6)*i/6 for i in range(7)]], 0.8, dk)
    # 长长的藤鞭：向前方（右侧）S 形甩出
    wp = [(3, 20, 0), (16, 11, 0), (28, 17, 0), (40, 7, 0), (50, -4, 0), (47, -16, 0)]
    tube("whip", wp, 1, stem, radii=[3.4, 3.0, 2.5, 2.1, 1.7, 1.2], res=6)
    for k in (1, 2, 3, 4):
        p = v(*wp[k])
        for sg in (-1, 1):
            blade("whip_leaf", p, (0.35, sg*0.8, 0.9), 10*S, 5*S, 1.6*S, leaf if k % 2 else leaf2)
    blade("whip_tip", v(*wp[-1]), (-0.5, 0, 1.0), 9*S, 6*S, 2*S, tipm)
    for sg in (-1, 1):
        blade("stem_leaf", v(-2, 24, 0), (sg*1.0, -0.2, 0.5), 15*S, 6*S, 1.8*S, leaf)

# ---------------- 雷铃花 bell ----------------
def b_bell():
    stem = mat("bell_stem", (0.2, 0.55, 0.4), 0.55); leaf = mat("bell_leaf", (0.3, 0.7, 0.5), 0.5)
    yel = mat("bell_yellow", (1.0, 0.82, 0.18), 0.28, coat=0.6); blu = mat("bell_blue", (0.2, 0.45, 0.95), 0.3, coat=0.5)
    bolt_m = mat("bell_bolt", (0.35, 0.65, 1.0), 0.2, emit=1.4); spark = mat("bell_spark", (1.0, 0.95, 0.4), 0.2, emit=2.0)
    inner = mat("bell_inner", (0.35, 0.22, 0.05), 0.7); dk = mat("bell_face", (0.12, 0.1, 0.2), 0.3)
    tube("stem", [(0, 40, 0), (3, 22, 0), (-1, 4, 0), (0, -28, 0)], 2.8, stem)
    for sg in (-1, 1):
        blade("base_leaf", v(0, 36, 0), (sg*1.0, -0.2, 0.55), 20*S, 7*S, 1.8*S, leaf)
    blade("base_leaf", v(0, 36, 0), (0.1, 0.9, 0.7), 18*S, 7*S, 1.8*S, leaf)
    prof = [(2.5, -34), (6, -33), (10.5, -29), (13.5, -22), (15, -14), (16.5, -8), (19.5, -3), (22.5, 1.5)]
    lathe("bell", prof, 0, 0, yel)
    lathe("bell_band", [(13.4, -11), (13.9, -10), (14.7, -7), (14.2, -6), (13.1, -9)] , 0, 0, blu) if False else None
    lathe("bell_rim", [(20.0, -2), (22.8, 1.0), (23.1, 3.0), (22.4, 4.6), (20.6, 3.6)], 0, 0, blu)
    cyl("bell_inner", v(0, 2.0, 0), (0, 0, 1), 21.5*S, 1.5*S, inner)
    # 前面的脸
    c = v(0, -16, 0)
    eyes("bell", c + Vector((0, 0, 0)), 12.5*S, FRONT, XAX, 5*S, 0, 3.7*S, look=(0.6, -1, 0.2))
    tube("smile", [(math.cos(a)*3.4, -8 + math.sin(a)*2.8, -15.5 - 0.0) for a in [0.3 + (math.pi-0.6)*i/6 for i in range(7)]], 0.8, dk)
    # 铃舌：闪电形状
    poly_extrude("bolt_clapper", [(2, 0), (-5, 9), (-1, 9), (-6, 20), (5, 7), (1, 7), (6, 0)], 4, bolt_m, 0, 3, -2)
    # 两侧的闪电贴花
    for sg in (-1, 1):
        o = poly_extrude("bolt_decal", [(1.5, 0), (-3, 6), (-0.5, 6), (-3.5, 13), (3, 4), (0.5, 4), (3.5, 0)], 1.6, bolt_m, sg*13.2, -12, -3, 0.9)
        o.rotation_euler = (0, 0, sg*(-0.9))
    # 火花
    star("spark", v(-24, -24, -4), 7*S, 3*S, 4, 2*S, spark, rot=0.2)
    star("spark", v(26, -8, -6), 5*S, 2.2*S, 4, 2*S, bolt_m, rot=0.6)
    star("spark", v(22, -30, -2), 4*S, 1.8*S, 4, 2*S, spark, rot=0.1)

# ---------------- 泡泡莲 bubble ----------------
def b_bubble():
    pad = mat("bub_pad", (0.2, 0.6, 0.35), 0.5); pad2 = mat("bub_pad_vein", (0.12, 0.45, 0.25), 0.6)
    pk = mat("bub_petal", (0.98, 0.58, 0.74), 0.4); pk2 = mat("bub_petal_in", (1.0, 0.82, 0.9), 0.4)
    core = mat("bub_core", (1.0, 0.88, 0.45), 0.45); dk = mat("bub_face", (0.25, 0.1, 0.15), 0.3)
    gl = glass("bub_glass", (0.78, 0.95, 1.0)); shine = mat("bub_shine", (1, 1, 1), 0.1, emit=1.5)
    cyl("pad", v(0, 37.5, 0), (0, 0, 1), 28*S, 5*S, pad, seg=36)
    for i in range(7):
        a = 2*math.pi*i/7 + 0.2
        ell("pad_vein", math.cos(a)*15, 34.8, math.sin(a)*15, 13, 0.8, 0.5, pad2, 0.0, (0, a))
    # 荷花：花心小球 + 向上的花瓣
    c = v(0, 22, 0)
    base = c + Vector((0, 0, -7*S))
    for ring, (n, tilt, L, W) in enumerate(((8, 0.55, 28, 12), (6, 0.25, 22, 10))):
        for i in range(n):
            a = 2*math.pi*(i + 0.5*ring)/n
            dirv = Vector((math.sin(tilt)*math.cos(a), math.sin(tilt)*math.sin(a), math.cos(tilt)))
            front = -dirv.y
            L2 = L*(0.62 if front > 0.55 else 1.0)
            blade("petal", base + Vector((math.cos(a)*7*S, math.sin(a)*7*S, 0)), dirv, L2*S, W*S, 3*S, pk if ring == 0 else pk2)
    sph("core", c, 11*S, core)
    eyes("bubble", c, 11*S, FRONT, XAX, 4.2*S, 1*S, 3.2*S, look=(0.6, -1, 0))
    tube("smile", [(math.cos(a)*3, 23.5 + math.sin(a)*2.6, -10.2) for a in [0.3 + (math.pi-0.6)*i/6 for i in range(7)]], 0.7, dk)
    for (x, y, d, R) in ((-24, 6, -4, 10), (22, -4, 3, 9), (2, -20, 0, 12), (-10, -8, -12, 5), (28, 14, -8, 5.5), (-28, -18, 6, 6.5), (14, -32, -4, 5)):
        p = v(x, y, d)
        sph("bubble", p, R*S, gl, seg=(24, 14))
        sph("bubble_hi", p + Vector((-R*0.35*S, -R*0.6*S, R*0.45*S)), (R*0.22*S, R*0.08*S, R*0.13*S), shine, rot=(0, 0.6, 0), seg=(10, 6))

# ---------------- 蜂巢树 hive ----------------
def bee(tag, x, y, d, s=1.0):
    ye = mat("bee_y", (1.0, 0.82, 0.1), 0.4); bk = mat("bee_k", (0.12, 0.09, 0.07), 0.5); wh = mat("bee_wing", (0.9, 0.97, 1.0), 0.1, emit=0.3)
    c = v(x, y, d)
    sph(tag+"_body", c, (5.2*S*s, 3.8*S*s, 3.8*S*s), ye)
    for dx in (-1.5, 1.8):
        sph(tag+"_stripe", c + Vector((dx*S*s, 0, 0)), (1.1*S*s, 3.9*S*s, 3.9*S*s), bk, seg=(12, 8))
    sph(tag+"_sting", c + Vector((5.4*S*s, 0, 0)), (1.3*S*s, 1.0*S*s, 1.0*S*s), bk, seg=(8, 6))
    for sg in (-1, 1):
        sph(tag+"_wing", c + Vector((0, sg*2.2*S*s, 3.6*S*s)), (3.2*S*s, 1.6*S*s, 0.5*S*s), wh, rot=(0, 0, 0), seg=(10, 6))
    for sg in (-1, 1):
        sph(tag+"_eye", c + Vector((-4*S*s, sg*1.8*S*s, 0.8*S*s)), 1.1*S*s, bk, seg=(8, 6))

def b_hive():
    bark = mat("hive_bark", (0.52, 0.34, 0.2), 0.8); bark2 = mat("hive_bark_d", (0.38, 0.24, 0.14), 0.85)
    lf = mat("hive_leaf", (0.34, 0.66, 0.26), 0.55); lf2 = mat("hive_leaf2", (0.5, 0.76, 0.3), 0.55)
    g1 = mat("hive_gold", (0.96, 0.72, 0.2), 0.45); g2 = mat("hive_gold2", (0.82, 0.55, 0.12), 0.5); hole = mat("hive_hole", (0.15, 0.08, 0.04), 0.7)
    dk = mat("hive_face", (0.12, 0.07, 0.04), 0.3); rope = mat("hive_rope", (0.7, 0.55, 0.3), 0.8)
    tube("trunk", [(0, 41, 0), (0, 28, 0), (0, 14, 0), (0, 4, 0)], 1, bark, radii=[14, 11.5, 10.5, 9.5], res=8)
    for i in range(5):
        a = 2*math.pi*i/5 + 0.3
        tube("root", [(math.cos(a)*7, 38, math.sin(a)*7), (math.cos(a)*16, 40, math.sin(a)*16)], 2.6, bark2)
    # 树冠
    for (x, y, d, R, m) in ((0, -14, 0, 21, lf), (-17, -4, 2, 14, lf2), (17, -5, 3, 14, lf), (-6, -30, 0, 13, lf2), (9, -28, 2, 12, lf), (-14, -22, -4, 10, lf)):
        sph("canopy", v(x, y, d), R*S, m, seg=(20, 12))
    # 树干上的脸
    c = v(0, 22, 0)
    eyes("hive", c, 11*S, FRONT, XAX, 4.5*S, -1*S, 3.3*S, look=(0.7, -1, 0))
    tube("smile", [(math.cos(a)*3.5, 28 + math.sin(a)*2.8, -10.6) for a in [0.3 + (math.pi-0.6)*i/6 for i in range(7)]], 0.75, dk)
    # 树枝 + 悬挂的蜂巢
    tube("branch", [(8, 10, 0), (17, 5, 0), (24, 4, 0)], 2.6, bark)
    tube("rope", [(24, 4, -1), (24, 8, -1)], 0.9, rope)
    for k, (y, r, m) in enumerate(((11, 6, g1), (16, 10.5, g2), (22, 13.5, g1), (28, 13, g2), (33.5, 9.5, g1))):
        sph("skep", v(24, y, -1), (r*S, r*S, 5.6*S), m, rot=(0, 0, 0), seg=(24, 10))
    sph("hive_entrance", v(24, 27, -1 + fd(13, 0, 0)*0.0 - 12.2), (4.4*S, 2*S, 4.4*S), hole)
    # 蜜蜂
    for (x, y, d, s) in ((38, 8, -10, 1.0), (14, -4, -20, 1.0), (31, 24, -17, 0.95), (-22, 6, -14, 1.0), (4, 0, -22, 0.9)):
        bee("bee", x, y, d, s*1.15)

# ---------------- 分裂毛虫 caterpillar ----------------
def b_caterpillar():
    g1 = mat("cat_g1", (0.48, 0.82, 0.24), 0.45); g2 = mat("cat_g2", (0.3, 0.66, 0.2), 0.5); belly = mat("cat_belly", (0.82, 0.92, 0.45), 0.5)
    head = mat("cat_head", (0.95, 0.62, 0.22), 0.4); dot = mat("cat_dot", (1.0, 0.88, 0.25), 0.4); chk = mat("cat_cheek", (1.0, 0.55, 0.55), 0.5)
    leg = mat("cat_leg", (0.72, 0.4, 0.15), 0.6); dk = mat("cat_mouth", (0.3, 0.12, 0.08), 0.5); crack = mat("cat_crack", (0.95, 1.0, 0.5), 0.3, emit=1.2)
    segs = [(-26, 0.0, 13.5), (-9, 1.0, 14), (7, 1.0, 14.5), (22, 1.0, 13), (35, 1.0, 11)]
    last = None
    for i, (x, one, R) in enumerate(((-6, 1, 14), (9, 1, 14.5), (24, 1, 13), (37, 1, 10.5))):
        lift = math.sin((i + 0.5)/4*math.pi)*7
        c = (x, 40 - R*0.95 - lift*0.5, 0)
        sph("seg", v(*c), (R*S, R*0.92*S, R*S), g1 if i % 2 == 0 else g2, seg=(24, 14))
        sph("seg_dot", v(c[0], c[1] - R*0.92, 0), (3.4*S, 3.4*S, 2.4*S), dot, seg=(10, 6))
        for sg in (-1, 1):
            cone("proleg", v(c[0], c[1] + R*0.7, sg*R*0.5), Vector((0.1, sg*0.3, -1)), 3.2*S, 1.6*S, 5*S, leg, seg=8)
            sph("seg_cheek", v(c[0] - 3, c[1] + 2, sg*R*0.92), (3*S, 1.2*S, 3*S), belly, seg=(8, 6))
        last = c
    # 头
    hc = v(-27, 40 - 14.5 - 3, 0)
    sph("head", hc, 15*S, g1)
    sph("face", hc + Vector((-3*S, 0, -1*S)), 14.2*S, head)
    eyes("cat", hc, 14.8*S, LEFT, YAX, 5.5*S, 2.5*S, 4.4*S, look=(-1, -0.4, 0))
    for sg in (-1, 1):
        sph("cheek", hc + Vector((-12*S, sg*8.5*S, -4.5*S)), (2*S, 3*S, 2*S), chk, seg=(8, 6))
        tube("antenna", [(-26, 40 - 28, sg*4), (-32, 40 - 36, sg*7), (-37, 40 - 38, sg*9)], 1.0, g2)
        sph("antenna_tip", v(-37, 40 - 38, sg*9), 2.2*S, dot, seg=(10, 6))
    tube("mouth", [(-41.2 + abs(math.cos(a))*0.5, 40 - 12 + math.sin(a)*1.8, math.cos(a)*5) for a in [0.2 + (math.pi-0.4)*i/6 for i in range(7)]], 0.8, dk)
    # 背上的小毛虫宝宝（寓意“分裂”）
    for k, (x, R) in enumerate(((10, 5.2), (16.5, 4.6), (22, 4.0))):
        c = (x, 40 - 29 - 4.5 - R*0.0 - (2 if k == 1 else 0), 3)
        sph("baby", v(*c), R*S, g2 if k % 2 else g1, seg=(14, 8))
    bc = v(10, 40 - 29 - 4.5, 3)
    eyes("baby", bc, 5.2*S, LEFT, YAX, 2.2*S, 1*S, 1.9*S, look=(-1, -0.3, 0))
    tube("split_crack", [(27, 40 - 12, -13.5), (27, 40 - 20, -13.5), (28.5, 40 - 26, -13)], 0.7, crack)

# ---------------- 夜蛾 moth ----------------
def b_moth():
    fur = mat("moth_fur", (0.84, 0.72, 0.52), 0.95); fur2 = mat("moth_fur2", (0.95, 0.88, 0.7), 0.95)
    wing = mat("moth_wing", (0.42, 0.34, 0.62), 0.6); edge = mat("moth_edge", (0.96, 0.88, 0.68), 0.6)
    ring = mat("moth_ring", (1.0, 0.78, 0.25), 0.4, emit=0.25); pup = mat("moth_pupil", (0.12, 0.08, 0.25), 0.4)
    leg = mat("moth_leg", (0.35, 0.25, 0.2), 0.6); ant = mat("moth_ant", (0.5, 0.4, 0.3), 0.7)
    body_c = v(6, 24, 0)
    sph("body", body_c, (17*S, 9*S, 10*S), fur, seg=(24, 14))
    for dvec in fib_dirs(40):
        p = body_c + Vector((dvec.x*17*S, dvec.y*9*S, dvec.z*10*S))
        sph("fluff", p, 3.4*S, fur2 if dvec.z > 0.2 else fur, seg=(10, 6))
    hc = v(-18, 21, 0)
    sph("head", hc, 10*S, fur)
    for dvec in fib_dirs(20):
        if dvec.x > 0.3: continue
        sph("head_fluff", hc + dvec*10*S, 3*S, fur2, seg=(8, 6))
    eyes("moth", hc, 10*S, LEFT, YAX, 4.6*S, 1.5*S, 3.8*S, look=(-1, -0.4, 0.1), white=mat("moth_eye", (0.98, 0.9, 0.4), 0.3), iris=mat("moth_eye_dark", (0.1, 0.05, 0.2), 0.2))
    for sg in (-1, 1):
        pts = [(-24, 14, sg*3), (-28, 3, sg*6), (-34, -4, sg*10)]
        tube("antenna", pts, 0.9, ant)
        for k in range(5):
            t = k/4
            bx = -24 - t*10; by = 14 - t*18
            tube("barb", [(bx, by, sg*(3 + t*7)), (bx - 4, by - 2.5, sg*(3 + t*7) + sg*4)], 0.6, ant)
    # 翅膀（V 形举起）：近侧/远侧各一对
    from mathutils import Matrix
    for sg in (-1, 1):
        phi = -sg*0.62
        R = Matrix.Rotation(phi, 3, 'X')
        root = v(5, 18, sg*3)
        def put(name, local, scale, m, flat=True):
            lv = Vector(local)*S
            o = sph(name, root + R @ lv, tuple(Vector(scale)*S), m, seg=(28, 16))
            o.rotation_mode = 'XYZ'; o.rotation_euler = (phi, 0, 0)
            return o
        put("fore_edge", (2, 0, 24), (25, 2.4, 24), edge)
        put("fore", (2, 0, 24), (22.5, 3.1, 21.5), wing)
        put("hind_edge", (10, 0, 8), (17, 2.2, 13), edge)
        put("hind", (10, 0, 8), (14.8, 2.9, 11.3), wing)
        for (lx, lz, rr) in ((-4, 28, 6.0), (12, 22, 4.8), (14, 8, 4.0)):
            for side in (1, -1):
                put("eyespot", (lx, side*3.3, lz), (rr, 0.9, rr), ring)
                put("eyespot_c", (lx, side*3.7, lz), (rr*0.5, 0.9, rr*0.5), pup)
    legs("leg", [-8, 2, 12], leg, 1.0, 29, 9, knee_y=33)

# ---------------- 盾甲瓢虫 ladybug ----------------
def b_ladybug():
    red = mat("lady_red", (0.9, 0.12, 0.1), 0.18, coat=1.0); blk = mat("lady_black", (0.07, 0.06, 0.07), 0.35, coat=0.4)
    wh = mat("lady_white", (0.97, 0.97, 0.95), 0.4); leg = mat("lady_leg", (0.1, 0.09, 0.1), 0.5)
    steel = mat("lady_shield", (0.66, 0.72, 0.84), 0.28, metal=0.7); gold = mat("lady_gold", (0.95, 0.75, 0.22), 0.3, metal=0.6)
    star_m = mat("lady_star", (1.0, 0.85, 0.2), 0.3, emit=0.4); arm = mat("lady_arm", (0.15, 0.13, 0.15), 0.5)
    c = v(6, 26, 0)
    rx, rd, ry = 25, 22, 16
    sph("shell", c, (rx*S, rd*S, ry*S), red, seg=(32, 18))
    # 背中缝
    pts = []
    for i in range(14):
        t = -0.95 + 1.9*i/13
        pts.append((6 + t*rx, 26 - ry*math.sqrt(max(1 - t*t, 0)) - 0.3, 0))
    tube("seam", pts, 0.8, blk)
    for (ox, od, r) in ((-6, -11, 4.2), (-6, 11, 4.2), (8, -13, 4.6), (8, 13, 4.6), (18, -8, 3.4), (18, 8, 3.4), (2, 0, 3.4)):
        surf_dot("spot", c, rx, rd, ry, ox, od, r, blk)
    sph("under", v(6, 31, 0), (22*S, 19*S, 6*S), blk)
    hc = v(-22, 26, 0)
    sph("head", hc, 11.5*S, blk)
    for sg in (-1, 1):
        sph("face_patch", hc + Vector((-9*S, sg*6.5*S, 3.5*S)), (3.2*S, 2.4*S, 3.6*S), wh, seg=(10, 8))
    eyes("lady", hc + Vector((0, 0, 1.5*S)), 11.5*S, LEFT, YAX, 5.2*S, 1.5*S, 4.2*S, look=(-1, -0.4, 0))
    for sg in (-1, 1):
        tube("antenna", [(-26, 14, sg*4), (-31, 6, sg*7), (-35, 3, sg*9)], 0.8, leg)
        sph("antenna_tip", v(-35, 3, sg*9), 1.6*S, leg, seg=(8, 6))
    legs("leg", [-6, 6, 18], leg, 1.5, 32, 17, foot_dx=-2, knee_y=35)
    # 前方举着的盾牌
    sx = -42
    cyl("shield_rim", v(sx, 24, 0), (1, 0, 0), 17.5*S, 3.2*S, gold, seg=36)
    cyl("shield", v(sx - 1.6, 24, 0), (1, 0, 0), 15.2*S, 3.2*S, steel, seg=36)
    star("shield_star", v(sx - 4.2, 24, 0), 9*S, 4*S, 5, 1.6*S, star_m, rot=0.0, euler=(0, 0, math.pi/2))
    sph("shield_boss", v(sx - 4.4, 24, 0), 2.6*S, gold, seg=(12, 8))
    for sg in (-1, 1):
        tube("arm", [(-14, 25, sg*15), (-26, 21, sg*14), (-36, 25, sg*10)], 2.0, arm)
        sph("hand", v(-37, 25, sg*10), 2.8*S, arm, seg=(10, 8))

# ---------------- 织网蜘蛛 spider ----------------
def b_spider():
    pur = mat("spi_body", (0.38, 0.22, 0.52), 0.4, coat=0.3); pur2 = mat("spi_head", (0.5, 0.32, 0.66), 0.4)
    mark = mat("spi_mark", (1.0, 0.65, 0.8), 0.4); leg = mat("spi_leg", (0.26, 0.15, 0.36), 0.5); band = mat("spi_band", (0.85, 0.7, 0.95), 0.5)
    web = mat("spi_web", (0.92, 0.95, 1.0), 0.3, emit=0.35); fang = mat("spi_fang", (0.95, 0.9, 0.8), 0.3); dk = mat("spi_mouth", (0.2, 0.05, 0.12), 0.5)
    ab = v(14, 23, 0)
    sph("abdomen", ab, (17*S, 15*S, 16*S), pur, seg=(28, 16))
    surf_dot("mark", ab, 17, 15, 16, 0, 0, 5.0, mark, flat=0.5)
    for ox in (-7, 7):
        surf_dot("mark_s", ab, 17, 15, 16, ox, 0, 2.8, mark, flat=0.5)
    hc = v(-8, 27, 0)
    sph("head", hc, 13*S, pur2)
    eyes("spi", hc, 13*S, LEFT, YAX, 5.2*S, 3.0*S, 4.8*S, look=(-1, -0.4, 0))
    for sg in (-1, 1):
        sph("eye_small", hc + Vector((-11.5*S, sg*8.5*S, 5.8*S)), 1.9*S, mat("eye_dark", (0.06, 0.05, 0.06), 0.2), seg=(8, 6))
        cone("fang", v(-19, 33, sg*3), Vector((-0.2, -sg*0.1, -1)), 1.5*S, 0.3*S, 4.5*S, fang, seg=8)
    tube("mouth", [(-20.4, 31.5, a) for a in (-3.5, 0, 3.5)], 0.6, dk)
    # 8 条腿：4 条一侧
    for i, lx in enumerate((-9, -2, 5, 12)):
        for sg in (-1, 1):
            sp = 1.0 + 0.1*(i % 2)
            knee = (lx + (i - 1.5)*5, 6 + (i % 2)*3, sg*(19 + i*1.5))
            foot = (lx + (i - 1.5)*11, 40, sg*(33 + i*2.5))
            tube("leg", [(lx, 24, sg*7), knee, foot], 1.8, leg)
            sph("knee", v(*knee), 2.2*S, band, seg=(10, 8))
    # 蜘蛛网：竖直立在身后
    wc = (4, 12, 22)
    N = 8
    for k in range(N):
        a = 2*math.pi*k/N + 0.2
        tube("web_spoke", [(wc[0], wc[1], wc[2]), (wc[0] + math.cos(a)*29, min(wc[1] - math.sin(a)*29, 40), wc[2])], 0.5, web)
    for R in (8, 15, 22, 28):
        pts = []
        for k in range(N):
            a = 2*math.pi*k/N + 0.2
            pts.append((wc[0] + math.cos(a)*R, min(wc[1] - math.sin(a)*R, 40), wc[2]))
        tube("web_ring", pts, 0.45, web, cyclic=True)
    tube("thread", [(24, 28, 4), (18, 34, 12), (wc[0] + 8, 20, wc[2])], 0.5, web)

CHARS.update({
    "vine": ("藤鞭草", b_vine, "plant"), "bell": ("雷铃花", b_bell, "plant"), "bubble": ("泡泡莲", b_bubble, "plant"), "hive": ("蜂巢树", b_hive, "plant"),
    "caterpillar": ("分裂毛虫", b_caterpillar, "pest"), "moth": ("夜蛾", b_moth, "pest"), "ladybug": ("盾甲瓢虫", b_ladybug, "pest"), "spider": ("织网蜘蛛", b_spider, "pest"),
})
NEW_KEYS = ["vine", "bell", "bubble", "hive", "caterpillar", "moth", "ladybug", "spider"]


# ======================= 第三批新角色（10 植物 + 7 害虫，原创）=======================
def _smile(cx, cy, d, rx, ry, m, r=0.75):
    tube("smile", [(cx + math.cos(a)*rx, cy + math.sin(a)*ry, d) for a in [0.3 + (math.pi-0.6)*i/6 for i in range(7)]], r, m)

def b_bamboo():
    g = mat("bam_green", (0.34, 0.66, 0.24), 0.35, coat=0.35); g2 = mat("bam_dark", (0.26, 0.54, 0.18), 0.4)
    node = mat("bam_node", (0.55, 0.8, 0.34), 0.4); lf = mat("bam_leaf", (0.4, 0.76, 0.28), 0.5); dk = mat("bam_face", (0.08, 0.18, 0.05), 0.3)
    for x, d, r, top in ((-19, 9, 7.5, -46), (19, 8, 7.5, -58), (0, 0, 13, -80)):
        lathe("stalk", [(r*0.8, top), (r, top + 2.5), (r, 40)], x, d, g if r > 10 else g2)
        y = 30
        while y > top + 8:
            lathe("node", [(r*0.98, y - 1.6), (r*1.1, y), (r*0.98, y + 1.6)], x, d, node)
            y -= 24
        for k in range(4):
            aa = k*1.6 + x*0.13
            blade("leaf", v(x, top + 4, d), (math.cos(aa), math.sin(aa)*0.7, 0.5), 24*S, 8*S, 1.5*S, lf)
        for sg in (-1, 1):
            blade("leaf", v(x + sg*r*0.8, top + 40, d), (sg*1.0, 0.2, 0.7), 18*S, 6*S, 1.4*S, lf)
    c = v(0, -20, 0)
    eyes("bam", c, 13*S, FRONT, XAX, 5*S, 0, 3.8*S, look=(0.6, -1, 0))
    _smile(0, -12, -13.3, 3.4, 2.4, dk, 0.8)
    for sg in (-1, 1):
        sph("cheek", v(sg*8, -13, -11.6), (2.6*S, 1*S, 1.7*S), mat("bam_cheek", (1.0, 0.6, 0.6), 0.5), seg=(10, 6))

def b_berry():
    soil = mat("berry_soil", (0.46, 0.31, 0.18), 0.9); b1 = mat("berry_skin", (0.78, 0.12, 0.36), 0.2, coat=1.0)
    seed = mat("berry_seed", (1.0, 0.88, 0.45), 0.4); lf = mat("berry_leaf", (0.36, 0.7, 0.28), 0.5); st = mat("berry_stem", (0.3, 0.56, 0.2), 0.6)
    glow = mat("berry_glow", (1.0, 0.55, 0.15), 0.3, emit=3.0); hi = mat("berry_hi", (1, 0.72, 0.86), 0.2)
    ell("mound", 0, 38, 0, 32, 26, 7, soil)
    for p in ((-24, 36, -10), (22, 37, -12), (-14, 38, 16)):
        sph("clod", v(*p), 3.5*S, soil, ico=1, smooth=False)
    c = v(0, 17, 0); R = 21
    sph("berry", c, (R*S, R*S, 19*S), b1)
    for dvec in fib_dirs(46):
        if dvec.z < -0.25 or dvec.dot(FRONT) > 0.55: continue
        sph("seed", c + Vector((dvec.x*R*S, dvec.y*R*S, dvec.z*19*S))*1.0, (1.3*S, 1.3*S, 2.0*S), seed, seg=(8, 6))
    sph("berry_hi", v(-8, 5, -13), (5*S, 2*S, 3.5*S), hi, rot=(0.5, 0, 0))
    star("calyx", v(0, -1.5, 0), 12*S, 5*S, 5, 3*S, lf, euler=(math.pi/2, 0, 0))
    tube("stem", [(0, -1, 0), (3, -10, 0), (9, -16, 0)], 1.6, st)
    sph("fuse_glow", v(9, -17, 0), 3.2*S, glow)
    for sg in (-1, 1):
        blade("leaf", v(sg*6, 35, 0), (sg*1, -0.4, 0.2), 22*S, 9*S, 1.6*S, lf)
    eyes("berry", c, R*S, FRONT, XAX, 6.5*S, -2*S, 4.2*S, look=(0.6, -1, 0), angry=True)
    _smile(0, 24, -18.6, 4, 2.6, mat("berry_mouth", (0.3, 0.02, 0.1), 0.5), 0.9)

def b_thistle():
    st = mat("this_stem", (0.3, 0.56, 0.3), 0.6); lf = mat("this_leaf", (0.42, 0.66, 0.4), 0.5)
    bulb = mat("this_bulb", (0.46, 0.72, 0.36), 0.45); tuft = mat("this_tuft", (0.72, 0.3, 0.86), 0.5); tuft2 = mat("this_tuft2", (0.92, 0.55, 0.96), 0.5)
    spk = mat("this_spike", (0.88, 0.92, 0.72), 0.4)
    tube("stem", [(0, 40, 0), (2, 22, 0), (0, 2, 0)], 2.6, st)
    for sg in (-1, 1):
        for k, (y, L) in enumerate(((33, 24), (20, 17))):
            dv = Vector((sg*1.0, -0.15, 0.35 if k == 0 else 0.65)).normalized()
            blade("leaf", v(0, y, 0), dv, L*S, 7*S, 1.6*S, lf)
            for i in range(3):
                cone("spike", v(0, y, 0) + dv*(L*S*(0.3 + 0.25*i)), (dv + Vector((0, 0, 0.9))).normalized(), 1.2*S, 0.1*S, 5*S, spk, seg=6, smooth=False)
    c = v(0, -6, 0)
    sph("bulb", c, (15*S, 15*S, 13*S), bulb)
    for dvec in fib_dirs(34):
        if dvec.dot(FRONT) > 0.5 or dvec.z > 0.45: continue
        cone("spike", c + Vector((dvec.x*15*S, dvec.y*15*S, dvec.z*13*S)), dvec, 1.6*S, 0.1*S, 6*S, spk, seg=6, smooth=False)
    top = v(0, -17, 0)
    for i, dvec in enumerate(fib_dirs(44)):
        if dvec.z < 0.3: continue
        cone("tuft", top + dvec*3*S, dvec, 2.3*S, 0.6*S, 17*S, tuft if i % 2 else tuft2, seg=8)
    eyes("this", c, 15*S, FRONT, XAX, 5.5*S, -1*S, 4*S, look=(0.5, -1, 0.6), angry=True)

def b_mint():
    st = mat("mint_stem", (0.35, 0.62, 0.42), 0.6); lf = mat("mint_leaf", (0.42, 0.86, 0.6), 0.45, coat=0.3); lf2 = mat("mint_leaf2", (0.62, 0.95, 0.76), 0.45)
    cool = mat("mint_cool", (0.75, 1.0, 0.95), 0.2, emit=1.5); face = mat("mint_face", (0.58, 0.93, 0.72), 0.45)
    for i in range(5):
        a = 2*math.pi*i/5 + 0.3
        x, d = math.cos(a)*10, math.sin(a)*7
        tube("stem", [(0, 40, 0), (x*0.6, 26, d*0.6), (x, 12, d)], 1.8, st)
        for j in range(3):
            y = 32 - j*9
            for sg in (-1, 1):
                aa = a + sg*1.1
                blade("leaf", v(x*(0.45 + 0.28*j), y, d*(0.45 + 0.28*j)), (math.cos(aa), math.sin(aa), 0.45), 13*S, 10*S, 1.4*S, lf if (i + j) % 2 else lf2)
    c = v(0, -2, 0)
    sph("head", c, (15*S, 13*S, 14*S), face)
    for dvec in fib_dirs(16):
        if dvec.dot(FRONT) > 0.45: continue
        blade("leaf", c + Vector((dvec.x*12*S, dvec.y*10*S, dvec.z*12*S)), (dvec + Vector((0, 0, 0.35))).normalized(), 14*S, 11*S, 1.5*S, lf2 if dvec.z > 0 else lf)
    eyes("mint", c, 13*S, FRONT, XAX, 5*S, 0, 3.8*S, look=(0.6, -1, 0))
    _smile(0, 4, -12.6, 3.2, 2.6, mat("mint_mouth", (0.1, 0.3, 0.2), 0.4))
    for p in ((-22, -14, -6), (21, -6, -8), (4, -26, -4), (-12, 14, -14)):
        star("spark", v(*p), 5*S, 2*S, 6, 1.5*S, cool, rot=0.2)

def b_aloe():
    lf = mat("aloe_leaf", (0.33, 0.64, 0.44), 0.4, coat=0.4); lf2 = mat("aloe_leaf2", (0.46, 0.76, 0.5), 0.4)
    tooth = mat("aloe_tooth", (0.9, 0.95, 0.75), 0.5); heart = mat("aloe_heart", (1.0, 0.42, 0.55), 0.3, emit=0.8)
    face = mat("aloe_face", (0.6, 0.86, 0.58), 0.45)
    for i in range(8):
        a = 2*math.pi*i/8 + 0.2
        dv = Vector((math.cos(a), math.sin(a), 1.25 if i % 2 else 0.9)).normalized()
        blade("leaf", v(0, 38, 0), dv, 40*S, 12*S, 6*S, lf if i % 2 else lf2)
        side = Vector((-math.sin(a), math.cos(a), 0))
        for k in (0.35, 0.55, 0.75):
            for sg in (-1, 1):
                p = v(0, 38, 0) + dv*40*S*k + side*sg*(6*S*(1 - k*0.7))
                cone("tooth", p, side*sg + dv*0.5, 0.9*S, 0.1*S, 3*S, tooth, seg=6, smooth=False)
    c = v(0, 8, 0)
    sph("head", c, (14*S, 12*S, 14*S), face)
    eyes("aloe", c, 12.5*S, FRONT, XAX, 5*S, 1*S, 3.8*S, look=(0.6, -1, 0))
    _smile(0, 14, -11.6, 3, 2.5, mat("aloe_mouth", (0.1, 0.25, 0.12), 0.4))
    for sg in (-1, 1):
        sph("heart", v(sg*3.4, -16, 0), 4.6*S, heart)
    cone("heart", v(0, -14.5, 0), Vector((0, 0, -1)), 7.2*S, 0.4*S, 8*S, heart)

def b_reed():
    st = mat("reed_stem", (0.52, 0.66, 0.3), 0.6); lf = mat("reed_leaf", (0.56, 0.74, 0.32), 0.5)
    head = mat("reed_head", (0.55, 0.33, 0.17), 0.85); tip = mat("reed_tip", (0.85, 0.9, 0.98), 0.22, metal=0.7)
    face = mat("reed_face", (0.64, 0.8, 0.38), 0.5)
    tube("stem", [(0, 40, 0), (-2, 20, 0), (0, -2, 0)], 2.4, st)
    for dv in ((-0.8, -0.1, 1.0), (0.7, 0.2, 1.0), (0.5, -0.3, 0.8), (-0.4, 0.4, 1.0)):
        blade("leaf", v(0, 37, 0), dv, 38*S, 5*S, 1.2*S, lf)
    c = v(0, -8, 0)
    sph("head", c, (12*S, 11*S, 13*S), face)
    eyes("reed", c, 12*S, FRONT, XAX, 4.5*S, 0, 3.5*S, look=(0.8, -1, 0), angry=True)
    tube("lance_shaft", [(-16, -2, 4), (8, -12, 0), (38, -22, -2)], 1.3, st)
    tube("cattail", [(10, -12, 0), (20, -15.5, -1), (30, -19, -1.5)], 1, head, radii=[3.6, 5.2, 4.0])
    cone("lance_tip", v(37, -21.5, -2), Vector((1, 0, 0.3)).normalized(), 2.6*S, 0.1*S, 13*S, tip, seg=12)

def b_glow():
    stem = mat("glow_stem", (0.93, 0.9, 0.8), 0.6); cap = mat("glow_cap", (0.32, 0.5, 0.95), 0.35, emit=0.5, coat=0.5)
    spot = mat("glow_spot", (0.75, 1.0, 1.0), 0.3, emit=2.5); gill = mat("glow_gill", (0.62, 0.66, 0.86), 0.7)
    lathe("stem", [(7, 4), (8.5, 14), (10.5, 30), (13, 40)], 0, 0, stem)
    lathe("cap", [(0.1, -24), (10, -23), (18, -17), (22.5, -8), (23.5, -1), (20, 2.5), (10, 3.5)], 0, 0, cap)
    cyl("gill", v(0, 3, 0), (0, 0, 1), 19*S, 1*S, gill)
    for dvec in fib_dirs(18):
        if dvec.z < 0.2: continue
        p = v(0, -6, 0) + Vector((dvec.x*21*S, dvec.y*21*S, dvec.z*17*S))
        o = sph("spot", p, (3.2*S, 3.2*S, 1.2*S), spot, seg=(12, 8))
        o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = dvec.to_track_quat('Z', 'Y')
    eyes("glow", v(0, 20, 0), 10*S, FRONT, XAX, 4*S, 0, 3.1*S, look=(0.6, -1, 0))
    _smile(0, 26, -9.6, 2.6, 2, mat("glow_mouth", (0.2, 0.15, 0.3), 0.4), 0.6)
    for (x, d, s_) in ((-18, -8, 0.8), (17, -4, 0.65)):
        lathe("baby_stem", [(2.2*s_, 40 - 12*s_), (3.2*s_, 40)], x, d, stem)
        lathe("baby_cap", [(0.1, 40 - 22*s_), (6*s_, 40 - 20*s_), (8.5*s_, 40 - 14*s_), (5*s_, 40 - 12*s_)], x, d, cap)

def b_twin():
    stem = mat("twin_stem", (0.25, 0.6, 0.3), 0.6); leaf = mat("twin_leaf", (0.35, 0.72, 0.35), 0.55)
    pet = mat("twin_petal", (1.0, 0.76, 0.28), 0.45); pet2 = mat("twin_petal_in", (1.0, 0.9, 0.55), 0.45)
    drop = mat("dew_drop", (0.55, 0.85, 1.0), 0.08, coat=1.0); dk = mat("dew_face", (0.1, 0.15, 0.3), 0.3)
    tube("stem", [(0, 40, 0), (0, 28, 0), (0, 20, 0)], 2.6, stem)
    for sg in (-1, 1):
        hx, hy = sg*16, (-2 if sg > 0 else -10)
        tube("stem_b", [(0, 22, 0), (sg*8, 10, 0), (hx, hy + 9, 0)], 2.0, stem)
        for i in range(6):
            a = 2*math.pi*i/6 + sg*0.3
            ell("petal", hx + math.cos(a)*11, hy + math.sin(a)*11, 1.5, 8.5, 3, 5, pet, a)
            ell("petal_in", hx + math.cos(a)*9.5, hy + math.sin(a)*9.5, -1.2, 5, 2.4, 3, pet2, a)
        sph("dewdrop", v(hx, hy, -3), (9*S, 8*S, 9*S), drop)
        for ex in (-3, 3):
            sph("eye", v(hx + ex, hy, -3 + fd(9, ex, 0)*0.85), (1.6*S, 1*S, 2*S), dk)
        tube("smile", [(hx + math.cos(a)*2.8, hy + 2.5 + math.sin(a)*2.2, -3 + fd(9, math.cos(a)*2.8, 3)*0.85 - 0.2) for a in [0.3 + (math.pi-0.6)*i/6 for i in range(7)]], 0.6, dk)
    ell("leaf_l", -13, 31, 0, 13, 2.5, 5, leaf, -0.5, (0.3, 0)); ell("leaf_r", 13, 29, 0, 13, 2.5, 5, leaf, 0.5, (-0.3, 0))

def pinecone(tag, c, s, m1, m2):
    for k in range(6):
        r = (7.5*math.sin(math.pi*(k + 0.6)/6.6) + 1.0)*s
        for j in range(9):
            a = 2*math.pi*j/9 + k*0.35
            p = c + Vector((math.cos(a)*r*S, math.sin(a)*r*S, (6.5 - k*2.6)*s*S))
            o = sph(tag, p, (3.2*s*S, 2.2*s*S, 1.7*s*S), m1 if (j + k) % 2 else m2, seg=(10, 6))
            o.rotation_euler = (0.5, 0, a)
    sph(tag + "_d", c + Vector((0, 0, 1*s*S)), (6.5*s*S, 6.5*s*S, 8*s*S), m2)

def b_cone():
    bark = mat("cone_bark", (0.56, 0.37, 0.2), 0.8); bark2 = mat("cone_bark_d", (0.42, 0.27, 0.14), 0.85)
    ndl = mat("cone_needle", (0.2, 0.52, 0.3), 0.6); pc = mat("cone_scale", (0.62, 0.4, 0.19), 0.6); pc2 = mat("cone_scale_d", (0.46, 0.28, 0.12), 0.65)
    ring = mat("cone_ring", (0.86, 0.72, 0.46), 0.7); dk = mat("cone_face", (0.2, 0.1, 0.04), 0.4)
    lathe("stump", [(15.5, 4), (16.5, 10), (17.5, 30), (21.5, 40)], 0, 0, bark)
    cyl("stump_top", v(0, 4, 0), (0, 0, 1), 15.6*S, 1*S, ring)
    for i in range(9):
        a = 2*math.pi*i/9
        tube("groove", [(math.cos(a)*16.4, 9, math.sin(a)*16.4), (math.cos(a)*17.9, 30, math.sin(a)*17.9)], 0.8, bark2)
    eyes("cone", v(0, 20, 0), 17*S, FRONT, XAX, 6*S, -2*S, 4.2*S, look=(0.6, -1, 0))
    _smile(0, 27, -17.2, 3.4, 2.4, dk, 0.8)
    for sg in (-1, 1):
        for i in range(9):
            a = (i - 4)*0.2
            dv = Vector((sg*0.55 + math.sin(a)*0.4, math.cos(a)*0.3, 1.0)).normalized()
            cone("needle", v(sg*11, 5, 5), dv, 1.3*S, 0.2*S, 14*S, ndl, seg=6)
    tube("arm", [(-6, 4, 8), (-14, -10, 8), (-22, -22, 8)], 2.4, bark2)
    ell("cup", -22, -24, 8, 9, 9, 3.5, bark2)
    pinecone("pinecone", v(-22, -33, 8), 1.0, pc, pc2)

def b_thump():
    stem = mat("thump_stem", (0.96, 0.9, 0.78), 0.6); cap = mat("thump_cap", (0.86, 0.32, 0.2), 0.4, coat=0.4)
    rim = mat("thump_rim", (0.98, 0.92, 0.7), 0.5); dot = mat("thump_dot", (1, 0.96, 0.86), 0.5); foot = mat("thump_foot", (0.76, 0.55, 0.35), 0.7)
    dk = mat("thump_mouth", (0.3, 0.1, 0.05), 0.5)
    for sg in (-1, 1):
        ell("foot", sg*12, 37, -3, 10, 10, 5, foot)
    lathe("stem", [(13, -4), (15, 8), (16.5, 26), (17, 36)], 0, 0, stem)
    lathe("cap", [(0.1, -26), (16, -25), (26, -20), (30, -12), (29, -7), (18, -5), (10, -4)], 0, 0, cap)
    lathe("cap_rim", [(28.5, -13), (31, -11), (31, -7.5), (28.5, -6)], 0, 0, rim)
    for dvec in fib_dirs(14):
        if dvec.z < 0.3: continue
        p = v(0, -12, 0) + Vector((dvec.x*27*S, dvec.y*27*S, dvec.z*13.5*S))
        o = sph("dot", p, (4*S, 4*S, 1.3*S), dot, seg=(12, 8))
        o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = dvec.to_track_quat('Z', 'Y')
    eyes("thump", v(0, 13, 0), 15.5*S, FRONT, XAX, 5.5*S, -1*S, 4.1*S, look=(0.6, -1, 0), angry=True)
    tube("mouth", [(-4, 21, -14.6), (0, 19.5, -15.2), (4, 21, -14.6)], 0.9, dk)
    for sg in (-1, 1):
        tube("arm", [(sg*15, 14, -2), (sg*22, 6, -4), (sg*24, -2, -4)], 2.4, stem)
        sph("fist", v(sg*24, -3, -4), 3.8*S, stem)

# ---------------- 新害虫（朝 -X）----------------
def b_aphid():
    g = mat("aph_body", (0.56, 0.86, 0.34), 0.35, coat=0.6); g2 = mat("aph_dark", (0.34, 0.6, 0.2), 0.5); leg = mat("aph_leg", (0.3, 0.46, 0.15), 0.5)
    ell("body", 6, 20, 0, 22, 17, 16, g)
    for sg in (-1, 1):
        cone("cornicle", v(22, 10, sg*7), Vector((0.8, sg*0.3, 0.7)).normalized(), 2.2*S, 1*S, 8*S, g2, seg=8)
    sph("hi", v(-1, 6, -9), (6*S, 2*S, 3*S), mat("aph_hi", (0.88, 1, 0.72), 0.2), rot=(0.6, 0, 0))
    hc = v(-16, 22, 0)
    sph("head", hc, 11*S, g)
    legs("leg", [-6, 4, 14], leg, 1.2, 32, 15, knee_y=35)
    for sg in (-1, 1):
        tube("antenna", [(-22, 14, sg*4), (-29, 2, sg*8), (-25, -10, sg*12)], 0.8, leg)
    eyes("aph", hc, 11*S, LEFT, YAX, 4.8*S, 2*S, 4.2*S, look=(-1, -0.3, 0))

PILL = {}
def _pill_mats():
    return (mat("pill_plate", (0.46, 0.52, 0.64), 0.32, coat=0.5), mat("pill_plate2", (0.36, 0.41, 0.53), 0.38),
            mat("pill_leg", (0.24, 0.24, 0.3), 0.5), mat("pill_under", (0.3, 0.32, 0.38), 0.6))

def b_pillbug():
    pl, pl2, leg, under = _pill_mats()
    ell("under", 2, 32, 0, 32, 16, 6, under)
    for i in range(8):
        x = -22 + i*7
        f = math.sin(math.pi*(i + 0.9)/8.8)
        ell("plate", x, 27 - f*3, 0, 6.2, 17*f + 3, 14*f + 3, pl if i % 2 == 0 else pl2)
    legs("leg", [-14, -2, 10], leg, 1.0, 34, 17, knee_y=37)
    hc = v(-29, 28, 0)
    sph("head", hc, 9*S, pl2)
    eyes("pill", hc, 9*S, LEFT, YAX, 4*S, 1.5*S, 3.5*S, look=(-1, -0.3, 0))
    for sg in (-1, 1):
        tube("antenna", [(-34, 24, sg*4), (-41, 17, sg*8), (-46, 21, sg*10)], 0.8, leg)
    sph("hi", v(-8, 9, -9), (8*S, 2*S, 3*S), mat("pill_hi", (0.8, 0.86, 0.95), 0.2), rot=(0.6, 0, 0))

def b_pillbug_ball():
    pl, pl2, leg, under = _pill_mats()
    c = v(0, 18, 0); R = 21
    sph("ball", c, R*S, pl)
    for i in range(7):
        ph = -1.2 + 2.4*i/6
        pts = [c + Vector((math.cos(t)*math.cos(ph), math.sin(t), math.cos(t)*math.sin(ph)))*R*1.01*S for t in [-math.pi/2 + math.pi*k/14 for k in range(15)]]
        tube("band", pts, 1.1, pl2)
    sph("hi", c + Vector((-8*S, -6*S, 13*S)), (6*S, 3*S, 2*S), mat("pill_hi", (0.8, 0.86, 0.95), 0.2))
    eyes("pillb", c, R*S, LEFT, YAX, 5*S, -4*S, 4*S, look=(-1, -0.4, 0))

def b_dragonfly():
    bd = mat("drag_body", (0.16, 0.56, 0.78), 0.3, coat=0.6); bd2 = mat("drag_seg", (0.1, 0.34, 0.52), 0.4)
    eye = mat("drag_eye", (0.28, 0.86, 0.56), 0.2, coat=1.0); wing = glass("drag_wing", (0.86, 0.95, 1.0)); vein = mat("drag_vein", (0.35, 0.45, 0.58), 0.4)
    leg = mat("drag_leg", (0.1, 0.15, 0.2), 0.5)
    hc = v(-32, 12, 0)
    sph("head", hc, (8*S, 10*S, 8*S), bd)
    for sg in (-1, 1):
        sph("eye_big", hc + Vector((-1*S, sg*6.5*S, 3*S)), 6.8*S, eye)
    eyes("drag", hc + Vector((-2*S, 0, -1*S)), 8*S, LEFT, YAX, 3.5*S, 0, 2.8*S, look=(-1, -0.2, 0))
    ell("thorax", -18, 13, 0, 10, 8, 9, bd)
    for i in range(10):
        x = -7 + i*5.6
        rr = 3.4 - i*0.14
        ell("tail", x, 14 + i*0.7, 0, 3.4, rr, rr, bd if i % 2 == 0 else bd2)
    for sg in (-1, 1):
        for k, (x, L, W, ang) in enumerate(((-20, 40, 8, 0.28), (-13, 36, 7, -0.22))):
            o = sph("wing", v(x, 7, sg*(L*0.5 + 3)), (W*S, L*0.5*S, 0.9*S), wing)
            o.rotation_euler = (0, 0, sg*ang)
            pv = Vector((math.sin(-sg*ang), sg*math.cos(sg*ang), 0))
            tube("wing_vein", [o.location + pv*(-L*0.45)*S*1 + Vector((0, 0, 0.6*S)), o.location + pv*(L*0.45)*S + Vector((0, 0, 0.6*S))], 0.35, vein)
    legs("leg", [-22, -17, -12], leg, 0.8, 18, 7, knee_y=26)

def b_medic():
    sh = mat("med_shell", (0.97, 0.96, 0.93), 0.25, coat=0.8); red = mat("med_cross", (0.95, 0.18, 0.24), 0.3, emit=0.5)
    under = mat("med_under", (0.55, 0.56, 0.62), 0.5); hd = mat("med_head", (0.32, 0.32, 0.38), 0.4); leg = mat("med_leg", (0.25, 0.25, 0.3), 0.5)
    drop = mat("med_drop", (0.5, 1.0, 0.65), 0.1, emit=0.9, coat=1.0); cap = mat("med_cap", (1, 1, 1), 0.5)
    legs("leg", [-10, 2, 14], leg, 1.6, 30, 18, knee_y=34)
    ell("under", 4, 30, 0, 24, 18, 7, under)
    c = v(4, 18, 0)
    sph("shell", c, (25*S, 21*S, 17*S), sh)
    box("cross", v(4, 1.6, 0), (17*S, 5*S, 1.6*S), red, bevel=0.6*S)
    box("cross", v(4, 1.6, 0), (5*S, 17*S, 1.6*S), red, bevel=0.6*S)
    hc = v(-21, 22, 0)
    sph("head", hc, 10*S, hd)
    eyes("med", hc, 10*S, LEFT, YAX, 4.6*S, 2*S, 3.8*S, look=(-1, -0.3, 0))
    box("nurse_cap", v(-21, 11.5, 0), (9*S, 12*S, 4*S), cap, bevel=1.2*S)
    box("cap_cross", v(-25.6, 11.5, 0), (1*S, 5*S, 1.5*S), red); box("cap_cross", v(-25.6, 11.5, 0), (1*S, 1.5*S, 5*S), red)
    for sg in (-1, 1):
        tube("antenna", [(-26, 14, sg*4), (-32, 4, sg*7), (-36, 2, sg*9)], 0.8, leg)
    sph("drop", v(22, 2, 0), (5*S, 5*S, 6.5*S), drop)
    cone("drop", v(22, -3, 0), (0, 0, 1), 3.6*S, 0.2*S, 6*S, drop)

def b_thief():
    body = mat("thief_body", (0.78, 0.46, 0.18), 0.35, coat=0.4); leg = mat("thief_leg", (0.45, 0.25, 0.1), 0.5)
    mask = mat("thief_mask", (0.1, 0.08, 0.12), 0.5); leaf = mat("thief_leaf", (0.38, 0.74, 0.28), 0.5); vein = mat("thief_vein", (0.62, 0.9, 0.45), 0.5)
    ell("abdomen", 18, 18, 0, 13, 10, 10, body, -0.2); ell("petiole", 9, 20, 0, 4, 3, 3, body); ell("thorax", 0, 20, 0, 8, 6, 6, body)
    hc = v(-15, 15, 0)
    sph("head", hc, 10.5*S, body)
    legs("leg", [-8, 0, 8], leg, 1.3, 23, 13)
    for sg in (-1, 1):
        tube("antenna", [(-19, 6, sg*4), (-22, -3, sg*8), (-30, -8, sg*11)], 0.9, leg)
        cone("mandible", v(-24, 21, sg*3), Vector((-1, -sg*0.4, -0.3)), 2.4*S, 0.4*S, 7*S, leg, seg=8)
    pts = [hc + Vector((math.cos(a)*10.7*S, math.sin(a)*10.7*S, 1.6*S)) for a in [2*math.pi*i/28 for i in range(28)]]
    tube("mask", pts, 1.9, mask, cyclic=True)
    eyes("thief", hc, 10.5*S, LEFT, YAX, 4.8*S, 1.6*S, 3.8*S, look=(-1, -0.3, 0))
    tube("leaf_stem", [(-24, 20, 0), (-27, 2, 0), (-22, -12, 0)], 0.9, leg)
    o = sph("leaf", v(-6, -22, 0), (24*S, 1.8*S, 15*S), leaf); o.rotation_euler = (0, 0.25, 0)
    tube("leaf_vein", [(-27, -15, -1.6), (-6, -22, -1.7), (16, -28, -1.4)], 0.6, vein)
    for k in (-14, -4, 6):
        tube("leaf_vein", [(k, -20 - (k + 6)*0.25, -1.6), (k + 6, -31 - (k + 6)*0.25, -1.2)], 0.45, vein)
        tube("leaf_vein", [(k, -20 - (k + 6)*0.25, -1.6), (k + 7, -12 - (k + 6)*0.25, -1.2)], 0.45, vein)

def b_leafbug():
    sh = mat("lb_shell", (0.56, 0.62, 0.24), 0.35, coat=0.5); sh2 = mat("lb_shell2", (0.42, 0.5, 0.17), 0.4); leg = mat("lb_leg", (0.3, 0.3, 0.12), 0.5)
    um = mat("lb_umbrella", (0.34, 0.7, 0.3), 0.5); um2 = mat("lb_umbrella_v", (0.58, 0.88, 0.42), 0.5); stick = mat("lb_stick", (0.5, 0.35, 0.2), 0.7)
    legs("leg", [-10, 2, 14], leg, 1.6, 30, 18, knee_y=34)
    ell("body", 6, 22, 0, 26, 20, 12, sh)
    ell("scute", 12, 14, 0, 12, 10, 5, sh2)
    hc = v(-22, 24, 0)
    sph("head", hc, 9*S, sh2)
    eyes("lb", hc, 9*S, LEFT, YAX, 4.2*S, 1.5*S, 3.5*S, look=(-1, -0.2, 0))
    for sg in (-1, 1):
        tube("antenna", [(-27, 18, sg*4), (-33, 9, sg*8), (-38, 10, sg*10)], 0.8, leg)
    tube("stick", [(-2, 14, -6), (0, -8, -3), (2, -34, 0)], 1.3, stick)
    tube("arm", [(-8, 22, -10), (-4, 14, -8), (-2, 10, -6)], 1.5, leg)
    lathe("umbrella", [(0.1, -40), (14, -38), (24, -33), (30, -26), (31.5, -22), (28, -21), (14, -27), (0.1, -30)], 2, 0, um)
    for i in range(8):
        a = 2*math.pi*i/8
        tube("rib", [(2, -40.2, 0), (2 + math.cos(a)*15, -38.4, math.sin(a)*15), (2 + math.cos(a)*27, -31.5, math.sin(a)*27), (2 + math.cos(a)*31.4, -22.6, math.sin(a)*31.4)], 0.6, um2)
    sph("umbrella_tip", v(2, -41, 0), 2.2*S, stick)

def b_mole():
    fur = mat("mole_fur", (0.58, 0.4, 0.26), 0.85); fur2 = mat("mole_fur_d", (0.44, 0.29, 0.18), 0.9); claw = mat("mole_claw", (0.3, 0.2, 0.12), 0.35, coat=0.4)
    wing = mat("mole_wing", (0.68, 0.52, 0.36), 0.6); leg = mat("mole_leg", (0.36, 0.24, 0.14), 0.5)
    ell("abdomen", 16, 23, 0, 20, 13, 12, fur)
    for k in range(3):
        x = 10 + k*8
        pts = [Vector((x*S, math.cos(a)*12.4*S*(1 - k*0.12), (40 - 23)*S + math.sin(a)*11.4*S*(1 - k*0.12))) for a in [2*math.pi*i/20 for i in range(20)]]
        tube("stripe", pts, 0.7, fur2, cyclic=True)
    ell("thorax", -6, 19, 0, 13, 13, 13, fur2)
    for sg in (-1, 1):
        ell("wing", 12, 12, sg*4, 15, 2, 5, wing, -0.1, (sg*0.3, 0))
        tube("cercus", [(34, 22, sg*3), (42, 18, sg*5), (47, 19, sg*6)], 0.7, leg)
    hc = v(-21, 21, 0)
    sph("head", hc, 9.5*S, fur)
    eyes("mole", hc, 9.5*S, LEFT, YAX, 4.2*S, 1.5*S, 3.4*S, look=(-1, -0.3, 0))
    for sg in (-1, 1):
        tube("arm", [(-10, 26, sg*9), (-20, 31, sg*12), (-26, 34, sg*12)], 2.2, fur2)
        ell("claw", -28, 34, sg*12, 6, 3, 6, claw, 0.3)
        for k in range(3):
            cone("digit", v(-31, 31 + k*3, sg*12), Vector((-1, 0, -0.5)).normalized(), 1.5*S, 0.2*S, 5*S, claw, seg=8)
        tube("antenna", [(-27, 16, sg*3), (-33, 12, sg*7), (-37, 14, sg*9)], 0.7, leg)
    legs("leg", [4, 14], leg, 1.4, 30, 15, knee_y=34)

def b_mole_mound():
    soil = mat("mound_soil", (0.48, 0.32, 0.19), 0.92); soil2 = mat("mound_soil_d", (0.36, 0.23, 0.13), 0.95)
    claw = mat("mole_claw", (0.3, 0.2, 0.12), 0.35, coat=0.4)
    o = sph("mound", v(0, 32, 0), (30*S, 20*S, 13*S), soil, ico=3)
    import random; random.seed(7)
    for vert in o.data.vertices:
        vert.co *= 1.0 + random.uniform(-0.05, 0.05)
    for i in range(10):
        a = random.uniform(0, 2*math.pi); r = random.uniform(20, 32)
        sph("clod", v(math.cos(a)*r, 38, math.sin(a)*r*0.7), random.uniform(2.5, 4.5)*S, soil2 if i % 2 else soil, ico=1, smooth=False)
    for sg in (-1, 1):
        for k in range(3):
            cone("digit", v(-14 + k*2.5, 22, sg*(4 + k*2)), Vector((-0.3, sg*0.2, 1)).normalized(), 1.6*S, 0.2*S, 7*S, claw, seg=8)

CHARS.update({
    "bamboo": ("高墙竹", b_bamboo, "plant"), "berry": ("爆浆莓", b_berry, "plant"), "thistle": ("天蓟", b_thistle, "plant"),
    "mint": ("薄荷草", b_mint, "plant"), "aloe": ("芦荟医生", b_aloe, "plant"), "reed": ("芦苇长枪", b_reed, "plant"),
    "glow": ("月光菇", b_glow, "plant"), "twin": ("双生露花", b_twin, "plant"), "cone": ("松果炮", b_cone, "plant"), "thump": ("跺跺菇", b_thump, "plant"),
    "aphid": ("蚜虫", b_aphid, "pest"), "pillbug": ("滚滚鼠妇", b_pillbug, "pest"), "pillbug_ball": ("滚滚鼠妇（滚动）", b_pillbug_ball, "pest"),
    "dragonfly": ("蓝晶蜻蜓", b_dragonfly, "pest"), "medic": ("急救甲虫", b_medic, "pest"), "thief": ("切叶蚁", b_thief, "pest"),
    "leafbug": ("叶伞椿象", b_leafbug, "pest"), "mole": ("掘土蝼蛄", b_mole, "pest"), "mole_mound": ("土堆", b_mole_mound, "pest"),
})
NEW3_KEYS = ["bamboo", "berry", "thistle", "mint", "aloe", "reed", "glow", "twin", "cone", "thump",
             "aphid", "pillbug", "pillbug_ball", "dragonfly", "medic", "thief", "leafbug", "mole", "mole_mound"]

def build(key, loc=(0, 0, 0), rotz=0.0):
    global ROOT
    name, fn, kind = CHARS[key]
    root = bpy.data.objects.new("GG_%s_%s" % (key, name), None)
    bpy.context.scene.collection.objects.link(root)
    root.empty_display_size = 0.5
    root["cn_name"] = name; root["kind"] = kind
    ROOT = root
    fn()
    ROOT = None
    if key == "king": root.scale = (1.9, 1.9, 1.9)
    if key in globals().get("BOSS_SCALE", {}): root.scale = (BOSS_SCALE[key],) * 3
    root.location = loc; root.rotation_euler = (0, 0, rotz)
    for o in root.children:
        o.name = "%s_%s" % (key, o.name)
    return root

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()

def world_setup(res, samples):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    sc.view_settings.exposure = -0.55
    w = bpy.data.worlds.new("Sky"); sc.world = w; w.use_nodes = True
    nt = w.node_tree; bg = nt.nodes["Background"]
    tc = nt.nodes.new("ShaderNodeTexCoord"); sep = nt.nodes.new("ShaderNodeSeparateXYZ"); ramp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0]); nt.links.new(sep.outputs["Z"], ramp.inputs[0])
    ramp.color_ramp.elements[0].position = 0.5; ramp.color_ramp.elements[0].color = (0.82, 0.92, 1.0, 1)
    ramp.color_ramp.elements[1].position = 0.6; ramp.color_ramp.elements[1].color = (0.45, 0.68, 0.95, 1)
    nt.links.new(ramp.outputs["Color"], bg.inputs["Color"]); bg.inputs["Strength"].default_value = 0.75
    gm = bpy.data.materials.new("ground"); gm.use_nodes = True
    gb = gm.node_tree.nodes["Principled BSDF"]
    gb.inputs["Roughness"].default_value = 0.95
    n = gm.node_tree; ch = n.nodes.new("ShaderNodeTexChecker"); ch.inputs["Scale"].default_value = 18
    ch.inputs["Color1"].default_value = (0.47, 0.72, 0.33, 1); ch.inputs["Color2"].default_value = (0.42, 0.66, 0.29, 1)
    n.links.new(ch.outputs["Color"], gb.inputs["Base Color"])
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=60)
    me = bpy.data.meshes.new("ground"); bm.to_mesh(me); bm.free(); me.materials.append(gm)
    g = bpy.data.objects.new("Ground", me); sc.collection.objects.link(g)
    sun = bpy.data.lights.new("Sun", 'SUN'); sun.energy = 3.2; sun.angle = math.radians(8); sun.color = (1.0, 0.97, 0.9)
    so = bpy.data.objects.new("Sun", sun); so.rotation_euler = (math.radians(50), 0, math.radians(-35)); sc.collection.objects.link(so)
    fill = bpy.data.lights.new("Fill", 'AREA'); fill.energy = 400; fill.size = 6; fill.color = (0.85, 0.92, 1.0)
    fo = bpy.data.objects.new("Fill", fill); sc.collection.objects.link(fo)
    fo.location = (6, -8, 4); fo.rotation_euler = Vector((-6, 8, -3.5)).to_track_quat('-Z', 'Y').to_euler()
    rim = bpy.data.lights.new("Rim", 'AREA'); rim.energy = 300; rim.size = 5
    ro = bpy.data.objects.new("Rim", rim); sc.collection.objects.link(ro)
    ro.location = (-4, 8, 5); ro.rotation_euler = Vector((4, -8, -5)).to_track_quat('-Z', 'Y').to_euler()

def camera_fit(roots, az, el, lens=55, pad=1.12, aspect=1.0):
    sc = bpy.context.scene
    bpy.context.view_layer.update()
    pts = []
    for r in roots:
        for o in r.children_recursive:
            if o.type == 'MESH':
                pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    ctr = (mn + mx)/2
    cd = bpy.data.cameras.new("Camera"); cd.lens = lens
    cam = bpy.data.objects.new("Camera", cd); sc.collection.objects.link(cam); sc.camera = cam
    d = Vector((math.sin(math.radians(az))*math.cos(math.radians(el)), -math.cos(math.radians(az))*math.cos(math.radians(el)), math.sin(math.radians(el))))
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    # iterate distance so projected bbox fits
    fov = 2*math.atan(18/lens)
    corners = [Vector((x, y, z)) for x in (mn.x, mx.x) for y in (mn.y, mx.y) for z in (mn.z, mx.z)]
    rot = cam.rotation_euler.to_matrix()
    right = rot @ Vector((1, 0, 0)); up = rot @ Vector((0, 1, 0)); fwd = rot @ Vector((0, 0, -1))
    hx = math.tan(fov/2) if aspect >= 1 else math.tan(fov/2)*aspect
    hy = hx/aspect
    dist = 1.0
    for c in corners:
        rel = c - ctr
        dx, dy, dz = rel.dot(right), rel.dot(up), rel.dot(fwd)
        dist = max(dist, abs(dx)/hx - dz, abs(dy)/hy - dz)
    cam.location = ctr - fwd*dist*pad
    return cam

AZ = {"plant": 22, "pest": -48, "boss": -45, "extra": 38}

def do_char(key):
    reset()
    root = build(key)
    for sub in ("characters", "glb", "renders"):
        os.makedirs(os.path.join(OUT, sub), exist_ok=True)
    bpy.ops.object.select_all(action='DESELECT')
    root.select_set(True)
    for o in root.children_recursive: o.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "glb", key + ".glb"), export_format='GLB', use_selection=True, export_apply=True)
    world_setup((900, 900), int(os.environ.get("GG_SAMPLES", "64")))
    camera_fit([root], AZ[CHARS[key][2]], 14)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "characters", key + ".blend"))
    bpy.context.scene.render.filepath = os.path.join(OUT, "renders", key + ".png")
    if os.environ.get("GG_NORENDER") != "1":
        bpy.ops.render.render(write_still=True)

def do_lineup():
    reset()
    roots = []
    plants = ["dew", "burr", "shell", "frost", "chili", "puff", "vine", "bell", "bubble", "hive"]
    pests = ["snail", "ant", "beetle", "hopper", "weevil", "caterpillar", "moth", "ladybug", "spider"]
    for i, k in enumerate(plants):
        roots.append(build(k, ((i - 4.5)*3.5, 7.2, 0), math.radians(12)))
    for i, k in enumerate(pests):
        roots.append(build(k, ((i - 4)*3.6, 0.6, 0), math.radians(48)))
    roots.append(build("cart", (-9.0, -6.6, 0), math.radians(-35)))
    roots.append(build("king", (2.0, -7.4, 0), math.radians(35)))
    os.makedirs(os.path.join(OUT, "renders"), exist_ok=True)
    world_setup((1920, 1080), int(os.environ.get("GG_SAMPLES", "96")))
    camera_fit(roots, 0, 27, lens=50, pad=0.86, aspect=16/9)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "garden_guard_lineup.blend"))
    bpy.context.scene.render.filepath = os.path.join(OUT, "renders", "lineup.png")
    if os.environ.get("GG_NORENDER") != "1":
        bpy.ops.render.render(write_still=True)

exec(compile(open(os.path.join(OUT, "scripts", "gg_models_v2.py"), encoding="utf-8").read(), "gg_models_v2.py", "exec"))

argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
if argv and argv[0] == "lineup":
    do_lineup()
elif argv and argv[0] == "new":
    for k in NEW_KEYS: do_char(k)
else:
    for k in (argv or list(CHARS)):
        do_char(k)
