extends RefCounted
# 温室禅意花园绘制与特效模块：玻璃穹顶温室、木质花架、立体花盆与稀有盆栽外观、
# 工具图标、需求气泡、浇水壶动画、小蜗牛、发光花种与粒子

const DU = preload("res://scripts/draw_util.gd")

const POT_W := 104.0
const POT_H := 52.0
const SHELF_YS := [234.0, 386.0, 538.0]
const COL_XS := [225.0, 495.0, 765.0, 1035.0]

static func plot_base(i: int) -> Vector2:
	var r := i / 4
	var c := i % 4
	return Vector2(COL_XS[c], SHELF_YS[r] - 2.0)

static func plot_rect(i: int) -> Rect2:
	var b := plot_base(i)
	return Rect2(b.x - 88.0, b.y - 132.0, 176.0, 162.0)

# ---------------- 1. 阳光玻璃温室背景 ----------------
static func draw_greenhouse_bg(ci: CanvasItem, t: float, ex_l: float, ex_r: float, motes: Array, butterflies: Array) -> void:
	var x0 := -ex_l - 24.0
	var x1 := 1280.0 + ex_r + 24.0
	var w := x1 - x0

	# 窗外天空渐变（柔和晨光绿金）
	var sky_pts := PackedVector2Array([Vector2(x0, -24.0), Vector2(x1, -24.0), Vector2(x1, 460.0), Vector2(x0, 460.0)])
	var sky_cols := PackedColorArray([
		Color(0.68, 0.89, 0.94),
		Color(0.76, 0.93, 0.88),
		Color(0.84, 0.94, 0.78),
		Color(0.78, 0.92, 0.76),
	])
	ci.draw_polygon(sky_pts, sky_cols)

	# 窗外远处柔光太阳
	var sun_c := Vector2(1020.0, 92.0)
	ci.draw_circle(sun_c, 128.0, Color(1.0, 0.97, 0.78, 0.16))
	ci.draw_circle(sun_c, 82.0, Color(1.0, 0.98, 0.84, 0.28))
	ci.draw_circle(sun_c, 46.0, Color(1.0, 0.99, 0.90, 0.55))

	# 窗外远景柔和绿丘与树冠（随风轻摇）
	var hill_pts := PackedVector2Array()
	hill_pts.append(Vector2(x0, 560.0))
	var steps := 24
	for k in range(steps + 1):
		var px := lerpf(x0, x1, float(k) / float(steps))
		var py := 355.0 + sin(px * 0.0045 + 0.8) * 34.0 + cos(px * 0.009) * 14.0
		hill_pts.append(Vector2(px, py))
	hill_pts.append(Vector2(x1, 560.0))
	ci.draw_colored_polygon(hill_pts, Color(0.56, 0.78, 0.52, 0.72))

	# 中景灌木丛团
	var bushes := [
		Vector3(x0 + 110.0, 395.0, 95.0),
		Vector3(240.0, 415.0, 86.0),
		Vector3(460.0, 405.0, 78.0),
		Vector3(760.0, 410.0, 88.0),
		Vector3(1050.0, 392.0, 98.0),
		Vector3(x1 - 120.0, 402.0, 96.0),
	]
	for b in bushes:
		var sway := sin(t * 0.9 + b.x * 0.01) * 4.0
		DU.ellipse(ci, Vector2(b.x + sway, b.y), b.z * 1.15, b.z * 0.72, Color(0.42, 0.68, 0.39, 0.55))
		DU.ellipse(ci, Vector2(b.x + sway * 1.2 - 18.0, b.y - 16.0), b.z * 0.68, b.z * 0.45, Color(0.56, 0.81, 0.48, 0.48))

	# 温室玻璃幕墙通透淡雾层
	ci.draw_rect(Rect2(x0, -24.0, w, 624.0), Color(0.92, 0.97, 0.92, 0.24))

	# 温室玻璃反光斜条
	for rx in [-160.0, 140.0, 480.0, 830.0, 1140.0]:
		var sheen := PackedVector2Array([
			Vector2(rx, -10.0), Vector2(rx + 46.0, -10.0),
			Vector2(rx - 90.0, 580.0), Vector2(rx - 136.0, 580.0),
		])
		ci.draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.075))

	# 拱形玻璃穹顶与铁艺骨架
	var iron_dark := Color(0.24, 0.34, 0.28, 0.82)
	var iron_hi := Color(0.62, 0.76, 0.68, 0.52)
	# 顶部主横梁
	ci.draw_rect(Rect2(x0, 74.0, w, 8.0), iron_dark)
	ci.draw_line(Vector2(x0, 75.5), Vector2(x1, 75.5), iron_hi, 1.5)
	# 中部细横梁
	ci.draw_rect(Rect2(x0, 296.0, w, 5.0), Color(0.28, 0.39, 0.32, 0.45))
	ci.draw_rect(Rect2(x0, 476.0, w, 5.0), Color(0.28, 0.39, 0.32, 0.45))

	# 纵向玻璃铁艺立柱（覆盖宽屏）
	var col_step := 160.0
	var first_col := floorf(x0 / col_step) * col_step
	var cx := first_col
	while cx <= x1 + col_step:
		ci.draw_rect(Rect2(cx - 4.0, 0.0, 8.0, 600.0), Color(0.25, 0.36, 0.29, 0.52))
		ci.draw_line(Vector2(cx - 2.0, 0.0), Vector2(cx - 2.0, 600.0), Color(0.75, 0.88, 0.80, 0.32), 1.5)
		# 穹顶小拱弧装饰
		var arch_pts := PackedVector2Array()
		for j in 13:
			var a := PI + PI * float(j) / 12.0
			arch_pts.append(Vector2(cx + col_step * 0.5 + cos(a) * (col_step * 0.5), 78.0 + sin(a) * 44.0))
		ci.draw_polyline(arch_pts, Color(0.24, 0.35, 0.28, 0.65), 4.0, true)
		ci.draw_polyline(arch_pts, Color(0.72, 0.86, 0.78, 0.36), 1.4, true)
		cx += col_step

	# 温室下半部暖木护墙板与地板（y = 576..744）
	var wall_top := 548.0
	ci.draw_rect(Rect2(x0, wall_top, w, 170.0), Color(0.32, 0.21, 0.12))
	var fl_pts := PackedVector2Array([
		Vector2(x0, wall_top), Vector2(x1, wall_top),
		Vector2(x1, 744.0), Vector2(x0, 744.0),
	])
	var fl_cols := PackedColorArray([
		Color(0.45, 0.31, 0.18), Color(0.47, 0.32, 0.19),
		Color(0.27, 0.17, 0.09), Color(0.25, 0.16, 0.09),
	])
	ci.draw_polygon(fl_pts, fl_cols)
	# 木质窗台边条
	ci.draw_rect(Rect2(x0, wall_top - 4.0, w, 10.0), Color(0.56, 0.39, 0.22))
	ci.draw_line(Vector2(x0, wall_top - 3.0), Vector2(x1, wall_top - 3.0), Color(0.78, 0.60, 0.38, 0.72), 2.0)
	ci.draw_line(Vector2(x0, wall_top + 6.0), Vector2(x1, wall_top + 6.0), Color(0.18, 0.10, 0.05, 0.65), 2.0)
	# 地板木纹线
	for fy in [606.0, 642.0, 682.0]:
		ci.draw_line(Vector2(x0, fy), Vector2(x1, fy), Color(0.20, 0.12, 0.06, 0.35), 1.5)

	# 斜射丁达尔阳光光束（4 道温暖光柱）
	var beams := [
		[190.0, 110.0, 0.095, 0.0],
		[490.0, 150.0, 0.115, 1.4],
		[820.0, 145.0, 0.125, 2.6],
		[1110.0, 120.0, 0.105, 4.1],
	]
	for bm in beams:
		var bx: float = float(bm[0]) + sin(t * 0.35 + float(bm[3])) * 14.0
		var bw: float = float(bm[1])
		var ba: float = float(bm[2]) * (0.85 + 0.15 * sin(t * 0.7 + float(bm[3])))
		var b_pts := PackedVector2Array([
			Vector2(bx + 150.0, -20.0),
			Vector2(bx + 150.0 + bw, -20.0),
			Vector2(bx - 130.0 + bw * 1.25, 615.0),
			Vector2(bx - 130.0, 615.0),
		])
		var b_cols := PackedColorArray([
			Color(1.0, 0.97, 0.78, ba),
			Color(1.0, 0.97, 0.78, ba * 0.85),
			Color(1.0, 0.96, 0.74, 0.0),
			Color(1.0, 0.96, 0.74, 0.0),
		])
		ci.draw_polygon(b_pts, b_cols)

	# 两侧悬挂藤蔓装饰（柔和自然，不遮挡花盆）
	_draw_hanging_vine(ci, x0 + 52.0, 76.0, 150.0, t, 0.0)
	_draw_hanging_vine(ci, 76.0, 76.0, 112.0, t, 1.3)
	_draw_hanging_vine(ci, 1204.0, 76.0, 118.0, t, 2.5)
	_draw_hanging_vine(ci, x1 - 54.0, 76.0, 146.0, t, 3.7)

	# 空中缓慢飘浮的金色光尘
	for m in motes:
		var mp: Vector2 = m["pos"]
		var mr: float = float(m["r"])
		var ma: float = float(m["a"]) * (0.65 + 0.35 * sin(t * 2.1 + float(m["ph"])))
		ci.draw_circle(mp, mr * 2.3, Color(1.0, 0.95, 0.65, ma * 0.28))
		ci.draw_circle(mp, mr, Color(1.0, 0.98, 0.82, ma))

	# 轻盈飞舞的小蝴蝶
	for bf in butterflies:
		_draw_butterfly(ci, bf["pos"], float(bf["dir"]), t * 11.0 + float(bf["ph"]), bf["col"])

