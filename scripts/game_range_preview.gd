extends RefCounted
# 放置植物时的作用范围 / 光环预览（覆盖全部 60 种植物，视觉柔和克制，绝不遮挡植物与害虫）

const BLAST_3X3 := ["chili", "popcorn"]
const HEAL_3X3 := ["aloe", "healbell"]
const BUFF_3X3 := ["marigold", "warhorn", "sunbell", "lantern"]
const CHILL_3X3 := ["mint"]
const SHIELD_1X3 := ["shieldmoss"]
const THREE_LANE := ["crossbow", "burrking"]
const FULL_LAWN := ["crystal", "fan", "hive", "starflower"]
const SELF_ONLY := ["dew", "twin", "honey", "moss", "lotusbank", "shell", "bamboo", "pear", "armor", "ironbark", "nettle"]
const MELEE_SPAN := {
	"snaptrap": 1.0,
	"vine": 2.0,
	"thump": 2.0,
	"gustreed": 3.0,
	"snare": 3.0,
	"charmorchid": 3.0,
	"glow": 3.5,
	"puffball": 3.5,
}
const ICE_LANE := ["frost", "frostbell", "gluepod"]
const SPLASH_LANE := ["pome", "corona", "mortar", "cone"]

static func _fill_tile(ci: CanvasItem, game, r: int, c: int, col: Color) -> void:
	var rect := Rect2(game.LAWN_X + game.CW * float(c) + 4.0, game.LAWN_Y + game.CH * float(r) + 4.0, game.CW - 8.0, game.CH - 8.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(8)
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)

static func _dashed_rect(ci: CanvasItem, r: Rect2, rad: float, col: Color, w: float, dash: float, gap: float, t: float) -> void:
	var pts := PackedVector2Array()
	var rr := minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var corners := [
		[r.position + Vector2(rr, rr), PI, PI * 1.5],
		[Vector2(r.end.x - rr, r.position.y + rr), PI * 1.5, TAU],
		[r.end - Vector2(rr, rr), 0.0, PI * 0.5],
		[Vector2(r.position.x + rr, r.end.y - rr), PI * 0.5, PI],
	]
	for cnr in corners:
		var cc: Vector2 = cnr[0]
		for i in 6:
			var a: float = lerpf(cnr[1], cnr[2], float(i) / 5.0)
			pts.append(cc + Vector2(cos(a), sin(a)) * rr)
	pts.append(pts[0])
	var period := dash + gap
	var phase := fmod(t * 16.0, period)
	var acc := -phase
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		if seg <= 0.001:
			continue
		var d := 0.0
		while d < seg:
			var t0 := fmod(acc + d + period * 4.0, period)
			var step: float
			if t0 < dash:
				step = minf(dash - t0, seg - d)
				ci.draw_line(a.lerp(b, d / seg), a.lerp(b, (d + step) / seg), col, w)
			else:
				step = minf(period - t0, seg - d)
			d += maxf(step, 0.01)
		acc += seg

static func _draw_3x3(ci: CanvasItem, game, cell: Vector2i, fill_col: Color, border_col: Color, t: float) -> void:
	var r0 := maxi(0, cell.y - 1)
	var r1 := mini(game.ROWS - 1, cell.y + 1)
	var c0 := maxi(0, cell.x - 1)
	var c1 := mini(game.COLS - 1, cell.x + 1)
	for rr in range(r0, r1 + 1):
		for cc in range(c0, c1 + 1):
			_fill_tile(ci, game, rr, cc, fill_col)
	var box := Rect2(
		game.LAWN_X + game.CW * float(c0) + 3.0,
		game.LAWN_Y + game.CH * float(r0) + 3.0,
		game.CW * float(c1 - c0 + 1) - 6.0,
		game.CH * float(r1 - r0 + 1) - 6.0
	)
	_dashed_rect(ci, box, 12.0, Color(border_col.r, border_col.g, border_col.b, minf(0.85, border_col.a + 0.16)), 3.0, 11.0, 6.0, t)

static func _draw_lane_strip(ci: CanvasItem, game, r: int, c_start: int, span_cols: float, fill_col: Color, border_col: Color, t: float) -> void:
	var max_w: float = float(game.CW) * float(game.COLS - c_start)
	var w: float = minf(max_w, float(game.CW) * span_cols)
	if w <= 8.0:
		return
	var rect := Rect2(game.LAWN_X + game.CW * float(c_start) + 4.0, game.LAWN_Y + game.CH * float(r) + 5.0, w - 8.0, game.CH - 10.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill_col
	sb.set_corner_radius_all(8)
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)
	_dashed_rect(ci, rect, 8.0, Color(border_col.r, border_col.g, border_col.b, minf(0.80, border_col.a + 0.14)), 2.5, 11.0, 7.0, t)

