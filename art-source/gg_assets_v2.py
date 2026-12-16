# -*- coding: utf-8 -*-
# v2.0 渲染扩展：新植物/害虫加入渲染列表；害虫新增 4 帧啃咬动画（_eat0..3）；首领放大
V2P = tuple(GM.get("V2_PLANTS", []))
V2E = tuple(GM.get("V2_PESTS", []))
PLANTS_ALL = PLANTS = PLANTS + tuple(k for k in V2P if k not in PLANTS)
SHOOTERS = SHOOTERS + tuple(k for k in V2P if k not in SHOOTERS)
for _k in V2E: WALKERS[_k] = 4
ROT_KEY.update(GM.get("V2_ROT", {}))
SEGMENT_PARTS.update(GM.get("V2_SEGMENTS", {}))
EAT_N = 4
EAT_CURVE = [0.10, 0.22, 0.06, -0.04]
_pose_v1 = pose
def pose(root, key, frame, nframes):
    if key not in V2E:
        return _pose_v1(root, key, frame, nframes)
    ph = 2 * math.pi * frame / nframes
    ps = parts_of(root)
    by = {}
    for o in ps: by.setdefault(short(o, key), []).append(o)
    legs = []
    for n in ("leg", "leg_f", "leg_m", "leg_h"):
        legs += by.get(n, [])
    if legs:
        legs_sorted = sorted(legs, key=lambda o: min(v.x for v in local_verts(o)))
        for i, l in enumerate(legs_sorted):
            vs = local_verts(l)
            piv = max(vs, key=lambda v: v.z)
            side = 1 if piv.y > 0 else -1
            par = (i // 2) % 2
            off = math.pi if ((par == 0) == (side > 0)) else 0.0
            a = 0.3 * math.sin(ph + off)
            lift = max(0.0, math.sin(ph + off)) * 0.06
            rot_about(l, piv, Vector((0, 1, 0)), a)
            l.matrix_local = Matrix.Translation(Vector((0, 0, lift))) @ l.matrix_local
    wings = by.get("wing", []) + by.get("wing_vein", [])
    if wings:
        body = (by.get("thorax") or by.get("body") or by.get("head"))[0]
        bc = center(body)
        flap = 0.42 * math.sin(ph * 2)
        for w in wings:
            c = center(w)
            side = 1 if c.y > bc.y else -1
            rot_about(w, Vector((c.x, bc.y, bc.z)), Vector((1, 0, 0)), side * flap)
    if not legs:
        # 无腿（蛞蝓/蛆/地老虎）：身体波浪蠕动
        for o in ps:
            c = center(o)
            dz = 0.07 * max(0.0, math.sin(ph - c.x * 3.0))
            sx = 1.0 + 0.04 * math.sin(ph)
            o.matrix_local = Matrix.Translation(Vector((0, 0, dz))) @ o.matrix_local
    # 全身轻微上下起伏
    bob = 0.025 * abs(math.sin(ph))
    for o in ps:
        o.matrix_local = Matrix.Translation(Vector((0, 0, bob))) @ o.matrix_local

def eat_pose(root, key, f):
    """啃咬：前半身（头部方向 -x）向前下方探，嘴部张合。"""
    ps = parts_of(root)
    cs = [center(o) for o in ps]
    xs = [c.x for c in cs]
    mid = (min(xs) + max(xs)) / 2
    zmin = min(c.z for c in cs)
    piv = Vector((mid, 0, zmin + 0.4))
    a = EAT_CURVE[f]
    for o, c in zip(ps, cs):
        n = short(o, key)
        if n.startswith("leg"): continue
        k = max(0.0, min(1.0, (mid - c.x) / max(0.01, mid - min(xs))))
        if k <= 0.02: continue
        rot_about(o, piv, Vector((0, 1, 0)), -a * k * 1.2)
        o.matrix_local = Matrix.Translation(Vector((-a * k * 0.5, 0, 0))) @ o.matrix_local

_render_char_v1 = render_char
def render_char(key, rotz, frames, outdir, samples, variant="", hide_parts=(), attack=False):
    if key not in V2E:
        return _render_char_v1(key, rotz, frames, outdir, samples, variant, hide_parts, attack)
    # 与 v1 相同的取景，但额外渲染 4 帧啃咬
    sc = bpy.context.scene
    root = GM["build"](key, (0, 0, 0), 0.0)
    for o in parts_of(root):
        if short(o, key) in hide_parts: o.hide_render = True
    prep(root, key)
    for o in parts_of(root):
        for ms in o.material_slots: enhance_mat(ms.material, False)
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
    m = 0.4
    u0, u1, v0, v1 = min(us) - m, max(us) + m, min(vs) - m, max(vs) + m
    W = int(math.ceil((u1 - u0) * SPR_PPU / 2) * 2); H = int(math.ceil((v1 - v0) * SPR_PPU / 2) * 2)
    cu = (u0 + u1) / 2; cv = (v0 + v1) / 2
    cam = ortho_cam("SprCam", cu, cv, max(W, H) / SPR_PPU, (W, H))
    root.rotation_euler = (0, 0, math.radians(rotz))
    sc.cycles.samples = samples
    ax = W / 2 + (0 - cu) * SPR_PPU; ay = H / 2 - (0 - cv) * SPR_PPU
    base = {o.name: o.matrix_local.copy() for o in parts_of(root)}
    def shot(fn):
        sc.render.filepath = os.path.join(outdir, fn)
        bpy.ops.render.render(write_still=True)
    names, eats = [], []
    for f in range(frames):
        for o in parts_of(root): o.matrix_local = base[o.name].copy()
        if frames > 1: pose(root, key, f, frames)
        fn = "%s%s_%d.png" % (key, variant, f); shot(fn); names.append(fn)
    if frames > 1 and key not in GM.get("V2_NOEAT", ()):
        for f in range(EAT_N):
            for o in parts_of(root): o.matrix_local = base[o.name].copy()
            eat_pose(root, key, f)
            fn = "%s%s_eat%d.png" % (key, variant, f); shot(fn); eats.append(fn)
    bpy.data.objects.remove(cam, do_unlink=True)
    for o in list(root.children_recursive) + [root]:
        bpy.data.objects.remove(o, do_unlink=True)
    return {"frames": names, "atk": eats, "anchor": [round(ax, 1), round(ay, 1)], "size": [W, H]}

def do_v2test(keys, samples=10):
    GM["reset"]()
    sprite_world(samples)
    outdir = os.path.join(GA, "test_v2"); os.makedirs(outdir, exist_ok=True)
    for k in keys:
        kind = GM["CHARS"][k][2]
        rz = ROT_KEY.get(k, ROT.get(kind, 30))
        if k in V2E:
            r = render_char(k, rz, 1, outdir, samples)
        else:
            r = _render_char_v1(k, rz, 1, outdir, samples)
        print("V2TEST", k, r["size"], flush=True)

if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] == ["v2test"]:
    do_v2test(sys.argv[sys.argv.index("--") + 2:], int(os.environ.get("GG_SAMPLES", "10")))
    sys.exit(0)