static func _draw_hanging_vine(ci: CanvasItem, x: float, y: float, length: float, t: float, ph: float) -> void:
	var pts := PackedVector2Array()
	var segs := 6
	for k in range(segs + 1):
		var frac := float(k) / float(segs)
		var sway := sin(t * 1.4 + ph + frac * 1.8) * 7.0 * frac
		pts.append(Vector2(x + sway, y + length * frac))
	ci.draw_polyline(pts, Color(0.24, 0.50, 0.22, 0.78), 2.4, true)
	for k in range(1, segs + 1):
		var p := pts[k]
		var s := -1.0 if k % 2 == 0 else 1.0
		DU.ellipse(ci, p + Vector2(s * 8.0, 0.0), 8.5, 4.4, Color(0.34, 0.66, 0.28, 0.82), s * 0.45)

static func _draw_butterfly(ci: CanvasItem, pos: Vector2, dir: float, flap_ph: float, col: Color) -> void:
	var flap := 0.35 + 0.65 * absf(sin(flap_ph))
	var f := 1.0 if dir >= 0.0 else -1.0
	DU.ellipse(ci, pos + Vector2(-f * 5.0, -5.0 * flap), 8.5, 6.2 * flap, col, -0.35 * f)
	DU.ellipse(ci, pos + Vector2(f * 5.0, -4.5 * flap), 7.5, 5.4 * flap, col.lightened(0.15), 0.35 * f)
	DU.ellipse(ci, pos + Vector2(-f * 3.5, 2.5 * flap), 5.2, 4.0 * flap, col.darkened(0.08), 0.2 * f)
	DU.ellipse(ci, pos + Vector2(f * 3.5, 2.5 * flap), 4.8, 3.6 * flap, col.darkened(0.05), -0.2 * f)
	ci.draw_line(pos + Vector2(0, -4), pos + Vector2(0, 5), Color(0.22, 0.16, 0.10, 0.85), 1.8)

