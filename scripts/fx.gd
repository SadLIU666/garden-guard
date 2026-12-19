extends Node2D
# 一次性特效：击中火花、爆炸、冰晶碎片、电弧、水花、死亡爆散、伤害数字等

var kind := "pop"
var t := 0.0
var dur := 0.35
var seeds: Array = []
var col := Color.WHITE
var text := ""
var pts: PackedVector2Array = PackedVector2Array()
var amount := 1.0
var branches: Array = []
var sheet := ""          # v1.2 逐帧特效名
var sheet_fps := 15.0
var sheet_scale := 1.0
var sheet_off := Vector2.ZERO
var zap_seed := 0

const ADD_KINDS := ["blast_glow", "bolt", "spark", "fire", "whip", "sparkle", "muzzle", "beam"]
static var _tex := {}
static var _add_mat: CanvasItemMaterial

# 程序生成的柔光 / 火焰 / 烟雾贴图（只生成一次）
static func tex(n: String) -> Texture2D:
	if _tex.has(n):
		return _tex[n]
	var t2: Texture2D
	if n == "smoke":
		var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
		var nz := FastNoiseLite.new()
		nz.seed = 7
		nz.frequency = 0.06
		for y in 96:
			for x in 96:
				var d := Vector2(x - 47.5, y - 47.5).length() / 47.5
				var fall := clampf(1.0 - d, 0.0, 1.0)
				var v := clampf(fall * 1.6 * (0.65 + 0.5 * nz.get_noise_2d(x, y)), 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, v * v))
		t2 = ImageTexture.create_from_image(img)
	else:
		var g := Gradient.new()
		match n:
			"glow":
				g.set_color(0, Color(1, 1, 1, 1))
				g.set_color(1, Color(1, 1, 1, 0))
				g.add_point(0.25, Color(1, 1, 1, 0.75))
				g.add_point(0.6, Color(1, 1, 1, 0.18))
			"flame":
				g.set_color(0, Color(1, 1, 0.85, 1))
				g.set_color(1, Color(0.8, 0.15, 0.0, 0))
				g.add_point(0.3, Color(1, 0.8, 0.3, 0.95))
				g.add_point(0.65, Color(1, 0.4, 0.05, 0.5))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 128
		gt.height = 128
		t2 = gt
	_tex[n] = t2
	return t2

func _tx(n: String, c: Vector2, r: float, cl: Color, rot: float = 0.0) -> void:
	if rot != 0.0:
		draw_set_transform(c, rot, Vector2.ONE)
		draw_texture_rect(tex(n), Rect2(-Vector2(r, r), Vector2(r, r) * 2.0), false, cl)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(tex(n), Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, cl)

func _ready() -> void:
	if kind == "boom":
		kind = "blast"
		# v1.2：叠一层 Blender 渲染的逐帧爆炸（爆浆莓用紫红色那套）
		var nm := "berry" if (col.r > 0.8 and col.g < 0.4 and col.b > 0.35) else "boom"
		if not (G.fx_tex.get(nm, []) as Array).is_empty():
			var sh = get_script().new()
			sh.kind = "sheet"
			sh.sheet = nm
			sh.sheet_scale = 1.05 * amount
			sh.sheet_off = Vector2(0, -58) * amount
			add_child(sh)
			sheet = nm
	if ADD_KINDS.has(kind):
		if _add_mat == null:
			_add_mat = CanvasItemMaterial.new()
			_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = _add_mat
	if kind == "blast":
		var glow = get_script().new()
		glow.kind = "blast_glow"
		glow.col = col
		glow.amount = amount
		add_child(glow)
	if kind == "sheet":
		var fr: Array = G.fx_tex.get(sheet, [])
		dur = float(maxi(1, fr.size())) / sheet_fps
	zap_seed = randi() % 6
	match kind:
		"sheet": pass
		"blast": dur = 1.3
		"blast_glow": dur = 0.8
		"whip": dur = 0.3
		"boom": dur = 0.9
		"fire": dur = 0.45
		"dust": dur = 0.45
		"ice": dur = 0.4
		"spark": dur = 0.25
		"bolt": dur = 0.28
		"splash": dur = 0.4
		"death": dur = 0.55
		"muzzle": dur = 0.1
		"num": dur = 0.7
		"shield": dur = 0.3
		"shards": dur = 0.6
		"web": dur = 0.45
		"ring": dur = 0.6
		"sparkle": dur = 0.45
		"leaves": dur = 0.7
		"lash": dur = 0.22
		"beam": dur = 0.32
		"cloud": dur = 0.9
		"chew": dur = 0.3
		"skill_tag": dur = 1.65
		"ultra_beam": dur = 0.65
		"ice_pillars": dur = 0.95
		"emp_wave": dur = 0.85
		"wind_gust": dur = 0.85
		"cross_fire": dur = 0.9
		"spike_wave": dur = 0.8
		"whirlpool": dur = 1.0
		_: dur = 0.3
	var n := 14
	for i in n:
		var a := randf() * TAU
		seeds.append([Vector2(cos(a), sin(a)) * randf_range(0.4, 1.0), randf_range(0.6, 1.2), randf() * TAU])
	if kind == "bolt":
		_jag()

