# -*- coding: utf-8 -*-
# v1.2 模型细节：在原有部件上直接“长”出真实几何细节（合并进宿主网格，跟着宿主一起动画）
#   植物：叶脉（主脉 + 侧脉，正反两面）、花瓣主脉 + 内层花瓣、茎节环
#   害虫：腿关节球和小脚、身体/腹部分节环、缺触角的补上触角
# 由 gg_game_assets.py 的 prep() 调用：detail_pass(root, key)
import bpy, bmesh, math
import numpy as np
from mathutils import Vector, Matrix

def _pca(V):
    c = V.mean(axis=0)
    X = V - c
    w, U = np.linalg.eigh(X.T @ X / max(1, len(V)))
    order = np.argsort(-w)
    return c, U[:, order]          # 列：主轴、次轴、法线（最短）

def _host_color(o):
    m = o.active_material
    if m and m.node_tree:
        b = m.node_tree.nodes.get("Principled BSDF")
        if b:
            return tuple(b.inputs["Base Color"].default_value)[:3]
    return (0.5, 0.7, 0.4)

_MATS = {}
def _mat(name, col, rough=0.55, emit=0.0):
    key = (name, tuple(round(c, 3) for c in col))
    if key in _MATS: return _MATS[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*col, 1.0)
    b.inputs["Roughness"].default_value = rough
    m.diffuse_color = (*col, 1.0)
    _MATS[key] = m
    return m

def _slot(o, m):
    mats = o.data.materials
    for i, mm in enumerate(mats):
        if mm == m: return i
    mats.append(m)
    return len(mats) - 1

def _tube(bm, pts, radius, mi, sides=6, taper=True, cap=True):
    """沿折线 pts 生成一根细管（局部坐标），加到 bmesh 里。"""
    if len(pts) < 2: return
    rings = []
    n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
        if d.length < 1e-9: d = Vector((0, 0, 1))
        d.normalize()
        a = d.orthogonal().normalized(); b2 = d.cross(a).normalized()
        r = radius * ((1.0 - 0.65 * i / (n - 1)) if taper else 1.0)
        ring = [bm.verts.new(p + (a * math.cos(2 * math.pi * k / sides) + b2 * math.sin(2 * math.pi * k / sides)) * r) for k in range(sides)]
        rings.append(ring)
    for i in range(n - 1):
        for k in range(sides):
            f = bm.faces.new((rings[i][k], rings[i][(k + 1) % sides], rings[i + 1][(k + 1) % sides], rings[i + 1][k]))
            f.material_index = mi; f.smooth = True
    if cap:
        for ring in (rings[0], rings[-1]):
            try:
                f = bm.faces.new(ring); f.material_index = mi; f.smooth = True
            except ValueError: pass