# ---------------- 2. 三层温润木质花架 ----------------
static func draw_shelves(ci: CanvasItem) -> void:
	var sx0 := 112.0
	var sx1 := 1168.0
	var sw := sx1 - sx0

	# 左右两根花架立柱（贯穿三层，落到地板上）
	for ux in [sx0 + 18.0, sx1 - 34.0]:
		ci.draw_rect(Rect2(ux + 4.0, 102.0, 16.0, 456.0), Color(0.08, 0.05, 0.02, 0.22))
		ci.draw_rect(Rect2(ux, 98.0, 16.0, 458.0), Color(0.47, 0.31, 0.17))
		ci.draw_rect(Rect2(ux + 2.0, 98.0, 4.0, 458.0), Color(0.65, 0.46, 0.27, 0.62))
		ci.draw_rect(Rect2(ux + 12.0, 98.0, 4.0, 458.0), Color(0.32, 0.19, 0.09, 0.72))
		# 立柱顶帽
		DU.ellipse(ci, Vector2(ux + 8.0, 98.0), 11.0, 5.5, Color(0.58, 0.40, 0.22))

	# 三层木质层板
	for sy in SHELF_YS:
		# 层板下方柔阴影
		ci.draw_rect(Rect2(sx0 + 6.0, sy + 16.0, sw - 12.0, 11.0), Color(0.06, 0.04, 0.02, 0.18))
		# 托架（每层 4 个木托）
		for bx in [sx0 + 52.0, 408.0, 868.0, sx1 - 68.0]:
			var br_pts := PackedVector2Array([
				Vector2(bx, sy + 15.0), Vector2(bx + 18.0, sy + 15.0),
				Vector2(bx + 13.0, sy + 34.0), Vector2(bx + 5.0, sy + 34.0),
			])
			ci.draw_colored_polygon(br_pts, Color(0.38, 0.24, 0.12))
			ci.draw_line(Vector2(bx + 2.0, sy + 16.0), Vector2(bx + 6.0, sy + 33.0), Color(0.58, 0.40, 0.22, 0.55), 1.5)
		# 层板顶面（透视梯形，有纵深感）
		var top_pts := PackedVector2Array([
			Vector2(sx0 + 10.0, sy - 8.0), Vector2(sx1 - 10.0, sy - 8.0),
			Vector2(sx1, sy + 2.0), Vector2(sx0, sy + 2.0),
		])
		ci.draw_colored_polygon(top_pts, Color(0.68, 0.49, 0.29))
		ci.draw_line(Vector2(sx0 + 10.0, sy - 7.5), Vector2(sx1 - 10.0, sy - 7.5), Color(0.84, 0.67, 0.44, 0.75), 1.8)
		# 层板前立面
		ci.draw_rect(Rect2(sx0, sy + 2.0, sw, 15.0), Color(0.50, 0.33, 0.18))
		ci.draw_line(Vector2(sx0, sy + 2.5), Vector2(sx1, sy + 2.5), Color(0.76, 0.58, 0.36, 0.75), 1.6)
		ci.draw_line(Vector2(sx0, sy + 16.5), Vector2(sx1, sy + 16.5), Color(0.28, 0.16, 0.08, 0.85), 2.0)
		# 细木纹
		for gx in range(0, 5):
			var lx := sx0 + 48.0 + float(gx) * 215.0
			ci.draw_line(Vector2(lx, sy + 7.5), Vector2(lx + 110.0, sy + 7.5), Color(0.38, 0.24, 0.12, 0.42), 1.2)
			ci.draw_line(Vector2(lx + 40.0, sy + 12.0), Vector2(lx + 150.0, sy + 12.0), Color(0.36, 0.22, 0.11, 0.35), 1.1)

# ---------------- 3. 立体花盆（含 6 款稀有盆栽特色外观） ----------------
static func pot_palette(style: String) -> Dictionary:
	match style:
		"star_pot":
			return {"body": Color(0.22, 0.30, 0.62), "hi": Color(0.46, 0.58, 0.90), "sh": Color(0.11, 0.15, 0.38), "rim": Color(0.88, 0.74, 0.30), "accent": Color(1.0, 0.94, 0.55)}
		"coral_pot":
			return {"body": Color(0.92, 0.50, 0.52), "hi": Color(0.99, 0.74, 0.74), "sh": Color(0.68, 0.29, 0.33), "rim": Color(0.96, 0.82, 0.78), "accent": Color(0.55, 0.88, 0.82)}
		"moss_jar":
			return {"body": Color(0.30, 0.58, 0.46), "hi": Color(0.62, 0.86, 0.74), "sh": Color(0.16, 0.36, 0.28), "rim": Color(0.52, 0.78, 0.50), "accent": Color(0.84, 1.0, 0.70)}
		"cloud_bell":
			return {"body": Color(0.88, 0.91, 0.96), "hi": Color(1.0, 1.0, 1.0), "sh": Color(0.66, 0.73, 0.84), "rim": Color(0.74, 0.84, 0.96), "accent": Color(0.58, 0.74, 0.95)}
		"jade_bamboo":
			return {"body": Color(0.26, 0.62, 0.44), "hi": Color(0.52, 0.84, 0.64), "sh": Color(0.14, 0.38, 0.26), "rim": Color(0.42, 0.76, 0.55), "accent": Color(0.88, 0.98, 0.76)}
		"amber_sprout":
			return {"body": Color(0.82, 0.52, 0.16), "hi": Color(0.98, 0.78, 0.36), "sh": Color(0.54, 0.30, 0.07), "rim": Color(0.95, 0.76, 0.28), "accent": Color(1.0, 0.94, 0.62)}
		_:
			# 经典温润陶土盆
			return {"body": Color(0.76, 0.42, 0.25), "hi": Color(0.90, 0.58, 0.39), "sh": Color(0.52, 0.25, 0.13), "rim": Color(0.82, 0.47, 0.29), "accent": Color(0.96, 0.78, 0.56)}