func _branches() -> void:
	branches.clear()
	for i in 3:
			if pts.size() > 4:
				var st := randi_range(1, pts.size() - 3)
				var a: Vector2 = pts[st]
				var br := PackedVector2Array([a])
				var dir := Vector2.from_angle(randf() * TAU) * 14.0
				for j in 3:
					a += dir + Vector2(randf_range(-8, 8), randf_range(-8, 8))
					br.append(a)
				branches.append(br)

var anchors: PackedVector2Array = PackedVector2Array()
func _jag() -> void:
	anchors = pts.duplicate()
	# 把电弧折线随机化（相对本节点坐标）
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var segs := maxi(3, int(a.distance_to(b) / 22.0))
		var nrm := (b - a).normalized().orthogonal()
		for s in segs:
			var k := float(s) / float(segs)
			out.append(a.lerp(b, k) + nrm * (randf_range(-12, 12) if s > 0 else 0.0))
	if pts.size() > 0:
		out.append(pts[pts.size() - 1])
	pts = out
	_branches()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if t >= dur:
		queue_free()

func _draw() -> void:
	var k := clampf(t / dur, 0.0, 1.0)
	var ik := 1.0 - k
	match kind:
		"sheet":
			# 逐帧播放，不做淡入淡出、不混合相邻帧
			var fr2: Array = G.fx_tex.get(sheet, [])
			if fr2.is_empty():
				return
			var fi := mini(int(t * sheet_fps), fr2.size() - 1)
			var tx: Texture2D = fr2[fi]
			var sz := tx.get_size() * sheet_scale
			draw_texture_rect(tx, Rect2(sheet_off - sz * 0.5, sz), false)
		"blast":
			# 地面焦痕
			draw_set_transform(Vector2(0, 26), 0.0, Vector2(1.0, 0.32))
			draw_circle(Vector2.ZERO, 70.0 + 30.0 * minf(1.0, k * 4.0), Color(0.12, 0.08, 0.05, 0.45 * ik))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 翻滚的烟团
			for i in 12:
				var sd: Array = seeds[i]
				var d: Vector2 = sd[0]
				var p2: Vector2 = Vector2(d.x * 120.0, d.y * 50.0) * sqrt(k) + Vector2(0, -70.0 * k * float(sd[1]))
				var rr := (26.0 + 46.0 * k) * float(sd[1]) * amount
				var a2 := clampf(k * 8.0, 0.0, 1.0) * clampf((1.0 - k) * 1.5, 0.0, 0.85) * (0.35 if sheet != "" else 1.0)
				var gc := 0.22 + 0.16 * float(sd[1])
				_tx("smoke", p2, rr, Color(gc, gc * 0.92, gc * 0.85, a2), float(sd[2]) + k * 1.5)
			# 碎屑
			for i in 10:
				var sd2: Array = seeds[i]
				var v: Vector2 = sd2[0] * Vector2(260, 200) * float(sd2[1])
				var p3: Vector2 = Vector2(v.x * k, -absf(v.y) * k + 420.0 * k * k)
				if k < 0.75:
					var rot: float = float(sd2[2]) + k * 12.0
					var r3 := 4.0 + 3.0 * float(sd2[1])
					draw_colored_polygon(PackedVector2Array([p3 + Vector2(-r3, -r3 * 0.5).rotated(rot), p3 + Vector2(r3, -r3 * 0.3).rotated(rot), p3 + Vector2(0, r3).rotated(rot)]), Color(0.3, 0.2, 0.12, 1.0 - k / 0.75))
		"blast_glow":
			var e := ik * ik
			_tx("glow", Vector2.ZERO, (90.0 + 200.0 * sqrt(k)) * amount, Color(1.0, 0.6, 0.25, 0.5 * e))
			_tx("glow", Vector2.ZERO, (40.0 + 60.0 * k) * amount, Color(1, 0.95, 0.8, 0.8 * ik * ik * ik))
			for i in seeds.size():
				var sd3: Array = seeds[i]
				var p4: Vector2 = Vector2(sd3[0].x * 120.0, sd3[0].y * 70.0) * sqrt(k) * amount + Vector2(0, -40.0 * k)
				var r4: float = (30.0 + 50.0 * float(sd3[1])) * (0.5 + k) * amount
				_tx("flame", p4, r4, Color(1, 0.85, 0.7, ik * 0.55), float(sd3[2]))
			# 冲击波
			draw_set_transform(Vector2(0, 20), 0.0, Vector2(1.0, 0.35))
			draw_arc(Vector2.ZERO, (50.0 + 260.0 * k) * amount, 0, TAU, 48, Color(1, 0.9, 0.6, 0.8 * ik), 10.0 * ik + 1.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# 火星
			for i in seeds.size():
				var sd4: Array = seeds[i]
				var dir: Vector2 = sd4[0]
				var a5: Vector2 = dir * 200.0 * k * float(sd4[1]) * amount + Vector2(0, 160.0 * k * k)
				draw_line(a5, a5 - dir * 18.0 * ik, Color(1, 0.8, 0.3, ik), 3.0)
		"whip":
			# 藤鞭划过的弧光
			var sweep := clampf(k * 1.6, 0.0, 1.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(amount, 1.0))
			var poly := PackedVector2Array()
			var cols := PackedColorArray()
			var n2 := 14
			for i in n2 + 1:
				var u := float(i) / float(n2)
				var ang := lerpf(-1.4, 1.4, u * sweep)
				poly.append(Vector2(cos(ang) * 64.0 + 20.0, sin(ang) * 48.0))
				cols.append(Color(0.6, 1.0, 0.4, 0.0 if i == 0 else ik * u))
			for i in range(n2, -1, -1):
				var u2 := float(i) / float(n2)
				var ang2 := lerpf(-1.4, 1.4, u2 * sweep)
				poly.append(Vector2(cos(ang2) * 44.0 + 20.0, sin(ang2) * 30.0))
				cols.append(Color(0.9, 1.0, 0.6, 0.0 if i == 0 else ik * u2 * 0.6))
			if sweep > 0.05:
				draw_polygon(poly, cols)
			_tx("glow", Vector2(60, 0), 34.0 * ik, Color(0.6, 1.0, 0.4, 0.6 * ik))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"pop":
			draw_circle(Vector2.ZERO, 14.0 * (0.4 + k), Color(1, 1, 1, 0.5 * ik))
			for s in seeds.slice(0, 7):
				draw_circle(s[0] * 26.0 * k, 4.0 * ik + 0.5, Color(col.r, col.g, col.b, ik))
		"ice":
			# v2.2：更碎的冰晶碎片
			draw_circle(Vector2.ZERO, 18.0 * (0.3 + k), Color(0.85, 0.97, 1.0, 0.4 * ik))
			for s in seeds:
				var p: Vector2 = s[0] * (34.0 + 28.0 * float(s[1])) * k + Vector2(0, 16.0 * k * k)
				var r: float = (5.0 + 4.0 * float(s[1])) * ik + 1.0
				var rot: float = s[2] + k * 9.0
				var tri := PackedVector2Array([p + Vector2(0, -r).rotated(rot), p + Vector2(r * 0.55, r * 0.7).rotated(rot), p + Vector2(-r * 0.55, r * 0.7).rotated(rot)])
				draw_colored_polygon(tri, Color(0.78, 0.96, 1.0, ik))
				draw_polyline(tri + PackedVector2Array([tri[0]]), Color(1, 1, 1, 0.55 * ik), 1.2)
		"dust":
			for s in seeds:
				draw_circle(Vector2(s[0].x * 44.0 * k, 30.0 - absf(s[0].y) * 16.0 * k), 7.0 * ik, Color(0.55, 0.42, 0.25, 0.75 * ik))
		"leaves":
			for s in seeds.slice(0, 9):
				var p: Vector2 = Vector2(s[0].x * 50.0 * k, -20.0 * s[1] * sin(k * PI) + 40.0 * k * k)
				var lc := Color(0.35, 0.7, 0.3, ik)
				var rot: float = s[2] + k * 8.0
				draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 0).rotated(rot), p + Vector2(0, -3).rotated(rot), p + Vector2(6, 0).rotated(rot), p + Vector2(0, 3).rotated(rot)]), lc)
		"fire":
			for s in seeds.slice(0, 7):
				var pf: Vector2 = Vector2(s[0].x * 26.0, -46.0 * k * float(s[1])) + Vector2(0, -6)
				_tx("flame", pf, (16.0 + 10.0 * float(s[1])) * (1.0 - 0.5 * k), Color(1, 1, 1, ik), float(s[2]))
			_tx("glow", Vector2.ZERO, 40.0 * ik, Color(1, 0.6, 0.2, 0.5 * ik))
			# v2.2：上升的火星
			for s in seeds:
				var em: Vector2 = Vector2(s[0].x * 38.0 * (0.4 + k), -20.0 - 70.0 * k * float(s[1]))
				draw_circle(em, 2.0 + 2.5 * ik * float(s[1]), Color(1.0, 0.75 + 0.2 * float(s[1]), 0.25, ik))
		"boom":
			var big := 1.0
			draw_circle(Vector2.ZERO, (40.0 + 120.0 * k) * big, Color(1.0, 0.45, 0.05, 0.45 * ik))
			draw_circle(Vector2.ZERO, (30.0 + 80.0 * k) * big, Color(1.0, 0.75, 0.2, 0.7 * ik))
			draw_circle(Vector2.ZERO, (18.0 + 30.0 * k) * big, Color(1.0, 1.0, 0.8, 0.9 * ik * ik))
			for s in seeds:
				var p: Vector2 = s[0] * 160.0 * big * sqrt(k)
				draw_circle(p, (14.0 * ik + 3.0) * big + 2.0, Color(1.0, 0.55 + 0.4 * s[1] - 0.4, 0.1, ik))
			if kind == "boom":
				for s in seeds.slice(0, 8):
					draw_circle(s[0] * 120.0 * k + Vector2(0, -30.0 * k), 16.0 * ik + 4.0, Color(0.35, 0.3, 0.3, 0.6 * ik))
				draw_arc(Vector2.ZERO, 60.0 + 110.0 * k, 0.0, TAU, 48, Color(1, 1, 0.8, ik), 6.0 * ik + 1.0)
		"spark":
			for s in seeds.slice(0, 6):
				var d: Vector2 = s[0]
				var a := d * 6.0
				var b := d * (10.0 + 26.0 * k)
				var mid := (a + b) * 0.5 + d.orthogonal() * randf_range(-5, 5)
				draw_polyline(PackedVector2Array([a, mid, b]), Color(0.75, 0.9, 1.0, ik), 2.0)
			_tx("glow", Vector2.ZERO, 26.0 * ik + 4.0, Color(0.6, 0.8, 1.0, 0.8 * ik))
		"bolt":
			if pts.size() >= 2:
				var flick := 0.6 + 0.4 * absf(sin(t * 70.0))
				for i in range(0, pts.size(), 2):
					_tx("glow", pts[i], 26.0, Color(0.45, 0.65, 1.0, 0.45 * ik * flick))
				var zt: Array = G.fx_tex.get("zap", [])
				if not zt.is_empty() and anchors.size() >= 2:
					var fi2 := int(t * 20.0)
					for i in anchors.size() - 1:
						var a6: Vector2 = anchors[i]
						var b6: Vector2 = anchors[i + 1]
						var ln := a6.distance_to(b6)
						if ln < 4.0:
							continue
						var tz: Texture2D = zt[(fi2 + zap_seed + i * 2) % zt.size()]
						draw_set_transform(a6, (b6 - a6).angle(), Vector2(ln / tz.get_width(), clampf(ln / 300.0, 0.45, 0.7)))
						draw_texture_rect(tz, Rect2(Vector2(0, -tz.get_height() * 0.5), tz.get_size()), false, Color(1, 1, 1, ik))
					draw_set_transform_matrix(Transform2D.IDENTITY)
				else:
					for br in branches:
						draw_polyline(br, Color(0.7, 0.85, 1.0, 0.7 * ik * flick), 2.0, true)
					draw_polyline(pts, Color(0.5, 0.75, 1.0, 0.35 * ik), 10.0, true)
					draw_polyline(pts, Color(0.75, 0.9, 1.0, ik * flick), 4.0, true)
					draw_polyline(pts, Color(1, 1, 1, ik), 1.6, true)
		"splash":
			draw_arc(Vector2.ZERO, 8.0 + 26.0 * k, 0, TAU, 24, Color(0.7, 0.9, 1.0, ik), 3.0 * ik + 0.5)
			for s in seeds.slice(0, 8):
				var p: Vector2 = Vector2(s[0].x * 36.0 * k, -26.0 * s[1] * sin(k * PI) + s[0].y * 6.0)
				draw_circle(p, 4.0 * ik + 1.0, Color(0.6, 0.85, 1.0, ik))
		"death":
			draw_circle(Vector2.ZERO, 10.0 + 34.0 * k * amount, Color(1, 1, 1, 0.55 * ik * ik))
			draw_arc(Vector2.ZERO, 14.0 + 44.0 * k * amount, 0, TAU, 32, Color(col.r, col.g, col.b, ik), 4.0 * ik + 0.5)
			for s in seeds:
				var p: Vector2 = s[0] * 60.0 * amount * sqrt(k) + Vector2(0, 30.0 * k * k)
				var c2 := col.lightened(0.3 * s[1] - 0.15)
				draw_circle(p, (6.0 * ik + 1.5) * minf(amount, 1.5), Color(c2.r, c2.g, c2.b, ik))
			for s in seeds.slice(0, 5):
				var p: Vector2 = s[0] * 40.0 * amount * k + Vector2(0, -20.0 * k)
				DUstar(p, 6.0 * ik + 1.0, Color(1, 1, 0.8, ik), s[2])
		"muzzle":
			draw_circle(Vector2.ZERO, 12.0 * (0.6 + k), Color(col.r, col.g, col.b, 0.8 * ik))
			draw_circle(Vector2.ZERO, 6.0, Color(1, 1, 1, ik))
			for i in 4:
				var a := float(i) * PI * 0.5 + PI * 0.25
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * (10.0 + 10.0 * k) + Vector2(6, 0), Color(1, 1, 1, ik), 2.0)
		"num":
			var f: Font = G.font_bold
			var y := -26.0 * k - 6.0
			var fs := 16 if amount < 1.5 else 20
			var a := 1.0 if k < 0.6 else (1.0 - k) / 0.4
			draw_string_outline(f, Vector2(-30, y), text, HORIZONTAL_ALIGNMENT_CENTER, 60, fs, 4, Color(0.1, 0.05, 0.05, 0.55 * a))
			draw_string(f, Vector2(-30, y), text, HORIZONTAL_ALIGNMENT_CENTER, 60, fs, Color(col.r, col.g, col.b, 0.9 * a))
		"shield":
			draw_arc(Vector2.ZERO, 10.0 + 14.0 * k, PI * 0.6, PI * 1.4, 12, Color(0.8, 0.95, 1.0, ik), 3.0)
			for s in seeds.slice(0, 5):
				draw_line(s[0] * 4.0, s[0] * (8.0 + 22.0 * k) + Vector2(-10.0 * k, 0), Color(1, 0.95, 0.6, ik), 2.0)
		"shards":
			for s in seeds:
				var p: Vector2 = Vector2(s[0].x * 70.0 * k - 20.0 * k, s[0].y * 30.0 * k - 40.0 * s[1] * sin(k * PI) + 50.0 * k * k)
				var rot: float = s[2] + k * 10.0
				var r: float = 7.0 * s[1]
				draw_colored_polygon(PackedVector2Array([p + Vector2(-r, -r * 0.4).rotated(rot), p + Vector2(r, -r * 0.6).rotated(rot), p + Vector2(r * 0.2, r).rotated(rot)]), Color(0.6, 0.75, 0.9, ik))
			draw_circle(Vector2.ZERO, 30.0 * k, Color(1, 1, 1, 0.5 * ik))
		"web":
			for i in 8:
				var a := float(i) * TAU / 8.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 40.0 * minf(1.0, k * 3.0), Color(1, 1, 1, 0.8 * ik), 1.5)
			draw_arc(Vector2.ZERO, 30.0 * minf(1.0, k * 3.0), 0, TAU, 8, Color(1, 1, 1, 0.7 * ik), 1.5)
		"ring":
			DUring(Vector2(0, 30), 30.0 + 160.0 * k, Color(col.r, col.g, col.b, 0.9 * ik), 12.0 * ik + 2.0)
			DUring(Vector2(0, 30), 20.0 + 110.0 * k, Color(1, 1, 1, 0.7 * ik), 5.0 * ik + 1.0)
			for s in seeds:
				draw_circle(Vector2(s[0].x * 150.0 * k, 30.0 - absf(s[0].y) * 50.0 * sin(k * PI)), 12.0 * ik + 3.0, Color(0.75, 0.62, 0.42, 0.85 * ik))
		"sparkle":
			for s in seeds.slice(0, 6):
				DUstar(s[0] * 34.0 * k, 8.0 * ik + 1.5, Color(col.r, col.g, col.b, ik), s[2] + k * 4.0)
		"beam":
			# 棱镜花：彩虹光束，逐渐收细
			var bw := 16.0 * ik + 2.0
			var rb := [Color(1.0, 0.45, 0.5), Color(1.0, 0.85, 0.4), Color(0.5, 1.0, 0.55), Color(0.45, 0.75, 1.0), Color(0.8, 0.5, 1.0)]
			for i in 5:
				var oy := (float(i) - 2.0) * bw * 0.32
				draw_line(Vector2(0, oy), Vector2(amount, oy), Color(rb[i].r, rb[i].g, rb[i].b, 0.75 * ik), bw * 0.34)
			draw_line(Vector2.ZERO, Vector2(amount, 0), Color(1, 1, 1, 0.9 * ik), bw * 0.25)
			_tx("glow", Vector2.ZERO, 30.0 * ik + 8.0, Color(1, 1, 1, 0.8 * ik))
		"cloud":
			# 孢雾菇：一团向前铺开的紫色孢子雾
			for s in seeds:
				var cx: float = (absf(s[0].x) * 0.8 + 0.2) * amount * minf(1.0, k * 2.2)
				var cy: float = s[0].y * 16.0 - 10.0 - k * 10.0
				var rr: float = 18.0 + absf(s[0].y) * 12.0 + k * 10.0
				draw_circle(Vector2(cx, cy), rr, Color(0.72, 0.58, 0.88, 0.32 * ik))
				draw_circle(Vector2(cx - 4, cy - 4), rr * 0.5, Color(0.88, 0.8, 0.98, 0.25 * ik))
		"chew":
			# 啃咬：小碎叶屑
			for s in seeds.slice(0, 5):
				var cp: Vector2 = Vector2(s[0].x * 18.0 * k, -10.0 * absf(s[0].y) * sin(k * PI) + 14.0 * k * k)
				draw_rect(Rect2(cp - Vector2(2.5, 1.5), Vector2(5, 3)), Color(0.45, 0.75, 0.3, ik))
		"lash":
			draw_arc(Vector2.ZERO, 28.0, -PI * 0.5, PI * 0.5, 16, Color(col.r, col.g, col.b, 0.35 * ik), 14.0 * ik + 2.0)
			draw_arc(Vector2.ZERO, 26.0, -PI * 0.5, PI * 0.5, 14, Color(0.85, 1.0, 0.6, ik), 6.0 * ik + 1.0)
			for s in seeds.slice(0, 6):
				draw_circle(Vector2(absf(s[0].x) * 34.0 * k + 10.0, s[0].y * 26.0 * k), 4.0 * ik + 0.5, Color(0.7, 1.0, 0.45, ik))
		"skill_tag":
			# v2.5.0 植物专属黄金花蜜大招名称浮字
			var f: Font = G.font_bold
			var rise := -28.0 - 44.0 * minf(1.0, k * 1.35)
			var a := clampf(k * 7.0, 0.0, 1.0) * (1.0 if k < 0.65 else clampf((1.0 - k) / 0.35, 0.0, 1.0))
			var tw := maxf(120.0, float(text.length()) * 17.5 + 26.0)
			var rc := Rect2(-tw * 0.5, rise - 24.0, tw, 30.0)
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.16, 0.09, 0.02, 0.88 * a)
			sb.border_color = Color(col.r, col.g, col.b, 0.96 * a)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(12)
			draw_style_box(sb, rc)
			draw_string_outline(f, Vector2(-tw * 0.5, rise - 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, tw, 16, 3, Color(0.08, 0.04, 0.01, 0.8 * a))
			draw_string(f, Vector2(-tw * 0.5, rise - 3.0), text, HORIZONTAL_ALIGNMENT_CENTER, tw, 16, Color(1.0, 0.97, 0.78, a))
		"ultra_beam":
			# v2.5.0 超宽全行能量激光柱（支持彩虹/翡翠/金白/星紫）
			var len_x := maxf(amount, 950.0)
			var bw := (34.0 + sin(k * PI) * 18.0) * ik + 4.0
			draw_line(Vector2.ZERO, Vector2(len_x, 0), Color(col.r, col.g, col.b, 0.28 * ik), bw * 1.9, true)
			draw_line(Vector2.ZERO, Vector2(len_x, 0), Color(col.r, col.g, col.b, 0.78 * ik), bw, true)
			draw_line(Vector2.ZERO, Vector2(len_x, 0), Color(1, 1, 0.95, 0.96 * ik), bw * 0.36, true)
			_tx("glow", Vector2.ZERO, 60.0 * ik + 14.0, Color(col.r, col.g, col.b, 0.9 * ik))
			for i in 10:
				var sx := len_x * (float(i) + 0.5) / 10.0
				DUstar(Vector2(sx, sin(float(i) * 2.1 + k * 14.0) * bw * 0.45), 9.0 * ik + 2.0, Color(1, 1, 0.92, ik), k * 8.0 + float(i))
		"ice_pillars":
			# v2.5.0 整行极寒冰棱贯穿阵
			var cnt := 9
			for i in cnt:
				var px := float(i) * 105.0 + 40.0
				var pop := clampf((k * 2.6 - float(i) * 0.08), 0.0, 1.0)
				var h := (58.0 + float(i % 3) * 16.0) * sin(pop * PI * 0.5) * ik
				if h > 2.0:
					var pts := PackedVector2Array([Vector2(px - 22, 18), Vector2(px, 18 - h), Vector2(px + 22, 18)])
					draw_colored_polygon(pts, Color(0.32, 0.86, 1.0, 0.78 * ik))
					draw_colored_polygon(PackedVector2Array([Vector2(px - 10, 18), Vector2(px, 18 - h * 0.92), Vector2(px + 4, 18)]), Color(0.88, 0.99, 1.0, 0.9 * ik))
					DUstar(Vector2(px, 18 - h), 8.0 * ik, Color(1, 1, 1, ik), k * 6.0)
		"emp_wave":
			# v2.5.0 全屏超载电磁脉冲环
			var rad := 40.0 + 620.0 * k
			draw_arc(Vector2.ZERO, rad, 0, TAU, 48, Color(0.28, 0.78, 1.0, 0.42 * ik), 22.0 * ik + 3.0)
			draw_arc(Vector2.ZERO, rad, 0, TAU, 48, Color(0.85, 0.97, 1.0, 0.92 * ik), 6.0 * ik + 1.5)
			for i in 12:
				var a := float(i) * TAU / 12.0 + k * 2.5
				var p1 := Vector2(cos(a), sin(a)) * (rad - 18.0)
				var p2 := Vector2(cos(a + 0.14), sin(a + 0.14)) * (rad + 14.0)
				draw_line(p1, p2, Color(1.0, 0.95, 0.45, ik), 3.0, true)
		"wind_gust":
			# v2.5.0 超级飓风/风笛青风丝带波
			for i in 6:
				var yy := (float(i) - 2.5) * 38.0
				var x0 := -40.0 + k * 920.0 - float(i % 2) * 80.0
				var pts := PackedVector2Array()
				for j in 10:
					var xx := x0 + float(j) * 28.0
					pts.append(Vector2(xx, yy + sin(float(j) * 0.8 + k * 14.0 + float(i)) * 12.0))
				draw_polyline(pts, Color(col.r, col.g, col.b, 0.65 * ik), 7.0 * ik + 1.5, true)
				draw_polyline(pts, Color(1, 1, 1, 0.78 * ik), 2.5 * ik + 0.5, true)
		"cross_fire":
			# v2.5.0 赤炎十字大爆破（整行+整列火海）
			var w := (52.0 * sin(minf(1.0, k * 2.2) * PI * 0.5)) * ik + 4.0
			draw_line(Vector2(-900, 0), Vector2(1000, 0), Color(1.0, 0.32, 0.08, 0.55 * ik), w * 1.5, true)
			draw_line(Vector2(-900, 0), Vector2(1000, 0), Color(1.0, 0.85, 0.25, 0.9 * ik), w * 0.55, true)
			draw_line(Vector2(0, -480), Vector2(0, 480), Color(1.0, 0.32, 0.08, 0.55 * ik), w * 1.5, true)
			draw_line(Vector2(0, -480), Vector2(0, 480), Color(1.0, 0.85, 0.25, 0.9 * ik), w * 0.55, true)
			_tx("glow", Vector2.ZERO, 130.0 * ik + 20.0, Color(1.0, 0.7, 0.2, 0.9 * ik))
		"spike_wave":
			# v2.5.0 整行黄金荆棘/根须地刺波
			for i in 9:
				var px := float(i) * 95.0 + 30.0
				var h := 44.0 * sin(clampf(k * 2.4 - float(i) * 0.07, 0.0, 1.0) * PI)
				if h > 2.0:
					draw_colored_polygon(PackedVector2Array([Vector2(px - 14, 18), Vector2(px, 18 - h), Vector2(px + 14, 18)]), Color(col.r, col.g, col.b, 0.92 * ik))
					draw_colored_polygon(PackedVector2Array([Vector2(px - 6, 18), Vector2(px, 18 - h * 0.85), Vector2(px + 2, 18)]), Color(1, 0.98, 0.78, 0.85 * ik))
		"whirlpool":
			# v2.5.0 深渊巨漩/珊瑚旋涡
			for i in 4:
				var rr := (26.0 + float(i) * 26.0) * (0.65 + 0.45 * sin(k * PI))
				draw_set_transform(Vector2(0, 12), k * 9.0 + float(i) * 0.9, Vector2(1.0, 0.45))
				draw_arc(Vector2.ZERO, rr, 0, PI * 1.45, 24, Color(col.r, col.g, col.b, 0.8 * ik), 6.0 * ik + 1.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func DUstar(c: Vector2, r: float, cl: Color, rot: float) -> void:
	var p := PackedVector2Array()
	for i in 8:
		var rr := r if i % 2 == 0 else r * 0.38
		var a := rot + PI * float(i) / 4.0
		p.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(p, cl)

func DUring(c: Vector2, r: float, cl: Color, w: float) -> void:
	var p := PackedVector2Array()
	for i in 33:
		var a := TAU * float(i) / 32.0
		p.append(c + Vector2(cos(a) * r, sin(a) * r * 0.3))
	draw_polyline(p, cl, w, true)
