extends RefCounted
# 图鉴「点击演示技能与弹道」专属演示渲染器
# 全部 60 种植物逐一独立配置，与实战弹道外观、轨迹与命中特效保持一致

const DU = preload("res://scripts/draw_util.gd")
const D = preload("res://scripts/data.gd")

const DEMO_DURATION := 1.55

const PROJ_S := {
	"seed": 0.96,
	"ice": 0.94,
	"puff": 1.02,
	"bee": 0.90,
	"cone": 1.08,
}

# 全部 60 种植物专属演示注册表（用于校验 60/60 零回退）
const PLANT_DEMOS := [
	"dew", "burr", "shell", "frost", "chili", "puff", "vine", "bell", "bubble", "hive",
	"bamboo", "berry", "thistle", "mint", "aloe", "reed", "glow", "twin", "cone", "thump",
	"honey", "moss", "crystal", "fan", "pome", "prism", "acorn", "puffball", "hyacinth", "caltrop",
	"netfern", "marigold", "pear", "armor", "burrking", "nettle", "lantern", "ember", "snare", "corona",
	"sunbell", "lotusbank", "crossbow", "piercer", "ricochet", "mortar", "starflower", "voltivy", "gluepod", "gustreed",
	"charmorchid", "frostbell", "ironbark", "shieldmoss", "healbell", "warhorn", "snaptrap", "popcorn", "coralspike", "glowcap",
]

static func has_plant_demo(pid: String) -> bool:
	return pid in PLANT_DEMOS

const PEST_DEMO = preload("res://scripts/almanac_pest_demo.gd")

static func demo_sound(id: String, kind: String, boss_skill_idx: int = 0) -> String:
	if kind == "boss" or kind == "pest":
		return PEST_DEMO.demo_sound(id, kind, boss_skill_idx)
	if kind == "item":
		return "click"
	match id:
		"dew", "twin", "honey", "moss", "sunbell", "lotusbank":
			return "dew_make"
		"chili", "berry", "popcorn", "corona", "mortar", "pome":
			return "boom"
		"bell", "voltivy", "prism":
			return "hit"
		"frost", "crystal", "frostbell", "mint":
			return "shoot_seed"
		"fan", "gustreed":
			return "click"
	return "shoot_seed"

# ---------------- 通用小图形工具 ----------------
static func _orb(c: CanvasItem, p: Vector2, r: float, glow: Color, body: Color, rim: Color = Color(1, 1, 1, 0.92)) -> void:
	c.draw_circle(p, r * 1.5, Color(glow.r, glow.g, glow.b, 0.24 * glow.a))
	c.draw_circle(p, r * 1.16, Color(glow.r, glow.g, glow.b, 0.38 * glow.a))
	c.draw_circle(p, r, body)
	c.draw_circle(p + Vector2(-r * 0.22, -r * 0.22), r * 0.6, body.lightened(0.26))
	c.draw_circle(p + Vector2(-r * 0.32, -r * 0.32), r * 0.26, rim)

static func _tag(c: CanvasItem, p: Vector2, text: String, col: Color, sz: int = 13) -> void:
	var x := clampf(p.x - 36.0, 8.0, c.size.x - 80.0)
	var y := clampf(p.y, 22.0, c.size.y - 30.0)
	c.draw_string(G.font_bold, Vector2(x + 1, y + 1), text, HORIZONTAL_ALIGNMENT_CENTER, 72.0, sz, Color(0.12, 0.08, 0.04, 0.55 * col.a))
	c.draw_string(G.font_bold, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_CENTER, 72.0, sz, col)

static func _dummy(c: CanvasItem, p: Vector2, floor_y: float, sc: float = 1.0, tint: Color = Color(0.76, 0.52, 0.32), alpha: float = 1.0, shielded: bool = false) -> void:
	if floor_y > 0.0:
		G.draw_shadow(c, Vector2(p.x, floor_y), 20.0 * sc, 6.0 * sc, 0.34 * alpha)
	c.draw_rect(Rect2(p.x - 3.5 * sc, p.y + 3.0 * sc, 7.0 * sc, 16.0 * sc), Color(0.45, 0.28, 0.14, alpha))
	c.draw_circle(p + Vector2(0, -9.0 * sc), 14.0 * sc, Color(tint.r, tint.g, tint.b, alpha))
	c.draw_circle(p + Vector2(0, -9.0 * sc), 9.5 * sc, Color(0.96, 0.90, 0.76, alpha))
	c.draw_circle(p + Vector2(0, -9.0 * sc), 4.8 * sc, Color(0.88, 0.22, 0.2, alpha))
	if shielded:
		c.draw_arc(p + Vector2(-4.0 * sc, -9.0 * sc), 16.0 * sc, PI * 0.65, PI * 1.35, 12, Color(0.55, 0.62, 0.72, 0.95 * alpha), 4.0 * sc)

static func _fly_dummy(c: CanvasItem, p: Vector2, t: float, sc: float = 0.85, tint: Color = Color(0.68, 0.48, 0.76), alpha: float = 1.0) -> void:
	var w := absf(sin(t * 22.0)) * 9.0 * sc + 3.0 * sc
	DU.ellipse(c, p + Vector2(-9.0 * sc, -13.0 * sc), 8.0 * sc, w, Color(0.95, 0.97, 1.0, 0.78 * alpha), -0.35)
	DU.ellipse(c, p + Vector2(9.0 * sc, -13.0 * sc), 8.0 * sc, w, Color(0.95, 0.97, 1.0, 0.78 * alpha), 0.35)
	c.draw_circle(p + Vector2(0, -6.0 * sc), 11.0 * sc, Color(tint.r, tint.g, tint.b, alpha))
	c.draw_circle(p + Vector2(0, -6.0 * sc), 7.2 * sc, Color(0.96, 0.92, 0.84, alpha))
	c.draw_circle(p + Vector2(0, -6.0 * sc), 3.6 * sc, Color(0.88, 0.22, 0.2, alpha))

static func _ally(c: CanvasItem, p: Vector2, floor_y: float, glow: Color = Color(0, 0, 0, 0)) -> void:
	G.draw_shadow(c, Vector2(p.x, floor_y), 18.0, 5.5, 0.32)
	if glow.a > 0.01:
		c.draw_circle(p + Vector2(0, -10), 22.0, glow)
	c.draw_line(p + Vector2(0, 8), p + Vector2(0, -6), Color(0.28, 0.62, 0.22), 4.0)
	DU.ellipse(c, p + Vector2(-8, -4), 8.0, 4.2, Color(0.36, 0.74, 0.26), -0.45)
	DU.ellipse(c, p + Vector2(8, -4), 8.0, 4.2, Color(0.36, 0.74, 0.26), 0.45)
	c.draw_circle(p + Vector2(0, -14), 10.5, Color(0.58, 0.88, 0.36))
	c.draw_circle(p + Vector2(-3.5, -16), 2.2, Color(0.16, 0.24, 0.1))
	c.draw_circle(p + Vector2(3.5, -16), 2.2, Color(0.16, 0.24, 0.1))

static func _water_patch(c: CanvasItem, x1: float, x2: float, y: float, t: float) -> void:
	var w := x2 - x1
	var cx := (x1 + x2) * 0.5
	DU.ellipse(c, Vector2(cx, y + 2.0), w * 0.5, 16.0, Color(0.22, 0.68, 0.92, 0.55))
	DU.ellipse(c, Vector2(cx, y), w * 0.42, 11.0, Color(0.45, 0.86, 1.0, 0.45))
	var rw := 12.0 + fmod(t * 24.0, 26.0)
	var ra := clampf(1.0 - (rw - 12.0) / 26.0, 0.0, 1.0)
	c.draw_arc(Vector2(cx + 12.0, y), rw, 0.0, TAU, 20, Color(0.85, 0.98, 1.0, 0.55 * ra), 1.8)

static func _fog_bank(c: CanvasItem, p: Vector2, alpha: float) -> void:
	if alpha <= 0.01:
		return
	c.draw_circle(p + Vector2(-14, -12), 26.0, Color(0.32, 0.38, 0.52, 0.45 * alpha))
	c.draw_circle(p + Vector2(10, -20), 30.0, Color(0.38, 0.44, 0.58, 0.42 * alpha))
	c.draw_circle(p + Vector2(0, 4), 24.0, Color(0.30, 0.36, 0.48, 0.40 * alpha))

static func _dew_drop(c: CanvasItem, p: Vector2, r: float, col: Color = Color(0.45, 0.88, 1.0)) -> void:
	c.draw_circle(p, r * 1.45, Color(col.r, col.g, col.b, 0.32))
	c.draw_circle(p, r, col)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.72, -r * 0.2), p + Vector2(0, -r * 1.45), p + Vector2(r * 0.72, -r * 0.2)]), col)
	c.draw_circle(p + Vector2(-r * 0.3, -r * 0.25), r * 0.3, Color(1, 1, 1, 0.9))

static func _bolt(c: CanvasItem, a: Vector2, b: Vector2, seed_t: float, outer: Color, inner: Color, width: float = 4.0) -> void:
	var dir := (b - a)
	var perp := Vector2(-dir.y, dir.x).normalized()
	var pts := PackedVector2Array([
		a,
		a.lerp(b, 0.28) + perp * (sin(seed_t * 42.0) * 9.0 + 5.0),
		a.lerp(b, 0.55) - perp * (cos(seed_t * 38.0) * 9.0 + 4.0),
		a.lerp(b, 0.78) + perp * (sin(seed_t * 50.0) * 6.0),
		b,
	])
	c.draw_polyline(pts, outer, width, true)
	c.draw_polyline(pts, inner, maxf(1.5, width * 0.45), true)

static func _star_shape(c: CanvasItem, p: Vector2, r: float, rot: float, col: Color, pts_n: int = 4) -> void:
	c.draw_circle(p, r * 1.35, Color(col.r, col.g, col.b, 0.3))
	for i in pts_n:
		var a := float(i) * TAU / float(pts_n) + rot
		c.draw_line(p, p + Vector2(cos(a), sin(a)) * r, col, 2.8, true)
	c.draw_circle(p, r * 0.45, Color(1, 1, 0.92, col.a))

static func _burst_sparks(c: CanvasItem, p: Vector2, imp: float, n: int, rad: float, col: Color) -> void:
	var a := clampf(1.0 - imp, 0.0, 1.0)
	if a <= 0.01:
		return
	c.draw_arc(p, 8.0 + imp * rad, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.75 * a), 3.0)
	for i in n:
		var ang := float(i) * TAU / float(n) + 0.3
		var sp := p + Vector2(cos(ang), sin(ang)) * (6.0 + imp * rad * 1.15)
		c.draw_circle(sp, 3.6 * a + 1.0, Color(col.r, col.g, col.b, 0.9 * a))

static func _proj_spr(c: CanvasItem, key: String, p: Vector2, rot: float, sc: float = 1.0) -> void:
	var s: float = float(PROJ_S.get(key, 0.75)) * sc
	c.draw_set_transform(p, rot, Vector2.ONE)
	G.draw_spr(c, "proj_" + key, 0, Vector2.ZERO, s)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _mini_wall(c: CanvasItem, p: Vector2, floor_y: float, roof: bool = false) -> void:
	if roof:
		c.draw_colored_polygon(PackedVector2Array([
			Vector2(p.x - 16, floor_y + 4), Vector2(p.x - 16, floor_y - 26),
			Vector2(p.x, floor_y - 38), Vector2(p.x + 16, floor_y - 26), Vector2(p.x + 16, floor_y + 4)
		]), Color(0.72, 0.44, 0.24))
		c.draw_line(Vector2(p.x - 18, floor_y - 25), Vector2(p.x, floor_y - 39), Color(0.52, 0.26, 0.14), 3.0)
		c.draw_line(Vector2(p.x, floor_y - 39), Vector2(p.x + 18, floor_y - 25), Color(0.52, 0.26, 0.14), 3.0)
	else:
		c.draw_rect(Rect2(p.x - 10, floor_y - 32, 20, 36), Color(0.58, 0.54, 0.48))
		c.draw_rect(Rect2(p.x - 10, floor_y - 32, 20, 36), Color(0.38, 0.34, 0.30), false, 2.0)
		c.draw_line(Vector2(p.x - 10, floor_y - 16), Vector2(p.x + 10, floor_y - 16), Color(0.42, 0.38, 0.34), 1.6)