static func draw_preview(game, ci: CanvasItem, pid: String, cell: Vector2i, t: float) -> void:
	if pid == "" or pid == "shovel" or pid == "nectar" or cell.x < 0:
		return
	var pulse := 0.85 + 0.15 * sin(t * 4.5)
	if BLAST_3X3.has(pid):
		# 爆炸：暖橙红 3×3
		_draw_3x3(ci, game, cell, Color(1.0, 0.44, 0.22, 0.20 * pulse), Color(1.0, 0.50, 0.24, 0.62), t)
	elif pid == "berry":
		# 爆浆莓：暖橙红中心爆破圈
		_fill_tile(ci, game, cell.y, cell.x, Color(1.0, 0.45, 0.24, 0.22 * pulse))
		var c: Vector2 = game.cell_center(cell.y, cell.x)
		ci.draw_arc(c, 52.0, 0.0, TAU, 28, Color(1.0, 0.52, 0.25, 0.58 * pulse), 2.5)
	elif HEAL_3X3.has(pid):
		# 治疗：嫩绿 3×3
		_draw_3x3(ci, game, cell, Color(0.36, 0.92, 0.52, 0.19 * pulse), Color(0.38, 0.95, 0.56, 0.58), t)
	elif BUFF_3X3.has(pid):
		# 光环 / 照明：暖金 3×3
		_draw_3x3(ci, game, cell, Color(1.0, 0.82, 0.30, 0.18 * pulse), Color(1.0, 0.86, 0.36, 0.56), t)
	elif CHILL_3X3.has(pid):
		# 薄荷草：淡青 3×3 减速光环
		_draw_3x3(ci, game, cell, Color(0.42, 0.92, 0.98, 0.19 * pulse), Color(0.48, 0.96, 1.0, 0.58), t)
	elif SHIELD_1X3.has(pid):
		# 护盾苔：前后 3 格翠绿护盾
		var c0 := maxi(0, cell.x - 1)
		var c1 := mini(game.COLS - 1, cell.x + 1)
		for cc in range(c0, c1 + 1):
			_fill_tile(ci, game, cell.y, cc, Color(0.36, 0.94, 0.62, 0.21 * pulse))
		var box := Rect2(game.LAWN_X + game.CW * float(c0) + 3.0, game.LAWN_Y + game.CH * float(cell.y) + 4.0, game.CW * float(c1 - c0 + 1) - 6.0, game.CH - 8.0)
		_dashed_rect(ci, box, 10.0, Color(0.40, 0.96, 0.68, 0.60), 2.5, 10.0, 6.0, t)
	elif pid == "ember":
		# 炭火菊：单行火弹 + 周围 3×3 暖意护盾
		_draw_lane_strip(ci, game, cell.y, cell.x, float(game.COLS - cell.x), Color(1.0, 0.62, 0.28, 0.14), Color(1.0, 0.68, 0.32, 0.42), t)
		_draw_3x3(ci, game, cell, Color(1.0, 0.72, 0.28, 0.15 * pulse), Color(1.0, 0.76, 0.32, 0.54), t)
	elif pid == "glowcap":
		# 夜星伞：单行穿透光球 + 周围 3×3 驱雾照明
		_draw_lane_strip(ci, game, cell.y, cell.x, float(game.COLS - cell.x), Color(0.48, 0.88, 1.0, 0.15), Color(0.55, 0.92, 1.0, 0.44), t)
		_draw_3x3(ci, game, cell, Color(1.0, 0.88, 0.42, 0.12 * pulse), Color(1.0, 0.90, 0.48, 0.46), t)
	elif MELEE_SPAN.has(pid):
		# 近战 / 短程前方 N 格：淡青
		var span: float = float(MELEE_SPAN[pid]) + 0.6
		_draw_lane_strip(ci, game, cell.y, cell.x, span, Color(0.40, 0.94, 0.88, 0.19 * pulse), Color(0.46, 0.98, 0.92, 0.56), t)
	elif pid == "caltrop":
		# 菱刺：本格水面陷阱
		_fill_tile(ci, game, cell.y, cell.x, Color(0.38, 0.86, 1.0, 0.22 * pulse))
	elif THREE_LANE.has(pid):
		# 三线射手：天蓝三行
		for dr in [-1, 0, 1]:
			var rr: int = cell.y + dr
			if rr >= 0 and rr < game.ROWS:
				_draw_lane_strip(ci, game, rr, cell.x, float(game.COLS - cell.x), Color(0.42, 0.86, 1.0, 0.16), Color(0.48, 0.90, 1.0, 0.46), t)
	elif FULL_LAWN.has(pid):
		# 全屏 / 全场追踪：淡天蓝全草坪 + 虚线边框
		var lawn := Rect2(game.LAWN_X + 4.0, game.LAWN_Y + 4.0, game.CW * float(game.COLS) - 8.0, game.CH * float(game.ROWS) - 8.0)
		ci.draw_rect(lawn, Color(0.55, 0.88, 1.0, 0.09 * pulse))
		_dashed_rect(ci, lawn, 12.0, Color(0.62, 0.92, 1.0, 0.48), 2.5, 14.0, 8.0, t)
	elif SELF_ONLY.has(pid):
		# 纯产露 / 护墙 / 地面尖刺：仅保持干净的格子高亮，不叠加多余色块
		return
	elif ICE_LANE.has(pid):
		# 冰系单行
		_draw_lane_strip(ci, game, cell.y, cell.x, float(game.COLS - cell.x), Color(0.45, 0.90, 1.0, 0.17), Color(0.55, 0.94, 1.0, 0.48), t)
	elif SPLASH_LANE.has(pid):
		# 溅射抛射单行（微暖橙）
		_draw_lane_strip(ci, game, cell.y, cell.x, float(game.COLS - cell.x), Color(1.0, 0.68, 0.36, 0.15), Color(1.0, 0.72, 0.40, 0.44), t)
	else:
		# 其余单行远程射手：淡天蓝
		_draw_lane_strip(ci, game, cell.y, cell.x, float(game.COLS - cell.x), Color(0.45, 0.88, 1.0, 0.15), Color(0.52, 0.92, 1.0, 0.42), t)