static func draw_pot(ci: CanvasItem, base: Vector2, style: String, moist: float, hovered: bool, empty_glow: float, level: int, t: float, scale_k: float = 1.0) -> void:
	var pal := pot_palette(style)
	var body_c: Color = pal["body"]
	var hi_c: Color = pal["hi"]
	var sh_c: Color = pal["sh"]
	var rim_c: Color = pal["rim"]
	var acc_c: Color = pal["accent"]

	var w_top := 52.0 * scale_k
	var w_bot := 35.0 * scale_k
	var h := POT_H * scale_k
	var rim_y := base.y - h

	# 花盆在木架上的投影
	DU.ellipse(ci, base + Vector2(3.0 * scale_k, 1.0 * scale_k), w_bot * 1.18, 9.0 * scale_k, Color(0.10, 0.05, 0.02, 0.36))

	# 悬停或空盆种花提示微光
	if hovered or empty_glow > 0.02:
		var ga := 0.38 if hovered else (empty_glow * (0.20 + 0.12 * sin(t * 3.8)))
		DU.ellipse(ci, Vector2(base.x, rim_y + 2.0 * scale_k), w_top * 1.20, 18.0 * scale_k, Color(1.0, 0.96, 0.62, ga))

	# 盆身梯形（带左右受光梯度）
	var pts := PackedVector2Array([
		Vector2(base.x - w_top * 0.92, rim_y + 9.0 * scale_k),
		Vector2(base.x + w_top * 0.92, rim_y + 9.0 * scale_k),
		Vector2(base.x + w_bot, base.y - 2.0 * scale_k),
		Vector2(base.x - w_bot, base.y - 2.0 * scale_k),
	])
	var cols := PackedColorArray([hi_c, body_c, sh_c, body_c.darkened(0.08)])
	ci.draw_polygon(pts, cols)
	# 底部弧线收口
	DU.ellipse(ci, Vector2(base.x, base.y - 2.0 * scale_k), w_bot, 5.5 * scale_k, sh_c.darkened(0.05))
	# 左侧竖向柔高光
	var hl_pts := PackedVector2Array([
		Vector2(base.x - w_top * 0.62, rim_y + 13.0 * scale_k),
		Vector2(base.x - w_top * 0.42, rim_y + 13.0 * scale_k),
		Vector2(base.x - w_bot * 0.44, base.y - 5.0 * scale_k),
		Vector2(base.x - w_bot * 0.66, base.y - 5.0 * scale_k),
	])
	ci.draw_colored_polygon(hl_pts, Color(1.0, 1.0, 1.0, 0.16))

	# 稀有盆栽特色纹饰
	var mid_y := lerpf(rim_y + 12.0 * scale_k, base.y - 4.0 * scale_k, 0.5)
	match style:
		"star_pot":
			DU.star(ci, Vector2(base.x, mid_y), 8.5 * scale_k, 3.4 * scale_k, 4, acc_c, t * 0.5)
			DU.star(ci, Vector2(base.x - 22.0 * scale_k, mid_y - 3.0 * scale_k), 4.5 * scale_k, 1.8 * scale_k, 4, acc_c * Color(1, 1, 1, 0.8))
			DU.star(ci, Vector2(base.x + 22.0 * scale_k, mid_y + 2.0 * scale_k), 4.5 * scale_k, 1.8 * scale_k, 4, acc_c * Color(1, 1, 1, 0.8))
		"coral_pot":
			for k in range(-2, 3):
				var sx := base.x + float(k) * 14.0 * scale_k
				ci.draw_line(Vector2(sx, rim_y + 14.0 * scale_k), Vector2(sx * 0.85 + base.x * 0.15, base.y - 5.0 * scale_k), Color(1.0, 0.88, 0.86, 0.42), 2.0 * scale_k)
			ci.draw_circle(Vector2(base.x, mid_y), 4.5 * scale_k, acc_c)
		"moss_jar":
			DU.ellipse(ci, Vector2(base.x, base.y - 10.0 * scale_k), w_bot * 0.86, 8.0 * scale_k, Color(0.42, 0.82, 0.42, 0.55))
			ci.draw_circle(Vector2(base.x - 14.0 * scale_k, mid_y - 4.0 * scale_k), 3.0 * scale_k, acc_c)
			ci.draw_circle(Vector2(base.x + 16.0 * scale_k, mid_y + 1.0 * scale_k), 2.4 * scale_k, acc_c)
		"cloud_bell":
			for ox in [-15.0, 0.0, 15.0]:
				DU.ellipse(ci, Vector2(base.x + ox * scale_k, mid_y + (2.0 if ox != 0.0 else -2.0) * scale_k), 11.0 * scale_k, 6.5 * scale_k, Color(1.0, 1.0, 1.0, 0.72))
		"jade_bamboo":
			ci.draw_line(Vector2(base.x - 6.0 * scale_k, base.y - 5.0 * scale_k), Vector2(base.x - 4.0 * scale_k, rim_y + 14.0 * scale_k), acc_c, 2.2 * scale_k)
			DU.ellipse(ci, Vector2(base.x + 6.0 * scale_k, mid_y - 4.0 * scale_k), 9.0 * scale_k, 3.2 * scale_k, acc_c, -0.45)
			DU.ellipse(ci, Vector2(base.x - 15.0 * scale_k, mid_y + 2.0 * scale_k), 8.0 * scale_k, 2.8 * scale_k, acc_c, 0.45)
		"amber_sprout":
			ci.draw_circle(Vector2(base.x, mid_y), 11.0 * scale_k, Color(1.0, 0.88, 0.45, 0.28))
			DU.drop(ci, Vector2(base.x, mid_y + 3.0 * scale_k), 5.0 * scale_k, acc_c)

	# 盆身轮廓细线
	ci.draw_line(pts[0], pts[3], sh_c.darkened(0.25), 1.6 * scale_k, true)
	ci.draw_line(pts[1], pts[2], sh_c.darkened(0.25), 1.6 * scale_k, true)

	# 盆沿立体厚边
	var rim_h := 13.0 * scale_k
	var rim_rect := Rect2(base.x - w_top, rim_y, w_top * 2.0, rim_h)
	ci.draw_rect(rim_rect, rim_c)
	# 盆沿上方高光与下方暗影
	ci.draw_line(Vector2(base.x - w_top, rim_y + 1.5 * scale_k), Vector2(base.x + w_top, rim_y + 1.5 * scale_k), hi_c.lightened(0.22), 2.2 * scale_k)
	ci.draw_line(Vector2(base.x - w_top * 0.96, rim_y + rim_h), Vector2(base.x + w_top * 0.96, rim_y + rim_h), sh_c.darkened(0.2), 2.2 * scale_k)
	# 盆口内椭圆
	DU.ellipse(ci, Vector2(base.x, rim_y + 1.5 * scale_k), w_top, 11.0 * scale_k, rim_c)
	DU.ellipse_outline(ci, Vector2(base.x, rim_y + 1.5 * scale_k), w_top, 11.0 * scale_k, sh_c.darkened(0.18), 1.6 * scale_k)

	# 盆内松软泥土（干燥浅暖棕 -> 湿润深沃土）
	var dry_soil := Color(0.45, 0.30, 0.17)
	var wet_soil := Color(0.23, 0.14, 0.07)
	var soil_c := dry_soil.lerp(wet_soil, clampf(moist, 0.0, 1.0))
	DU.ellipse(ci, Vector2(base.x, rim_y + 2.5 * scale_k), w_top * 0.86, 8.2 * scale_k, soil_c)
	# 泥土小土丘与细粒质感
	DU.ellipse(ci, Vector2(base.x, rim_y + 1.2 * scale_k), w_top * 0.56, 4.8 * scale_k, soil_c.lightened(0.09))
	for gd in [Vector2(-18, 2), Vector2(-7, -1), Vector2(9, 2), Vector2(20, 0), Vector2(0, 4)]:
		ci.draw_circle(Vector2(base.x, rim_y + 2.0 * scale_k) + gd * scale_k, 1.8 * scale_k, soil_c.darkened(0.22))
	if moist > 0.35:
		# 湿润水光反点
		DU.ellipse(ci, Vector2(base.x - 10.0 * scale_k, rim_y + 1.0 * scale_k), 9.0 * scale_k, 2.2 * scale_k, Color(0.62, 0.88, 1.0, 0.28 * moist))

	# 高阶植物盆身微光星徽（level >= 1）
	if level >= 1 and scale_k >= 0.8:
		var badge_c := Vector2(base.x, base.y - 11.0 * scale_k)
		var star_n := mini(level, 3)
		for k in star_n:
			var ox := (float(k) - float(star_n - 1) * 0.5) * 13.0
			DU.star(ci, badge_c + Vector2(ox, 0.0), 5.6, 2.4, 5, Color(1.0, 0.90, 0.32), 0.0)

