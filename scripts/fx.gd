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

const ADD_KINDS := ["blast_glow", "bolt", "spark", "fire", "whip", "sparkle", "muzzle", "beam", "prism_refract", "rail_beam", "stardust_beams", "volt_chain", "lantern_flash", "hex_shield", "bamboo_qi", "crossbow_burst", "bell_chime"]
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
		"chew": dur = 0.34
		"hit_debris": dur = 0.48
		"bite_burst": dur = 0.36
		"banter": dur = 1.45
		"skill_tag": dur = 1.65
		"ultra_beam": dur = 0.65
		"ice_pillars": dur = 0.95
		"emp_wave": dur = 0.85
		"wind_gust": dur = 0.85
		"cross_fire": dur = 0.9
		"spike_wave": dur = 0.8
		"whirlpool": dur = 1.0
		"nectar_aura": dur = 1.0
		"prism_refract": dur = 0.85
		"rail_beam": dur = 0.78
		"stardust_beams": dur = 0.92
		"twin_fountain": dur = 1.05
		"frost_veil": dur = 1.35
		"mint_cyclone": dur = 1.15
		"volt_chain": dur = 0.65
		"lantern_flash": dur = 1.10
		"dizzy_stars": dur = 1.50
		"aloe_droplets": dur = 0.95
		"petal_rain": dur = 1.60
		"vine_wrap": dur = 1.10
		"hex_shield": dur = 1.25
		"basalt_runes": dur = 1.20
		"ground_crack": dur = 1.85
		"honey_pour": dur = 1.00
		"hive_open": dur = 0.95
		"bamboo_qi": dur = 0.85
		"crossbow_burst": dur = 0.60
		"water_drag": dur = 1.15
		"jaw_chomp": dur = 0.85
		"coral_ring": dur = 1.00
		"flute_vortex": dur = 1.05
		"butterfly_mist": dur = 1.45
		"spore_swamp": dur = 1.55
		"bell_chime": dur = 1.00
		"lingering_ice": dur = 2.00
		"lingering_scorch": dur = 2.00
		"lingering_vines": dur = 1.80
		"lingering_petals": dur = 1.80
		"lingering_stardust": dur = 1.80
		"lingering_water": dur = 1.65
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
			# 啃咬：旋转小碎叶屑
			for s in seeds.slice(0, 4):
				var cp: Vector2 = Vector2(s[0].x * 24.0 * k, -14.0 * (0.45 + absf(s[0].y)) * sin(k * PI) + 18.0 * k * k)
				var rot: float = s[2] + k * 7.5
				var sz: float = (1.0 - 0.35 * k) * 4.2
				draw_colored_polygon(PackedVector2Array([cp + Vector2(-sz, 0).rotated(rot), cp + Vector2(0, -sz * 0.52).rotated(rot), cp + Vector2(sz, 0).rotated(rot), cp + Vector2(0, sz * 0.52).rotated(rot)]), Color(col.r, col.g, col.b, ik))
		"hit_debris":
			# 植物受击 6 类差异化轻量碎屑（2~4 片，抛物线 + 缩放淡出）
			var cnt := 4 if text != "armor" else 3
			for s in seeds.slice(0, cnt):
				var vx: float = s[0].x * (30.0 if text == "fire" or text == "electric" else 26.0)
				var arc_h: float = (18.0 + absf(s[0].y) * 14.0) * sin(k * PI)
				var grav: float = (-16.0 * k if text == "fire" else 24.0 * k * k)
				var dp := Vector2(vx * k, -arc_h + grav)
				var sc := (1.0 - 0.45 * k)
				var rot: float = s[2] + k * 8.5
				match text:
					"armor":
						# 硬壳碎甲片 + 金石反震星芒
						var sz := 4.5 * sc
						draw_colored_polygon(PackedVector2Array([dp + Vector2(-sz, -sz * 0.5).rotated(rot), dp + Vector2(sz, -sz * 0.3).rotated(rot), dp + Vector2(sz * 0.6, sz * 0.7).rotated(rot), dp + Vector2(-sz * 0.7, sz * 0.5).rotated(rot)]), Color(col.r, col.g, col.b, ik))
						DUstar(dp * 0.6, 5.5 * ik, Color(1.0, 0.96, 0.72, 0.85 * ik), rot)
					"frost":
						# 淡蓝棱形冰晶碎屑
						var sz := 5.2 * sc
						draw_colored_polygon(PackedVector2Array([dp + Vector2(0, -sz).rotated(rot), dp + Vector2(sz * 0.55, 0).rotated(rot), dp + Vector2(0, sz).rotated(rot), dp + Vector2(-sz * 0.55, 0).rotated(rot)]), Color(col.r, col.g, col.b, 0.92 * ik))
						draw_circle(dp, 1.8 * sc, Color(1, 1, 1, 0.85 * ik))
					"fire":
						# 炽热火星爆溅
						draw_circle(dp, 4.4 * sc, Color(col.r, col.g, col.b, 0.9 * ik))
						draw_circle(dp, 2.2 * sc, Color(1.0, 0.96, 0.65, ik))
					"electric":
						# 高频电弧火花折线
						var dir := Vector2(cos(rot), sin(rot)) * (8.5 * sc)
						var perp := Vector2(-dir.y, dir.x) * 0.35
						draw_polyline(PackedVector2Array([dp - dir * 0.5, dp + perp, dp + dir]), Color(col.r, col.g, col.b, ik), 2.2, true)
						draw_circle(dp, 2.0 * sc, Color(1.0, 1.0, 0.85, ik))
					"water":
						# 晶莹水珠/露滴飞溅
						var r := 4.3 * sc
						draw_circle(dp, r, Color(col.r, col.g, col.b, 0.88 * ik))
						draw_circle(dp + Vector2(-r * 0.3, -r * 0.3), r * 0.36, Color(1, 1, 1, 0.9 * ik))
					_:
						# 迷你绿叶/花瓣碎屑
						var sz := 5.4 * sc
						draw_colored_polygon(PackedVector2Array([dp + Vector2(-sz, 0).rotated(rot), dp + Vector2(0, -sz * 0.55).rotated(rot), dp + Vector2(sz, 0).rotated(rot), dp + Vector2(0, sz * 0.55).rotated(rot)]), Color(col.r, col.g, col.b, 0.95 * ik))
						draw_line(dp + Vector2(-sz * 0.7, 0).rotated(rot), dp + Vector2(sz * 0.7, 0).rotated(rot), Color(1, 1, 1, 0.35 * ik), 1.0)
		"bite_burst":
			# 重甲/Boss 咬合冲击波 + 碎屑爆发
			var rr := (12.0 + 26.0 * k) * maxf(amount, 0.8)
			draw_arc(Vector2.ZERO, rr, PI * 0.65, PI * 1.35, 12, Color(col.r, col.g, col.b, 0.85 * ik), 3.6 * ik + 1.0)
			draw_arc(Vector2.ZERO, rr * 0.7, PI * 0.72, PI * 1.28, 10, Color(1.0, 0.96, 0.78, 0.9 * ik), 2.2 * ik + 0.5)
			for s in seeds.slice(0, 5):
				var bp: Vector2 = s[0] * (10.0 + 26.0 * k) * maxf(amount, 0.8)
				draw_line(bp * 0.5, bp, Color(col.r, col.g, col.b, ik), 2.4 * ik + 0.6)
		"banter":
			# 漫画感俏皮随机受击/啃咬飘字（紧凑圆角气泡 + 深色描边 + 弹性缩放 + 轻柔上浮）
			var f: Font = G.font_bold
			var is_boss_tag := amount >= 1.5
			var fs := 15 if is_boss_tag else 13
			var pop := 1.0
			if k < 0.14:
				pop = lerpf(0.52, 1.14, k / 0.14)
			elif k < 0.24:
				pop = lerpf(1.14, 1.0, (k - 0.14) / 0.10)
			var a := clampf(k * 9.0, 0.0, 1.0) * (1.0 if k < 0.68 else clampf((1.0 - k) / 0.32, 0.0, 1.0))
			var rise := -22.0 * minf(1.0, k * 1.25)
			var tw := maxf(54.0, float(text.length()) * float(fs) + 20.0)
			var th := float(fs) + 11.0
			draw_set_transform(Vector2(0, rise), 0.0, Vector2(pop, pop))
			var rc := Rect2(-tw * 0.5, -th, tw, th)
			var sb := StyleBoxFlat.new()
			if is_boss_tag:
				sb.bg_color = Color(0.24, 0.05, 0.04, 0.90 * a)
			elif amount >= 0.95:
				sb.bg_color = Color(0.20, 0.10, 0.03, 0.86 * a)
			elif amount >= 0.75:
				sb.bg_color = Color(0.25, 0.06, 0.08, 0.88 * a)
			else:
				sb.bg_color = Color(0.08, 0.15, 0.08, 0.84 * a)
			sb.border_color = Color(col.r, col.g, col.b, 0.95 * a)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(9)
			draw_style_box(sb, rc)
			# 气泡底部小尖角
			var tip_x := -6.0 if amount >= 0.95 else 6.0
			draw_colored_polygon(PackedVector2Array([Vector2(tip_x - 4.0, -1.0), Vector2(tip_x + 4.0, -1.0), Vector2(tip_x, 5.0)]), sb.border_color)
			var tc := Color(1.0, 0.95, 0.72, a) if is_boss_tag else (Color(1.0, 0.92, 0.62, a) if amount >= 0.95 else (Color(1.0, 0.86, 0.84, a) if amount >= 0.75 else Color(0.98, 1.0, 0.92, a)))
			draw_string_outline(f, Vector2(-tw * 0.5, -6.5), text, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, 3, Color(0.06, 0.03, 0.02, 0.88 * a))
			draw_string(f, Vector2(-tw * 0.5, -6.5), text, HORIZONTAL_ALIGNMENT_CENTER, tw, fs, tc)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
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
		"nectar_aura":
			# v2.5.3 黄金花蜜通用激活：柔和金色充能光环 + 淡金光圈扩散 + 上升的金色花瓣/星光（无爆炸烟云）
			var fin := clampf(k * 6.0, 0.0, 1.0)
			var aa := fin * ik
			_tx("glow", Vector2(0, -14), 44.0 + 18.0 * k, Color(1.0, 0.84, 0.3, 0.42 * aa))
			_tx("glow", Vector2(0, -16), 18.0 + 6.0 * k, Color(1.0, 0.97, 0.75, 0.42 * aa))
			DUring(Vector2(0, 26), 24.0 + 58.0 * k, Color(1.0, 0.8, 0.2, 0.95 * aa), 4.5 * ik + 1.6)
			DUring(Vector2(0, 26), 16.0 + 40.0 * k, Color(1.0, 0.96, 0.72, 0.6 * aa), 1.6)
			for i in 7:
				var sd: Array = seeds[i]
				var ang := float(i) * TAU / 7.0 + float(sd[2]) * 0.3 + k * 2.2
				var rad := 20.0 + 30.0 * k
				var pp := Vector2(cos(ang) * rad, -12.0 + sin(ang) * rad * 0.38 - 34.0 * k * float(sd[1]))
				var pr := (7.5 + 2.0 * float(sd[1])) * (0.6 + 0.4 * ik)
				draw_set_transform(pp, ang + k * 3.0, Vector2(1.0, 0.55))
				draw_circle(Vector2.ZERO, pr, Color(1.0, 0.8, 0.22, 0.88 * aa))
				draw_circle(Vector2(-pr * 0.2, -pr * 0.2), pr * 0.45, Color(1.0, 0.97, 0.75, 0.85 * aa))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in range(7, 13):
				var sd2: Array = seeds[i]
				var sp := Vector2(sd2[0].x * 34.0, -6.0 + sd2[0].y * 14.0 - 46.0 * k * float(sd2[1]))
				var tw := 0.6 + 0.4 * sin(k * 18.0 + float(sd2[2]))
				DUstar(sp, (7.0 * ik + 2.0) * tw, Color(1.0, 0.95, 0.6, aa), float(sd2[2]) + k * 3.0)
		"whirlpool":
			# v2.5.0 深渊巨漩/珊瑚旋涡
			for i in 4:
				var rr := (26.0 + float(i) * 26.0) * (0.65 + 0.45 * sin(k * PI))
				draw_set_transform(Vector2(0, 12), k * 9.0 + float(i) * 0.9, Vector2(1.0, 0.45))
				draw_arc(Vector2.ZERO, rr, 0, PI * 1.45, 24, Color(col.r, col.g, col.b, 0.8 * ik), 6.0 * ik + 1.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"prism_refract":
			# 棱镜花：七彩棱镜三向折射极光
			var len_x := maxf(amount, 980.0)
			var bw := (26.0 + sin(k * PI) * 14.0) * ik + 3.0
			var rainbow := [Color(1.0, 0.25, 0.35), Color(1.0, 0.72, 0.18), Color(0.32, 0.98, 0.55), Color(0.28, 0.78, 1.0), Color(0.85, 0.38, 1.0)]
			for bi in rainbow.size():
				var rc: Color = rainbow[bi]
				var oy := (float(bi) - 2.0) * (6.5 * ik + 1.5)
				draw_line(Vector2(0, oy * 0.3), Vector2(len_x, oy), Color(rc.r, rc.g, rc.b, 0.72 * ik), bw * 0.34, true)
			# 上下相邻行折射分光束
			for sgn in [-1.0, 1.0]:
				var split_pt := Vector2(140.0, 0.0)
				var bend_pt := Vector2(260.0, sgn * 100.0)
				var end_pt := Vector2(len_x, sgn * 100.0)
				var rc2 := Color(0.35, 0.88, 1.0, 0.72 * ik) if sgn < 0.0 else Color(1.0, 0.42, 0.85, 0.72 * ik)
				draw_polyline(PackedVector2Array([split_pt, bend_pt, end_pt]), rc2, bw * 0.58, true)
				draw_polyline(PackedVector2Array([split_pt, bend_pt, end_pt]), Color(1, 1, 1, 0.88 * ik), bw * 0.2, true)
			# 中心棱镜菱形晶体闪光
			var pr := 26.0 * ik + 8.0
			draw_colored_polygon(PackedVector2Array([Vector2(0, -pr), Vector2(pr * 0.8, 0), Vector2(0, pr), Vector2(-pr * 0.8, 0)]), Color(1, 1, 1, 0.9 * ik))
			DUstar(Vector2(140.0, 0.0), 18.0 * ik + 4.0, Color(1, 1, 0.95, ik), k * 9.0)
		"rail_beam":
			# 箭竹笋：蓄力收缩 -> 极细翡翠穿云轨道炮 + 音爆箭头环
			var len_x := maxf(amount, 1050.0)
			if k < 0.22:
				var ck := k / 0.22
				var cr := lerpf(54.0, 8.0, ck)
				draw_arc(Vector2.ZERO, cr, 0, TAU, 24, Color(0.35, 1.0, 0.65, 0.9 * ck), 4.0)
				_tx("glow", Vector2.ZERO, 36.0 * ck + 12.0, Color(0.45, 1.0, 0.72, 0.85))
			else:
				var bk := (k - 0.22) / 0.78
				var ibk := 1.0 - bk
				var rw := (16.0 * ibk + 2.5)
				draw_line(Vector2.ZERO, Vector2(len_x, 0), Color(0.2, 0.95, 0.55, 0.42 * ibk), rw * 2.6, true)
				draw_line(Vector2.ZERO, Vector2(len_x, 0), Color(0.55, 1.0, 0.78, 0.95 * ibk), rw, true)
				draw_line(Vector2.ZERO, Vector2(len_x, 0), Color(1, 1, 1, ibk), rw * 0.42, true)
				for i in 7:
					var cx := 60.0 + float(i) * 140.0 + bk * 160.0
					if cx < len_x:
						var ch := (22.0 + float(i % 2) * 8.0) * ibk
						draw_polyline(PackedVector2Array([Vector2(cx - 14.0, -ch), Vector2(cx + 8.0, 0.0), Vector2(cx - 14.0, ch)]), Color(0.75, 1.0, 0.85, 0.85 * ibk), 3.0, true)
		"stardust_beams":
			# 夜星伞：三行星尘折射光束 + 闪烁星芒与新月
			var len_x := maxf(amount, 960.0)
			for row_off in [-100.0, 0.0, 100.0]:
				var w := (18.0 + sin(k * PI) * 10.0) * ik + 2.0
				draw_line(Vector2(0, row_off * 0.25), Vector2(len_x, row_off), Color(0.58, 0.42, 1.0, 0.36 * ik), w * 2.0, true)
				draw_line(Vector2(0, row_off * 0.25), Vector2(len_x, row_off), Color(0.82, 0.72, 1.0, 0.85 * ik), w * 0.65, true)
				for i in 6:
					var sx := 70.0 + float(i) * 150.0 + k * 90.0
					var sy := lerpf(row_off * 0.25, row_off, clampf(sx / len_x, 0.0, 1.0)) + sin(float(i) * 2.3 + k * 10.0) * 14.0
					DUstar(Vector2(sx, sy), (9.0 + float(i % 3) * 2.5) * ik, Color(0.95, 0.9, 1.0, ik), k * 7.0 + float(i))
		"twin_fountain":
			# 双生露花：双花齐绽金色露珠喷泉
			for side in [-1.0, 1.0]:
				var base := Vector2(side * 16.0, -10.0)
				_tx("glow", base, 34.0 * ik + 12.0, Color(1.0, 0.92, 0.38, 0.65 * ik))
				for i in 5:
					var fk := clampf(k * 1.4 - float(i) * 0.08, 0.0, 1.0)
					var px: float = base.x + side * (22.0 + float(i) * 18.0) * fk
					var py: float = base.y - sin(fk * PI) * (58.0 + float(i) * 8.0) + fk * 28.0
					draw_circle(Vector2(px, py), (7.5 - float(i) * 0.6) * ik + 1.5, Color(1.0, 0.92, 0.35, 0.9 * ik))
					draw_circle(Vector2(px - 2.0, py - 2.0), 3.0 * ik, Color(1, 1, 0.9, ik))
			DUring(Vector2(0, 26), 28.0 + 130.0 * k, Color(1.0, 0.9, 0.35, 0.85 * ik), 5.0 * ik + 1.5)
		"frost_veil":
			# 冰晶果：全屏绝对零度寒霜结界 + 几何冰花碎裂
			var fa := sin(minf(1.0, k * 2.2) * PI * 0.5) * ik
			draw_rect(Rect2(-680, -400, 1360, 800), Color(0.55, 0.92, 1.0, 0.16 * fa))
			for i in 10:
				var sd: Array = seeds[i]
				var pos := Vector2(float(sd[0].x) * 480.0, float(sd[0].y) * 260.0)
				var rad := (22.0 + float(sd[1]) * 18.0) * (0.6 + 0.5 * k)
				for j in 6:
					var a := float(j) * TAU / 6.0 + k * 1.2 + float(sd[2])
					draw_line(pos, pos + Vector2(cos(a), sin(a)) * rad, Color(0.85, 0.98, 1.0, 0.85 * fa), 2.5, true)
			DUring(Vector2.ZERO, 40.0 + 520.0 * k, Color(0.62, 0.95, 1.0, 0.85 * ik), 10.0 * ik + 2.0)
		"mint_cyclone":
			# 薄荷草：5x5 极地薄荷叶旋风 + 清晰范围边界环
			var rad := 240.0 * clampf(k * 2.5, 0.25, 1.0)
			DUring(Vector2(0, 18), rad, Color(0.35, 0.98, 0.86, 0.85 * ik), 6.0 * ik + 2.0)
			DUring(Vector2(0, 18), rad * 0.65, Color(0.75, 1.0, 0.96, 0.65 * ik), 3.0 * ik + 1.0)
			for i in 12:
				var a := float(i) * TAU / 12.0 + k * 8.5
				var lr := rad * (0.35 + 0.6 * float(i % 3) / 2.0)
				var lp := Vector2(cos(a) * lr, 14.0 + sin(a) * lr * 0.42 - 18.0 * sin(k * PI))
				draw_set_transform(lp, a + 0.8, Vector2(1.0, 0.5))
				draw_circle(Vector2.ZERO, 10.0 * ik + 2.0, Color(0.32, 0.96, 0.82, 0.88 * ik))
				draw_circle(Vector2(2, 0), 5.0 * ik, Color(0.88, 1.0, 0.98, 0.85 * ik))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"volt_chain":
			# 电光蔓：从植物出发跳跃到多只害虫的高压连锁电弧
			if pts.size() >= 2:
				for i in pts.size() - 1:
					var a: Vector2 = pts[i]
					var b: Vector2 = pts[i + 1]
					var segs := maxi(3, int(a.distance_to(b) / 36.0))
					var nrm := (b - a).normalized().orthogonal()
					var poly := PackedVector2Array()
					for s in segs + 1:
						var fk := float(s) / float(segs)
						var jit := sin(float(s) * 4.3 + k * 35.0 + float(i)) * 12.0 if (s > 0 and s < segs) else 0.0
						poly.append(a.lerp(b, fk) + nrm * jit)
					draw_polyline(poly, Color(0.28, 0.85, 1.0, 0.48 * ik), 12.0 * ik + 3.0, true)
					draw_polyline(poly, Color(0.92, 0.99, 1.0, 0.96 * ik), 3.5 * ik + 1.0, true)
					_tx("glow", b, 28.0 * ik + 8.0, Color(0.45, 0.92, 1.0, 0.85 * ik))
			else:
				DUring(Vector2.ZERO, 30.0 + 260.0 * k, Color(0.35, 0.9, 1.0, 0.88 * ik), 8.0 * ik + 2.0)
		"lantern_flash":
			# 灯笼果：圣光放射光柱 + 温暖金芒
			for i in 12:
				var a := float(i) * TAU / 12.0 + k * 0.6
				var ln := (120.0 + float(i % 2) * 80.0) * sin(minf(1.0, k * 2.0) * PI * 0.5)
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * ln, Color(1.0, 0.92, 0.45, 0.55 * ik), 10.0 * ik + 2.0, true)
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * ln * 0.85, Color(1, 1, 0.9, 0.85 * ik), 3.5 * ik + 1.0, true)
			_tx("glow", Vector2.ZERO, 110.0 * ik + 24.0, Color(1.0, 0.9, 0.42, 0.72 * ik))
		"dizzy_stars":
			# 致盲/眩晕害虫头顶旋转小金星
			for i in 3:
				var a := k * TAU * 2.4 + float(i) * TAU / 3.0
				var sp := Vector2(cos(a) * 20.0, -34.0 + sin(a) * 7.0)
				DUstar(sp, 7.5 * ik + 1.5, Color(1.0, 0.94, 0.35, ik), a * 2.0)
		"aloe_droplets":
			# 芦荟医生：翠绿治愈汁液水滴飞向各友方植物
			for i in pts.size():
				var dst: Vector2 = pts[i]
				var fk := clampf(k * 1.45 - float(i % 4) * 0.07, 0.0, 1.0)
				var dp := Vector2.ZERO.lerp(dst, fk) - Vector2(0, sin(fk * PI) * 56.0)
				draw_circle(dp, 9.0 * (1.0 - fk * 0.25), Color(0.32, 1.0, 0.58, 0.88 * ik))
				draw_circle(dp + Vector2(-2.5, -2.5), 3.5, Color(0.88, 1.0, 0.92, 0.95 * ik))
				if fk > 0.82:
					draw_line(dst + Vector2(-8, 0), dst + Vector2(8, 0), Color(0.45, 1.0, 0.65, ik), 3.5)
					draw_line(dst + Vector2(0, -8), dst + Vector2(0, 8), Color(0.45, 1.0, 0.65, ik), 3.5)
			DUring(Vector2(0, 22), 24.0 + 160.0 * k, Color(0.35, 1.0, 0.6, 0.78 * ik), 5.0 * ik + 1.5)
		"petal_rain":
			# 青囊草：漫天治愈花瓣雨飘落
			for i in 14:
				var sd: Array = seeds[i]
				var px: float = float(sd[0].x) * 460.0 + sin(k * 7.0 + float(i)) * 28.0
				var py: float = -240.0 + float(sd[1]) * 460.0 * k + float(sd[0].y) * 120.0
				var pc := Color(1.0, 0.72, 0.86, 0.88 * ik) if i % 2 == 0 else Color(0.55, 1.0, 0.8, 0.88 * ik)
				draw_set_transform(Vector2(px, py), k * 5.0 + float(sd[2]), Vector2(1.0, 0.55))
				draw_circle(Vector2.ZERO, 9.5, pc)
				draw_circle(Vector2(-2, -2), 4.0, Color(1, 1, 1, 0.75 * ik))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"vine_wrap":
			# 藤编甲：地面螺旋升起的金色古藤缠绕
			for s in 3:
				var poly := PackedVector2Array()
				for j in 14:
					var fj := float(j) / 13.0
					if fj <= clampf(k * 1.6, 0.0, 1.0):
						var a := fj * TAU * 1.6 + float(s) * TAU / 3.0 + k * 3.0
						poly.append(Vector2(cos(a) * (32.0 - fj * 8.0), 30.0 - fj * 68.0 + sin(a) * 8.0))
				if poly.size() >= 2:
					draw_polyline(poly, Color(0.88, 0.76, 0.28, 0.88 * ik), 5.0 * ik + 1.5, true)
					draw_polyline(poly, Color(0.55, 0.96, 0.42, 0.75 * ik), 2.5 * ik + 0.8, true)
		"hex_shield":
			# 护盾苔：翡翠六边形能量圣盾矩阵
			var hr := 36.0 + 12.0 * sin(k * PI)
			var hex := PackedVector2Array()
			for i in 7:
				var a := float(i) * TAU / 6.0 - PI * 0.5
				hex.append(Vector2(cos(a) * hr, -10.0 + sin(a) * hr * 0.82))
			draw_colored_polygon(hex.slice(0, 6), Color(0.28, 0.98, 0.68, 0.22 * ik))
			draw_polyline(hex, Color(0.42, 1.0, 0.75, 0.95 * ik), 4.0 * ik + 1.5, true)
			var hex2 := PackedVector2Array()
			for i in 7:
				var a := float(i) * TAU / 6.0 - PI * 0.5
				hex2.append(Vector2(cos(a) * hr * 0.62, -10.0 + sin(a) * hr * 0.52))
			draw_polyline(hex2, Color(0.88, 1.0, 0.95, 0.82 * ik), 2.0, true)
		"basalt_runes":
			# 石壳瓜：玄武圣甲旋转符文 + 岩波震荡
			DUring(Vector2(0, 26), 28.0 + 190.0 * k, Color(1.0, 0.84, 0.26, 0.92 * ik), 9.0 * ik + 2.0)
			for i in 6:
				var a := float(i) * TAU / 6.0 + k * 4.2
				var rp := Vector2(cos(a) * 44.0, -8.0 + sin(a) * 20.0)
				draw_colored_polygon(PackedVector2Array([rp + Vector2(0, -10), rp + Vector2(8, 0), rp + Vector2(0, 10), rp + Vector2(-8, 0)]), Color(1.0, 0.88, 0.35, 0.92 * ik))
		"ground_crack":
			# 铁木桩 / 跺跺菇：大地裂纹 + 树皮岩块飞溅
			var ext := clampf(k * 3.0, 0.0, 1.0)
			var rad := 160.0 * maxf(amount, 1.0)
			for i in 7:
				var a := float(i) * TAU / 7.0 + float(seeds[i][2]) * 0.25
				var p1 := Vector2(cos(a), sin(a) * 0.45) * (rad * 0.45 * ext)
				var p2 := p1 + Vector2(cos(a + 0.28), sin(a + 0.28) * 0.45) * (rad * 0.55 * ext)
				draw_polyline(PackedVector2Array([Vector2(0, 22), Vector2(0, 22) + p1, Vector2(0, 22) + p2]), Color(0.22, 0.14, 0.06, 0.85 * ik), 5.5 * ik + 1.5, true)
				draw_polyline(PackedVector2Array([Vector2(0, 22), Vector2(0, 22) + p1, Vector2(0, 22) + p2]), Color(col.r, col.g, col.b, 0.9 * ik), 2.5 * ik + 0.8, true)
		"honey_pour":
			# 蜜罐花：倾泻金蜜浪涌 + 蜂巢六角闪光
			DUring(Vector2(0, 24), 22.0 + 120.0 * k, Color(1.0, 0.78, 0.12, 0.92 * ik), 8.0 * ik + 2.0)
			for i in 8:
				var a := -PI * 0.8 + float(i) * 0.32
				var dist := (30.0 + float(i % 3) * 24.0) * k
				var hp := Vector2(cos(a) * dist, -10.0 + sin(a) * dist * 0.5 + 24.0 * k * k)
				draw_circle(hp, 8.5 * ik + 2.0, Color(1.0, 0.8, 0.14, 0.9 * ik))
				draw_circle(hp + Vector2(-2, -2), 3.2 * ik, Color(1, 0.98, 0.8, ik))
		"hive_open":
			# 蜂巢树：金色蜂巢门户开启 + 蜂群起飞流光
			for i in 3:
				var hr := (22.0 + float(i) * 16.0) * (0.7 + 0.5 * k)
				var hex := PackedVector2Array()
				for j in 7:
					var a := float(j) * TAU / 6.0 + k * 2.0
					hex.append(Vector2(cos(a) * hr, -16.0 + sin(a) * hr * 0.85))
				draw_polyline(hex, Color(1.0, 0.85, 0.18, 0.85 * ik), 4.0 * ik + 1.0, true)
		"bamboo_qi":
			# 高墙竹：向上与前方挥出的青竹月牙剑气光弧
			for i in 5:
				var ang := -0.9 + float(i) * 0.38
				var r := 36.0 + 110.0 * k
				var cp := Vector2(cos(ang), sin(ang)) * r
				draw_arc(cp, 26.0 * ik + 8.0, ang - 0.85, ang + 0.85, 14, Color(0.35, 1.0, 0.52, 0.9 * ik), 7.0 * ik + 2.0)
				draw_arc(cp, 22.0 * ik + 6.0, ang - 0.7, ang + 0.7, 12, Color(0.92, 1.0, 0.88, 0.92 * ik), 2.8 * ik + 1.0)
		"crossbow_burst":
			# 棘弓藤：五向翡翠劲弩齐发弓弧光效
			draw_arc(Vector2(10, -14), 38.0 + 48.0 * k, -0.85, 0.85, 18, Color(0.38, 1.0, 0.48, 0.9 * ik), 7.0 * ik + 2.0)
			for i in 5:
				var a := (float(i) - 2.0) * 0.24
				draw_line(Vector2(12, -14), Vector2(12, -14) + Vector2(cos(a), sin(a)) * (48.0 + 60.0 * k), Color(0.75, 1.0, 0.78, 0.82 * ik), 3.0 * ik + 1.0, true)
		"water_drag":
			# 菱刺：深渊黑蓝漩涡 + 上涌水柱拖拽入水
			for i in 4:
				var rr := (30.0 + float(i) * 28.0) * (1.0 - 0.35 * k)
				draw_set_transform(Vector2(0, 16), -k * 11.0 + float(i) * 0.8, Vector2(1.0, 0.42))
				draw_arc(Vector2.ZERO, rr, 0, PI * 1.55, 24, Color(0.08, 0.58, 0.88, 0.88 * ik), 8.0 * ik + 2.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 6:
				var bx := (float(i) - 2.5) * 26.0
				var bh := (54.0 + float(i % 2) * 22.0) * sin(k * PI)
				draw_line(Vector2(bx, 22), Vector2(bx, 22 - bh), Color(0.45, 0.94, 1.0, 0.72 * ik), 7.0 * ik + 2.0, true)
		"jaw_chomp":
			# 夹子草：巨颚上下张合吞噬 + 真空吸扯气流
			var snap := sin(minf(1.0, k * 2.2) * PI)
			var gap := lerpf(46.0, 4.0, snap)
			var top_pts := PackedVector2Array([Vector2(-48, -gap), Vector2(-10, -gap - 24), Vector2(46, -gap - 6), Vector2(30, -gap + 10), Vector2(12, -gap), Vector2(-6, -gap + 10), Vector2(-24, -gap)])
			var bot_pts := PackedVector2Array([Vector2(-48, gap), Vector2(-10, gap + 24), Vector2(46, gap + 6), Vector2(30, gap - 10), Vector2(12, gap), Vector2(-6, gap - 10), Vector2(-24, gap)])
			draw_colored_polygon(top_pts, Color(0.95, 0.32, 0.68, 0.88 * ik))
			draw_colored_polygon(bot_pts, Color(0.88, 0.24, 0.62, 0.88 * ik))
			draw_polyline(top_pts, Color(1.0, 0.92, 0.96, 0.95 * ik), 2.5, true)
			draw_polyline(bot_pts, Color(1.0, 0.92, 0.96, 0.95 * ik), 2.5, true)
			for i in 4:
				var lx := 130.0 * (1.0 - k) + float(i) * 28.0
				var ly := (float(i) - 1.5) * 18.0
				draw_line(Vector2(lx, ly), Vector2(lx - 42.0, ly * 0.4), Color(1.0, 0.72, 0.88, 0.78 * ik), 3.0 * ik + 1.0, true)
		"coral_ring":
			# 珊瑚棘：粉青荧光珊瑚尖刺环 + 上升水泡
			var rad := 32.0 + 110.0 * k
			DUring(Vector2(0, 18), rad, Color(1.0, 0.45, 0.7, 0.85 * ik), 6.0 * ik + 1.5)
			for i in 10:
				var a := float(i) * TAU / 10.0 + k * 2.2
				var bp := Vector2(cos(a) * rad * 0.75, 16.0 + sin(a) * rad * 0.32)
				var tip := bp + Vector2(cos(a) * 16.0, -28.0 * sin(k * PI))
				draw_line(bp, tip, Color(1.0, 0.45, 0.68, 0.9 * ik), 5.0 * ik + 1.5, true)
				draw_circle(tip + Vector2(0, -10.0 * k), 5.0 * ik + 1.5, Color(0.38, 0.95, 1.0, 0.82 * ik))
		"flute_vortex":
			# 风笛苇：螺旋青风聚怪涡 + 飘浮音符
			for i in 4:
				var x0 := 20.0 + k * 760.0 - float(i) * 70.0
				var poly := PackedVector2Array()
				for j in 14:
					var fj := float(j) / 13.0
					var xx := x0 + fj * 180.0
					var yy := sin(fj * TAU * 1.5 + k * 16.0 + float(i)) * (26.0 - fj * 10.0)
					poly.append(Vector2(xx, yy))
				draw_polyline(poly, Color(0.45, 0.98, 0.9, 0.78 * ik), 6.0 * ik + 1.5, true)
				var np := Vector2(x0 + 90.0, sin(k * 12.0 + float(i)) * 28.0 - 16.0)
				draw_circle(np, 6.0 * ik + 1.5, Color(0.85, 1.0, 0.96, 0.92 * ik))
				draw_line(np + Vector2(5, 0), np + Vector2(5, -18), Color(0.85, 1.0, 0.96, 0.92 * ik), 2.5)
		"butterfly_mist":
			# 迷香兰：粉紫迷魂雾 + 翩翩蝴蝶剪影
			var rad := 48.0 + 170.0 * clampf(k * 1.6, 0.0, 1.0)
			_tx("smoke", Vector2(70, -8), rad, Color(1.0, 0.45, 0.88, 0.34 * ik))
			for i in 8:
				var sd: Array = seeds[i]
				var bx: float = 30.0 + float(sd[0].x) * 160.0 + cos(k * 7.0 + float(i)) * 26.0
				var by: float = -10.0 + float(sd[0].y) * 80.0 - 24.0 * k + sin(k * 10.0 + float(i)) * 12.0
				var flap := 0.45 + 0.55 * absf(sin(k * 22.0 + float(i)))
				draw_colored_polygon(PackedVector2Array([Vector2(bx, by), Vector2(bx - 12.0 * flap, by - 9.0), Vector2(bx - 8.0 * flap, by + 6.0)]), Color(1.0, 0.62, 0.94, 0.92 * ik))
				draw_colored_polygon(PackedVector2Array([Vector2(bx, by), Vector2(bx + 12.0 * flap, by - 9.0), Vector2(bx + 8.0 * flap, by + 6.0)]), Color(0.88, 0.48, 1.0, 0.92 * ik))
		"spore_swamp":
			# 孢雾菇：紫绿剧毒沼泽云 + 冒升毒孢子泡
			var w := maxf(amount, 420.0)
			for i in 6:
				var cx := 40.0 + float(i) * (w / 6.0)
				_tx("smoke", Vector2(cx, sin(float(i) * 1.7) * 28.0), 82.0 + 18.0 * sin(k * PI), Color(0.62, 0.28, 0.92, 0.32 * ik))
			for i in 12:
				var sd: Array = seeds[i]
				var bx: float = 30.0 + absf(float(sd[0].x)) * w
				var by: float = 24.0 + float(sd[0].y) * 44.0 - 52.0 * k * float(sd[1])
				draw_circle(Vector2(bx, by), 7.5 * ik + 2.0, Color(0.55, 0.98, 0.38, 0.78 * ik))
				draw_arc(Vector2(bx, by), 7.5 * ik + 2.0, 0, TAU, 12, Color(0.85, 0.55, 1.0, 0.9 * ik), 1.8)
		"bell_chime":
			# 声波/铃音/号角脉冲环（金铃露/雪铃兰/号角花/鼓舞金盏）
			for i in 3:
				var rk := clampf(k * 1.35 - float(i) * 0.18, 0.0, 1.0)
				if rk > 0.0:
					var rad := 26.0 + (260.0 * maxf(amount, 1.0)) * rk
					draw_arc(Vector2(0, -10), rad, 0, TAU, 36, Color(col.r, col.g, col.b, 0.72 * (1.0 - rk)), 8.0 * (1.0 - rk) + 1.8)
			for i in 6:
				var a := float(i) * TAU / 6.0 + k * 2.4
				var sp := Vector2(cos(a), sin(a) * 0.65) * (40.0 + 140.0 * k)
				DUstar(sp + Vector2(0, -10), 8.0 * ik + 2.0, Color(1, 0.98, 0.8, ik), k * 6.0 + float(i))
		"lingering_ice":
			# Phase 3 残留余韵：晶莹冰面（1.5~2s，低开销）
			var fa := clampf(k * 5.0, 0.0, 1.0) * (1.0 if k < 0.65 else clampf((1.0 - k) / 0.35, 0.0, 1.0))
			var rx := 68.0 * maxf(amount, 1.0)
			var ry := 28.0 * maxf(amount, 1.0)
			draw_set_transform(Vector2(0, 22), 0.0, Vector2(1.0, ry / maxf(1.0, rx)))
			draw_circle(Vector2.ZERO, rx, Color(0.55, 0.92, 1.0, 0.24 * fa))
			draw_arc(Vector2.ZERO, rx, 0, TAU, 24, Color(0.88, 0.99, 1.0, 0.62 * fa), 3.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 4:
				var sd: Array = seeds[i]
				DUstar(Vector2(sd[0].x * rx * 0.75, 22.0 + sd[0].y * ry * 0.65), 6.0 * fa, Color(0.95, 1.0, 1.0, 0.85 * fa), float(sd[2]) + k * 3.0)
		"lingering_scorch":
			# Phase 3 残留余韵：焦黑余烬弹坑
			var fa := clampf(k * 5.0, 0.0, 1.0) * (1.0 if k < 0.6 else clampf((1.0 - k) / 0.4, 0.0, 1.0))
			var rx := 58.0 * maxf(amount, 1.0)
			draw_set_transform(Vector2(0, 22), 0.0, Vector2(1.0, 0.42))
			draw_circle(Vector2.ZERO, rx, Color(0.14, 0.08, 0.04, 0.42 * fa))
			draw_arc(Vector2.ZERO, rx * 0.78, 0, TAU, 20, Color(1.0, 0.42, 0.1, 0.58 * fa), 3.2)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			for i in 5:
				var sd: Array = seeds[i]
				var ex: float = float(sd[0].x) * rx * 0.7
				var ey := 18.0 - fmod(k * 3.0 + float(i) * 0.25, 1.0) * 34.0
				draw_circle(Vector2(ex, ey), 3.2 * fa, Color(1.0, 0.65, 0.18, 0.85 * fa))
		"lingering_vines":
			# Phase 3 残留余韵：地面蔓延的黄金荆棘/根须
			var fa := clampf(k * 5.0, 0.0, 1.0) * (1.0 if k < 0.6 else clampf((1.0 - k) / 0.4, 0.0, 1.0))
			var rx := 74.0 * maxf(amount, 1.0)
			for i in 4:
				var a := float(i) * TAU / 4.0 + 0.35
				var p1 := Vector2(cos(a) * rx * 0.5, 22.0 + sin(a) * rx * 0.2)
				var p2 := Vector2(cos(a + 0.25) * rx, 22.0 + sin(a + 0.25) * rx * 0.35)
				draw_polyline(PackedVector2Array([Vector2(0, 22), p1, p2]), Color(col.r, col.g, col.b, 0.68 * fa), 4.0, true)
		"lingering_petals":
			# Phase 3 残留余韵：微光花瓣与露珠光斑
			var fa := clampf(k * 5.0, 0.0, 1.0) * (1.0 if k < 0.6 else clampf((1.0 - k) / 0.4, 0.0, 1.0))
			var rx := 68.0 * maxf(amount, 1.0)
			for i in 7:
				var sd: Array = seeds[i]
				var pp := Vector2(sd[0].x * rx, 20.0 + sd[0].y * rx * 0.38)
				draw_set_transform(pp, float(sd[2]), Vector2(1.0, 0.55))
				draw_circle(Vector2.ZERO, 6.5, Color(col.r, col.g, col.b, 0.65 * fa))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"lingering_stardust":
			# Phase 3 残留余韵：星尘光环与地面星点
			var fa := clampf(k * 5.0, 0.0, 1.0) * (1.0 if k < 0.6 else clampf((1.0 - k) / 0.4, 0.0, 1.0))
			var rx := 64.0 * maxf(amount, 1.0)
			DUring(Vector2(0, 22), rx, Color(col.r, col.g, col.b, 0.45 * fa), 2.5)
			for i in 6:
				var sd: Array = seeds[i]
				var tw := 0.5 + 0.5 * sin(k * 16.0 + float(i) * 1.4)
				DUstar(Vector2(sd[0].x * rx * 0.85, 16.0 + sd[0].y * rx * 0.36 - k * 14.0), 6.5 * tw * fa, Color(col.r, col.g, col.b, 0.85 * fa), float(sd[2]) + k * 4.0)
		"lingering_water":
			# Phase 3 残留余韵：水面涟漪波纹
			var fa := clampf(k * 5.0, 0.0, 1.0) * (1.0 if k < 0.6 else clampf((1.0 - k) / 0.4, 0.0, 1.0))
			var rx := 66.0 * maxf(amount, 1.0)
			for i in 2:
				var rk := fmod(k * 1.6 + float(i) * 0.5, 1.0)
				DUring(Vector2(0, 22), rx * (0.35 + 0.65 * rk), Color(col.r, col.g, col.b, 0.65 * (1.0 - rk) * fa), 3.0)

func DUstar(c: Vector2, r: float, cl: Color, rot: float) -> void:
	if r < 0.8:
		return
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