# ---------------- 主入口：绘制植物演示 ----------------
static func draw_plant_demo(c: CanvasItem, pid: String, area: Rect2, size: Vector2, floor_y: float, t: float, dt: float) -> void:
	var cx := area.position.x + area.size.x * 0.5
	var muzzle := Vector2(area.end.x - 16.0, size.y * 0.48)
	var lob_src := Vector2(cx + 12.0, size.y * 0.32)
	var d_main := Vector2(size.x - 44.0, floor_y - 22.0)
	var d_far := Vector2(size.x - 32.0, floor_y - 22.0)
	var d_mid := Vector2(size.x - 74.0, floor_y - 22.0)
	var d_top := Vector2(size.x - 44.0, size.y * 0.32)
	var d_bot := Vector2(size.x - 44.0, floor_y - 10.0)
	var active := dt > 0.0

	match pid:
		# ====== 1. 产露系 (6种) ======
		"dew":
			if active:
				var u := clampf(dt / 0.9, 0.0, 1.0)
				var dp := Vector2(cx + 58.0 * u, floor_y - 34.0 - sin(u * PI) * 56.0)
				_dew_drop(c, dp, 11.0, Color(0.42, 0.88, 1.0))
				for i in 4:
					var a := float(i) * PI * 0.5 + t * 4.0
					c.draw_circle(dp + Vector2(cos(a), sin(a)) * 18.0, 2.2, Color(0.85, 0.98, 1.0, 0.75 * (1.0 - u * 0.4)))
				_tag(c, dp + Vector2(0, -18), "+25 露珠", Color(0.12, 0.48, 0.86, clampf(1.3 - u, 0.0, 1.0)))

		"twin":
			if active:
				for j in 2:
					var u := clampf((dt - float(j) * 0.12) / 0.9, 0.0, 1.0)
					if u > 0.0:
						var ox := (44.0 + float(j) * 44.0) * u
						var dp := Vector2(cx + ox, floor_y - 32.0 - sin(u * PI) * (50.0 + float(j) * 14.0))
						_dew_drop(c, dp, 9.5, Color(0.45, 0.90, 1.0))
						_tag(c, dp + Vector2(0, -16), "+25", Color(0.12, 0.48, 0.86, clampf(1.25 - u, 0.0, 1.0)), 12)

		"honey":
			if active:
				if dt < 0.42:
					var ch := dt / 0.42
					c.draw_circle(Vector2(cx + 12.0, floor_y - 36.0), 14.0 + ch * 16.0, Color(1.0, 0.78, 0.18, 0.35 * ch))
					_tag(c, Vector2(cx + 42.0, floor_y - 68.0), "蓄蜜中...", Color(0.82, 0.48, 0.05))
				else:
					var u := clampf((dt - 0.42) / 0.85, 0.0, 1.0)
					var dp := Vector2(cx + 22.0 + 68.0 * u, floor_y - 38.0 - sin(u * PI) * 58.0)
					_dew_drop(c, dp, 15.5, Color(1.0, 0.76, 0.16))
					c.draw_arc(dp, 19.0, 0.0, TAU, 20, Color(1.0, 0.94, 0.52, 0.8), 2.5)
					_tag(c, dp + Vector2(0, -24), "+75 大露珠!", Color(0.78, 0.40, 0.02, clampf(1.3 - u, 0.0, 1.0)))

		"moss":
			# 夜光氛围 + 先产小露珠长大后产大露珠
			c.draw_circle(Vector2(cx, floor_y - 36.0), 46.0, Color(0.25, 0.95, 0.72, 0.14))
			if active:
				var u1 := clampf(dt / 0.65, 0.0, 1.0)
				var p1 := Vector2(cx + 46.0 * u1, floor_y - 26.0 - sin(u1 * PI) * 36.0)
				if u1 < 1.0:
					_dew_drop(c, p1, 7.0, Color(0.45, 0.96, 0.82))
					_tag(c, p1 + Vector2(0, -14), "+15", Color(0.10, 0.58, 0.46), 12)
				if dt > 0.48:
					var u2 := clampf((dt - 0.48) / 0.85, 0.0, 1.0)
					var p2 := Vector2(cx + 26.0 + 62.0 * u2, floor_y - 32.0 - sin(u2 * PI) * 52.0)
					_dew_drop(c, p2, 12.0, Color(0.38, 0.98, 0.78))
					_tag(c, p2 + Vector2(0, -18), "长大+25!", Color(0.08, 0.52, 0.40, clampf(1.3 - u2, 0.0, 1.0)), 12)

		"sunbell":
			var ally_p := Vector2(size.x - 46.0, floor_y - 16.0)
			var boost_a := clampf(1.0 - absf(dt - 0.65) * 1.6, 0.0, 1.0) if active else 0.0
			_ally(c, ally_p, floor_y, Color(1.0, 0.88, 0.28, 0.35 * boost_a))
			if active:
				var ring := clampf(dt / 0.85, 0.0, 1.0)
				c.draw_arc(Vector2(cx + 10.0, size.y * 0.44), 18.0 + ring * 78.0, -0.8, 0.8, 16, Color(1.0, 0.86, 0.25, 0.85 * (1.0 - ring)), 3.5)
				var u := clampf(dt / 0.85, 0.0, 1.0)
				var dp := Vector2(cx + 50.0 * u, floor_y - 42.0 - sin(u * PI) * 44.0)
				_dew_drop(c, dp, 9.5, Color(1.0, 0.88, 0.32))
				if boost_a > 0.1:
					_tag(c, ally_p + Vector2(0, -34), "产露+加速", Color(0.78, 0.44, 0.04, boost_a), 12)

		"lotusbank":
			_water_patch(c, 26.0, size.x - 24.0, floor_y + 2.0, t)
			if active:
				if dt < 0.36:
					var ch := dt / 0.36
					c.draw_arc(Vector2(cx, floor_y - 26.0), 14.0 + ch * 24.0, 0.0, TAU, 20, Color(0.4, 0.94, 1.0, 0.8 * ch), 3.0)
				else:
					var u := clampf((dt - 0.36) / 0.9, 0.0, 1.0)
					for j in 3:
						var dx := (34.0 + float(j) * 32.0) * u
						var h := 44.0 + (1.0 - absf(float(j) - 1.0)) * 22.0
						var dp := Vector2(cx + dx, floor_y - 28.0 - sin(u * PI) * h)
						_dew_drop(c, dp, 8.8, Color(0.38, 0.92, 1.0))
					_tag(c, Vector2(size.x - 66.0, size.y * 0.28), "×3 露珠爆发!", Color(0.08, 0.46, 0.78, clampf(1.3 - u, 0.0, 1.0)), 12)

		# ====== 2. 直射 / 多线 / 穿透弹道 (10种) ======
		"burr":
			var hit := active and dt >= 0.50
			var sh := sin(dt * 52.0) * 5.0 if (hit and dt < 0.85) else 0.0
			_dummy(c, d_main + Vector2(sh, 0), floor_y)
			if active:
				var u := clampf(dt / 0.50, 0.0, 1.0)
				if u < 1.0:
					var bp := muzzle.lerp(d_main + Vector2(0, -10), u)
					for k in 4:
						var tp := muzzle.lerp(d_main + Vector2(0, -10), maxf(0.0, u - float(k) * 0.06))
						c.draw_circle(tp, 6.0 - float(k) * 1.1, Color(0.76, 0.40, 1.0, 0.36 - float(k) * 0.07))
					_proj_spr(c, "seed", bp, dt * 16.0)
				else:
					_burst_sparks(c, d_main + Vector2(0, -10), clampf((dt - 0.50) / 0.55, 0.0, 1.0), 6, 22.0, Color(0.78, 0.42, 1.0))

		"burrking":
			var tgts := [d_top, d_main + Vector2(0, -14), d_bot + Vector2(0, 2)]
			var hit := active and dt >= 0.52
			var sh := sin(dt * 50.0) * 4.0 if (hit and dt < 0.88) else 0.0
			for tp in tgts:
				_dummy(c, tp + Vector2(sh, 0), 0.0, 0.72)
			if active:
				var u := clampf(dt / 0.52, 0.0, 1.0)
				for idx in tgts.size():
					var target_p: Vector2 = tgts[idx] + Vector2(0, -7)
					if u < 1.0:
						var bp := muzzle.lerp(target_p, u)
						c.draw_line(muzzle.lerp(target_p, maxf(0.0, u - 0.14)), bp, Color(0.82, 0.45, 1.0, 0.55), 3.0)
						_proj_spr(c, "seed", bp, dt * 16.0 + float(idx), 0.82)
					else:
						_burst_sparks(c, target_p, clampf((dt - 0.52) / 0.52, 0.0, 1.0), 5, 16.0, Color(0.82, 0.45, 1.0))
				if hit:
					_tag(c, Vector2(size.x - 52.0, 26.0), "三行齐射!", Color(0.55, 0.18, 0.78, clampf(1.2 - (dt - 0.52), 0.0, 1.0)), 12)

		"crossbow":
			var tgts := [d_top + Vector2(0, 4), d_main + Vector2(0, -12), d_bot + Vector2(0, 2)]
			var hit := active and dt >= 0.46
			var sh := sin(dt * 54.0) * 4.0 if (hit and dt < 0.82) else 0.0
			for tp in tgts:
				_dummy(c, tp + Vector2(sh, 0), 0.0, 0.72)
			if active:
				var u := clampf(dt / 0.46, 0.0, 1.0)
				for idx in tgts.size():
					var target_p: Vector2 = tgts[idx] + Vector2(0, -7)
					if u < 1.0:
						var bp := muzzle.lerp(target_p, u)
						var dir := (target_p - muzzle).normalized()
						c.draw_line(bp - dir * 18.0, bp + dir * 6.0, Color(0.32, 0.88, 0.42, 0.45), 6.0, true)
						c.draw_line(bp - dir * 16.0, bp + dir * 6.0, Color(0.24, 0.72, 0.30), 2.8, true)
						c.draw_colored_polygon(PackedVector2Array([
							bp + dir * 12.0, bp + dir.rotated(-0.55) * 4.0, bp + dir.rotated(0.55) * 4.0
						]), Color(0.95, 1.0, 0.82))
					else:
						_burst_sparks(c, target_p, clampf((dt - 0.46) / 0.5, 0.0, 1.0), 4, 15.0, Color(0.35, 0.88, 0.42))
				if hit:
					_tag(c, Vector2(size.x - 52.0, 26.0), "三线弩箭!", Color(0.14, 0.55, 0.22, clampf(1.2 - (dt - 0.46), 0.0, 1.0)), 12)

		"frost":
			var hit := active and dt >= 0.52
			var sh := sin(dt * 48.0) * 4.0 if (hit and dt < 0.86) else 0.0
			var tint := Color(0.45, 0.86, 1.0) if hit else Color(0.76, 0.52, 0.32)
			_dummy(c, d_main + Vector2(sh, 0), floor_y, 1.0, tint)
			if active:
				var u := clampf(dt / 0.52, 0.0, 1.0)
				if u < 1.0:
					var bp := muzzle.lerp(d_main + Vector2(0, -10), u)
					for k in 4:
						var tp := muzzle.lerp(d_main + Vector2(0, -10), maxf(0.0, u - float(k) * 0.06))
						c.draw_circle(tp, 6.5 - float(k) * 1.1, Color(0.48, 0.92, 1.0, 0.40 - float(k) * 0.08))
					_proj_spr(c, "ice", bp, dt * 10.0)
				else:
					var imp := clampf((dt - 0.52) / 0.65, 0.0, 1.0)
					_burst_sparks(c, d_main + Vector2(0, -10), imp, 6, 24.0, Color(0.52, 0.92, 1.0))
					_tag(c, d_main + Vector2(0, -34), "冰晶减速!", Color(0.12, 0.52, 0.86, 1.0 - imp * 0.8), 12)

		"reed":
			var h1 := active and dt >= 0.32
			var h2 := active and dt >= 0.54
			_dummy(c, d_mid + Vector2(sin(dt * 54.0) * 3.5 if (h1 and dt < 0.62) else 0.0, 0), floor_y, 0.88, Color(0.76, 0.52, 0.32), 1.0, true)
			_dummy(c, d_far + Vector2(sin(dt * 54.0) * 3.5 if (h2 and dt < 0.86) else 0.0, 0), floor_y, 0.88)
			if active:
				var u := clampf(dt / 0.72, 0.0, 1.0)
				var sp := muzzle.lerp(Vector2(size.x - 14.0, d_main.y - 9.0), u)
				if u < 0.98:
					c.draw_line(sp - Vector2(30, 0), sp + Vector2(14, 0), Color(0.85, 1.0, 0.75, 0.36), 8.0, true)
					c.draw_line(sp - Vector2(26, 0), sp + Vector2(12, 0), Color(0.52, 0.40, 0.22), 3.6, true)
					c.draw_colored_polygon(PackedVector2Array([sp + Vector2(10, -4.5), sp + Vector2(24, 0), sp + Vector2(10, 4.5)]), Color(0.92, 0.97, 1.0))
				if h1:
					_burst_sparks(c, d_mid + Vector2(0, -9), clampf((dt - 0.32) / 0.45, 0.0, 1.0), 4, 16.0, Color(0.9, 1.0, 0.75))
				if h2:
					_burst_sparks(c, d_far + Vector2(0, -9), clampf((dt - 0.54) / 0.45, 0.0, 1.0), 5, 18.0, Color(0.9, 1.0, 0.75))
					_tag(c, Vector2(size.x - 54.0, d_main.y - 40.0), "穿透破盾!", Color(0.24, 0.52, 0.16, clampf(1.2 - (dt - 0.54), 0.0, 1.0)), 12)

		"piercer":
			var h1 := active and dt >= 0.26
			var h2 := active and dt >= 0.44
			_dummy(c, d_mid + Vector2(sin(dt * 58.0) * 4.0 if (h1 and dt < 0.56) else 0.0, 0), floor_y, 0.88, Color(0.62, 0.56, 0.52), 1.0, true)
			_dummy(c, d_far + Vector2(sin(dt * 58.0) * 4.0 if (h2 and dt < 0.78) else 0.0, 0), floor_y, 0.88, Color(0.62, 0.56, 0.52))
			if active:
				var u := clampf(dt / 0.58, 0.0, 1.0)
				var sp := muzzle.lerp(Vector2(size.x - 12.0, d_main.y - 9.0), u)
				if u < 0.98:
					c.draw_line(muzzle.lerp(sp, 0.35), sp, Color(0.32, 0.95, 0.52, 0.42), 7.0, true)
					c.draw_line(sp - Vector2(28, 0), sp + Vector2(14, 0), Color(0.22, 0.78, 0.36), 3.6, true)
					c.draw_colored_polygon(PackedVector2Array([sp + Vector2(10, -5), sp + Vector2(24, 0), sp + Vector2(10, 5)]), Color(0.92, 1.0, 0.86))
					c.draw_arc(sp + Vector2(2, 0), 11.0, -1.0, 1.0, 10, Color(0.75, 1.0, 0.82, 0.88), 2.5)
				if h1:
					_burst_sparks(c, d_mid + Vector2(0, -9), clampf((dt - 0.26) / 0.45, 0.0, 1.0), 5, 18.0, Color(0.35, 0.95, 0.52))
				if h2:
					_burst_sparks(c, d_far + Vector2(0, -9), clampf((dt - 0.44) / 0.45, 0.0, 1.0), 5, 18.0, Color(0.35, 0.95, 0.52))
					_tag(c, Vector2(size.x - 54.0, d_main.y - 40.0), "竹箭破甲!", Color(0.12, 0.58, 0.24, clampf(1.2 - (dt - 0.44), 0.0, 1.0)), 12)

		"prism":
			var h1 := active and dt >= 0.35 and dt < 0.98
			_dummy(c, d_mid + Vector2(sin(dt * 55.0) * 3.5 if h1 else 0.0, 0), floor_y, 0.86, Color(0.76, 0.52, 0.32), 1.0, true)
			_dummy(c, d_far + Vector2(sin(dt * 55.0) * 3.5 if h1 else 0.0, 0), floor_y, 0.86)
			if active:
				if dt < 0.35:
					var ch := dt / 0.35
					_star_shape(c, muzzle, 10.0 + ch * 10.0, dt * 8.0, Color(1.0, 0.96, 0.85, 0.9), 6)
				elif dt < 1.02:
					var ba := clampf(1.0 - maxf(0.0, dt - 0.72) / 0.30, 0.0, 1.0)
					var cols := [Color(1, 0.24, 0.24), Color(1, 0.62, 0.16), Color(1, 0.94, 0.24), Color(0.3, 0.92, 0.42), Color(0.26, 0.76, 1), Color(0.72, 0.38, 1)]
					var beam_y := d_main.y - 10.0
					for i in cols.size():
						var col: Color = cols[i]
						var yy := beam_y + (float(i) - 2.5) * 3.2
						c.draw_line(Vector2(muzzle.x, yy), Vector2(size.x - 14.0, yy), Color(col.r, col.g, col.b, 0.88 * ba), 3.4)
					c.draw_line(Vector2(muzzle.x, beam_y), Vector2(size.x - 14.0, beam_y), Color(1, 1, 1, 0.85 * ba), 4.0)
					_tag(c, Vector2(size.x - 54.0, beam_y - 34.0), "彩虹穿透!", Color(0.62, 0.22, 0.82, ba), 12)

		"glow":
			# 月光菇：夜色小月牙 + 短程柔和蓝色孢子弹
			c.draw_circle(Vector2(size.x - 36.0, 38.0), 16.0, Color(0.65, 0.82, 1.0, 0.32))
			var hit := active and dt >= 0.48
			_dummy(c, d_mid + Vector2(sin(dt * 48.0) * 4.0 if (hit and dt < 0.82) else 0.0, 0), floor_y, 0.92)
			if active:
				var u := clampf(dt / 0.48, 0.0, 1.0)
				if u < 1.0:
					var bp := muzzle.lerp(d_mid + Vector2(0, -10), u)
					for k in 3:
						var tp := muzzle.lerp(d_mid + Vector2(0, -10), maxf(0.0, u - float(k) * 0.07))
						c.draw_circle(tp, 5.0 - float(k), Color(0.45, 0.88, 1.0, 0.38 - float(k) * 0.09))
					_orb(c, bp, 6.8, Color(0.42, 0.86, 1.0), Color(0.65, 0.95, 1.0))
				else:
					_burst_sparks(c, d_mid + Vector2(0, -10), clampf((dt - 0.48) / 0.5, 0.0, 1.0), 5, 18.0, Color(0.55, 0.92, 1.0))

		"ember":
			# 暖意光环 + 燃烧火球
			c.draw_arc(Vector2(cx, floor_y - 24.0), 34.0 + sin(t * 5.0) * 3.0, 0.0, TAU, 24, Color(1.0, 0.56, 0.16, 0.35), 2.5)
			var hit := active and dt >= 0.50
			var tint := Color(1.0, 0.46, 0.20) if hit else Color(0.76, 0.52, 0.32)
			_dummy(c, d_main + Vector2(sin(dt * 52.0) * 4.5 if (hit and dt < 0.84) else 0.0, 0), floor_y, 1.0, tint)
			if active:
				var u := clampf(dt / 0.50, 0.0, 1.0)
				if u < 1.0:
					var bp := muzzle.lerp(d_main + Vector2(0, -10), u)
					for k in 4:
						var tp := muzzle.lerp(d_main + Vector2(0, -10), maxf(0.0, u - float(k) * 0.055)) + Vector2(0, -float(k) * 2.0)
						c.draw_circle(tp, 7.5 - float(k) * 1.4, Color(1.0, 0.48 + 0.1 * float(k), 0.12, 0.45 - float(k) * 0.08))
					c.draw_colored_polygon(PackedVector2Array([
						bp + Vector2(-12, 0), bp + Vector2(-3, -10), bp + Vector2(9, -5), bp + Vector2(11, 2), bp + Vector2(4, 9), bp + Vector2(-6, 7)
					]), Color(0.98, 0.34, 0.10))
					c.draw_circle(bp + Vector2(2, 0), 6.0, Color(1.0, 0.78, 0.22))
					c.draw_circle(bp + Vector2(3, -1), 3.0, Color(1.0, 0.98, 0.78))
				else:
					var imp := clampf((dt - 0.50) / 0.7, 0.0, 1.0)
					_burst_sparks(c, d_main + Vector2(0, -10), imp, 6, 22.0, Color(1.0, 0.45, 0.12))
					_tag(c, d_main + Vector2(0, -34), "点燃+暖意", Color(0.86, 0.28, 0.06, 1.0 - imp * 0.7), 12)

		"glowcap":
			var fog_a := clampf(1.0 - dt * 1.4, 0.12, 0.85) if active else 0.72
			_fog_bank(c, Vector2(size.x - 56.0, floor_y - 36.0), fog_a)
			var h1 := active and dt >= 0.36
			var h2 := active and dt >= 0.58
			_dummy(c, d_mid + Vector2(sin(dt * 48.0) * 3.5 if (h1 and dt < 0.66) else 0.0, 0), floor_y, 0.86)
			_dummy(c, d_far + Vector2(sin(dt * 48.0) * 3.5 if (h2 and dt < 0.88) else 0.0, 0), floor_y, 0.86)
			if active:
				c.draw_circle(Vector2(cx, floor_y - 32.0), 34.0 + clampf(dt, 0.0, 0.6) * 58.0, Color(1.0, 0.92, 0.55, 0.16 * clampf(1.2 - dt, 0.0, 1.0)))
				var u := clampf(dt / 0.76, 0.0, 1.0)
				if u < 0.98:
					var sp := muzzle.lerp(Vector2(size.x - 14.0, d_main.y - 10.0), u)
					for k in 4:
						var tp := muzzle.lerp(Vector2(size.x - 14.0, d_main.y - 10.0), maxf(0.0, u - float(k) * 0.06))
						_star_shape(c, tp, 5.0 - float(k) * 0.8, dt * 8.0 + float(k), Color(0.88, 0.82, 1.0, 0.7 - float(k) * 0.14), 4)
					_orb(c, sp, 8.2, Color(0.76, 0.62, 1.0), Color(0.95, 0.90, 1.0))
				if h2:
					_tag(c, Vector2(size.x - 54.0, d_main.y - 40.0), "照雾+穿透", Color(0.46, 0.28, 0.78, clampf(1.2 - (dt - 0.58), 0.0, 1.0)), 12)

		# ====== 3. 抛射 / 溅射 / 追踪 / 弹跳弹道 (11种) ======
		"cone":
			# 松果炮：高抛沉重松果 + 落地震荡溅射碎块到旁边第二只靶子
			var hit := active and dt >= 0.62
			var sh := sin(dt * 52.0) * 5.0 if (hit and dt < 0.98) else 0.0
			_dummy(c, d_mid + Vector2(sh, 0), floor_y, 0.92)
			_dummy(c, d_far + Vector2(sh * 0.8, 0), floor_y, 0.82)
			if active:
				var u := clampf(dt / 0.62, 0.0, 1.0)
				if u < 1.0:
					var bp := lob_src.lerp(d_mid + Vector2(0, -10), u) - Vector2(0, sin(u * PI) * 64.0)
					for k in 5:
						var uu := maxf(0.0, u - float(k) * 0.05)
						var tp := lob_src.lerp(d_mid + Vector2(0, -10), uu) - Vector2(0, sin(uu * PI) * 64.0)
						c.draw_circle(tp, 4.5 - float(k) * 0.7, Color(0.88, 0.62, 0.25, 0.42 - float(k) * 0.07))
					_proj_spr(c, "cone", bp, dt * 8.0, 1.12)
				else:
					var imp := clampf((dt - 0.62) / 0.68, 0.0, 1.0)
					var a := 1.0 - imp
					var ic := d_mid + Vector2(0, -6)
					c.draw_arc(ic, 10.0 + imp * 46.0, 0.0, TAU, 24, Color(0.92, 0.62, 0.22, 0.82 * a), 3.6)
					for i in 6:
						var ang := -0.2 - float(i) * 0.55
						var frag := ic + Vector2(cos(ang) * (10.0 + imp * 48.0), sin(ang) * (10.0 + imp * 34.0) + imp * imp * 22.0)
						c.draw_circle(frag, 4.2 * a + 1.2, Color(0.58, 0.34, 0.14, 0.95 * a))
					_tag(c, d_mid + Vector2(14, -38), "松果溅射!", Color(0.62, 0.32, 0.06, a), 12)

		"acorn":
			# 橡果投手：越过屋脊/护墙的轻快抛射橡果
			var wall_p := Vector2(size.x - 86.0, floor_y)
			_mini_wall(c, wall_p, floor_y, true)
			var hit := active and dt >= 0.58
			_dummy(c, d_far + Vector2(sin(dt * 48.0) * 4.5 if (hit and dt < 0.9) else 0.0, 0), floor_y, 0.9)
			if active:
				var u := clampf(dt / 0.58, 0.0, 1.0)
				if u < 1.0:
					var bp := lob_src.lerp(d_far + Vector2(0, -10), u) - Vector2(0, sin(u * PI) * 66.0)
					c.draw_set_transform(bp, dt * 8.0, Vector2.ONE)
					DU.ellipse(c, Vector2(0, 2.5), 7.5, 9.0, Color(0.78, 0.48, 0.18))
					DU.ellipse(c, Vector2(-2, 1), 3.6, 5.2, Color(0.95, 0.72, 0.36))
					DU.ellipse(c, Vector2(0, -4.5), 8.8, 4.8, Color(0.46, 0.28, 0.14))
					c.draw_line(Vector2(0, -8), Vector2(2, -12), Color(0.4, 0.26, 0.12), 2.2)
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					var imp := clampf((dt - 0.58) / 0.55, 0.0, 1.0)
					_burst_sparks(c, d_far + Vector2(0, -10), imp, 5, 20.0, Color(0.88, 0.58, 0.22))
					_tag(c, d_far + Vector2(-4, -34), "越障抛射", Color(0.58, 0.34, 0.08, 1.0 - imp * 0.7), 12)

		"puff":
			# 蒲公英炮手：轻盈白色绒球越过石墙抛射
			var wall_p := Vector2(size.x - 86.0, floor_y)
			_mini_wall(c, wall_p, floor_y, false)
			var hit := active and dt >= 0.62
			_dummy(c, d_far + Vector2(sin(dt * 48.0) * 4.0 if (hit and dt < 0.94) else 0.0, 0), floor_y, 0.9)
			if active:
				var u := clampf(dt / 0.62, 0.0, 1.0)
				if u < 1.0:
					var bp := lob_src.lerp(d_far + Vector2(0, -10), u) - Vector2(0, sin(u * PI) * 62.0)
					for k in 4:
						var uu := maxf(0.0, u - float(k) * 0.06)
						var tp := lob_src.lerp(d_far + Vector2(0, -10), uu) - Vector2(0, sin(uu * PI) * 62.0)
						c.draw_circle(tp, 4.2 - float(k) * 0.7, Color(1.0, 0.99, 0.92, 0.65 - float(k) * 0.13))
					_proj_spr(c, "puff", bp, dt * 6.0)
				else:
					var imp := clampf((dt - 0.62) / 0.55, 0.0, 1.0)
					_burst_sparks(c, d_far + Vector2(0, -10), imp, 7, 22.0, Color(1.0, 0.98, 0.86))
					_tag(c, d_far + Vector2(-4, -34), "绒球越墙", Color(0.36, 0.48, 0.16, 1.0 - imp * 0.7), 12)

		"pome":
			# 石榴炮：大石榴高抛爆出 8 颗红宝石石榴籽溅射
			var hit := active and dt >= 0.60
			var sh := sin(dt * 52.0) * 5.0 if (hit and dt < 0.98) else 0.0
			_dummy(c, d_mid + Vector2(sh, 0), floor_y, 0.88)
			_dummy(c, d_far + Vector2(sh * 0.85, 0), floor_y, 0.85)
			if active:
				var u := clampf(dt / 0.60, 0.0, 1.0)
				if u < 1.0:
					var bp := lob_src.lerp(d_mid + Vector2(8, -10), u) - Vector2(0, sin(u * PI) * 64.0)
					c.draw_circle(bp, 14.0, Color(1.0, 0.28, 0.35, 0.26))
					c.draw_circle(bp, 11.0, Color(0.84, 0.14, 0.22))
					c.draw_circle(bp + Vector2(-3, -3), 3.6, Color(1.0, 0.78, 0.80, 0.9))
					c.draw_colored_polygon(PackedVector2Array([bp + Vector2(-4, -10), bp + Vector2(0, -15), bp + Vector2(4, -10)]), Color(0.62, 0.12, 0.18))
				else:
					var imp := clampf((dt - 0.60) / 0.72, 0.0, 1.0)
					var a := 1.0 - imp
					var ic := d_mid + Vector2(10, -8)
					c.draw_circle(ic, 12.0 + imp * 34.0, Color(0.95, 0.20, 0.30, 0.38 * a))
					for i in 8:
						var ang := float(i) * TAU / 8.0
						var sp := ic + Vector2(cos(ang) * (8.0 + imp * 42.0), sin(ang) * (8.0 + imp * 28.0))
						c.draw_circle(sp, 4.0 * a + 1.2, Color(0.96, 0.18, 0.28, 0.95 * a))
					_tag(c, ic + Vector2(6, -34), "3×3 石榴溅射!", Color(0.78, 0.10, 0.18, a), 12)

		"mortar":
			# 南瓜臼：超高陡峭迫击炮弧线 + 远端炽烈巨爆
			var hit := active and dt >= 0.68
			var sh := sin(dt * 56.0) * 6.0 if (hit and dt < 1.06) else 0.0
			_dummy(c, d_far + Vector2(sh, 0), floor_y, 0.92, Color(1.0, 0.50, 0.22) if hit else Color(0.76, 0.52, 0.32))
			if active:
				var u := clampf(dt / 0.68, 0.0, 1.0)
				if u < 1.0:
					var bp := lob_src.lerp(d_far + Vector2(0, -10), u) - Vector2(0, sin(u * PI) * 86.0)
					bp.y = maxf(24.0, bp.y)
					_orb(c, bp, 11.5, Color(1.0, 0.48, 0.12), Color(0.96, 0.42, 0.10))
					c.draw_line(bp + Vector2(3, -10), bp + Vector2(7, -15), Color(1.0, 0.92, 0.55), 2.2)
					c.draw_circle(bp + Vector2(7, -16), 3.2, Color(1.0, 0.85, 0.25))
				else:
					var imp := clampf((dt - 0.68) / 0.68, 0.0, 1.0)
					var a := 1.0 - imp
					var ic := d_far + Vector2(0, -8)
					c.draw_circle(ic, 14.0 + imp * 38.0, Color(1.0, 0.45, 0.12, 0.46 * a))
					_burst_sparks(c, ic, imp, 8, 42.0, Color(1.0, 0.68, 0.18))
					_tag(c, ic + Vector2(-10, -38), "远距重炮!", Color(0.84, 0.26, 0.04, a), 12)

		"frostbell":
			# 雪铃兰：抛射冰霜花苞 -> 落地绽放 3×3 冰冻雪花圈
			var hit := active and dt >= 0.60
			var tint := Color(0.45, 0.88, 1.0) if hit else Color(0.76, 0.52, 0.32)
			_dummy(c, d_mid, floor_y, 0.88, tint)
			_dummy(c, d_far, floor_y, 0.85, tint)
			if active:
				var u := clampf(dt / 0.60, 0.0, 1.0)
				if u < 1.0:
					var bp := lob_src.lerp(d_mid + Vector2(14, -10), u) - Vector2(0, sin(u * PI) * 60.0)
					_orb(c, bp, 10.0, Color(0.50, 0.92, 1.0), Color(0.68, 0.95, 1.0))
				else:
					var imp := clampf((dt - 0.60) / 0.78, 0.0, 1.0)
					var a := 1.0 - imp * 0.85
					var ic := d_mid + Vector2(16, 4)
					DU.ellipse(c, ic, 18.0 + imp * 36.0, 8.0 + imp * 14.0, Color(0.55, 0.92, 1.0, 0.42 * a))
					c.draw_arc(ic, 14.0 + imp * 34.0, 0.0, TAU, 24, Color(0.75, 0.97, 1.0, 0.85 * a), 2.5)
					for i in 6:
						var ang := float(i) * TAU / 6.0 + dt * 2.0
						_star_shape(c, ic + Vector2(cos(ang) * 26.0, sin(ang) * 14.0 - 16.0), 5.0, ang, Color(0.85, 0.98, 1.0, a), 6)
					_tag(c, ic + Vector2(0, -44), "3×3 冰冻!", Color(0.10, 0.50, 0.86, a), 12)

		"corona":
			# 日冕花：蓄力日轮 -> 发射巨型炽热日球爆炎
			var hit := active and dt >= 0.88
			var tint := Color(1.0, 0.46, 0.18) if hit else Color(0.76, 0.52, 0.32)
			_dummy(c, d_mid + Vector2(sin(dt * 52.0) * 4.5 if (hit and dt < 1.2) else 0.0, 0), floor_y, 0.86, tint)
			_dummy(c, d_far + Vector2(sin(dt * 52.0) * 4.5 if (hit and dt < 1.2) else 0.0, 0), floor_y, 0.86, tint)
			if active:
				if dt < 0.42:
					var ch := dt / 0.42
					var r := 6.0 + ch * 11.0
					_orb(c, muzzle, r, Color(1.0, 0.76, 0.18), Color(1.0, 0.88, 0.32))
					for i in 8:
						var a := float(i) * TAU / 8.0 + dt * 6.0
						c.draw_line(muzzle + Vector2(cos(a), sin(a)) * (r + 2.0), muzzle + Vector2(cos(a), sin(a)) * (r + 8.0), Color(1.0, 0.85, 0.28, 0.85), 2.4)
				elif dt < 0.88:
					var u := (dt - 0.42) / 0.46
					var bp := muzzle.lerp(d_mid + Vector2(14, -10), u)
					_orb(c, bp, 14.0, Color(1.0, 0.72, 0.16), Color(1.0, 0.86, 0.26))
					for i in 8:
						var a := float(i) * TAU / 8.0 + dt * 7.0
						c.draw_line(bp + Vector2(cos(a), sin(a)) * 13.0, bp + Vector2(cos(a), sin(a)) * 21.0, Color(1.0, 0.82, 0.26, 0.9), 2.5)
				else:
					var imp := clampf((dt - 0.88) / 0.58, 0.0, 1.0)
					var a := 1.0 - imp
					var ic := d_mid + Vector2(14, -10)
					c.draw_circle(ic, 16.0 + imp * 38.0, Color(1.0, 0.62, 0.14, 0.48 * a))
					_burst_sparks(c, ic, imp, 10, 44.0, Color(1.0, 0.84, 0.22))
					_tag(c, ic + Vector2(0, -38), "炽日爆炎!", Color(0.86, 0.30, 0.02, a), 12)

		"ricochet":
			# 弹珠果：坚果弹在 3 只靶子间连续弹射 3 次
			var p1 := Vector2(size.x - 76.0, floor_y - 22.0)
			var p2 := Vector2(size.x - 36.0, size.y * 0.38)
			var p3 := Vector2(size.x - 34.0, floor_y - 16.0)
			var h1 := active and dt >= 0.35
			var h2 := active and dt >= 0.65
			var h3 := active and dt >= 0.95
			_dummy(c, p1 + Vector2(sin(dt * 54.0) * 3.5 if (h1 and dt < 0.58) else 0.0, 0), floor_y, 0.76)
			_dummy(c, p2 + Vector2(sin(dt * 54.0) * 3.5 if (h2 and dt < 0.88) else 0.0, 0), 0.0, 0.72)
			_dummy(c, p3 + Vector2(sin(dt * 54.0) * 3.5 if (h3 and dt < 1.20) else 0.0, 0), floor_y, 0.76)
			if active:
				var bp := muzzle
				var draw_ball := true
				if dt < 0.35:
					bp = muzzle.lerp(p1 + Vector2(0, -8), dt / 0.35)
				elif dt < 0.65:
					var u := (dt - 0.35) / 0.30
					bp = (p1 + Vector2(0, -8)).lerp(p2 + Vector2(0, -8), u)
					c.draw_line(p1 + Vector2(0, -8), bp, Color(1.0, 0.74, 0.18, 0.65), 2.5)
				elif dt < 0.95:
					var u := (dt - 0.65) / 0.30
					bp = (p2 + Vector2(0, -8)).lerp(p3 + Vector2(0, -8), u)
					c.draw_line(p1 + Vector2(0, -8), p2 + Vector2(0, -8), Color(1.0, 0.74, 0.18, 0.35), 2.0)
					c.draw_line(p2 + Vector2(0, -8), bp, Color(1.0, 0.74, 0.18, 0.65), 2.5)
				else:
					draw_ball = false
				if draw_ball:
					_orb(c, bp, 8.2, Color(1.0, 0.68, 0.14), Color(0.98, 0.52, 0.12))
				if h1:
					_burst_sparks(c, p1 + Vector2(0, -8), clampf((dt - 0.35) / 0.35, 0.0, 1.0), 4, 14.0, Color(1.0, 0.74, 0.18))
				if h2:
					_burst_sparks(c, p2 + Vector2(0, -8), clampf((dt - 0.65) / 0.35, 0.0, 1.0), 4, 14.0, Color(1.0, 0.74, 0.18))
				if h3:
					_burst_sparks(c, p3 + Vector2(0, -8), clampf((dt - 0.95) / 0.40, 0.0, 1.0), 5, 18.0, Color(1.0, 0.74, 0.18))
					_tag(c, Vector2(size.x - 56.0, 26.0), "3连弹射!", Color(0.82, 0.38, 0.04, clampf(1.3 - (dt - 0.95), 0.0, 1.0)), 12)

		"starflower":
			# 星芒草：两枚金色星光弹沿追踪弧线命中不同行靶子
			var tgts := [d_top + Vector2(2, 2), d_bot + Vector2(0, -2)]
			var hit := active and dt >= 0.62
			for idx in tgts.size():
				var sh := sin(dt * 52.0) * 4.0 if (hit and dt < 0.96) else 0.0
				_dummy(c, tgts[idx] + Vector2(sh, 0), 0.0, 0.76)
			if active:
				var u := clampf(dt / 0.62, 0.0, 1.0)
				for idx in tgts.size():
					var tp: Vector2 = tgts[idx] + Vector2(0, -7)
					var ctrl := Vector2((muzzle.x + tp.x) * 0.5, muzzle.y + (-42.0 if idx == 0 else 36.0))
					if u < 1.0:
						var bp := muzzle.lerp(ctrl, u).lerp(ctrl.lerp(tp, u), u)
						for k in 4:
							var uu := maxf(0.0, u - float(k) * 0.06)
							var q := muzzle.lerp(ctrl, uu).lerp(ctrl.lerp(tp, uu), uu)
							c.draw_circle(q, 4.5 - float(k) * 0.8, Color(1.0, 0.92, 0.35, 0.55 - float(k) * 0.11))
						_star_shape(c, bp, 10.5, dt * 8.0 + float(idx), Color(1.0, 0.96, 0.55), 4)
					else:
						_burst_sparks(c, tp, clampf((dt - 0.62) / 0.5, 0.0, 1.0), 6, 18.0, Color(1.0, 0.92, 0.35))
				if hit:
					_tag(c, Vector2(size.x - 54.0, size.y * 0.52), "全场追踪!", Color(0.76, 0.48, 0.02, clampf(1.2 - (dt - 0.62), 0.0, 1.0)), 12)

		"hive":
			# 蜂巢树：放出 2 只追踪小蜜蜂盘旋俯冲攻击上下两行靶子
			var tgts := [d_top + Vector2(2, 4), d_bot + Vector2(0, -2)]
			var hit := active and dt >= 0.72
			for idx in tgts.size():
				var sh := sin(dt * 52.0) * 4.0 if (hit and dt < 1.05) else 0.0
				_dummy(c, tgts[idx] + Vector2(sh, 0), 0.0, 0.76)
			if active:
				var u := clampf(dt / 0.72, 0.0, 1.0)
				for idx in tgts.size():
					var tp: Vector2 = tgts[idx] + Vector2(0, -7)
					var ctrl := Vector2(cx + 46.0, size.y * (0.18 if idx == 0 else 0.68))
					if u < 1.0:
						var bp := lob_src.lerp(ctrl, u).lerp(ctrl.lerp(tp, u), u) + Vector2(0, sin(dt * 28.0 + float(idx) * 2.0) * 4.0)
						for k in 3:
							var uu := maxf(0.0, u - float(k) * 0.06)
							var q := lob_src.lerp(ctrl, uu).lerp(ctrl.lerp(tp, uu), uu)
							c.draw_circle(q, 3.0 - float(k) * 0.6, Color(1.0, 0.88, 0.25, 0.5 - float(k) * 0.12))
						_proj_spr(c, "bee", bp, 0.0, 0.95)
					else:
						_burst_sparks(c, tp, clampf((dt - 0.72) / 0.45, 0.0, 1.0), 5, 16.0, Color(1.0, 0.85, 0.22))
				if hit:
					_tag(c, Vector2(size.x - 54.0, size.y * 0.52), "蜂群追踪!", Color(0.76, 0.46, 0.04, clampf(1.2 - (dt - 0.72), 0.0, 1.0)), 12)

		"gluepod":
			# 琥珀豆：发射黏稠金色树脂弹 -> 落地定身减速
			var hit := active and dt >= 0.52
			var tint := Color(0.95, 0.72, 0.16) if hit else Color(0.76, 0.52, 0.32)
			_dummy(c, d_main, floor_y, 1.0, tint)
			if active:
				var u := clampf(dt / 0.52, 0.0, 1.0)
				if u < 1.0:
					var bp := muzzle.lerp(d_main + Vector2(0, -10), u) - Vector2(0, sin(u * PI) * 14.0)
					_orb(c, bp, 9.0, Color(1.0, 0.78, 0.14), Color(0.96, 0.66, 0.08))
				else:
					var a := clampf(1.0 - maxf(0.0, dt - 1.1) / 0.4, 0.0, 1.0)
					DU.ellipse(c, Vector2(d_main.x, floor_y + 1.0), 26.0, 8.0, Color(0.98, 0.72, 0.10, 0.82 * a))
					c.draw_line(d_main + Vector2(-8, -6), Vector2(d_main.x - 10, floor_y), Color(1.0, 0.78, 0.16, 0.85 * a), 3.0)
					c.draw_line(d_main + Vector2(7, -4), Vector2(d_main.x + 9, floor_y), Color(1.0, 0.78, 0.16, 0.85 * a), 3.0)
					_tag(c, d_main + Vector2(-4, -36), "树脂定身!", Color(0.76, 0.42, 0.02, a), 12)

		# ====== 4. 连锁闪电 (2种) ======
		"bell":
			var p1 := Vector2(size.x - 76.0, floor_y - 24.0)
			var p2 := Vector2(size.x - 42.0, size.y * 0.42)
			var p3 := Vector2(size.x - 32.0, floor_y - 16.0)
			var z := active and dt < 0.88
			_dummy(c, p1 + Vector2(sin(dt * 60.0) * 3.0 if z else 0.0, 0), floor_y, 0.76)
			_dummy(c, p2 + Vector2(sin(dt * 60.0 + 1.0) * 3.0 if (z and dt > 0.15) else 0.0, 0), 0.0, 0.72)
			_dummy(c, p3 + Vector2(sin(dt * 60.0 + 2.0) * 3.0 if (z and dt > 0.30) else 0.0, 0), floor_y, 0.76)
			if z:
				var a := clampf(1.0 - maxf(0.0, dt - 0.58) / 0.30, 0.0, 1.0)
				_bolt(c, muzzle, p1 + Vector2(0, -8), dt, Color(0.45, 0.86, 1.0, 0.95 * a), Color(1, 1, 0.82, a), 4.2)
				if dt > 0.14:
					_bolt(c, p1 + Vector2(0, -8), p2 + Vector2(0, -8), dt + 0.5, Color(0.45, 0.86, 1.0, 0.95 * a), Color(1, 1, 0.82, a), 3.6)
				if dt > 0.28:
					_bolt(c, p2 + Vector2(0, -8), p3 + Vector2(0, -8), dt + 1.0, Color(0.45, 0.86, 1.0, 0.95 * a), Color(1, 1, 0.82, a), 3.4)
					_tag(c, Vector2(size.x - 54.0, 26.0), "3连闪电!", Color(0.12, 0.48, 0.88, a), 12)

		"voltivy":
			var pts := [
				Vector2(size.x - 84.0, size.y * 0.44),
				Vector2(size.x - 62.0, floor_y - 18.0),
				Vector2(size.x - 36.0, size.y * 0.36),
				Vector2(size.x - 28.0, floor_y - 16.0),
			]
			var z := active and dt < 0.96
			for idx in pts.size():
				var hit_i := z and dt >= float(idx) * 0.11
				var tint := Color(0.72, 0.56, 1.0) if hit_i else Color(0.76, 0.52, 0.32)
				_dummy(c, pts[idx] + Vector2(sin(dt * 66.0 + float(idx)) * 3.0 if hit_i else 0.0, 0), 0.0, 0.64, tint)
			if z:
				var a := clampf(1.0 - maxf(0.0, dt - 0.68) / 0.28, 0.0, 1.0)
				var prev := muzzle
				for idx in pts.size():
					if dt >= float(idx) * 0.11:
						var cur: Vector2 = pts[idx] + Vector2(0, -6)
						_bolt(c, prev, cur, dt + float(idx) * 0.7, Color(0.72, 0.38, 1.0, 0.95 * a), Color(0.78, 0.98, 1.0, a), 3.6)
						c.draw_arc(cur, 12.0, 0.0, TAU, 14, Color(0.86, 0.68, 1.0, 0.8 * a), 2.0)
						prev = cur
				if dt >= 0.33:
					_tag(c, Vector2(size.x - 54.0, 24.0), "4连麻痹!", Color(0.48, 0.16, 0.82, a), 12)

		# ====== 5. 对空 / 水生 / 吹风 / 控制 (10种) ======
		"thistle":
			# 天蓟：向空中射出紫晶尖刺打飞虫
			var fp := Vector2(size.x - 46.0, size.y * 0.30 + sin(t * 4.0) * 5.0)
			var hit := active and dt >= 0.45
			_fly_dummy(c, fp + Vector2(sin(dt * 52.0) * 4.5 if (hit and dt < 0.80) else 0.0, 0), t)
			if active:
				var u := clampf(dt / 0.45, 0.0, 1.0)
				var src := Vector2(cx + 8.0, size.y * 0.34)
				if u < 1.0:
					for j in 2:
						var uu := clampf(u - float(j) * 0.12, 0.0, 1.0)
						if uu > 0.0:
							var bp := src.lerp(fp + Vector2(0, -5), uu)
							var dir := (fp - src).normalized()
							c.draw_line(bp - dir * 12.0, bp + dir * 10.0, Color(0.78, 0.40, 1.0, 0.42), 7.0, true)
							c.draw_line(bp - dir * 10.0, bp + dir * 10.0, Color(0.58, 0.24, 0.78), 3.6, true)
							c.draw_circle(bp + dir * 10.0, 3.0, Color(1, 0.96, 1))
				else:
					var imp := clampf((dt - 0.45) / 0.55, 0.0, 1.0)
					_burst_sparks(c, fp + Vector2(0, -5), imp, 6, 20.0, Color(0.82, 0.46, 1.0))
					_tag(c, fp + Vector2(0, 22), "专打飞虫!", Color(0.54, 0.16, 0.76, 1.0 - imp * 0.7), 12)

		"netfern":
			# 粘网蕨：射出翠绿粘网把飞虫网落地面
			var hit := active and dt >= 0.52
			var drop_u := clampf((dt - 0.52) / 0.48, 0.0, 1.0) if hit else 0.0
			var fy := lerpf(size.y * 0.28, floor_y - 16.0, drop_u)
			var fp := Vector2(size.x - 46.0, fy)
			_fly_dummy(c, fp, t if not hit else 0.0)
			if active:
				var u := clampf(dt / 0.52, 0.0, 1.0)
				var net_p := muzzle.lerp(fp + Vector2(0, -5), u) if u < 1.0 else (fp + Vector2(0, -5))
				var nr := lerpf(8.0, 17.0, u) if u < 1.0 else 17.0
				var na := clampf(1.0 - maxf(0.0, dt - 1.15) / 0.35, 0.0, 1.0)
				for i in 6:
					var a := float(i) * TAU / 6.0 + (dt * 4.0 if u < 1.0 else 0.0)
					c.draw_line(net_p, net_p + Vector2(cos(a), sin(a)) * nr, Color(0.75, 1.0, 0.65, 0.92 * na), 1.8)
				c.draw_arc(net_p, nr * 0.6, 0.0, TAU, 6, Color(0.75, 1.0, 0.65, 0.92 * na), 1.6)
				c.draw_arc(net_p, nr, 0.0, TAU, 6, Color(0.55, 0.92, 0.48, 0.85 * na), 1.5)
				if hit:
					_tag(c, fp + Vector2(-4, -26), "网落地面!", Color(0.18, 0.58, 0.16, na), 12)

		"hyacinth":
			# 水葫芦：水面上喷出水弹命中潜水靶子
			_water_patch(c, 22.0, size.x - 18.0, floor_y + 2.0, t)
			var sub_p := Vector2(size.x - 46.0, floor_y + 4.0)
			var hit := active and dt >= 0.50
			_dummy(c, sub_p + Vector2(sin(dt * 48.0) * 4.0 if (hit and dt < 0.85) else 0.0, 0), 0.0, 0.86, Color(0.38, 0.72, 0.92), 0.82)
			# 水面遮挡波纹体现“潜水”
			DU.ellipse(c, Vector2(sub_p.x, floor_y + 4.0), 22.0, 6.0, Color(0.36, 0.82, 1.0, 0.58))
			if active:
				var u := clampf(dt / 0.50, 0.0, 1.0)
				if u < 1.0:
					var bp := muzzle.lerp(sub_p + Vector2(0, -6), u)
					DU.ellipse(c, bp, 12.0, 7.5, Color(0.24, 0.68, 0.98, 0.95))
					c.draw_circle(bp + Vector2(-3, -2), 2.8, Color(1, 1, 1, 0.92))
				else:
					var imp := clampf((dt - 0.50) / 0.55, 0.0, 1.0)
					_burst_sparks(c, sub_p + Vector2(0, -6), imp, 6, 22.0, Color(0.42, 0.88, 1.0))
					_tag(c, sub_p + Vector2(-4, -34), "命中潜水!", Color(0.08, 0.46, 0.82, 1.0 - imp * 0.7), 12)

		"coralspike":
			# 珊瑚棘：水上快速连发粉+青双发珊瑚水刺
			_water_patch(c, 22.0, size.x - 18.0, floor_y + 2.0, t)
			var sub_p := Vector2(size.x - 46.0, floor_y - 4.0)
			var h1 := active and dt >= 0.36
			var h2 := active and dt >= 0.54
			var sh := sin(dt * 56.0) * 4.0 if ((h1 and dt < 0.82)) else 0.0
			_dummy(c, sub_p + Vector2(sh, 0), 0.0, 0.88, Color(0.55, 0.74, 0.88))
			if active:
				for j in 2:
					var u := clampf((dt - float(j) * 0.16) / 0.36, 0.0, 1.0)
					if u > 0.0 and u < 1.0:
						var off_y := -6.0 if j == 0 else 6.0
						var bp := (muzzle + Vector2(0, off_y)).lerp(sub_p + Vector2(0, -8 + off_y * 0.4), u)
						var col := Color(1.0, 0.44, 0.64) if j == 0 else Color(0.28, 0.90, 1.0)
						_orb(c, bp, 6.8, col, col)
				if h1:
					_burst_sparks(c, sub_p + Vector2(0, -10), clampf((dt - 0.36) / 0.42, 0.0, 1.0), 4, 16.0, Color(1.0, 0.46, 0.66))
				if h2:
					_burst_sparks(c, sub_p + Vector2(0, -6), clampf((dt - 0.54) / 0.45, 0.0, 1.0), 5, 18.0, Color(0.28, 0.90, 1.0))
					_tag(c, sub_p + Vector2(-4, -34), "双发水刺!", Color(0.84, 0.22, 0.46, clampf(1.2 - (dt - 0.54), 0.0, 1.0)), 12)

		"caltrop":
			# 菱刺：水面浮刺，把游近的靶子直接拖入水底
			_water_patch(c, 22.0, size.x - 18.0, floor_y + 2.0, t)
			var u := clampf(dt / 0.55, 0.0, 1.0) if active else 0.0
			var sink := clampf((dt - 0.55) / 0.50, 0.0, 1.0) if (active and dt > 0.55) else 0.0
			var dp := Vector2(lerpf(size.x - 36.0, cx + 48.0, u), floor_y - 10.0 + sink * 28.0)
			if sink < 0.95:
				_dummy(c, dp, 0.0, 0.85, Color(0.42, 0.64, 0.72), 1.0 - sink)
			if active and dt > 0.45:
				var sa := clampf(1.0 - (dt - 0.45) / 0.75, 0.0, 1.0)
				c.draw_arc(Vector2(cx + 48.0, floor_y + 2.0), 10.0 + (dt - 0.45) * 42.0, 0.0, TAU, 20, Color(0.45, 0.90, 1.0, 0.85 * sa), 3.0)
				for i in 4:
					var sp := Vector2(cx + 48.0 + (float(i) - 1.5) * 12.0, floor_y - 6.0 - sin(clampf((dt - 0.45) * 2.5, 0.0, 1.0) * PI) * 24.0)
					c.draw_circle(sp, 3.6 * sa + 1.0, Color(0.65, 0.95, 1.0, sa))
				_tag(c, Vector2(cx + 56.0, floor_y - 40.0), "拖入水底!", Color(0.08, 0.44, 0.72, sa), 12)

		"bubble":
			# 泡泡莲：吹出彩虹泡泡包裹靶子并让其漂浮
			var hit := active and dt >= 0.55
			var lift := sin(clampf((dt - 0.55) / 0.85, 0.0, 1.0) * PI) * 48.0 if hit else 0.0
			var dp := d_main + Vector2(0, -lift)
			_dummy(c, dp, floor_y, 0.92)
			if active:
				var u := clampf(dt / 0.55, 0.0, 1.0)
				var bp := muzzle.lerp(d_main + Vector2(0, -10), u) + Vector2(0, sin(u * TAU) * 8.0) if u < 1.0 else (dp + Vector2(0, -9))
				var br := lerpf(11.0, 22.0, u) if u < 1.0 else 24.0
				var ba := clampf(1.0 - maxf(0.0, dt - 1.2) / 0.35, 0.0, 1.0)
				c.draw_circle(bp, br, Color(0.65, 0.90, 1.0, 0.34 * ba))
				c.draw_arc(bp, br, 0.0, TAU, 24, Color(0.92, 0.96, 1.0, 0.95 * ba), 2.4)
				c.draw_arc(bp, br * 0.7, PI * 1.08, PI * 1.5, 10, Color(1, 1, 1, 0.9 * ba), 2.8)
				if hit:
					_tag(c, dp + Vector2(0, -34), "泡泡漂浮!", Color(0.16, 0.52, 0.86, ba), 12)

		"fan":
			# 蒲扇叶：大风吹飞飞虫、击退地面靶子、吹散浓雾
			var push := clampf(dt / 0.85, 0.0, 1.0) if active else 0.0
			_fog_bank(c, Vector2(size.x - 58.0 + push * 45.0, size.y * 0.48), clampf(0.75 - push * 0.85, 0.0, 0.75))
			var fp := Vector2(size.x - 62.0 + push * 52.0, size.y * 0.30 - push * 14.0)
			if fp.x < size.x - 10.0:
				_fly_dummy(c, fp, t, 0.82, Color(0.68, 0.48, 0.76), clampf(1.0 - push * 0.9, 0.0, 1.0))
			_dummy(c, Vector2(minf(size.x - 24.0, d_mid.x + push * 34.0), d_mid.y), floor_y, 0.86)
			if active and dt < 1.05:
				var wa := clampf(1.0 - dt / 1.05, 0.0, 1.0)
				for i in 4:
					var yy := size.y * 0.24 + float(i) * 34.0
					var x0 := cx + 10.0 + push * 38.0
					var x1 := minf(size.x - 14.0, x0 + 68.0)
					c.draw_line(Vector2(x0, yy), Vector2(x1, yy - 6.0), Color(0.72, 0.98, 0.96, 0.85 * wa), 3.4, true)
				_tag(c, Vector2(size.x - 60.0, 26.0), "吹飞+清雾!", Color(0.10, 0.56, 0.62, wa), 12)

		"gustreed":
			# 风笛苇：周期吹出强风月牙波，击退地面靶子并伤飞虫
			var hit := active and dt >= 0.42
			var push := clampf((dt - 0.42) / 0.55, 0.0, 1.0) if hit else 0.0
			_fly_dummy(c, Vector2(size.x - 48.0 + push * 18.0, size.y * 0.30), t, 0.82)
			_dummy(c, Vector2(minf(size.x - 24.0, d_mid.x + push * 28.0), d_mid.y), floor_y, 0.86)
			if active and dt < 0.92:
				var u := clampf(dt / 0.72, 0.0, 1.0)
				var wa := clampf(1.0 - maxf(0.0, dt - 0.52) / 0.40, 0.0, 1.0)
				for j in 3:
					var xx := lerpf(muzzle.x, size.x - 24.0, clampf(u - float(j) * 0.12, 0.0, 1.0))
					c.draw_arc(Vector2(xx - 12.0, size.y * 0.50), 28.0 + float(j) * 8.0, -0.75, 0.75, 16, Color(0.68, 0.96, 0.92, 0.88 * wa), 3.6)
				if hit:
					_tag(c, Vector2(size.x - 54.0, size.y * 0.48), "风波击退!", Color(0.12, 0.54, 0.58, wa), 12)

		"charmorchid":
			# 迷香兰：喷吐粉色迷香雾，靶子冒爱心晕眩撞伤同伴
			var hit := active and dt >= 0.48
			var bonk := sin(clampf((dt - 0.48) / 0.55, 0.0, 1.0) * PI) * 24.0 if hit else 0.0
			_dummy(c, d_mid + Vector2(bonk, 0), floor_y, 0.86, Color(0.98, 0.56, 0.82) if hit else Color(0.76, 0.52, 0.32))
			_dummy(c, d_far + Vector2(sin(dt * 52.0) * 4.0 if (hit and dt > 0.68 and dt < 1.0) else 0.0, 0), floor_y, 0.86)
			if active:
				var u := clampf(dt / 0.62, 0.0, 1.0)
				var ma := clampf(1.0 - maxf(0.0, dt - 0.85) / 0.5, 0.0, 1.0)
				for i in 5:
					var mp := muzzle.lerp(d_mid + Vector2(8, -8), clampf(u - float(i) * 0.06, 0.0, 1.0)) + Vector2(0, sin(float(i) * 1.9 + dt * 5.0) * 10.0)
					c.draw_circle(mp, 11.0 + float(i) * 2.2, Color(0.98, 0.52, 0.84, 0.30 * ma))
				if hit:
					_tag(c, d_mid + Vector2(10, -38), "迷香混乱!", Color(0.80, 0.18, 0.56, ma), 12)

		"puffball":
			# 孢雾菇：喷出蓝紫孢子云，显形并熏伤隐身靶子
			var hit := active and dt >= 0.38
			var vis := lerpf(0.26, 0.96, clampf((dt - 0.38) / 0.32, 0.0, 1.0)) if hit else 0.26
			_dummy(c, d_main + Vector2(sin(dt * 48.0) * 3.5 if (hit and dt < 0.85) else 0.0, 0), floor_y, 0.94, Color(0.66, 0.56, 0.86), vis)
			if active and dt < 1.15:
				var u := clampf(dt / 0.58, 0.0, 1.0)
				var ma := clampf(1.0 - maxf(0.0, dt - 0.72) / 0.43, 0.0, 1.0)
				for i in 6:
					var mp := muzzle.lerp(d_main + Vector2(4, -6), clampf(u - float(i) * 0.05, 0.0, 1.0)) + Vector2(0, sin(float(i) * 2.1 + dt * 6.0) * 12.0)
					c.draw_circle(mp, 12.0 + float(i) * 2.4, Color(0.45, 0.78, 0.96, 0.30 * ma))
				if hit:
					_tag(c, d_main + Vector2(-4, -36), "孢雾显形!", Color(0.26, 0.42, 0.78, ma), 12)

		# ====== 6. 近战 / 陷阱 / 爆发 (9种) ======
		"vine":
			# 藤鞭草：甩出绿色长藤鞭抽打并击退前方靶子
			var hit := active and dt >= 0.34
			var push := clampf((dt - 0.34) / 0.45, 0.0, 1.0) * 22.0 if hit else 0.0
			_dummy(c, Vector2(minf(size.x - 24.0, d_mid.x + push), d_mid.y), floor_y, 0.94)
			if active and dt < 0.82:
				var u := clampf(dt / 0.36, 0.0, 1.0)
				var wa := clampf(1.0 - maxf(0.0, dt - 0.48) / 0.34, 0.0, 1.0)
				var tip := muzzle.lerp(d_mid + Vector2(18.0, -10.0), u)
				var pts := PackedVector2Array([
					muzzle,
					muzzle.lerp(tip, 0.33) + Vector2(0, -18.0 * sin(u * PI)),
					muzzle.lerp(tip, 0.66) + Vector2(0, 14.0 * sin(u * PI)),
					tip,
				])
				c.draw_polyline(pts, Color(0.22, 0.68, 0.20, 0.95 * wa), 6.0, true)
				c.draw_polyline(pts, Color(0.62, 0.96, 0.42, 0.9 * wa), 2.5, true)
				if hit:
					_burst_sparks(c, d_mid + Vector2(push, -10), clampf((dt - 0.34) / 0.45, 0.0, 1.0), 5, 18.0, Color(0.45, 0.92, 0.32))
					_tag(c, d_mid + Vector2(push, -36), "鞭打击退!", Color(0.16, 0.56, 0.14, wa), 12)

		"thump":
			# 跺跺菇：跺地震荡波把地下钻地靶子震出地面
			var hit := active and dt >= 0.36
			var pop := sin(clampf((dt - 0.36) / 0.68, 0.0, 1.0) * PI) * 44.0 if hit else 0.0
			# 地面土堆
			DU.ellipse(c, Vector2(d_main.x, floor_y + 2.0), 22.0, 7.0, Color(0.46, 0.30, 0.16))
			if hit:
				_dummy(c, Vector2(d_main.x, floor_y - 12.0 - pop), 0.0, 0.88)
			else:
				c.draw_circle(Vector2(d_main.x, floor_y - 4.0), 6.0, Color(0.76, 0.52, 0.32))
			if active and dt >= 0.26 and dt < 1.05:
				var imp := clampf((dt - 0.26) / 0.72, 0.0, 1.0)
				var a := 1.0 - imp
				DU.ellipse(c, Vector2(cx + 20.0 + imp * 64.0, floor_y + 1.0), 18.0 + imp * 44.0, 6.0 + imp * 10.0, Color(0.86, 0.56, 0.22, 0.52 * a))
				c.draw_arc(Vector2(cx + 16.0, floor_y), 14.0 + imp * 92.0, -0.55, 0.05, 14, Color(0.95, 0.72, 0.28, 0.9 * a), 4.0)
				if hit:
					_tag(c, Vector2(d_main.x - 4, floor_y - 52.0), "震出地下!", Color(0.68, 0.34, 0.06, a), 12)

		"snaptrap":
			# 夹子草：绿白尖牙大口扑咬近身靶子，随后进入咀嚼态
			var bite := active and dt >= 0.28
			var gone := active and dt >= 0.56
			if not gone:
				_dummy(c, d_mid + Vector2(sin(dt * 60.0) * 4.0 if bite else 0.0, 0), floor_y, 0.94)
			if active and dt >= 0.16 and dt < 0.72:
				var u := clampf((dt - 0.16) / 0.40, 0.0, 1.0)
				var open := (1.0 - u) * 18.0
				var jp := d_mid + Vector2(-4, -10)
				c.draw_arc(jp + Vector2(0, -open), 16.0, PI * 1.1, PI * 1.9, 10, Color(0.24, 0.74, 0.24), 5.0)
				c.draw_arc(jp + Vector2(0, open), 16.0, PI * 0.1, PI * 0.9, 10, Color(0.24, 0.74, 0.24), 5.0)
				if bite:
					_burst_sparks(c, jp, clampf((dt - 0.28) / 0.40, 0.0, 1.0), 6, 22.0, Color(1.0, 0.88, 0.32))
			if gone:
				var a := clampf(1.0 - (dt - 0.56) / 0.85, 0.0, 1.0)
				_tag(c, d_mid + Vector2(0, -34), "一口吞咬!", Color(0.18, 0.56, 0.16, a), 12)

		"snare":
			# 缠根草：地下根须前伸破土缠绕定身靶子
			var hit := active and dt >= 0.42
			_dummy(c, d_main, floor_y, 0.96, Color(0.68, 0.56, 0.36) if hit else Color(0.76, 0.52, 0.32))
			if active:
				var u := clampf(dt / 0.42, 0.0, 1.0)
				var a := clampf(1.0 - maxf(0.0, dt - 1.1) / 0.4, 0.0, 1.0)
				var rx := lerpf(cx + 16.0, d_main.x, u)
				c.draw_line(Vector2(cx + 16.0, floor_y + 1.0), Vector2(rx, floor_y + 1.0), Color(0.46, 0.30, 0.14, 0.9 * a), 4.5)
				if hit:
					for k in 3:
						var yy := d_main.y + 4.0 - float(k) * 8.0
						c.draw_arc(Vector2(d_main.x, yy), 13.0, -0.3, PI + 0.3, 12, Color(0.44, 0.62, 0.22, 0.95 * a), 3.2)
					_tag(c, d_main + Vector2(-4, -36), "缠根定身!", Color(0.32, 0.50, 0.12, a), 12)

		"nettle":
			# 荨麻毯：地面尖刺毯反复扎伤走过的靶子
			for i in 5:
				var sx := cx + 22.0 + float(i) * 18.0
				c.draw_colored_polygon(PackedVector2Array([
					Vector2(sx - 5, floor_y + 3), Vector2(sx, floor_y - 10), Vector2(sx + 5, floor_y + 3)
				]), Color(0.34, 0.64, 0.24))
			var step_u := clampf(dt / 0.95, 0.0, 1.0) if active else 0.0
			var dp := Vector2(lerpf(size.x - 28.0, cx + 44.0, step_u), floor_y - 20.0 - absf(sin(step_u * PI * 3.0)) * 6.0)
			_dummy(c, dp, floor_y, 0.88, Color(0.92, 0.48, 0.42) if active else Color(0.76, 0.52, 0.32))
			if active and dt < 1.1:
				var sa := clampf(1.0 - maxf(0.0, dt - 0.8) / 0.3, 0.0, 1.0)
				c.draw_circle(Vector2(dp.x, floor_y - 4.0), 8.0, Color(0.78, 0.38, 0.95, 0.55 * sa))
				_tag(c, dp + Vector2(0, -34), "踩踏扎伤!", Color(0.46, 0.22, 0.62, sa), 12)

		"chili":
			# 辣椒炮：短引信后轰然爆出环形烈焰炸飞靶子
			var boom := active and dt >= 0.36
			var push := clampf((dt - 0.36) / 0.55, 0.0, 1.0) if boom else 0.0
			_dummy(c, Vector2(minf(size.x - 22.0, d_mid.x + push * 34.0), d_mid.y - sin(push * PI) * 26.0), floor_y, 0.90, Color(1.0, 0.42, 0.16) if boom else Color(0.76, 0.52, 0.32))
			if active:
				if not boom:
					var f := dt / 0.36
					c.draw_circle(Vector2(cx, floor_y - 26.0), 14.0 + f * 18.0, Color(1.0, 0.32, 0.10, 0.35 * f))
				else:
					var imp := clampf((dt - 0.36) / 0.72, 0.0, 1.0)
					var a := 1.0 - imp
					var ic := Vector2(cx + 26.0, floor_y - 24.0)
					c.draw_circle(ic, 20.0 + imp * 64.0, Color(1.0, 0.38, 0.08, 0.42 * a))
					c.draw_arc(ic, 18.0 + imp * 72.0, 0.0, TAU, 28, Color(1.0, 0.78, 0.20, 0.92 * a), 4.5)
					_burst_sparks(c, ic, imp, 10, 56.0, Color(1.0, 0.52, 0.12))
					_tag(c, Vector2(size.x - 58.0, 28.0), "烈焰爆飞!", Color(0.86, 0.18, 0.04, a), 12)

		"berry":
			# 爆浆莓：埋伏闪烁就绪 -> 靶子踩上后浆果爆裂
			var boom := active and dt >= 0.46
			var dp := Vector2(lerpf(size.x - 30.0, cx + 46.0, clampf(dt / 0.46, 0.0, 1.0)) if active else size.x - 42.0, floor_y - 20.0)
			if not boom:
				_dummy(c, dp, floor_y, 0.90)
				if active:
					c.draw_circle(Vector2(cx + 42.0, floor_y - 6.0), 5.0 + sin(dt * 36.0) * 2.0, Color(1.0, 0.2, 0.32, 0.9))
			else:
				var imp := clampf((dt - 0.46) / 0.72, 0.0, 1.0)
				var a := 1.0 - imp
				_dummy(c, dp + Vector2(imp * 22.0, -sin(imp * PI) * 34.0), 0.0, 0.85, Color(0.92, 0.22, 0.45), a)
				var ic := Vector2(cx + 46.0, floor_y - 12.0)
				c.draw_circle(ic, 16.0 + imp * 46.0, Color(0.92, 0.16, 0.42, 0.44 * a))
				_burst_sparks(c, ic, imp, 9, 44.0, Color(1.0, 0.28, 0.52))
				_tag(c, ic + Vector2(10, -40), "浆果地雷!", Color(0.76, 0.08, 0.32, a), 12)

		"popcorn":
			# 爆米花穗：一用就碎，连发 6 枚炽热爆粒四散轰炸
			var hit := active and dt >= 0.45
			_dummy(c, d_mid + Vector2(sin(dt * 54.0) * 4.5 if (hit and dt < 0.98) else 0.0, 0), floor_y, 0.86, Color(1.0, 0.56, 0.22) if hit else Color(0.76, 0.52, 0.32))
			_dummy(c, d_far + Vector2(sin(dt * 54.0 + 1.0) * 4.5 if (hit and dt < 1.08) else 0.0, 0), floor_y, 0.86, Color(1.0, 0.56, 0.22) if hit else Color(0.76, 0.52, 0.32))
			if active:
				var offsets := [Vector2(44, -46), Vector2(72, -26), Vector2(96, -54), Vector2(62, 6), Vector2(102, -6), Vector2(82, -74)]
				for i in 6:
					var u := clampf((dt - float(i) * 0.07) / 0.52, 0.0, 1.0)
					if u > 0.0:
						var end_p: Vector2 = Vector2(clampf(cx + offsets[i].x, 24.0, size.x - 20.0), clampf(floor_y - 18.0 + offsets[i].y, 26.0, floor_y - 4.0))
						if u < 1.0:
							var kp := lob_src.lerp(end_p, u) - Vector2(0, sin(u * PI) * 28.0)
							c.draw_circle(kp, 6.5, Color(1.0, 0.92, 0.45))
							c.draw_circle(kp + Vector2(3, -2), 4.0, Color(1.0, 0.99, 0.84))
						else:
							var imp := clampf((dt - float(i) * 0.07 - 0.52) / 0.38, 0.0, 1.0)
							_burst_sparks(c, end_p, imp, 4, 15.0, Color(1.0, 0.72, 0.18))
				if hit:
					_tag(c, Vector2(size.x - 58.0, 26.0), "6连爆粒!", Color(0.84, 0.34, 0.04, clampf(1.25 - (dt - 0.45), 0.0, 1.0)), 12)

		"crystal":
			# 冰晶果：一用就碎，全场寒冰爆发将 2 只靶子封入冰块
			var frozen := active and dt >= 0.34
			var tint := Color(0.42, 0.86, 1.0) if frozen else Color(0.76, 0.52, 0.32)
			_dummy(c, d_mid, floor_y, 0.86, tint)
			_dummy(c, d_far, floor_y, 0.86, tint)
			if active:
				var imp := clampf(dt / 0.95, 0.0, 1.0)
				var a := clampf(1.0 - maxf(0.0, dt - 0.9) / 0.5, 0.0, 1.0)
				c.draw_arc(Vector2(cx + 20.0, floor_y - 34.0), 16.0 + imp * 115.0, 0.0, TAU, 28, Color(0.55, 0.94, 1.0, 0.85 * (1.0 - imp)), 4.0)
				if frozen:
					for tp in [d_mid, d_far]:
						c.draw_rect(Rect2(tp.x - 16, tp.y - 25, 32, 42), Color(0.58, 0.92, 1.0, 0.42 * a))
						c.draw_rect(Rect2(tp.x - 16, tp.y - 25, 32, 42), Color(0.88, 0.99, 1.0, 0.9 * a), false, 2.0)
					_tag(c, Vector2(size.x - 56.0, 28.0), "全场冰冻!", Color(0.10, 0.48, 0.88, a), 12)

		# ====== 7. 护墙 / 护盾 / 治疗 / 增益 / 照明光环 (12种) ======
		"shell":
			# 石壳瓜：坚硬石壳挡住冲撞靶子
			var u := clampf(dt / 0.44, 0.0, 1.0) if active else 0.0
			var bounce := clampf((dt - 0.44) / 0.46, 0.0, 1.0) if (active and dt > 0.44) else 0.0
			var dp := Vector2(lerpf(size.x - 32.0, area.end.x + 8.0, u) + bounce * 26.0, floor_y - 22.0)
			_dummy(c, dp, floor_y, 0.92)
			if active and dt > 0.36:
				var a := clampf(1.0 - (dt - 0.36) / 0.72, 0.0, 1.0)
				c.draw_arc(Vector2(cx + 12.0, floor_y - 28.0), 42.0, -0.95, 0.95, 18, Color(0.82, 0.74, 0.56, 0.9 * a), 5.0)
				_burst_sparks(c, Vector2(area.end.x + 2.0, floor_y - 30.0), clampf((dt - 0.40) / 0.5, 0.0, 1.0), 5, 18.0, Color(0.95, 0.86, 0.58))
				_tag(c, Vector2(size.x - 54.0, floor_y - 54.0), "坚壳格挡!", Color(0.46, 0.34, 0.14, a), 12)

		"bamboo":
			# 高墙竹：高耸竹墙拦下空中飞越/跳跃靶子
			var u := clampf(dt / 0.48, 0.0, 1.0) if active else 0.0
			var bounce := clampf((dt - 0.48) / 0.48, 0.0, 1.0) if (active and dt > 0.48) else 0.0
			var fp := Vector2(lerpf(size.x - 30.0, area.end.x + 12.0, u) + bounce * 32.0, size.y * 0.30 - sin(u * PI) * 14.0 + bounce * 18.0)
			_fly_dummy(c, fp, t, 0.86)
			if active and dt > 0.35:
				var a := clampf(1.0 - (dt - 0.35) / 0.75, 0.0, 1.0)
				c.draw_line(Vector2(area.end.x - 2.0, 22.0), Vector2(area.end.x - 2.0, floor_y + 2.0), Color(0.32, 0.88, 0.42, 0.85 * a), 6.0, true)
				_burst_sparks(c, Vector2(area.end.x + 2.0, size.y * 0.30), clampf((dt - 0.46) / 0.48, 0.0, 1.0), 6, 20.0, Color(0.45, 0.96, 0.52))
				_tag(c, Vector2(size.x - 52.0, 26.0), "高墙拦空!", Color(0.14, 0.56, 0.22, a), 12)

		"pear":
			# 刺梨盾：受击反弹金色尖刺反伤靶子
			var hit := active and dt >= 0.46
			_dummy(c, d_mid + Vector2(sin(dt * 54.0) * 4.5 if (hit and dt < 0.84) else 0.0, 0), floor_y, 0.92)
			if active:
				var u := clampf(dt / 0.46, 0.0, 1.0)
				for i in 5:
					var ang := -0.55 + float(i) * 0.27
					var dir := Vector2(cos(ang), sin(ang))
					var sp := Vector2(cx + 22.0, floor_y - 30.0) + dir * (16.0 + u * 54.0)
					if u < 1.0:
						c.draw_line(sp - dir * 12.0, sp + dir * 6.0, Color(1.0, 0.80, 0.18), 3.4, true)
						c.draw_circle(sp + dir * 6.0, 2.5, Color(1.0, 0.98, 0.78))
				if hit:
					_burst_sparks(c, d_mid + Vector2(0, -10), clampf((dt - 0.46) / 0.48, 0.0, 1.0), 6, 20.0, Color(1.0, 0.82, 0.22))
					_tag(c, d_mid + Vector2(0, -36), "反刺扎伤!", Color(0.76, 0.42, 0.04, clampf(1.2 - (dt - 0.46), 0.0, 1.0)), 12)

		"armor":
			# 藤编甲：为同伴套上藤编外甲吸收伤害
			var ally_p := Vector2(size.x - 48.0, floor_y - 16.0)
			_ally(c, ally_p, floor_y)
			if active:
				var a := clampf(1.0 - maxf(0.0, dt - 1.05) / 0.45, 0.0, 1.0)
				var rr := lerpf(32.0, 21.0, clampf(dt / 0.35, 0.0, 1.0))
				c.draw_arc(ally_p + Vector2(0, -10), rr, 0.0, TAU, 18, Color(0.42, 0.76, 0.26, 0.92 * a), 4.0)
				c.draw_arc(ally_p + Vector2(0, -10), rr - 4.0, 0.4, TAU + 0.4, 10, Color(0.72, 0.92, 0.44, 0.85 * a), 2.0)
				_tag(c, ally_p + Vector2(0, -38), "+藤编外甲", Color(0.20, 0.56, 0.14, a), 12)

		"ironbark":
			# 铁木桩：铁甲自回 + 金属尖刺反击
			var hit := active and dt >= 0.48
			_dummy(c, d_mid + Vector2(sin(dt * 54.0) * 4.0 if (hit and dt < 0.84) else 0.0, 0), floor_y, 0.92)
			if active:
				var a := clampf(1.0 - maxf(0.0, dt - 1.05) / 0.45, 0.0, 1.0)
				c.draw_arc(Vector2(cx + 4.0, floor_y - 30.0), 40.0, 0.0, TAU, 6, Color(0.74, 0.80, 0.88, 0.88 * a), 4.2)
				if dt < 0.52:
					var u := dt / 0.52
					for i in 3:
						var yy := floor_y - 44.0 + float(i) * 14.0
						var sp := Vector2(lerpf(cx + 26.0, d_mid.x, u), yy)
						c.draw_line(sp - Vector2(12, 0), sp + Vector2(6, 0), Color(0.82, 0.88, 0.95), 3.4, true)
				else:
					_burst_sparks(c, d_mid + Vector2(0, -10), clampf((dt - 0.52) / 0.48, 0.0, 1.0), 5, 18.0, Color(0.82, 0.88, 0.96))
					_tag(c, Vector2(size.x - 54.0, floor_y - 54.0), "铁壁+回甲", Color(0.32, 0.42, 0.54, a), 12)

		"shieldmoss":
			# 护盾苔：给自身与相邻同伴套上翠绿能量护盾
			var ally_p := Vector2(size.x - 48.0, floor_y - 16.0)
			_ally(c, ally_p, floor_y)
			if active:
				var a := clampf(1.0 - maxf(0.0, dt - 1.05) / 0.45, 0.0, 1.0)
				var u := clampf(dt / 0.45, 0.0, 1.0)
				c.draw_arc(Vector2(cx, floor_y - 28.0), 34.0 + (1.0 - u) * 8.0, 0.0, TAU, 24, Color(0.32, 0.95, 0.62, 0.85 * a), 3.6)
				c.draw_line(Vector2(cx + 28.0, floor_y - 24.0), Vector2(cx + 28.0, floor_y - 24.0).lerp(ally_p + Vector2(-18, -10), u), Color(0.42, 0.98, 0.72, 0.8 * a), 3.0)
				if dt > 0.35:
					c.draw_circle(ally_p + Vector2(0, -10), 22.0, Color(0.32, 0.95, 0.62, 0.24 * a))
					c.draw_arc(ally_p + Vector2(0, -10), 22.0, 0.0, TAU, 20, Color(0.38, 0.98, 0.68, 0.92 * a), 3.2)
					_tag(c, ally_p + Vector2(0, -38), "+翠绿护盾", Color(0.10, 0.58, 0.34, a), 12)

		"mint":
			# 薄荷草：3×3 清凉薄荷叶光环持续减速范围内靶子
			var chill := active and dt >= 0.22
			var tint := Color(0.50, 0.90, 0.92) if chill else Color(0.76, 0.52, 0.32)
			_dummy(c, d_mid, floor_y, 0.86, tint)
			_dummy(c, d_far, floor_y, 0.84, tint)
			if active:
				var imp := clampf(dt / 1.15, 0.0, 1.0)
				var a := 1.0 - imp * 0.85
				var rr := 24.0 + imp * 86.0
				DU.ellipse(c, Vector2(cx + 24.0, floor_y - 4.0), rr, rr * 0.34, Color(0.42, 0.95, 0.84, 0.28 * a))
				c.draw_arc(Vector2(cx + 24.0, floor_y - 16.0), rr * 0.85, 0.0, TAU, 28, Color(0.45, 0.96, 0.86, 0.82 * a), 3.0)
				for i in 5:
					var ang := float(i) * TAU / 5.0 + dt * 3.5
					DU.ellipse(c, Vector2(cx + 24.0, floor_y - 18.0) + Vector2(cos(ang) * rr * 0.7, sin(ang) * 18.0), 6.0, 3.2, Color(0.32, 0.88, 0.68, 0.9 * a), ang)
				_tag(c, Vector2(size.x - 56.0, 30.0), "清凉减速!", Color(0.08, 0.54, 0.52, a), 12)

		"aloe":
			# 芦荟医生：释放绿色治愈光波为同伴回血
			var ally_p := Vector2(size.x - 48.0, floor_y - 16.0)
			var heal_a := clampf(1.0 - maxf(0.0, dt - 1.05) / 0.45, 0.0, 1.0) if active else 0.0
			_ally(c, ally_p, floor_y, Color(0.36, 0.96, 0.48, 0.32 * heal_a))
			if active:
				var u := clampf(dt / 0.9, 0.0, 1.0)
				c.draw_arc(Vector2(cx + 10.0, floor_y - 24.0), 20.0 + u * 88.0, -0.7, 0.7, 16, Color(0.38, 0.95, 0.48, 0.85 * (1.0 - u)), 3.6)
				for i in 3:
					var pu := clampf((dt - float(i) * 0.14) / 0.75, 0.0, 1.0)
					if pu > 0.0:
						var hp := ally_p + Vector2((float(i) - 1.0) * 14.0, -14.0 - pu * 30.0)
						var pa := 1.0 - pu
						c.draw_line(hp + Vector2(-4, 0), hp + Vector2(4, 0), Color(0.22, 0.86, 0.32, pa), 2.8)
						c.draw_line(hp + Vector2(0, -4), hp + Vector2(0, 4), Color(0.22, 0.86, 0.32, pa), 2.8)
				_tag(c, ally_p + Vector2(0, -40), "+3×3 回血", Color(0.12, 0.58, 0.20, heal_a), 12)

		"healbell":
			# 青囊草：治愈花粉回血并清除冰冻/蛛网
			var ally_p := Vector2(size.x - 48.0, floor_y - 16.0)
			var clean := active and dt >= 0.48
			_ally(c, ally_p, floor_y, Color(0.55, 1.0, 0.72, 0.34) if clean else Color(0, 0, 0, 0))
			if not clean:
				# 同伴身上有冰冻/蛛网异常标志
				c.draw_arc(ally_p + Vector2(0, -10), 17.0, 0.0, TAU, 8, Color(0.58, 0.90, 1.0, 0.85), 2.2)
			if active:
				var a := clampf(1.0 - maxf(0.0, dt - 1.05) / 0.45, 0.0, 1.0)
				for i in 7:
					var u := clampf((dt - float(i) * 0.05) / 0.58, 0.0, 1.0)
					if u > 0.0:
						var pp := muzzle.lerp(ally_p + Vector2(0, -12), u) + Vector2(0, sin(float(i) * 1.7 + u * 6.0) * 10.0)
						c.draw_circle(pp, 4.2, Color(0.88, 0.98, 0.48, 0.88 * a))
				if clean:
					_burst_sparks(c, ally_p + Vector2(0, -10), clampf((dt - 0.48) / 0.55, 0.0, 1.0), 6, 22.0, Color(0.62, 1.0, 0.78))
					_tag(c, ally_p + Vector2(-4, -38), "回血+净化!", Color(0.14, 0.58, 0.34, a), 12)

		"marigold":
			# 鼓舞金盏：金色花瓣光环让同伴攻速/产出 +35%
			var ally_p := Vector2(size.x - 48.0, floor_y - 16.0)
			var ba := clampf(1.0 - maxf(0.0, dt - 1.05) / 0.45, 0.0, 1.0) if active else 0.0
			_ally(c, ally_p, floor_y, Color(1.0, 0.84, 0.24, 0.38 * ba))
			if active:
				var u := clampf(dt / 0.95, 0.0, 1.0)
				c.draw_arc(Vector2(cx + 8.0, floor_y - 26.0), 22.0 + u * 92.0, 0.0, TAU, 28, Color(1.0, 0.82, 0.20, 0.85 * (1.0 - u)), 3.6)
				for i in 3:
					var yy := ally_p.y - 14.0 - float(i) * 8.0 - fmod(dt * 24.0, 10.0)
					c.draw_polyline(PackedVector2Array([Vector2(ally_p.x - 7, yy + 4), Vector2(ally_p.x, yy - 2), Vector2(ally_p.x + 7, yy + 4)]), Color(1.0, 0.76, 0.12, ba), 2.6)
				_tag(c, ally_p + Vector2(-2, -44), "攻速+35%", Color(0.78, 0.44, 0.02, ba), 12)

		"warhorn":
			# 号角花：激昂红金音浪波纹 + 音符，提升攻速 +30%
			var ally_p := Vector2(size.x - 48.0, floor_y - 16.0)
			var ba := clampf(1.0 - maxf(0.0, dt - 1.05) / 0.45, 0.0, 1.0) if active else 0.0
			_ally(c, ally_p, floor_y, Color(1.0, 0.46, 0.24, 0.32 * ba))
			if active:
				for j in 3:
					var u := clampf((dt - float(j) * 0.14) / 0.72, 0.0, 1.0)
					if u > 0.0:
						var wa := 1.0 - u
						c.draw_arc(muzzle + Vector2(-6, 4), 14.0 + u * 74.0, -0.68, 0.68, 16, Color(1.0, 0.42, 0.22, 0.9 * wa), 3.6)
				_tag(c, ally_p + Vector2(-2, -40), "号角+30%速", Color(0.82, 0.22, 0.08, ba), 12)

		"lantern":
			# 灯笼果：金暖灯光驱散浓雾并让隐身靶子现形
			var disp := clampf(dt / 0.75, 0.0, 1.0) if active else 0.0
			_fog_bank(c, Vector2(size.x - 52.0, floor_y - 30.0), clampf(0.85 - disp * 0.85, 0.0, 0.85))
			_dummy(c, d_main, floor_y, 0.94, Color(0.76, 0.52, 0.32), lerpf(0.22, 1.0, disp))
			if active:
				var a := clampf(1.0 - maxf(0.0, dt - 1.05) / 0.45, 0.0, 1.0)
				c.draw_circle(Vector2(cx + 8.0, floor_y - 34.0), 32.0 + disp * 82.0, Color(1.0, 0.88, 0.42, 0.26 * a))
				c.draw_arc(Vector2(cx + 8.0, floor_y - 34.0), 28.0 + disp * 82.0, 0.0, TAU, 28, Color(1.0, 0.90, 0.48, 0.85 * a), 3.0)
				_tag(c, d_main + Vector2(-6, -38), "驱雾显形!", Color(0.78, 0.46, 0.04, a), 12)