# ---------------- 4. 活起来的植物（按成长阶段变化） ----------------
static func draw_plant(ci: CanvasItem, base: Vector2, pid: String, growth: int, bounce: float, happy: bool, t: float, idx: int) -> void:
	var tex := G.spr_tex(pid, 0)
	if tex == null:
		return
	var ph := float(idx) * 0.93
	var stage_scale := 0.64 if growth <= 0 else (0.86 if growth == 1 else 1.12)
	var breath := 1.0 + sin(t * 2.3 + ph) * 0.025
	var sway_rot := sin(t * 1.8 + ph) * (0.048 if growth >= 2 else 0.036)
	# Q 弹缩放（浇水/施肥/音乐时）
	var q_x := 1.0 + sin(bounce * PI * 3.0) * 0.16 * bounce
	var q_y := 1.0 - sin(bounce * PI * 3.0) * 0.14 * bounce

	var soil_center := Vector2(base.x, base.y - POT_H + 3.0)

	# 盛放温暖星光光环 / 音乐愉悦光环
	if growth >= 2:
		var pulse := 0.85 + 0.15 * sin(t * 2.8 + ph)
		ci.draw_circle(soil_center + Vector2(0, -44.0), 52.0 * pulse, Color(1.0, 0.94, 0.52, 0.16))
		ci.draw_circle(soil_center + Vector2(0, -44.0), 34.0 * pulse, Color(1.0, 0.97, 0.72, 0.20))
		for k in 3:
			var a := t * 1.3 + ph + float(k) * (TAU / 3.0)
			var sp := soil_center + Vector2(cos(a) * 44.0, -44.0 + sin(a) * 26.0)
			DU.star(ci, sp, 5.5, 2.2, 4, Color(1.0, 0.96, 0.62, 0.85), t * 1.5)
	elif happy:
		ci.draw_circle(soil_center + Vector2(0, -34.0), 38.0, Color(1.0, 0.76, 0.86, 0.16))

	# 幼苗阶段额外画两片嫩绿小芽衬托
	if growth <= 0:
		DU.ellipse(ci, soil_center + Vector2(-14.0, -4.0), 8.5, 4.2, Color(0.50, 0.86, 0.34), -0.45)
		DU.ellipse(ci, soil_center + Vector2(14.0, -4.0), 8.5, 4.2, Color(0.46, 0.82, 0.30), 0.45)

	# 绘制植物精灵（锚点落在盆土中央）
	var base_sz := 112.0 * stage_scale
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var asp := tw / maxf(1.0, th)
	var draw_w := base_sz * asp
	var draw_h := base_sz
	if draw_w > 134.0 * stage_scale:
		var k := (134.0 * stage_scale) / draw_w
		draw_w *= k
		draw_h *= k

	DU.ellipse(ci, soil_center + Vector2(0.0, 1.5), 22.0 * stage_scale, 5.0 * stage_scale, Color(0.08, 0.04, 0.01, 0.30))
	ci.draw_set_transform(soil_center, sway_rot, Vector2(q_x, breath * q_y))
	ci.draw_texture_rect(tex, Rect2(-draw_w * 0.5, -draw_h + 18.0, draw_w, draw_h), false)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ---------------- 5. 图形需求气泡（零枯燥文字） ----------------