def do_sprites_v2(keys, samples=32):
    GM["reset"]()
    sprite_world(samples)
    outdir = os.path.join(GA, "sprites")
    os.makedirs(outdir, exist_ok=True)
    mf = os.path.join(outdir, "sprites_v2.json")
    meta = json.load(open(mf)) if os.path.exists(mf) else {}
    for key in keys:
        kind = GM["CHARS"][key][2]
        rz = ROT_KEY.get(key, ROT.get(kind, 30))
        n = IDLE_N if key in PLANTS else WALK_N
        meta[key] = render_char(key, rz, n, outdir, samples, attack=(key in SHOOTERS))
        json.dump(meta, open(mf, "w"), indent=1)
        print("SPRITE", key, meta[key]["size"], flush=True)
        for var, hide in GM.get("V2_VARIANTS", {}).get(key, []):
            meta[key + var] = render_char(key, rz, n, outdir, samples, variant=var, hide_parts=hide)
            json.dump(meta, open(mf, "w"), indent=1)
            print("SPRITE", key + var, flush=True)

if "--" in sys.argv and sys.argv[sys.argv.index("--") + 1:][:1] == ["v2sprites"]:
    do_sprites_v2(sys.argv[sys.argv.index("--") + 2:] or list(V2P + V2E), int(os.environ.get("GG_SAMPLES", "32")))
    sys.exit(0)