# ---------------- 害虫 / 首领 / 道具点击演示 ----------------
static func draw_other_demo(c: CanvasItem, id: String, kind: String, cx: float, floor_y: float, dt: float) -> void:
	if dt <= 0.0 or dt >= 0.95:
		return
	var u := clampf(dt / 0.95, 0.0, 1.0)
	var a := 1.0 - u
	if kind == "boss":
		DU.ellipse(c, Vector2(cx, floor_y + 2.0), 24.0 + u * 88.0, 8.0 + u * 24.0, Color(1.0, 0.38, 0.14, 0.38 * a))
		c.draw_arc(Vector2(cx, floor_y - 4.0), 22.0 + u * 84.0, 0.0, TAU, 32, Color(1.0, 0.48, 0.18, 0.88 * a), 4.5)
		_burst_sparks(c, Vector2(cx, floor_y - 10.0), u, 8, 66.0, Color(1.0, 0.68, 0.22))
	elif kind == "pest":
		for i in 3:
			var yy := floor_y - 46.0 + float(i) * 16.0
			c.draw_line(Vector2(cx + 24.0 + u * 26.0, yy), Vector2(cx + 54.0 + u * 26.0, yy), Color(1.0, 0.86, 0.36, 0.85 * a), 3.0, true)
		c.draw_arc(Vector2(cx, floor_y - 10.0), 18.0 + u * 54.0, 0.0, TAU, 24, Color(1.0, 0.84, 0.34, 0.72 * a), 3.2)
	else:
		# item：闪耀星光使用动效
		for i in 6:
			var ang := float(i) * TAU / 6.0 + dt * 3.0
			var sp := Vector2(cx, floor_y - 34.0) + Vector2(cos(ang), sin(ang)) * (14.0 + u * 44.0)
			_star_shape(c, sp, 7.0 * a + 2.0, ang, Color(1.0, 0.92, 0.38, a), 4)