# kind: "harvest" | "water" | "fertilize" | "music"
static func draw_need_bubble(ci: CanvasItem, base: Vector2, kind: String, t: float, idx: int) -> void:
	var bob := sin(t * 3.1 + float(idx) * 0.8) * 3.5
	var c := Vector2(base.x + 48.0, base.y - 114.0 + bob)
	var r := 18.0
	var is_harv := kind == "harvest"
	var bg := Color(1.0, 0.98, 0.86, 0.96) if is_harv else Color(1.0, 1.0, 1.0, 0.94)
	var bd := Color(0.92, 0.68, 0.16, 0.95) if is_harv else Color(0.56, 0.72, 0.58, 0.88)

	# 气泡阴影与小尾巴
	ci.draw_circle(c + Vector2(1.5, 2.5), r + 1.0, Color(0.08, 0.10, 0.06, 0.22))
	var tail := PackedVector2Array([
		c + Vector2(-9.0, r * 0.65),
		c + Vector2(-2.0, r * 0.88),
		c + Vector2(-15.0, r + 7.5),
	])
	ci.draw_colored_polygon(tail, bg)
	ci.draw_circle(c, r, bg)
	ci.draw_arc(c, r, 0.0, TAU, 28, bd, 2.4, true)

	match kind:
		"water":
			DU.drop(ci, c + Vector2(0.0, 3.0), 7.2, Color(0.24, 0.70, 0.98))
			ci.draw_circle(c + Vector2(-2.5, 0.5), 2.1, Color(0.84, 0.97, 1.0, 0.9))
		"harvest":
			var sc := 1.0 + 0.12 * sin(t * 5.0 + float(idx))
			DU.star(ci, c, 11.5 * sc, 5.0 * sc, 4, Color(0.98, 0.74, 0.14), t * 0.8)
			DU.star(ci, c, 6.2 * sc, 2.8 * sc, 4, Color(1.0, 0.96, 0.68), t * 0.8)
		"fertilize":
			DU.ellipse(ci, c + Vector2(-3.0, 1.0), 7.0, 4.2, Color(0.34, 0.76, 0.28), -0.55)
			DU.ellipse(ci, c + Vector2(4.0, -2.0), 6.5, 3.8, Color(0.95, 0.76, 0.22), 0.55)
		"music":
			_draw_note_icon(ci, c + Vector2(-1.0, 1.0), 0.85, Color(0.88, 0.36, 0.62))