def _sphere(bm, c, r, mi, seg=8):
    res = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(4, seg // 2), radius=r)
    for v in res["verts"]: v.co += c
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mi; f.smooth = True

def _torus(bm, c, axis, R, r, mi, seg=20, sides=5):
    axis = axis.normalized(); a = axis.orthogonal().normalized(); b2 = axis.cross(a)
    pts = [c + (a * math.cos(2 * math.pi * i / seg) + b2 * math.sin(2 * math.pi * i / seg)) * R for i in range(seg + 1)]
    _tube(bm, pts, r, mi, sides=sides, taper=False, cap=False)

def _edit(o, fn):
    me = o.data
    bm = bmesh.new(); bm.from_mesh(me)
    fn(bm)
    bm.to_mesh(me); bm.free(); me.update()

def bake_scale(o):
    """把物体的缩放烘焙进网格（细节几何才不会被非等比缩放压扁）。"""
    sc = o.scale.copy()
    if abs(sc.x - 1) < 1e-4 and abs(sc.y - 1) < 1e-4 and abs(sc.z - 1) < 1e-4: return
    if o.data.users > 1: o.data = o.data.copy()
    o.data.transform(Matrix.Diagonal((sc.x, sc.y, sc.z, 1.0)))
    o.scale = (1.0, 1.0, 1.0)

def _verts(o):
    return np.array([v.co[:] for v in o.data.vertices], dtype=float)

def _surface_pt(V, c, U, t, lat, side, off):
    """叶面上 (主轴 t, 横向 lat) 处、side 一侧表面上的点（局部坐标）。"""
    P = V - c
    p1 = P @ U[:, 0]; p2 = P @ U[:, 1]; p3 = P @ U[:, 2]
    L = p1.max() - p1.min(); Wd = p2.max() - p2.min()
    d = ((p1 - t) / (0.08 * L)) ** 2 + ((p2 - lat) / (0.12 * Wd + 1e-6)) ** 2
    idx = np.argsort(d)[:6]
    h = (side * p3[idx]).max() * side
    q = c + U[:, 0] * t + U[:, 1] * lat + U[:, 2] * (h + side * off)
    return Vector(q.tolist())

def leaf_veins(o, light=True):
    bake_scale(o)
    V = _verts(o)
    if len(V) < 12: return
    c, U = _pca(V)
    P = V - c; p1 = P @ U[:, 0]; p2 = P @ U[:, 1]; p3 = P @ U[:, 2]
    L = p1.max() - p1.min(); Wd = p2.max() - p2.min(); T = p3.max() - p3.min()
    if L < 1e-4 or T > 0.75 * Wd: return            # 太厚（不是叶片）就跳过
    col = _host_color(o)
    vc = tuple(min(1.0, x * 1.5 + 0.12) for x in col) if light else tuple(x * 0.62 for x in col)
    mi = _slot(o, _mat("gg_vein", vc, 0.5))
    # 叶柄在哪头：离宿主原点（通常是茎的连接处）近的一头
    o0 = -c @ U[:, 0]
    sgn = 1.0 if o0 < 0 else -1.0
    t0 = p1.min() if sgn > 0 else p1.max()
    r = max(0.01, 0.024 * L)
    off = r * 0.6
    def lat_mid(t):
        sel = np.abs(p1 - t) < 0.08 * L
        return float(p2[sel].mean()) if sel.any() else 0.0
    def hw(t):
        sel = np.abs(p1 - t) < 0.08 * L
        return float((p2[sel].max() - p2[sel].min()) / 2) if sel.any() else 0.0
    def build(bm):
        for side in (1.0, -1.0):
            ts = [t0 + sgn * L * k for k in np.linspace(0.08, 0.9, 9)]
            mid = [_surface_pt(V, c, U, t, lat_mid(t), side, off) for t in ts]
            _tube(bm, mid, r, mi)
            for k in (0.3, 0.5, 0.7):
                tb = t0 + sgn * L * k
                for s2 in (1.0, -1.0):
                    pts = []
                    for u in np.linspace(0.0, 1.0, 5):
                        tt = tb + sgn * L * 0.16 * u
                        ll = lat_mid(tt) + s2 * hw(tt) * 0.62 * u
                        pts.append(_surface_pt(V, c, U, tt, ll, side, off * 0.8))
                    _tube(bm, pts, r * 0.62, mi)
    _edit(o, build)

def stem_rings(o, n=2):
    bake_scale(o)
    V = _verts(o)
    if len(V) < 12: return
    c, U = _pca(V)
    P = V - c; p1 = P @ U[:, 0]
    L = p1.max() - p1.min()
    col = _host_color(o)
    mi = _slot(o, _mat("gg_node", tuple(x * 0.78 for x in col), 0.6))
    def build(bm):
        for k in range(n):
            t = p1.min() + L * (k + 1) / (n + 1)
            sel = np.abs(p1 - t) < 0.06 * L
            if not sel.any(): continue
            Q = P[sel] - np.outer(P[sel] @ U[:, 0], U[:, 0])
            R = float(np.linalg.norm(Q, axis=1).max()) * 1.02
            cc = Vector((c + U[:, 0] * t + Q.mean(axis=0)).tolist())
            _torus(bm, cc, Vector(U[:, 0].tolist()), R, max(0.008, R * 0.22), mi)
    _edit(o, build)

def body_segments(o, n=3, dark=0.72):
    bake_scale(o)
    V = _verts(o)
    if len(V) < 20: return
    c, U = _pca(V)
    P = V - c; p1 = P @ U[:, 0]
    L = p1.max() - p1.min()
    col = _host_color(o)
    mi = _slot(o, _mat("gg_seg", tuple(x * dark for x in col), 0.45))
    def build(bm):
        for k in range(n):
            t = p1.min() + L * (0.22 + 0.56 * k / max(1, n - 1))
            sel = np.abs(p1 - t) < 0.05 * L
            if sel.sum() < 4: continue
            Q = P[sel] - np.outer(P[sel] @ U[:, 0], U[:, 0])
            R = float(np.linalg.norm(Q, axis=1).mean()) * 1.0
            cc = Vector((c + U[:, 0] * t).tolist())
            _torus(bm, cc, Vector(U[:, 0].tolist()), R, max(0.01, R * 0.06), mi, seg=24)
    _edit(o, build)

def leg_joints(o):
    bake_scale(o)
    V = _verts(o)
    if len(V) < 8: return
    c, U = _pca(V)
    P = V - c; p1 = P @ U[:, 0]
    L = p1.max() - p1.min()
    # 横截面半径：取中段附近顶点到中心线的距离（腿是弯的，所以按局部切片算）
    sel = np.abs(p1 - np.median(p1)) < 0.08 * L
    Pm = P[sel] if sel.sum() >= 3 else P
    cm = Pm.mean(axis=0)
    rad = float(np.median(np.linalg.norm(Pm - cm, axis=1)))
    rad = min(rad, 0.05 * L) if L > 0 else rad
    c = cm + c
    col = _host_color(o)
    mi = _slot(o, _mat("gg_joint", tuple(x * 0.8 for x in col), 0.4))
    lo = c + U[:, 0] * p1.min(); hi = c + U[:, 0] * p1.max()
    foot = lo if lo[2] < hi[2] else hi
    def build(bm):
        _sphere(bm, Vector(c.tolist()), rad * 1.3, mi)                       # 膝关节
        _sphere(bm, Vector(foot.tolist()), rad * 1.15, mi)                    # 小脚
    _edit(o, build)

def add_antennae(head, key):
    bake_scale(head)
    V = _verts(head)
    if len(V) < 8: return
    # 害虫朝 -x：取头部前上方
    front = V[:, 0].min(); top = V[:, 2].max()
    yr = (V[:, 1].max() - V[:, 1].min()) * 0.22
    col = _host_color(head)
    mi = _slot(head, _mat("gg_ant", tuple(x * 0.55 for x in col), 0.5))
    def build(bm):
        for s in (-1, 1):
            p0 = Vector((front * 0.5, s * yr, top * 0.96))
            pts = [p0 + Vector((-0.18 * u - 0.12 * u * u, s * 0.08 * u, 0.32 * u - 0.05 * u * u)) for u in np.linspace(0, 1, 7)]
            _tube(bm, pts, 0.028, mi)
            _sphere(bm, pts[-1], 0.05, mi)
    _edit(head, build)

def petal_layer(petals, center_obj):
    """在花瓣内侧再长一层小一点、颜色更浅、错开半个角度的花瓣。"""
    if len(petals) < 3: return
    for p in petals:
        bake_scale(p)
    bpy.context.view_layer.update()
    cw = [sum((p.matrix_world @ v.co for v in p.data.vertices), Vector()) / max(1, len(p.data.vertices)) for p in petals]
    C = np.array([x[:] for x in cw])
    cc, U = _pca(C)
    nrm = Vector(U[:, 2].tolist())
    if center_obj is not None:
        fc = sum((center_obj.matrix_world @ Vector(b) for b in center_obj.bound_box), Vector()) / 8.0
    else:
        fc = Vector(cc.tolist())
    # 法线朝向镜头外侧（远离花茎）
    rot = Matrix.Rotation(math.pi / len(petals), 4, nrm)
    done = set()
    for p in petals:
        if p.data.name in done: continue
        done.add(p.data.name)
        col = _host_color(p)
        mi = _slot(p, _mat("gg_petal2", tuple(min(1.0, x * 1.12 + 0.08) for x in col), 0.5))
        W = p.matrix_world; Wi = W.inverted()
        T = Wi @ Matrix.Translation(fc) @ rot @ Matrix.Scale(0.72, 4) @ Matrix.Translation(-fc + nrm * 0.04) @ W
        def build(bm, T=T, mi=mi):
            src = list(bm.faces)
            vmap = {}
            for f in src:
                vs = []
                for v in f.verts:
                    if v not in vmap: vmap[v] = bm.verts.new(T @ v.co)
                    vs.append(vmap[v])
                try:
                    nf = bm.faces.new(vs); nf.material_index = mi; nf.smooth = True
                except ValueError: pass
        _edit(p, build)

LEAFY = ("leaf", "leaf_l", "leaf_r", "base_leaf", "stem_leaf", "whip_leaf", "frond", "leaflet")
PETALS = ("petal", "petal_in")
STEMS = ("stem", "stem_b", "baby_stem", "stalk", "vine")
LEGS = ("leg", "leg_f", "leg_m", "shin", "proleg")
SEGMENT_PARTS = {"ant": ["abdomen"], "aphid": ["body"], "moth": ["body"], "hopper": ["body"], "king": ["body"],
    "weevil": ["body"], "thief": ["abdomen"], "mole": ["abdomen"], "leafbug": ["body"], "medic": ["under"],
    "beetle": ["under"], "ladybug": ["under"], "dragonfly": ["thorax"], "spider": ["abdomen"]}
NEED_ANTENNAE = ("beetle", "weevil")

def detail_pass(root, key, plants=()):
    parts = [o for o in root.children_recursive if o.type == 'MESH']
    def short(o): return o.name[len(key) + 1:].split(".")[0]
    by = {}
    for o in parts: by.setdefault(short(o), []).append(o)
    done = set()
    def once(o):
        if o.data.name in done: return False
        done.add(o.data.name); return True
    if key in plants:
        for n in LEAFY:
            for o in by.get(n, []):
                if once(o): leaf_veins(o, light=True)
        pet = [o for n in PETALS for o in by.get(n, [])]
        for o in pet:
            if once(o): leaf_veins(o, light=True)
        outer = by.get("petal", [])
        if len(outer) >= 4:
            ctr = (by.get("dewdrop") or by.get("core") or [None])[0]
            # 双生露花有两朵花：按离哪朵花心近分组
            if key == "twin" and len(by.get("dewdrop", [])) >= 2:
                for d in by["dewdrop"][:2]:
                    dc = d.matrix_world.translation
                    grp = [p for p in outer if (p.matrix_world.translation - dc).length < 1.2]
                    petal_layer(grp, d)
            else:
                petal_layer(outer, ctr)
        for n in STEMS:
            for o in by.get(n, []):
                if once(o): stem_rings(o, 2)
    else:
        for n in LEGS:
            for o in by.get(n, []):
                if once(o): leg_joints(o)
        for n in SEGMENT_PARTS.get(key, []):
            for o in by.get(n, []):
                if once(o): body_segments(o, 3)
        if key in NEED_ANTENNAE and by.get("head"):
            add_antennae(by["head"][0], key)