static func _draw_note_icon(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_line(c + Vector2(3.0, -9.0) * s, c + Vector2(3.0, 5.0) * s, col, 2.5 * s)
	ci.draw_line(c + Vector2(3.0, -9.0) * s, c + Vector2(10.0, -5.0) * s, col, 2.6 * s)
	DU.ellipse(ci, c + Vector2(-1.0, 6.0) * s, 5.2 * s, 3.8 * s, col, -0.35)

# ---------------- 6. 立体浇水壶倒水动画 ----------------
static func draw_watering_can(ci: CanvasItem, target_base: Vector2, prog: float) -> void:
	# prog: 0..1 -> 0..0.18 飞入, 0.18..0.78 倾斜倒水, 0.78..1.0 收回淡出
	var enter := clampf(prog / 0.18, 0.0, 1.0)
	var leave := clampf((prog - 0.78) / 0.22, 0.0, 1.0)
	var alpha := enter * (1.0 - leave)
	var pour := 0.0
	if prog >= 0.16 and prog <= 0.80:
		pour = sin(clampf((prog - 0.16) / 0.64, 0.0, 1.0) * PI)
		pour = clampf(pour * 1.45, 0.0, 1.0)

	var rest_pos := target_base + Vector2(82.0, -108.0)
	var start_pos := target_base + Vector2(138.0, -148.0)
	var can_pos := start_pos.lerp(rest_pos, enter) + Vector2(0.0, -18.0 * leave)
	var rot := -0.58 * pour

	# 倾斜倒水时的蓝色弧线水柱（落进花盆泥土）
	if pour > 0.35:
		var spout_tip := can_pos + Vector2(-42.0, 4.0).rotated(rot)
		var soil_pt := target_base + Vector2(2.0, -POT_H + 2.0)
		for s in 3:
			var pts := PackedVector2Array()
			var spread := (float(s) - 1.0) * 6.5
			for k in 10:
				var f := float(k) / 9.0
				var p := spout_tip.lerp(soil_pt + Vector2(spread, 0.0), f)
				p.y -= sin(f * PI) * 14.0
				p.y += f * f * 10.0
				pts.append(p)
			ci.draw_polyline(pts, Color(0.42, 0.84, 1.0, 0.78 * alpha * pour), 2.8 - absf(float(s) - 1.0) * 0.6, true)

	# 浇水壶本体（清新薄荷绿珐琅 + 暖铜莲蓬头）
	ci.draw_set_transform(can_pos, rot, Vector2(1.0, 1.0))
	var body_c := Color(0.30, 0.68, 0.56, alpha)
	var hi_c := Color(0.56, 0.88, 0.76, alpha)
	var sh_c := Color(0.16, 0.44, 0.36, alpha)
	var copper := Color(0.86, 0.60, 0.28, alpha)

	# 把手（右侧弧形）
	ci.draw_arc(Vector2(18.0, -2.0), 14.0, -PI * 0.55, PI * 0.55, 16, sh_c, 4.5, true)
	ci.draw_arc(Vector2(18.0, -2.0), 14.0, -PI * 0.55, PI * 0.55, 16, hi_c, 1.8, true)
	# 壶嘴（向左伸出）
	var sp_pts := PackedVector2Array([
		Vector2(-12.0, 6.0), Vector2(-38.0, -6.0),
		Vector2(-36.0, -12.0), Vector2(-10.0, -4.0),
	])
	ci.draw_colored_polygon(sp_pts, body_c)
	DU.ellipse(ci, Vector2(-39.0, -9.0), 5.5, 8.5, copper, -0.4)
	# 壶身圆柱
	ci.draw_rect(Rect2(-16.0, -14.0, 34.0, 28.0), body_c)
	ci.draw_rect(Rect2(-12.0, -12.0, 9.0, 24.0), hi_c)
	ci.draw_rect(Rect2(10.0, -12.0, 8.0, 24.0), sh_c)
	DU.ellipse(ci, Vector2(1.0, -14.0), 17.0, 5.5, hi_c)
	DU.ellipse(ci, Vector2(1.0, -14.0), 11.0, 3.2, Color(0.14, 0.32, 0.28, alpha))
	DU.ellipse(ci, Vector2(1.0, 14.0), 17.0, 5.5, sh_c)
	# 顶部提梁
	ci.draw_arc(Vector2(1.0, -16.0), 14.0, PI, TAU, 16, copper, 3.4, true)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ---------------- 7. 花园小蜗牛 ----------------
static func draw_snail(ci: CanvasItem, pos: Vector2, facing: float, boost_t: float, t: float) -> void:
	var f := 1.0 if facing >= 0.0 else -1.0
	var wiggle := sin(t * (10.0 if boost_t > 0.0 else 3.6)) * 1.5
	# 地面柔影
	DU.ellipse(ci, pos + Vector2(0.0, 7.0), 22.0, 5.0, Color(0.08, 0.04, 0.01, 0.28))

	ci.draw_set_transform(pos, 0.0, Vector2(f, 1.0))
	# 身体（奶黄浅米）
	var body_c := Color(0.95, 0.89, 0.72)
	DU.ellipse(ci, Vector2(2.0, 3.5), 21.0, 6.8, body_c)
	DU.ellipse(ci, Vector2(17.0, -1.0 + wiggle * 0.4), 8.2, 7.4, body_c.lightened(0.05))
	# 腮红
	ci.draw_circle(Vector2(19.5, 1.5), 2.4, Color(0.98, 0.56, 0.58, 0.72))
	# 触角与圆圆小眼睛
	for ex in [18.0, 23.0]:
		var sway := sin(t * 4.5 + ex) * 1.4
		ci.draw_line(Vector2(ex, -6.0), Vector2(ex + 3.0 + sway, -16.0), body_c.darkened(0.1), 2.0)
		ci.draw_circle(Vector2(ex + 3.0 + sway, -16.5), 2.6, Color.WHITE)
		ci.draw_circle(Vector2(ex + 3.8 + sway, -16.5), 1.4, Color(0.12, 0.09, 0.07))

	# 焦糖螺旋壳
	var sc := Vector2(-5.0, -6.5 + wiggle * 0.35)
	ci.draw_circle(sc, 13.5, Color(0.76, 0.48, 0.25))
	ci.draw_circle(sc + Vector2(-2.0, -2.0), 10.2, Color(0.86, 0.60, 0.34))
	# 壳上螺旋线
	var sp := PackedVector2Array()
	for k in 22:
		var a := float(k) * 0.42
		var r := float(k) * 0.48
		sp.append(sc + Vector2(cos(a) * r, sin(a) * r))
	ci.draw_polyline(sp, Color(0.48, 0.26, 0.11, 0.85), 2.0, true)
	ci.draw_circle(sc + Vector2(-4.5, -5.0), 2.6, Color(1.0, 0.96, 0.86, 0.55))

	# 加速状态小爱心/汗珠
	if boost_t > 0.0:
		var hc := Vector2(18.0, -26.0 - sin(t * 8.0) * 3.0)
		ci.draw_circle(hc + Vector2(-3.0, 0.0), 3.6, Color(1.0, 0.42, 0.54))
		ci.draw_circle(hc + Vector2(3.0, 0.0), 3.6, Color(1.0, 0.42, 0.54))
		ci.draw_colored_polygon(PackedVector2Array([hc + Vector2(-6.2, 1.0), hc + Vector2(6.2, 1.0), hc + Vector2(0.0, 8.0)]), Color(1.0, 0.42, 0.54))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

# ---------------- 8. 发光掉落花种 ----------------
static func draw_dropped_seed(ci: CanvasItem, pos: Vector2, t: float, ph: float) -> void:
	var pulse := 0.86 + 0.14 * sin(t * 5.2 + ph)
	var bob := sin(t * 3.6 + ph) * 2.5
	var p := pos + Vector2(0.0, bob)
	ci.draw_circle(p, 16.0 * pulse, Color(1.0, 0.92, 0.42, 0.24))
	ci.draw_circle(p, 10.5 * pulse, Color(1.0, 0.95, 0.62, 0.40))
	DU.drop(ci, p + Vector2(0.0, 2.0), 6.2, Color(0.98, 0.78, 0.20))
	DU.drop(ci, p + Vector2(-1.2, 1.5), 3.2, Color(1.0, 0.97, 0.78))
	DU.star(ci, p + Vector2(6.0, -7.0), 4.8 * pulse, 1.8 * pulse, 4, Color(1.0, 1.0, 0.85, 0.9), t * 1.4)

# ---------------- 9. 工具栏自绘实体图标 ----------------
static func draw_tool_icon(ci: CanvasItem, kind: String, c: Vector2, s: float = 1.0) -> void:
	match kind:
		"water":
			# 浇水壶图标
			ci.draw_rect(Rect2(c + Vector2(-10, -7) * s, Vector2(20, 16) * s), Color(0.28, 0.70, 0.58))
			ci.draw_rect(Rect2(c + Vector2(-7, -5) * s, Vector2(6, 12) * s), Color(0.56, 0.88, 0.78))
			ci.draw_line(c + Vector2(-10, 1) * s, c + Vector2(-20, -6) * s, Color(0.28, 0.70, 0.58), 4.0 * s)
			ci.draw_circle(c + Vector2(-21, -7) * s, 3.6 * s, Color(0.88, 0.64, 0.28))
			ci.draw_arc(c + Vector2(10, 1) * s, 7.5 * s, -PI * 0.5, PI * 0.5, 12, Color(0.20, 0.50, 0.42), 2.8 * s, true)
			DU.drop(ci, c + Vector2(-18, 8) * s, 3.6 * s, Color(0.36, 0.80, 1.0))
		"fertilize":
			# 花肥小布袋 + 金叶
			DU.ellipse(ci, c + Vector2(0, 4) * s, 12.5 * s, 11.5 * s, Color(0.84, 0.62, 0.28))
			DU.ellipse(ci, c + Vector2(-3, 2) * s, 6.0 * s, 7.0 * s, Color(0.95, 0.78, 0.44))
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(-7, -8) * s, c + Vector2(7, -8) * s,
				c + Vector2(5, -14) * s, c + Vector2(-5, -14) * s,
			]), Color(0.76, 0.52, 0.22))
			ci.draw_line(c + Vector2(-6, -8) * s, c + Vector2(6, -8) * s, Color(0.52, 0.30, 0.12), 2.5 * s)
			DU.ellipse(ci, c + Vector2(0, 4) * s, 5.5 * s, 3.2 * s, Color(0.34, 0.78, 0.28), -0.5)
			DU.star(ci, c + Vector2(12, -8) * s, 5.0 * s, 2.0 * s, 4, Color(1.0, 0.92, 0.38))
		"music":
			# 音乐盒 + 音符
			ci.draw_rect(Rect2(c + Vector2(-13, -3) * s, Vector2(22, 15) * s), Color(0.72, 0.42, 0.22))
			ci.draw_rect(Rect2(c + Vector2(-11, -1) * s, Vector2(18, 11) * s), Color(0.86, 0.58, 0.32))
			ci.draw_line(c + Vector2(9, 4) * s, c + Vector2(16, 4) * s, Color(0.95, 0.80, 0.36), 2.4 * s)
			ci.draw_circle(c + Vector2(16, 4) * s, 2.8 * s, Color(0.98, 0.86, 0.42))
			_draw_note_icon(ci, c + Vector2(-2, -11) * s, 0.88 * s, Color(0.95, 0.38, 0.64))
		"harvest":
			# 收获竹篮 + 闪亮花种
			var b_pts := PackedVector2Array([
				c + Vector2(-15, -2) * s, c + Vector2(15, -2) * s,
				c + Vector2(11, 13) * s, c + Vector2(-11, 13) * s,
			])
			ci.draw_colored_polygon(b_pts, Color(0.80, 0.56, 0.26))
			ci.draw_line(c + Vector2(-13, 4) * s, c + Vector2(13, 4) * s, Color(0.56, 0.36, 0.14), 2.0 * s)
			ci.draw_line(c + Vector2(-11, 9) * s, c + Vector2(11, 9) * s, Color(0.56, 0.36, 0.14), 2.0 * s)
			ci.draw_arc(c + Vector2(0, -2) * s, 11.0 * s, PI, TAU, 16, Color(0.66, 0.44, 0.18), 3.0 * s, true)
			DU.star(ci, c + Vector2(-4, -5) * s, 6.2 * s, 2.6 * s, 4, Color(1.0, 0.88, 0.26))
			DU.star(ci, c + Vector2(6, -4) * s, 4.8 * s, 2.0 * s, 4, Color(1.0, 0.96, 0.58))
		"plant":
			# 种花嫩芽 + 小盆
			var p_pts := PackedVector2Array([
				c + Vector2(-10, 2) * s, c + Vector2(10, 2) * s,
				c + Vector2(7, 13) * s, c + Vector2(-7, 13) * s,
			])
			ci.draw_colored_polygon(p_pts, Color(0.78, 0.42, 0.24))
			ci.draw_rect(Rect2(c + Vector2(-12, -1) * s, Vector2(24, 4) * s), Color(0.88, 0.52, 0.32))
			ci.draw_line(c + Vector2(0, 0) * s, c + Vector2(0, -11) * s, Color(0.28, 0.68, 0.24), 2.8 * s)
			DU.ellipse(ci, c + Vector2(-7, -9) * s, 7.2 * s, 4.2 * s, Color(0.42, 0.82, 0.30), -0.45)
			DU.ellipse(ci, c + Vector2(7, -11) * s, 7.2 * s, 4.2 * s, Color(0.48, 0.88, 0.34), 0.45)
		"shovel":
			# 小园艺铲子
			ci.draw_line(c + Vector2(-10, 10) * s, c + Vector2(4, -4) * s, Color(0.68, 0.44, 0.20), 4.2 * s)
			ci.draw_circle(c + Vector2(-11, 11) * s, 3.6 * s, Color(0.50, 0.30, 0.12))
			var sh_pts := PackedVector2Array([
				c + Vector2(2, -6) * s, c + Vector2(8, 0) * s,
				c + Vector2(16, -12) * s, c + Vector2(12, -16) * s,
			])
			ci.draw_colored_polygon(sh_pts, Color(0.74, 0.80, 0.86))
			ci.draw_line(c + Vector2(3, -5) * s, c + Vector2(13, -15) * s, Color(0.95, 0.98, 1.0, 0.7), 1.8 * s)

static func draw_round_rect(ci: CanvasItem, r: Rect2, radius: float, fill: Color, border: Color = Color(0, 0, 0, 0), border_w: float = 0.0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	if border_w > 0.0:
		sb.set_border_width_all(int(ceilf(border_w)))
	sb.set_corner_radius_all(int(radius))
	ci.draw_style_box(sb, r)
