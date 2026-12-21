extends RefCounted
# 图鉴「害虫与首领技能预览」专属演示渲染器
# 覆盖全部 58 种害虫的招牌机制与全部 8 位首领的 24 个三阶段技能（自动轮播 + 手动切招）

const DU = preload("res://scripts/draw_util.gd")
const D = preload("res://scripts/data.gd")

const PEST_DURATION := 2.6
const BOSS_SKILL_DURATION := 3.2

# 全部 58 种害虫专属演示注册表（58/58 零回退）
const PEST_DEMOS := [
	"snail", "ant", "beetle", "caterpillar", "caterpillar_small", "hopper", "moth", "ladybug", "spider", "weevil",
	"aphid", "pillbug", "dragonfly", "medic", "thief", "leafbug", "mole",
	"strider", "diver", "balloon", "tortoise", "slug", "hornet", "cutworm", "eggfly", "maggot", "clicker",
	"cricket", "shepherd", "tiger", "rhino", "cicada", "mantis", "stick", "termite", "dung", "snowmoth", "stag",
	"armadillo", "charger", "flea", "wasp", "tunnelworm", "broodfly", "drummer", "aegisbug", "dewthief", "mudspitter",
	"frostbeetle", "pyrobug", "sporesplit", "bombbeetle", "shadowmoth", "crystalcrab", "vinecutter", "mirrorbug", "leechslug", "goliath",
]

# 全部 8 位首领三招专属技能配置
const BOSS_SKILLS := {
	"king": [
		{"short": "震地重踏", "title": "1/3 · 震地重踏", "sfx": "boss_stomp", "col": Color(0.95, 0.45, 0.16)},
		{"short": "召唤蚁群", "title": "2/3 · 召唤蚁群", "sfx": "boss_summon", "col": Color(0.86, 0.62, 0.16)},
		{"short": "半血狂暴", "title": "3/3 · 半血狂暴", "sfx": "boss_stomp", "col": Color(0.92, 0.22, 0.18)},
	],
	"longhorn": [
		{"short": "重甲召唤", "title": "一阶 · 重甲召唤", "sfx": "boss_summon", "col": Color(0.45, 0.62, 0.82)},
		{"short": "破甲飞轰", "title": "二阶 · 破甲飞轰", "sfx": "longhorn_bomb", "col": Color(0.95, 0.52, 0.18)},
		{"short": "落地狂暴", "title": "三阶 · 落地狂暴", "sfx": "boss_stomp", "col": Color(0.92, 0.22, 0.18)},
	],
	"termqueen": [
		{"short": "白蚁卫队", "title": "一阶 · 白蚁卫队", "sfx": "boss_summon", "col": Color(0.86, 0.62, 0.22)},
		{"short": "钻地换行", "title": "二阶 · 钻地换行", "sfx": "emerge", "col": Color(0.66, 0.44, 0.22)},
		{"short": "狂暴产卵", "title": "三阶 · 狂暴产卵", "sfx": "queen_eggs", "col": Color(0.88, 0.28, 0.42)},
	],
	"boss_mantis": [
		{"short": "影蛾召唤", "title": "一阶 · 影蛾召唤", "sfx": "boss_summon", "col": Color(0.32, 0.74, 0.46)},
		{"short": "跨行镰斩", "title": "二阶 · 跨行镰斩", "sfx": "lash", "col": Color(0.22, 0.85, 0.56)},
		{"short": "狂暴连斩", "title": "三阶 · 狂暴连斩", "sfx": "lash", "col": Color(0.92, 0.28, 0.24)},
	],
	"boss_crab": [
		{"short": "水军集结", "title": "一阶 · 水军集结", "sfx": "boss_summon", "col": Color(0.26, 0.66, 0.88)},
		{"short": "潮汐巨浪", "title": "二阶 · 潮汐巨浪", "sfx": "hit_water", "col": Color(0.18, 0.76, 0.96)},
		{"short": "双钳重砸", "title": "三阶 · 双钳重砸", "sfx": "boss_stomp", "col": Color(0.92, 0.34, 0.22)},
	],
	"boss_moth": [
		{"short": "空中虫群", "title": "一阶 · 空中虫群", "sfx": "boss_summon", "col": Color(0.58, 0.46, 0.92)},
		{"short": "幻影鳞粉", "title": "二阶 · 幻影鳞粉", "sfx": "flutter", "col": Color(0.92, 0.68, 0.24)},
		{"short": "极光风暴", "title": "三阶 · 极光风暴", "sfx": "longhorn_bomb", "col": Color(0.76, 0.38, 0.96)},
	],
	"boss_beetle": [
		{"short": "熔岩抗火", "title": "一阶 · 熔岩抗火", "sfx": "boss_summon", "col": Color(0.92, 0.44, 0.16)},
		{"short": "陨石轰炸", "title": "二阶 · 陨石轰炸", "sfx": "longhorn_bomb", "col": Color(0.98, 0.32, 0.14)},
		{"short": "护盾震地", "title": "三阶 · 护盾震地", "sfx": "boss_stomp", "col": Color(0.88, 0.22, 0.22)},
	],
	"boss_centipede": [
		{"short": "古甲召唤", "title": "一阶 · 古甲召唤", "sfx": "boss_summon", "col": Color(0.52, 0.66, 0.32)},
		{"short": "掘地毒雾", "title": "二阶 · 掘地毒雾", "sfx": "emerge", "col": Color(0.56, 0.32, 0.82)},
		{"short": "终极震地", "title": "三阶 · 终极震地", "sfx": "boss_stomp", "col": Color(0.90, 0.22, 0.26)},
	],
}

static func has_pest_demo(id: String) -> bool:
	return id in PEST_DEMOS

static func has_boss_demo(id: String) -> bool:
	return BOSS_SKILLS.has(id)

static func boss_skills(id: String) -> Array:
	return BOSS_SKILLS.get(id, [])

static func demo_duration(kind: String) -> float:
	return BOSS_SKILL_DURATION if kind == "boss" else PEST_DURATION

static func demo_sound(id: String, kind: String, boss_skill_idx: int = 0) -> String:
	if kind == "boss":
		var sks: Array = BOSS_SKILLS.get(id, [])
		if not sks.is_empty():
			return str(sks[posmod(boss_skill_idx, sks.size())]["sfx"])
		return "boss_stomp"
	match id:
		"hopper", "flea": return "hop"
		"clicker": return "clicker"
		"stick": return "stick"
		"moth", "balloon", "dragonfly", "eggfly", "snowmoth", "shadowmoth", "broodfly", "wasp": return "flutter"
		"pillbug": return "pill_bump"
		"thief", "dewthief": return "steal"
		"mole", "cutworm", "tunnelworm": return "emerge"
		"caterpillar", "sporesplit": return "split"
		"slug": return "slug"
		"bombbeetle", "pyrobug": return "boom"
		"tiger", "charger": return "tiger"
		"rhino", "goliath": return "rhino"
		"hornet": return "hornet"
		"diver", "strider", "crystalcrab": return "diver"
		"stag", "vinecutter": return "stag"
		"termite": return "termite"
		"dung": return "dung"
		"mantis": return "mantis"
	return "hit"

# ---------------- 通用小型绘制组件 ----------------
static func _pill_tag(c: Control, p: Vector2, text: String, bg: Color, fg: Color = Color(1, 0.99, 0.94), sz: int = 12, alpha: float = 1.0, pending: bool = false) -> void:
	if alpha <= 0.02 or text == "":
		return
	var tw := maxf(54.0, float(text.length()) * float(sz) * 1.02 + 16.0)
	var th := float(sz) + 8.0
	var min_y := 40.0 if pending else 14.0
	var cx := clampf(p.x, tw * 0.5 + 8.0, c.size.x - tw * 0.5 - 8.0)
	var cy := clampf(p.y, min_y + th * 0.5, c.size.y - 34.0 - th * 0.5)
	var rect := Rect2(cx - tw * 0.5, cy - th * 0.5, tw, th)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(bg.r, bg.g, bg.b, bg.a * alpha)
	sb.border_color = Color(bg.darkened(0.35).r, bg.darkened(0.35).g, bg.darkened(0.35).b, 0.9 * alpha)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(th * 0.5))
	c.draw_style_box(sb, rect)
	c.draw_string(G.font_bold, Vector2(rect.position.x, rect.position.y + float(sz) + 2.0), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, sz, Color(fg.r, fg.g, fg.b, alpha))

static func _boss_header(c: Control, id: String, sk_idx: int, u: float, pending: bool) -> void:
	var sks: Array = BOSS_SKILLS.get(id, [])
	if sks.is_empty():
		return
	var idx := posmod(sk_idx, sks.size())
	var sk: Dictionary = sks[idx]
	var col: Color = sk["col"]
	var top_y := 38.0 if pending else 9.0
	var bw := c.size.x - 24.0
	var bh := 24.0
	var rect := Rect2(12.0, top_y, bw, bh)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.11, 0.06, 0.84)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(11)
	c.draw_style_box(sb, rect)
	# 进度条
	var pw := maxf(4.0, (bw - 12.0) * clampf(u, 0.0, 1.0))
	c.draw_rect(Rect2(rect.position.x + 6.0, rect.end.y - 4.5, bw - 12.0, 2.5), Color(1, 1, 1, 0.16))
	c.draw_rect(Rect2(rect.position.x + 6.0, rect.end.y - 4.5, pw, 2.5), col.lightened(0.2))
	c.draw_string(G.font_bold, Vector2(rect.position.x, rect.position.y + 16.0), str(sk["title"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 12, Color(1.0, 0.96, 0.86))

static func _water_lane(c: Control, size: Vector2, floor_y: float, t: float) -> void:
	var r := Rect2(8.0, floor_y - 22.0, size.x - 16.0, size.y - floor_y + 14.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.20, 0.64, 0.88, 0.82)
	sb.set_corner_radius_all(12)
	c.draw_style_box(sb, r)
	for i in 4:
		var wy := floor_y - 10.0 + float(i) * 11.0
		var wx := 24.0 + fmod(t * (22.0 + float(i) * 6.0) + float(i) * 58.0, size.x - 68.0)
		c.draw_line(Vector2(wx, wy), Vector2(wx + 24.0, wy), Color(0.78, 0.96, 1.0, 0.55), 2.0, true)

static func _mini_plant(c: Control, p: Vector2, floor_y: float, st: Dictionary = {}) -> void:
	if st.get("hidden", false):
		return
	var sc: float = float(st.get("sc", 1.0))
	var crushed: bool = st.get("crushed", false)
	var hit: float = float(st.get("hit", 0.0))
	var sx := sc * (1.35 if crushed else (1.0 + hit * 0.16))
	var sy := sc * (0.28 if crushed else (1.0 - hit * 0.14))
	G.draw_shadow(c, Vector2(p.x, floor_y), 19.0 * sx, 5.5 * sc, 0.34)
	if st.get("wall", false):
		var w := 24.0 * sx
		var h := 34.0 * sy
		var r := Rect2(p.x - w * 0.5, floor_y - h, w, h)
		var base_c := Color(0.72, 0.58, 0.36).lerp(Color(1.0, 0.45, 0.35), clampf(hit, 0.0, 1.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = base_c
		sb.border_color = Color(0.42, 0.30, 0.16)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		c.draw_style_box(sb, r)
		c.draw_line(Vector2(r.position.x + 3, r.position.y + h * 0.45), Vector2(r.end.x - 3, r.position.y + h * 0.45), Color(0.48, 0.34, 0.18), 1.6)
		if hit > 0.1:
			c.draw_line(Vector2(p.x - 3, r.position.y + 4), Vector2(p.x + 4, r.position.y + h * 0.65), Color(0.26, 0.16, 0.08), 2.0)
	else:
		var stem_top := Vector2(p.x, floor_y - 16.0 * sy)
		var head_c := Vector2(p.x, floor_y - 24.0 * sy)
		var leaf_col := Color(0.32, 0.72, 0.24).lerp(Color(1.0, 0.42, 0.32), clampf(hit, 0.0, 1.0))
		var body_col := Color(0.56, 0.88, 0.36).lerp(Color(1.0, 0.52, 0.42), clampf(hit, 0.0, 1.0))
		if st.get("frozen", false):
			body_col = body_col.lerp(Color(0.58, 0.88, 1.0), 0.55)
		elif st.get("muddy", false):
			body_col = body_col.lerp(Color(0.52, 0.38, 0.22), 0.45)
		c.draw_line(Vector2(p.x, floor_y - 1.0), stem_top, Color(0.24, 0.58, 0.18), 4.0 * sc)
		DU.ellipse(c, stem_top + Vector2(-8.0 * sx, 2.0), 8.0 * sx, 4.2 * sy, leaf_col, -0.4)
		DU.ellipse(c, stem_top + Vector2(8.0 * sx, 2.0), 8.0 * sx, 4.2 * sy, leaf_col, 0.4)
		DU.ellipse(c, head_c, 11.5 * sx, 11.0 * sy, body_col)
		if not crushed:
			c.draw_circle(head_c + Vector2(-3.5 * sc, -2.0 * sc), 2.1 * sc, Color(0.15, 0.22, 0.08))
			c.draw_circle(head_c + Vector2(3.5 * sc, -2.0 * sc), 2.1 * sc, Color(0.15, 0.22, 0.08))
	# 状态覆盖层
	var ctr := Vector2(p.x, floor_y - 20.0 * sc)
	if st.get("webbed", false):
		for i in 4:
			var a := float(i) * PI / 4.0
			var d := Vector2(cos(a), sin(a)) * 17.0 * sc
			c.draw_line(ctr - d, ctr + d, Color(0.96, 0.98, 1.0, 0.88), 1.6, true)
		c.draw_arc(ctr, 11.0 * sc, 0.0, TAU, 16, Color(0.96, 0.98, 1.0, 0.85), 1.5)
		c.draw_arc(ctr, 16.0 * sc, 0.0, TAU, 16, Color(0.94, 0.96, 1.0, 0.72), 1.3)
	if st.get("frozen", false):
		var r2 := 18.0 * sc
		c.draw_colored_polygon(PackedVector2Array([
			ctr + Vector2(-r2, 12), ctr + Vector2(-r2 * 0.75, -r2), ctr + Vector2(r2 * 0.65, -r2 * 0.92),
			ctr + Vector2(r2, 8), ctr + Vector2(r2 * 0.7, 16), ctr + Vector2(-r2 * 0.75, 16),
		]), Color(0.62, 0.90, 1.0, 0.45))
		c.draw_polyline(PackedVector2Array([ctr + Vector2(-r2 * 0.75, -r2), ctr + Vector2(r2 * 0.65, -r2 * 0.92), ctr + Vector2(r2, 8)]), Color(1, 1, 1, 0.9), 2.0)
	if st.get("stunned", false):
		var st_t: float = float(st.get("t", 0.0))
		for i in 3:
			var ang := st_t * 5.0 + float(i) * TAU / 3.0
			var sp := ctr + Vector2(cos(ang) * 14.0, -20.0 + sin(ang) * 4.5)
			c.draw_circle(sp, 3.2, Color(1.0, 0.92, 0.25))
	if st.get("muddy", false):
		for o in [Vector2(-7, -3), Vector2(6, 2), Vector2(0, -10)]:
			c.draw_circle(ctr + o * sc, 3.6 * sc, Color(0.42, 0.28, 0.14, 0.88))
	if st.get("burning", false):
		var bt: float = float(st.get("t", 0.0))
		for i in 3:
			var ph := fmod(bt * 3.0 + float(i) * 0.33, 1.0)
			c.draw_circle(ctr + Vector2(sin(bt * 6.0 + float(i)) * 8.0, 4.0 - ph * 22.0), (1.0 - ph) * 5.0 + 1.5, Color(1.0, 0.48, 0.12, 0.85 * (1.0 - ph)))

static func _mini_pest(c: Control, key: String, p: Vector2, floor_y: float, sz: float, phase: float, alpha: float = 1.0, tint: Color = Color.WHITE, shadow: bool = true) -> void:
	if alpha <= 0.02:
		return
	if shadow:
		G.draw_shadow(c, Vector2(p.x, floor_y), sz * 0.36, sz * 0.10, 0.34 * alpha)
	var rect := Rect2(p.x - sz * 0.5, p.y - sz * 0.88, sz, sz)
	G.draw_spr_fit(c, key, rect, phase, Color(tint.r, tint.g, tint.b, alpha))

static func _bullet(c: Control, p: Vector2, bkind: String = "seed") -> void:
	match bkind:
		"ice":
			c.draw_circle(p, 7.5, Color(0.55, 0.92, 1.0, 0.38))
			c.draw_circle(p, 5.0, Color(0.75, 0.96, 1.0))
			c.draw_circle(p + Vector2(-1.5, -1.5), 2.0, Color(1, 1, 1, 0.95))
		"fire":
			c.draw_circle(p, 9.0, Color(1.0, 0.42, 0.10, 0.35))
			c.draw_circle(p, 6.0, Color(1.0, 0.58, 0.14))
			c.draw_circle(p, 3.0, Color(1.0, 0.96, 0.65))
		"puff":
			c.draw_circle(p, 7.0, Color(0.95, 0.94, 0.84, 0.92))
			c.draw_arc(p, 7.0, 0.0, TAU, 14, Color(0.68, 0.78, 0.52), 1.6)
		"air":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(8, 0), p + Vector2(-5, -4), p + Vector2(-5, 4)]), Color(0.74, 0.34, 0.96))
			c.draw_circle(p + Vector2(4, 0), 2.5, Color(1.0, 0.88, 1.0))
		_:
			c.draw_circle(p, 6.8, Color(0.42, 0.86, 0.28, 0.35))
			c.draw_circle(p, 4.6, Color(0.36, 0.78, 0.22))
			c.draw_circle(p + Vector2(-1.4, -1.4), 1.7, Color(0.92, 1.0, 0.82))

static func _sparks(c: Control, p: Vector2, u: float, n: int, rad: float, col: Color) -> void:
	var a := clampf(1.0 - u, 0.0, 1.0)
	if a <= 0.02:
		return
	c.draw_arc(p, 6.0 + u * rad, 0.0, TAU, 20, Color(col.r, col.g, col.b, 0.75 * a), 2.6)
	for i in n:
		var ang := float(i) * TAU / float(n) + 0.4
		var sp := p + Vector2(cos(ang), sin(ang)) * (5.0 + u * rad * 1.1)
		c.draw_circle(sp, 3.2 * a + 1.0, Color(col.r, col.g, col.b, 0.92 * a))

static func _shockwave(c: Control, p: Vector2, u: float, col: Color, rx: float = 82.0, ry: float = 22.0) -> void:
	var a := clampf(1.0 - u, 0.0, 1.0)
	if a <= 0.02:
		return
	DU.ellipse(c, p, 14.0 + u * rx, 5.0 + u * ry, Color(col.r, col.g, col.b, 0.32 * a))
	c.draw_arc(p + Vector2(0, -4.0), 16.0 + u * rx * 0.92, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.88 * a), 3.6)

static func _slash(c: Control, p: Vector2, u: float, col: Color, rad: float = 34.0, dir: float = 1.0) -> void:
	var a := clampf(1.0 - u, 0.0, 1.0)
	if a <= 0.02:
		return
	var a0 := PI * 0.55 if dir > 0.0 else -PI * 0.45
	var a1 := PI * 1.45 if dir > 0.0 else PI * 0.45
	c.draw_arc(p, rad * (0.7 + 0.45 * u), a0, a1, 18, Color(col.r, col.g, col.b, 0.92 * a), 5.0 * a + 1.5)
	c.draw_arc(p, rad * (0.62 + 0.42 * u), a0 + 0.15, a1 - 0.15, 14, Color(1, 1, 0.95, 0.85 * a), 2.2 * a + 0.8)

static func _dew(c: Control, p: Vector2, r: float = 9.0) -> void:
	c.draw_circle(p, r * 1.4, Color(0.42, 0.86, 1.0, 0.3))
	c.draw_circle(p, r, Color(0.38, 0.84, 1.0))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.7, -r * 0.15), p + Vector2(0, -r * 1.4), p + Vector2(r * 0.7, -r * 0.15)]), Color(0.38, 0.84, 1.0))
	c.draw_circle(p + Vector2(-r * 0.28, -r * 0.2), r * 0.28, Color(1, 1, 1, 0.92))

# ---------------- 1. 计算害虫 / 首领主体的实时姿态与形态 ----------------
static func get_state(id: String, kind: String, t: float, demo_t: float, boss_skill_idx: int = 0) -> Dictionary:
	var st := {
		"offset": Vector2.ZERO,
		"scale": Vector2.ONE,
		"rot": 0.0,
		"alpha": 1.0,
		"tint": Color.WHITE,
		"spr": "",
		"hide_main": false,
		"flip_x": false,
		"shadow_scale": 1.0,
	}
	var dur := demo_duration(kind)
	var u := clampf(fmod(demo_t, dur) / dur, 0.0, 1.0)
	if kind == "boss":
		return _boss_state(id, posmod(boss_skill_idx, 3), t, u, st)
	return _pest_state(id, t, u, st)

static func _pest_state(id: String, t: float, u: float, st: Dictionary) -> Dictionary:
	match id:
		"snail":
			st["offset"] = Vector2(-24.0 * sin(u * PI), 0.0)
		"ant", "caterpillar_small":
			st["offset"] = Vector2(22.0 - 72.0 * clampf(u / 0.65, 0.0, 1.0), -absf(sin(u * PI * 6.0)) * 5.0)
		"beetle", "weevil", "goliath":
			var lunge := sin(clampf((u - 0.45) / 0.4, 0.0, 1.0) * PI)
			st["offset"] = Vector2(-24.0 * lunge, 0.0)
			if u > 0.22 and u < 0.34:
				st["tint"] = Color(1.35, 1.35, 1.25)
		"caterpillar", "slug", "sporesplit":
			if u < 0.44:
				st["offset"] = Vector2(12.0 - u * 40.0, 0.0)
				if u > 0.34:
					st["tint"] = Color(1.8, 1.4, 1.4)
					st["scale"] = Vector2(1.18, 0.84)
			else:
				st["hide_main"] = true
		"hopper", "stick":
			var j := clampf((u - 0.14) / 0.52, 0.0, 1.0)
			var h := 68.0 if id == "hopper" else 82.0
			st["offset"] = Vector2(26.0 - 122.0 * j, -sin(j * PI) * h)
			st["shadow_scale"] = 1.0 - sin(j * PI) * 0.42
		"clicker", "flea":
			if u < 0.44:
				var j1 := clampf((u - 0.06) / 0.36, 0.0, 1.0)
				st["offset"] = Vector2(30.0 - 66.0 * j1, -sin(j1 * PI) * 62.0)
				st["shadow_scale"] = 1.0 - sin(j1 * PI) * 0.4
			else:
				var j2 := clampf((u - 0.46) / 0.38, 0.0, 1.0)
				st["offset"] = Vector2(-36.0 - 66.0 * j2, -sin(j2 * PI) * 62.0)
				st["shadow_scale"] = 1.0 - sin(j2 * PI) * 0.4
		"moth":
			var f := clampf(u / 0.72, 0.0, 1.0)
			var fly_y := -44.0 + sin(t * 9.0) * 5.0 if f < 0.78 else lerpf(-44.0, 0.0, (f - 0.78) / 0.22)
			st["offset"] = Vector2(28.0 - 118.0 * f, fly_y)
			st["shadow_scale"] = 0.62 if f < 0.78 else 0.95
		"ladybug":
			if u >= 0.56:
				st["spr"] = "ladybug_noshield"
			if (u > 0.26 and u < 0.36) or (u > 0.54 and u < 0.64):
				st["scale"] = Vector2(1.12, 0.90)
		"tortoise":
			if u >= 0.58:
				st["spr"] = "tortoise_nodome"
			if u > 0.56 and u < 0.66:
				st["tint"] = Color(1.4, 1.1, 0.95)
		"dung":
			if u < 0.52:
				var roll_u := clampf(u / 0.48, 0.0, 1.0)
				st["offset"] = Vector2(20.0 - 64.0 * roll_u, 0.0)
			else:
				st["spr"] = "dung_noball"
				st["offset"] = Vector2(-44.0, 0.0)
		"pillbug":
			if u < 0.52:
				var ru := clampf(u / 0.50, 0.0, 1.0)
				st["spr"] = "pillbug_ball"
				st["offset"] = Vector2(30.0 - 94.0 * ru, 0.0)
				st["rot"] = -ru * TAU * 2.2
			else:
				var b := clampf((u - 0.52) / 0.18, 0.0, 1.0)
				st["offset"] = Vector2(-64.0 + sin(b * PI) * 14.0, -sin(b * PI) * 10.0)
				st["scale"] = Vector2(1.0 + sin(b * PI) * 0.16, 1.0 - sin(b * PI) * 0.14)
		"dragonfly", "eggfly", "snowmoth":
			st["offset"] = Vector2(16.0 - 38.0 * sin(u * PI), -48.0 + sin(t * 7.0) * 6.0)
			st["shadow_scale"] = 0.55
		"hornet":
			var dive := sin(clampf((u - 0.32) / 0.45, 0.0, 1.0) * PI)
			st["offset"] = Vector2(-56.0 * clampf(u / 0.32, 0.0, 1.0), -46.0 + dive * 22.0 + sin(t * 10.0) * 4.0)
			st["shadow_scale"] = 0.58
		"balloon":
			if u < 0.58:
				var fu := clampf(u / 0.58, 0.0, 1.0)
				st["offset"] = Vector2(22.0 - 78.0 * fu, -46.0 + sin(t * 5.0) * 5.0)
				st["shadow_scale"] = 0.55
			else:
				var du := clampf((u - 0.58) / 0.22, 0.0, 1.0)
				st["offset"] = Vector2(-56.0, lerpf(-46.0, 2.0, du * du))
				st["spr"] = "aphid"
				st["scale"] = Vector2(0.76, 0.76)
		"wasp", "broodfly":
			st["offset"] = Vector2(6.0 - 18.0 * sin(u * PI), -38.0 + sin(t * 8.0) * 5.0)
			st["shadow_scale"] = 0.62
		"shadowmoth":
			var cloak := (u < 0.48)
			st["offset"] = Vector2(20.0 - 76.0 * clampf(u / 0.78, 0.0, 1.0), -38.0 + sin(t * 8.0) * 5.0)
			st["alpha"] = 0.26 + 0.08 * sin(t * 9.0) if cloak else 1.0
			st["shadow_scale"] = 0.42 if cloak else 0.65
		"mantis":
			var cloak2 := (u < 0.48)
			st["offset"] = Vector2(24.0 - 82.0 * clampf(u / 0.58, 0.0, 1.0), 0.0)
			st["alpha"] = 0.24 + 0.08 * sin(t * 8.0) if cloak2 else 1.0
			if u > 0.54 and u < 0.78:
				st["scale"] = Vector2(1.14, 0.92)
		"mole", "tunnelworm":
			if u < 0.54:
				var mu := clampf(u / 0.54, 0.0, 1.0)
				st["spr"] = "mole_mound"
				st["offset"] = Vector2(24.0 - 108.0 * mu, 6.0)
				st["scale"] = Vector2(0.86, 0.86)
			else:
				var eu := clampf((u - 0.54) / 0.16, 0.0, 1.0)
				st["offset"] = Vector2(-84.0, (1.0 - eu) * 24.0 - sin(eu * PI) * 14.0)
		"cutworm":
			if u < 0.58:
				var cu := clampf(u / 0.30, 0.0, 1.0)
				st["spr"] = "mole_mound"
				st["offset"] = Vector2(24.0 - 104.0 * cu, 6.0)
				st["scale"] = Vector2(0.86 + sin(t * 14.0) * 0.05, 0.86)
			else:
				var eu2 := clampf((u - 0.58) / 0.16, 0.0, 1.0)
				st["offset"] = Vector2(-80.0, (1.0 - eu2) * 24.0 - sin(eu2 * PI) * 12.0)
		"strider":
			st["offset"] = Vector2(28.0 - 102.0 * clampf(u / 0.72, 0.0, 1.0), sin(t * 10.0) * 2.5)
		"diver":
			if u < 0.52:
				var du2 := clampf(u / 0.52, 0.0, 1.0)
				st["offset"] = Vector2(26.0 - 84.0 * du2, 12.0)
				st["alpha"] = 0.48
				st["tint"] = Color(0.55, 0.78, 1.0)
			else:
				var su := clampf((u - 0.52) / 0.16, 0.0, 1.0)
				st["offset"] = Vector2(-58.0, lerpf(12.0, 0.0, su) - sin(su * PI) * 10.0)
		"thief":
			if u < 0.44:
				var tu := clampf(u / 0.36, 0.0, 1.0)
				st["offset"] = Vector2(24.0 - 102.0 * tu, 0.0)
			else:
				var fu2 := clampf((u - 0.44) / 0.48, 0.0, 1.0)
				st["offset"] = Vector2(-78.0 + 112.0 * fu2, -absf(sin(fu2 * PI * 4.0)) * 4.0)
				st["flip_x"] = true
		"dewthief":
			if u < 0.46:
				var tu2 := clampf(u / 0.40, 0.0, 1.0)
				st["offset"] = Vector2(26.0 - 108.0 * tu2, -30.0 + sin(tu2 * PI) * 18.0)
			else:
				var fu3 := clampf((u - 0.46) / 0.44, 0.0, 1.0)
				st["offset"] = Vector2(-82.0 + 124.0 * fu3, -24.0 - fu3 * 24.0)
				st["flip_x"] = true
			st["shadow_scale"] = 0.58
		"tiger", "charger":
			var cu2 := clampf(u / 0.42, 0.0, 1.0)
			st["offset"] = Vector2(30.0 - 94.0 * cu2, 0.0)
			if u > 0.40 and u < 0.56:
				st["scale"] = Vector2(1.20, 0.84)
		"rhino":
			var ru2 := clampf(u / 0.56, 0.0, 1.0)
			st["offset"] = Vector2(24.0 - 84.0 * ru2, 0.0)
			if u > 0.54 and u < 0.72:
				st["scale"] = Vector2(1.18, 0.86)
		"armadillo":
			if u < 0.48:
				st["offset"] = Vector2(14.0 - 20.0 * (u / 0.48), 0.0)
			else:
				var au := clampf((u - 0.48) / 0.42, 0.0, 1.0)
				st["offset"] = Vector2(-6.0 - 68.0 * au, 0.0)
		"bombbeetle":
			if u < 0.58:
				var bu := clampf(u / 0.42, 0.0, 1.0)
				st["offset"] = Vector2(20.0 - 78.0 * bu, 0.0)
				if u > 0.42:
					var pulse := 0.5 + 0.5 * sin(u * 48.0)
					st["tint"] = Color(1.0 + pulse * 0.9, 0.65, 0.55)
					st["scale"] = Vector2(1.0 + (u - 0.42) * 1.4, 1.0 + (u - 0.42) * 1.4)
			else:
				st["hide_main"] = true
		"pyrobug":
			if u < 0.62:
				st["offset"] = Vector2(12.0 - 52.0 * clampf(u / 0.50, 0.0, 1.0), 0.0)
				if u > 0.52:
					st["tint"] = Color(1.6, 0.8, 0.5)
			else:
				st["hide_main"] = true
		"maggot":
			if u < 0.34:
				var du3 := clampf(u / 0.34, 0.0, 1.0)
				st["offset"] = Vector2(10.0, lerpf(-78.0, 0.0, du3 * du3))
				st["shadow_scale"] = 0.4 + 0.6 * du3
			else:
				var wu := clampf((u - 0.34) / 0.56, 0.0, 1.0)
				st["offset"] = Vector2(10.0 - 62.0 * wu, 0.0)
		"stag", "vinecutter", "termite", "leechslug":
			var lu := clampf(u / 0.42, 0.0, 1.0)
			st["offset"] = Vector2(16.0 - 66.0 * lu, 0.0)
			if u > 0.44 and u < 0.72:
				st["scale"] = Vector2(1.0 + sin((u - 0.44) / 0.28 * PI) * 0.14, 1.0 - sin((u - 0.44) / 0.28 * PI) * 0.10)
		"spider", "mudspitter", "cicada", "cricket", "drummer", "medic", "aegisbug", "shepherd":
			if u > 0.24 and u < 0.52:
				var sk := sin((u - 0.24) / 0.28 * PI)
				st["scale"] = Vector2(1.0 + sk * 0.12, 1.0 - sk * 0.08)
	return st

static func _boss_state(id: String, sk: int, t: float, u: float, st: Dictionary) -> Dictionary:
	match id:
		"king":
			if sk == 0:
				var j := clampf((u - 0.18) / 0.32, 0.0, 1.0)
				st["offset"] = Vector2(0.0, -sin(j * PI) * 34.0)
				if u > 0.48 and u < 0.62:
					st["scale"] = Vector2(1.18, 0.84)
			elif sk == 1:
				if u > 0.20 and u < 0.48:
					st["scale"] = Vector2(1.08, 0.94)
			else:
				st["tint"] = Color(1.26, 0.86, 0.80)
				var j2 := clampf(fmod(u * 2.0, 1.0), 0.0, 1.0)
				st["offset"] = Vector2(-14.0 * sin(u * PI), -sin(j2 * PI) * 20.0)
		"longhorn":
			if sk == 1:
				st["spr"] = "longhorn_noarmor"
				st["offset"] = Vector2(0.0, -34.0 + sin(t * 7.0) * 5.0)
				st["shadow_scale"] = 0.62
			elif sk == 2:
				st["spr"] = "longhorn_noarmor"
				st["tint"] = Color(1.26, 0.86, 0.80)
				if u < 0.35:
					var d := clampf(u / 0.35, 0.0, 1.0)
					st["offset"] = Vector2(0.0, lerpf(-38.0, 0.0, d * d))
				else:
					st["offset"] = Vector2(-20.0 * sin(clampf((u - 0.35) / 0.5, 0.0, 1.0) * PI), 0.0)
		"termqueen":
			if sk == 1:
				if u < 0.30:
					var b1 := clampf(u / 0.30, 0.0, 1.0)
					st["offset"] = Vector2(0.0, b1 * 32.0)
					st["alpha"] = 1.0 - b1
				elif u < 0.52:
					st["hide_main"] = true
				else:
					var b2 := clampf((u - 0.52) / 0.24, 0.0, 1.0)
					st["offset"] = Vector2(-34.0, (1.0 - b2) * 32.0)
					st["alpha"] = b2
			elif sk == 2:
				st["tint"] = Color(1.24, 0.88, 0.86)
				if u > 0.25 and u < 0.65:
					st["scale"] = Vector2(1.0 + sin(u * 26.0) * 0.08, 1.0 - sin(u * 26.0) * 0.06)
		"boss_mantis":
			if sk == 1:
				if u > 0.16 and u < 0.34:
					st["alpha"] = 0.35
					st["offset"] = Vector2(12.0, -14.0)
				elif u >= 0.34:
					var su := clampf((u - 0.34) / 0.24, 0.0, 1.0)
					st["offset"] = Vector2(-28.0 * sin(su * PI), 0.0)
			elif sk == 2:
				st["tint"] = Color(1.25, 0.90, 0.82)
				st["offset"] = Vector2(-22.0 * absf(sin(u * PI * 2.0)), -absf(sin(u * PI * 2.0)) * 8.0)
		"boss_crab":
			if sk == 2:
				st["tint"] = Color(1.24, 0.86, 0.80)
				var j3 := clampf((u - 0.18) / 0.32, 0.0, 1.0)
				st["offset"] = Vector2(-10.0 * j3, -sin(j3 * PI) * 28.0)
		"boss_moth":
			if sk == 0 or sk == 1:
				st["offset"] = Vector2(0.0, -28.0 + sin(t * 7.0) * 5.0)
				st["shadow_scale"] = 0.62
			else:
				st["tint"] = Color(1.22, 0.88, 1.18)
				st["offset"] = Vector2(0.0, -10.0 + sin(t * 9.0) * 4.0)
		"boss_beetle":
			if sk == 2:
				st["tint"] = Color(1.28, 0.86, 0.78)
				var j4 := clampf((u - 0.22) / 0.30, 0.0, 1.0)
				st["offset"] = Vector2(0.0, -sin(j4 * PI) * 32.0)
		"boss_centipede":
			if sk == 1:
				if u < 0.26:
					var b3 := clampf(u / 0.26, 0.0, 1.0)
					st["offset"] = Vector2(0.0, b3 * 30.0)
					st["alpha"] = 1.0 - b3
				elif u < 0.44:
					st["hide_main"] = true
				else:
					var b4 := clampf((u - 0.44) / 0.22, 0.0, 1.0)
					st["offset"] = Vector2(-24.0, (1.0 - b4) * 30.0)
					st["alpha"] = b4
			elif sk == 2:
				st["tint"] = Color(1.25, 0.86, 0.82)
				var j5 := clampf((u - 0.20) / 0.30, 0.0, 1.0)
				st["offset"] = Vector2(0.0, -sin(j5 * PI) * 28.0)
	return st

# ---------------- 2. 背景层（水面、狂暴光环、地面靶植物、同伴） ----------------
static func draw_bg(c: Control, id: String, kind: String, area: Rect2, size: Vector2, floor_y: float, t: float, demo_t: float, boss_skill_idx: int = 0) -> void:
	var dur := demo_duration(kind)
	var u := clampf(fmod(demo_t, dur) / dur, 0.0, 1.0)
	var cx := area.position.x + area.size.x * 0.5
	# 水面行背景
	if id in ["strider", "diver", "crystalcrab", "boss_crab"]:
		_water_lane(c, size, floor_y, t)
	if kind == "boss":
		var sk := posmod(boss_skill_idx, 3)
		if sk == 2:
			var r := 44.0 + sin(t * 10.0) * 5.0
			DU.ellipse(c, Vector2(cx, floor_y - 2.0), r, r * 0.34, Color(1.0, 0.24, 0.14, 0.34))
			c.draw_arc(Vector2(cx, floor_y - 2.0), r * 0.9, 0.0, TAU, 24, Color(1.0, 0.42, 0.20, 0.72), 2.5)
		# 首领左侧展示两株目标植物
		var p1 := Vector2(36.0, floor_y)
		var p2 := Vector2(74.0, floor_y)
		var st1 := {"t": t, "sc": 0.92}
		var st2 := {"t": t, "sc": 0.92}
		if id == "king" and ((sk == 0 and u > 0.48) or (sk == 2 and u > 0.42)):
			st1["hit"] = 0.7
			st2["hit"] = 0.7
		elif id == "longhorn" and sk == 1 and u > 0.62:
			st1["hit"] = 0.85
			st2["hit"] = 0.85
		elif id == "boss_mantis" and ((sk == 1 and u > 0.45) or (sk == 2 and u > 0.35)):
			st1["hit"] = 0.9
			st2["hit"] = 0.9
		elif id == "boss_crab" and sk == 1 and u > 0.45:
			st1["muddy"] = true
			st2["muddy"] = true
			st1["hit"] = 0.5
			st2["hit"] = 0.5
		elif id == "boss_crab" and sk == 2 and u > 0.48:
			st1["hit"] = 0.9
			st2["hit"] = 0.9
		elif id == "boss_moth" and sk == 2 and u > 0.55:
			st1["hit"] = 0.85
			st2["hit"] = 0.85
		elif id == "boss_beetle" and ((sk == 1 and u > 0.58) or (sk == 2 and u > 0.50)):
			st1["burning"] = true
			st2["burning"] = true
			st1["hit"] = 0.85
			st2["hit"] = 0.85
		elif id == "boss_centipede" and sk == 1 and u > 0.60:
			st1["muddy"] = true
			st2["muddy"] = true
			st1["hit"] = 0.75
			st2["hit"] = 0.75
		elif id == "boss_centipede" and sk == 2 and u > 0.48:
			st1["hit"] = 0.9
			st2["hit"] = 0.9
		_mini_plant(c, p1, floor_y, st1)
		_mini_plant(c, p2, floor_y, st2)
		return

	# 普通/精英害虫背景物体
	if id == "snail":
		# 黏液尾迹
		DU.ellipse(c, Vector2(cx + 16.0, floor_y + 2.0), 34.0, 5.5, Color(0.66, 0.92, 0.52, 0.42))
	elif id in ["mole", "cutworm", "tunnelworm"] and u < 0.58:
		# 地下潜行土痕
		c.draw_line(Vector2(size.x - 16.0, floor_y + 4.0), Vector2(56.0, floor_y + 4.0), Color(0.46, 0.30, 0.14, 0.55), 5.0, true)
	elif id == "rhino":
		# 地上小地刺陷阱（被碾碎）
		var tx := 112.0
		if u < 0.38:
			for i in 3:
				c.draw_colored_polygon(PackedVector2Array([Vector2(tx - 10 + i * 10, floor_y + 2), Vector2(tx - 5 + i * 10, floor_y - 10), Vector2(tx + i * 10, floor_y + 2)]), Color(0.55, 0.42, 0.28))
		else:
			c.draw_line(Vector2(tx - 12, floor_y + 2), Vector2(tx + 12, floor_y + 2), Color(0.45, 0.32, 0.18, 0.7), 3.0)

	# 辅助型害虫：左侧绘制同伴害虫
	if id in ["medic", "cricket", "drummer", "aegisbug"]:
		var ally_p := Vector2(62.0, floor_y)
		var boost_shift := -18.0 * clampf((u - 0.38) / 0.48, 0.0, 1.0) if (id in ["cricket", "drummer"] and u > 0.38) else 0.0
		_mini_pest(c, "ant" if id != "aegisbug" else "beetle", ally_p + Vector2(boost_shift, 0.0), floor_y, 58.0, t * (22.0 if boost_shift < -1.0 else 11.0))
		if id == "medic":
			# 受伤血条 → 回满
			var hp_r := 0.38 + 0.54 * clampf((u - 0.35) / 0.35, 0.0, 1.0)
			c.draw_rect(Rect2(ally_p.x - 18, floor_y + 5, 36, 5), Color(0.15, 0.08, 0.08, 0.65))
			c.draw_rect(Rect2(ally_p.x - 17, floor_y + 6, 34 * hp_r, 3), Color(0.32, 0.90, 0.42) if hp_r > 0.65 else Color(0.95, 0.35, 0.28))
		elif id == "aegisbug" and u > 0.40:
			c.draw_arc(ally_p + Vector2(0, -24), 26.0, 0.0, TAU, 24, Color(0.42, 0.90, 1.0, 0.88), 3.0)
			c.draw_circle(ally_p + Vector2(0, -24), 26.0, Color(0.42, 0.90, 1.0, 0.16))
		return

	# 贪露蜂：草坪上的露珠
	if id == "dewthief":
		if u < 0.45:
			_dew(c, Vector2(64.0, floor_y - 14.0 + sin(t * 5.0) * 3.0), 10.0)
		return

	# 蚜虫群：额外画 2 只同伴
	if id == "aphid":
		var sh := -48.0 * clampf(u / 0.68, 0.0, 1.0)
		_mini_pest(c, "aphid", Vector2(cx - 28.0 + sh, floor_y - 6.0), floor_y, 44.0, t * 18.0)
		_mini_pest(c, "aphid", Vector2(cx + 22.0 + sh, floor_y + 4.0), floor_y, 42.0, t * 18.0 + 2.0)

	# 需要两株植物的害虫（二连跳）
	if id in ["clicker", "flea"]:
		_mini_plant(c, Vector2(56.0, floor_y), floor_y, {"sc": 0.88})
		_mini_plant(c, Vector2(124.0, floor_y), floor_y, {"sc": 0.88})
		return

	# 需要护墙的害虫
	if id in ["termite", "vinecutter"]:
		var hit_w := 0.8 if (u > 0.42 and u < 0.78) else 0.0
		_mini_plant(c, Vector2(66.0, floor_y), floor_y, {"wall": true, "hit": hit_w})
		return

	# 其余大多数害虫：在左侧或中左放置一株目标植物
	var px := 104.0 if id in ["hopper", "moth", "stick", "mole", "tunnelworm"] else 56.0
	var pst := {"t": t, "sc": 0.94}
	match id:
		"spider":
			pst["webbed"] = (u > 0.46)
		"snowmoth":
			pst["frozen"] = (u > 0.44)
		"cicada":
			pst["stunned"] = (u > 0.40)
		"mudspitter":
			pst["muddy"] = (u > 0.48)
		"thief":
			pst["hidden"] = (u >= 0.44)
		"cutworm":
			pst["hit"] = 0.8 if (u > 0.28 and u < 0.56) else 0.0
			pst["hidden"] = (u >= 0.56)
		"dung":
			pst["crushed"] = (u > 0.36)
		"bombbeetle", "pyrobug":
			if u > 0.60:
				pst["hit"] = 0.95
				pst["burning"] = true
		"tiger", "charger", "rhino", "stag", "mantis", "leechslug", "hornet", "wasp", "pillbug", "diver", "weevil", "goliath":
			if u > 0.46 and u < 0.80:
				pst["hit"] = 0.75
	_mini_plant(c, Vector2(px, floor_y), floor_y, pst)

# ---------------- 3. 前景层（弹道、护盾、特效、召唤物、技能浮标） ----------------
static func draw_fg(c: Control, id: String, kind: String, area: Rect2, size: Vector2, floor_y: float, t: float, demo_t: float, boss_skill_idx: int = 0, pending: bool = false) -> void:
	var dur := demo_duration(kind)
	var u := clampf(fmod(demo_t, dur) / dur, 0.0, 1.0)
	var cx := area.position.x + area.size.x * 0.5
	if kind == "boss":
		_draw_boss_fg(c, id, posmod(boss_skill_idx, 3), cx, size, floor_y, t, u, pending)
		_boss_header(c, id, boss_skill_idx, u, pending)
		return
	_draw_pest_fg(c, id, cx, size, floor_y, t, u, pending)

static func _draw_pest_fg(c: Control, id: String, cx: float, size: Vector2, floor_y: float, t: float, u: float, pending: bool) -> void:
	var tag_y := 52.0 if pending else 26.0
	var p_left := Vector2(56.0, floor_y - 22.0)
	match id:
		"snail":
			_pill_tag(c, Vector2(cx - 10, tag_y), "缓慢稳进", Color(0.36, 0.58, 0.24), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"ant":
			for i in 3:
				c.draw_line(Vector2(cx + 22 - u * 45, floor_y - 44 + i * 12), Vector2(cx + 52 - u * 45, floor_y - 44 + i * 12), Color(1.0, 0.84, 0.32, 0.82), 2.5, true)
			_pill_tag(c, Vector2(cx - 18, tag_y), "疾行突进!", Color(0.84, 0.42, 0.16), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"caterpillar_small":
			for i in 2:
				c.draw_line(Vector2(cx + 18 - u * 40, floor_y - 36 + i * 14), Vector2(cx + 44 - u * 40, floor_y - 36 + i * 14), Color(0.75, 0.95, 0.36, 0.85), 2.5, true)
			_pill_tag(c, Vector2(cx - 18, tag_y), "高速小虫!", Color(0.45, 0.72, 0.22), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"beetle", "weevil", "goliath":
			if u < 0.30:
				_bullet(c, Vector2(lerpf(62.0, cx - 22.0, u / 0.30), floor_y - 28.0), "seed")
			elif u < 0.54:
				var bu := (u - 0.30) / 0.24
				_sparks(c, Vector2(cx - 22.0, floor_y - 28.0), bu, 6, 22.0, Color(0.95, 0.88, 0.55))
			var txt := "硬壳耐打" if id == "beetle" else ("铁甲猛啃!" if id == "weevil" else "巨甲难挡!")
			_pill_tag(c, Vector2(cx - 12, tag_y), txt, Color(0.46, 0.42, 0.56), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"caterpillar", "sporesplit":
			if u < 0.42:
				_bullet(c, Vector2(lerpf(62.0, cx - 12.0, u / 0.42), floor_y - 28.0), "seed")
			else:
				var su := clampf((u - 0.42) / 0.52, 0.0, 1.0)
				_sparks(c, Vector2(cx - 8.0, floor_y - 26.0), minf(1.0, su * 1.8), 8, 34.0, Color(0.76, 0.42, 0.92) if id == "sporesplit" else Color(0.66, 0.92, 0.36))
				_mini_pest(c, "caterpillar", Vector2(cx - 18.0 - su * 44.0, floor_y - sin(su * PI) * 16.0), floor_y, 44.0, t * 20.0)
				_mini_pest(c, "caterpillar", Vector2(cx + 18.0 - su * 22.0, floor_y - sin(su * PI) * 14.0), floor_y, 44.0, t * 20.0 + 1.5)
			_pill_tag(c, Vector2(cx - 12, tag_y), "孢子分裂×2" if id == "sporesplit" else "受击分裂×2", Color(0.56, 0.36, 0.78) if id == "sporesplit" else Color(0.42, 0.68, 0.24), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"slug":
			if u < 0.42:
				_bullet(c, Vector2(lerpf(62.0, cx - 12.0, u / 0.42), floor_y - 26.0), "seed")
			else:
				var su2 := clampf((u - 0.42) / 0.52, 0.0, 1.0)
				_sparks(c, Vector2(cx - 8.0, floor_y - 24.0), minf(1.0, su2 * 1.6), 7, 30.0, Color(0.88, 0.78, 0.44))
				_mini_pest(c, "slug", Vector2(cx - 24.0 - su2 * 30.0, floor_y), floor_y, 50.0, t * 14.0)
				_mini_pest(c, "slug", Vector2(cx + 18.0 - su2 * 14.0, floor_y), floor_y, 44.0, t * 16.0 + 1.0)
				if su2 > 0.45:
					_mini_pest(c, "slug", Vector2(cx - 56.0, floor_y + 2.0), floor_y, 32.0, t * 20.0)
			_pill_tag(c, Vector2(cx - 10, tag_y), "二段分裂!", Color(0.68, 0.52, 0.22), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"hopper", "stick":
			var pts := PackedVector2Array()
			for i in 12:
				var k := float(i) / 11.0
				pts.append(Vector2(cx + 26.0 - 122.0 * k, floor_y - 26.0 - sin(k * PI) * (68.0 if id == "hopper" else 82.0)))
			c.draw_polyline(pts, Color(1.0, 0.92, 0.42, 0.55), 2.2, true)
			_pill_tag(c, Vector2(120.0, tag_y), "撑杆飞跃!" if id == "stick" else "越障跳跃!", Color(0.32, 0.66, 0.28), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"clicker", "flea":
			_pill_tag(c, Vector2(120.0, tag_y), "二连弹跳!" if id == "clicker" else "敏捷连跳!", Color(0.76, 0.48, 0.18), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"moth":
			_pill_tag(c, Vector2(120.0, tag_y), "低飞越障落地", Color(0.52, 0.42, 0.72), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"ladybug":
			if u < 0.28:
				_bullet(c, Vector2(lerpf(62.0, cx - 34.0, u / 0.28), floor_y - 30.0), "seed")
			elif u < 0.55:
				var b1 := (u - 0.28) / 0.27
				_sparks(c, Vector2(cx - 34.0, floor_y - 30.0), b1, 6, 22.0, Color(0.75, 0.92, 1.0))
				c.draw_arc(Vector2(cx - 32.0, floor_y - 30.0), 22.0, PI * 0.65, PI * 1.35, 14, Color(0.75, 0.94, 1.0, 0.9 * (1.0 - b1)), 4.0)
				if u > 0.40:
					_bullet(c, Vector2(lerpf(62.0, cx - 34.0, (u - 0.40) / 0.15), floor_y - 30.0), "seed")
			else:
				_sparks(c, Vector2(cx - 32.0, floor_y - 30.0), clampf((u - 0.55) / 0.30, 0.0, 1.0), 10, 38.0, Color(1.0, 0.62, 0.28))
			_pill_tag(c, Vector2(cx - 16, tag_y), "正面格挡" if u < 0.55 else "护盾碎裂!", Color(0.28, 0.58, 0.84) if u < 0.55 else Color(0.88, 0.34, 0.22), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"tortoise":
			if u < 0.56:
				c.draw_arc(Vector2(cx, floor_y - 26.0), 38.0, PI * 0.95, PI * 2.05, 22, Color(0.55, 0.90, 1.0, 0.78), 3.2)
				if u < 0.26:
					_bullet(c, Vector2(lerpf(62.0, cx - 36.0, u / 0.26), floor_y - 28.0), "seed")
				elif u < 0.42:
					_sparks(c, Vector2(cx - 36.0, floor_y - 28.0), (u - 0.26) / 0.16, 5, 18.0, Color(0.65, 0.94, 1.0))
				else:
					_bullet(c, Vector2(lerpf(62.0, cx - 34.0, (u - 0.42) / 0.14), floor_y - 28.0), "fire")
			else:
				_sparks(c, Vector2(cx - 12.0, floor_y - 28.0), clampf((u - 0.56) / 0.32, 0.0, 1.0), 10, 40.0, Color(1.0, 0.54, 0.16))
			_pill_tag(c, Vector2(cx - 14, tag_y), "穹顶全挡" if u < 0.56 else "火焰双倍破穹!", Color(0.24, 0.62, 0.82) if u < 0.56 else Color(0.92, 0.36, 0.16), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"spider":
			if u > 0.18 and u < 0.46:
				var wu := (u - 0.18) / 0.28
				var wp := Vector2(cx - 20.0, floor_y - 32.0).lerp(p_left, wu) + Vector2(0, -sin(wu * PI) * 26.0)
				c.draw_circle(wp, 7.0, Color(0.96, 0.98, 1.0, 0.95))
				c.draw_line(Vector2(cx - 20.0, floor_y - 32.0), wp, Color(0.95, 0.98, 1.0, 0.55), 1.8)
			_pill_tag(c, Vector2(118.0, tag_y), "吐网束缚 3s!", Color(0.42, 0.46, 0.58), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"aphid":
			_pill_tag(c, Vector2(126.0, tag_y), "3只成群突袭", Color(0.46, 0.72, 0.24), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"pillbug":
			if u < 0.52:
				if u > 0.14 and u < 0.36:
					_bullet(c, Vector2(lerpf(62.0, cx - 20.0, (u - 0.14) / 0.22), floor_y - 22.0), "seed")
				_pill_tag(c, Vector2(130.0, tag_y), "缩球减伤 60%", Color(0.38, 0.54, 0.68), Color(1, 0.98, 0.9), 12, 1.0, pending)
			else:
				_sparks(c, Vector2(76.0, floor_y - 16.0), clampf((u - 0.52) / 0.30, 0.0, 1.0), 8, 28.0, Color(0.88, 0.72, 0.42))
				_pill_tag(c, Vector2(126.0, tag_y), "撞击展开!", Color(0.82, 0.46, 0.18), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"dragonfly":
			# 地面子弹从下方掠过无效
			var bx := lerpf(62.0, size.x - 16.0, fmod(u * 1.4, 1.0))
			_bullet(c, Vector2(bx, floor_y - 20.0), "seed")
			_pill_tag(c, Vector2(126.0, tag_y), "高空飞行·地面无效", Color(0.24, 0.58, 0.88), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"medic":
			if u > 0.26 and u < 0.82:
				var hu := (u - 0.26) / 0.56
				c.draw_arc(Vector2(cx, floor_y - 26.0), 16.0 + hu * 110.0, 0.0, TAU, 28, Color(0.34, 0.94, 0.46, 0.85 * (1.0 - hu)), 3.2)
				# 同伴头顶绿十字 +HP
				var cp := Vector2(62.0, floor_y - 46.0 - hu * 14.0)
				c.draw_rect(Rect2(cp.x - 5, cp.y - 2, 10, 4), Color(0.28, 0.92, 0.42, 1.0 - hu * 0.6))
				c.draw_rect(Rect2(cp.x - 2, cp.y - 5, 4, 10), Color(0.28, 0.92, 0.42, 1.0 - hu * 0.6))
			_pill_tag(c, Vector2(126.0, tag_y), "群体回血 +HP", Color(0.22, 0.68, 0.34), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"thief":
			if u >= 0.44:
				var fu := clampf((u - 0.44) / 0.48, 0.0, 1.0)
				var carry_p := Vector2(cx - 78.0 + 112.0 * fu, floor_y - 52.0)
				_mini_plant(c, carry_p, carry_p.y + 18.0, {"sc": 0.65})
			_pill_tag(c, Vector2(126.0, tag_y), "偷走植物逃跑!" if u >= 0.44 else "潜行抢植物", Color(0.84, 0.34, 0.22), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"leafbug":
			if u < 0.46:
				var pu := u / 0.46
				var pp := Vector2(56.0, floor_y - 32.0).lerp(Vector2(cx, floor_y - 54.0), pu) + Vector2(0, -sin(pu * PI) * 58.0)
				_bullet(c, pp, "puff")
			else:
				var du := clampf((u - 0.46) / 0.34, 0.0, 1.0)
				_sparks(c, Vector2(cx, floor_y - 54.0), du, 6, 24.0, Color(0.54, 0.92, 0.38))
				_bullet(c, Vector2(cx + du * 42.0, floor_y - 54.0 - sin(du * PI) * 24.0), "puff")
			_pill_tag(c, Vector2(126.0, tag_y), "叶伞挡抛射!", Color(0.28, 0.64, 0.26), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"mole", "tunnelworm":
			if u >= 0.54 and u < 0.80:
				_sparks(c, Vector2(cx - 84.0, floor_y), (u - 0.54) / 0.26, 8, 28.0, Color(0.58, 0.40, 0.20))
			var txt2 := "掘地绕后钻出!" if id == "mole" else "中段破土偷袭!"
			_pill_tag(c, Vector2(126.0, tag_y), "地下潜行…" if u < 0.54 else txt2, Color(0.56, 0.38, 0.18), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"cutworm":
			if u > 0.28 and u < 0.56:
				_sparks(c, Vector2(56.0, floor_y - 4.0), fmod((u - 0.28) * 4.0, 1.0), 5, 16.0, Color(0.62, 0.44, 0.22))
			elif u >= 0.58 and u < 0.82:
				_sparks(c, Vector2(cx - 80.0, floor_y), (u - 0.58) / 0.24, 8, 26.0, Color(0.58, 0.40, 0.20))
			_pill_tag(c, Vector2(126.0, tag_y), "地下啃根" if u < 0.58 else "啃倒后钻出!", Color(0.58, 0.38, 0.18), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"strider":
			for i in 3:
				c.draw_arc(Vector2(cx + 28.0 - 90.0 * clampf(u / 0.72, 0.0, 1.0) + float(i) * 14.0, floor_y + 2.0), 8.0 + float(i) * 4.0, 0.0, PI, 12, Color(0.84, 0.98, 1.0, 0.72), 2.0)
			_pill_tag(c, Vector2(126.0, tag_y), "水面疾滑!", Color(0.16, 0.58, 0.82), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"diver":
			if u < 0.52:
				_bullet(c, Vector2(lerpf(62.0, size.x - 16.0, u / 0.52), floor_y - 24.0), "seed")
				for i in 3:
					var bp := Vector2(cx - 32.0 + float(i) * 12.0, floor_y - fmod(t * 28.0 + float(i) * 9.0, 26.0))
					c.draw_arc(bp, 3.2, 0.0, TAU, 10, Color(0.88, 0.98, 1.0, 0.82), 1.5)
			elif u < 0.72:
				_sparks(c, Vector2(cx - 58.0, floor_y), (u - 0.52) / 0.20, 7, 26.0, Color(0.62, 0.92, 1.0))
			_pill_tag(c, Vector2(126.0, tag_y), "水下潜行" if u < 0.52 else "破水啃咬!", Color(0.16, 0.52, 0.80), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"balloon":
			if u > 0.36 and u < 0.58:
				var au := (u - 0.36) / 0.22
				_bullet(c, Vector2(56.0, floor_y - 24.0).lerp(Vector2(cx - 52.0, floor_y - 78.0), au), "air")
			elif u >= 0.58 and u < 0.80:
				_sparks(c, Vector2(cx - 52.0, floor_y - 78.0), (u - 0.58) / 0.22, 8, 26.0, Color(1.0, 0.98, 0.92))
			_pill_tag(c, Vector2(126.0, tag_y), "气球飘越" if u < 0.58 else "对空戳破坠落!", Color(0.56, 0.44, 0.82), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"hornet":
			if u > 0.36 and u < 0.78:
				_sparks(c, p_left + Vector2(6, -4), fmod((u - 0.36) * 3.0, 1.0), 5, 16.0, Color(1.0, 0.88, 0.28))
			_pill_tag(c, Vector2(126.0, tag_y), "空中悬停蛰刺", Color(0.84, 0.58, 0.14), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"eggfly":
			if u > 0.20 and u < 0.54:
				var eu := (u - 0.20) / 0.34
				DU.ellipse(c, Vector2(cx - 16.0, lerpf(floor_y - 70.0, floor_y - 4.0, eu * eu)), 6.0, 8.0, Color(0.96, 0.92, 0.74))
			elif u >= 0.54:
				var mu := (u - 0.54) / 0.46
				_mini_pest(c, "maggot", Vector2(cx - 16.0 - mu * 38.0, floor_y), floor_y, 38.0, t * 16.0)
			_pill_tag(c, Vector2(126.0, tag_y), "高空投卵孵化", Color(0.56, 0.64, 0.24), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"maggot":
			_pill_tag(c, Vector2(126.0, tag_y), "空降孵化爬行", Color(0.64, 0.62, 0.28), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"cricket", "drummer":
			if u > 0.24 and u < 0.84:
				var ku := (u - 0.24) / 0.60
				var rcol := Color(1.0, 0.82, 0.24) if id == "cricket" else Color(1.0, 0.46, 0.20)
				c.draw_arc(Vector2(cx, floor_y - 26.0), 18.0 + ku * 114.0, 0.0, TAU, 28, Color(rcol.r, rcol.g, rcol.b, 0.85 * (1.0 - ku)), 3.2)
				for i in 2:
					var ax := 48.0 + float(i) * 14.0 - ku * 12.0
					c.draw_polyline(PackedVector2Array([Vector2(ax + 8, floor_y - 44), Vector2(ax, floor_y - 38), Vector2(ax + 8, floor_y - 32)]), rcol, 2.6, true)
			_pill_tag(c, Vector2(126.0, tag_y), "鸣叫加速同伴!" if id == "cricket" else "战鼓加速 +40%!", Color(0.84, 0.56, 0.14) if id == "cricket" else Color(0.86, 0.34, 0.18), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"shepherd", "broodfly":
			if u > 0.32:
				var su3 := clampf((u - 0.32) / 0.56, 0.0, 1.0)
				var y_off := -34.0 * (1.0 - minf(1.0, su3 * 2.5)) if id == "broodfly" else 0.0
				_mini_pest(c, "aphid", Vector2(cx - 28.0 - su3 * 36.0, floor_y + y_off), floor_y, 38.0, t * 18.0)
				_mini_pest(c, "aphid", Vector2(cx - 6.0 - su3 * 24.0, floor_y + 4.0 + y_off), floor_y, 36.0, t * 18.0 + 1.2)
			_pill_tag(c, Vector2(126.0, tag_y), "召唤蚜虫×2" if id == "shepherd" else "空中产蚜×2", Color(0.42, 0.68, 0.24), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"tiger", "charger":
			if u < 0.44:
				for i in 3:
					c.draw_line(Vector2(cx + 20.0 - u * 60.0, floor_y - 44 + i * 12), Vector2(cx + 56.0 - u * 60.0, floor_y - 44 + i * 12), Color(1.0, 0.46, 0.20, 0.85), 3.0, true)
			else:
				_sparks(c, Vector2(72.0, floor_y - 24.0), clampf((u - 0.44) / 0.32, 0.0, 1.0), 8, 30.0, Color(1.0, 0.52, 0.20))
			_pill_tag(c, Vector2(126.0, tag_y), "极速冲刺撞击!" if id == "tiger" else "入场重击冲锋!", Color(0.88, 0.36, 0.16), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"rhino":
			if u > 0.54 and u < 0.84:
				_shockwave(c, Vector2(76.0, floor_y), (u - 0.54) / 0.30, Color(0.95, 0.52, 0.18), 52.0, 14.0)
			_pill_tag(c, Vector2(126.0, tag_y), "碾碎陷阱" if u < 0.52 else "重装冲撞!", Color(0.66, 0.36, 0.18), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"cicada":
			if u > 0.22 and u < 0.82:
				var cu := (u - 0.22) / 0.60
				for i in 3:
					c.draw_arc(Vector2(cx - 18.0, floor_y - 32.0), 16.0 + cu * 86.0 + float(i) * 14.0, PI * 0.65, PI * 1.35, 16, Color(1.0, 0.92, 0.42, 0.85 * (1.0 - cu)), 2.8)
			_pill_tag(c, Vector2(126.0, tag_y), "尖鸣眩晕 2.5s!", Color(0.82, 0.60, 0.12), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"mantis":
			if u < 0.48:
				_bullet(c, Vector2(lerpf(62.0, size.x - 16.0, u / 0.48), floor_y - 28.0), "seed")
			elif u < 0.80:
				_slash(c, Vector2(74.0, floor_y - 26.0), (u - 0.48) / 0.32, Color(0.36, 0.94, 0.48), 32.0)
			_pill_tag(c, Vector2(126.0, tag_y), "隐身免疫子弹" if u < 0.48 else "现形挥镰斩!", Color(0.24, 0.62, 0.34), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"termite", "vinecutter":
			if u > 0.42 and u < 0.82:
				_slash(c, Vector2(76.0, floor_y - 20.0), fmod((u - 0.42) * 3.0, 1.0), Color(1.0, 0.72, 0.24), 24.0)
			_pill_tag(c, Vector2(126.0, tag_y), "专啃护墙 ×4!" if id == "termite" else "剪断护墙 ×2!", Color(0.84, 0.42, 0.16), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"dung":
			if u > 0.38 and u < 0.56:
				_bullet(c, Vector2(lerpf(62.0, cx - 44.0, (u - 0.38) / 0.18), floor_y - 28.0), "fire")
			elif u >= 0.56 and u < 0.82:
				_sparks(c, Vector2(cx - 44.0, floor_y - 24.0), (u - 0.56) / 0.26, 8, 30.0, Color(0.68, 0.92, 1.0))
			_pill_tag(c, Vector2(126.0, tag_y), "雪球碾压!" if u < 0.52 else "火焰融化雪球", Color(0.28, 0.58, 0.82) if u < 0.52 else Color(0.92, 0.42, 0.16), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"snowmoth":
			for i in 5:
				var sx := cx - 80.0 + float(i) * 26.0
				var sy := floor_y - 68.0 + fmod(t * 44.0 + float(i) * 18.0, 56.0)
				c.draw_circle(Vector2(sx, sy), 2.8, Color(0.86, 0.97, 1.0, 0.88))
			_pill_tag(c, Vector2(126.0, tag_y), "掠过冰冻 3s!", Color(0.22, 0.62, 0.88), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"stag":
			if u > 0.42 and u < 0.80:
				_slash(c, Vector2(72.0, floor_y - 22.0), (u - 0.42) / 0.38, Color(1.0, 0.44, 0.22), 30.0)
			_pill_tag(c, Vector2(126.0, tag_y), "大颚咔嚓剪断!", Color(0.82, 0.30, 0.18), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"armadillo":
			if u < 0.46:
				if u < 0.30:
					_bullet(c, Vector2(lerpf(62.0, cx - 22.0, u / 0.30), floor_y - 26.0), "seed")
				else:
					_sparks(c, Vector2(cx - 22.0, floor_y - 26.0), (u - 0.30) / 0.16, 6, 22.0, Color(0.75, 0.82, 0.92))
			else:
				for i in 2:
					c.draw_line(Vector2(cx + 12.0 - (u - 0.46) * 80.0, floor_y - 40 + i * 14), Vector2(cx + 42.0 - (u - 0.46) * 80.0, floor_y - 40 + i * 14), Color(1.0, 0.78, 0.28, 0.85), 2.5, true)
			_pill_tag(c, Vector2(126.0, tag_y), "重甲减伤 50%" if u < 0.46 else "破甲加速冲锋!", Color(0.42, 0.52, 0.68) if u < 0.46 else Color(0.86, 0.44, 0.16), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"wasp":
			if u > 0.22 and u < 0.52:
				var wu2 := (u - 0.22) / 0.30
				var sp := Vector2(cx - 18.0, floor_y - 52.0).lerp(p_left, wu2)
				c.draw_line(sp, sp + Vector2(12.0, -4.0), Color(1.0, 0.88, 0.22), 3.4, true)
			elif u >= 0.52 and u < 0.78:
				_sparks(c, p_left, (u - 0.52) / 0.26, 6, 20.0, Color(1.0, 0.85, 0.22))
			_pill_tag(c, Vector2(126.0, tag_y), "低空远程毒针", Color(0.84, 0.58, 0.12), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"aegisbug":
			if u > 0.24 and u < 0.80:
				var au2 := (u - 0.24) / 0.56
				c.draw_arc(Vector2(cx, floor_y - 26.0), 18.0 + au2 * 108.0, 0.0, TAU, 28, Color(0.38, 0.88, 1.0, 0.86 * (1.0 - au2)), 3.2)
			_pill_tag(c, Vector2(126.0, tag_y), "为同伴套护盾!", Color(0.18, 0.58, 0.82), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"dewthief":
			if u >= 0.45:
				var fu4 := clampf((u - 0.45) / 0.45, 0.0, 1.0)
				_dew(c, Vector2(cx - 82.0 + 124.0 * fu4, floor_y - 42.0 - fu4 * 24.0), 7.0)
			_pill_tag(c, Vector2(126.0, tag_y), "俯冲偷露珠!" if u < 0.45 else "吸露加速逃逸!", Color(0.22, 0.62, 0.88), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"mudspitter":
			if u > 0.20 and u < 0.48:
				var mu2 := (u - 0.20) / 0.28
				var mp := Vector2(cx - 18.0, floor_y - 34.0).lerp(p_left, mu2) + Vector2(0, -sin(mu2 * PI) * 32.0)
				c.draw_circle(mp, 7.5, Color(0.46, 0.30, 0.16))
			elif u >= 0.48 and u < 0.72:
				_sparks(c, p_left, (u - 0.48) / 0.24, 6, 20.0, Color(0.52, 0.34, 0.18))
			_pill_tag(c, Vector2(126.0, tag_y), "喷吐泥团减速!", Color(0.54, 0.36, 0.18), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"frostbeetle":
			if u < 0.36:
				_bullet(c, Vector2(lerpf(62.0, cx - 26.0, u / 0.36), floor_y - 28.0), "ice")
			elif u < 0.72:
				_sparks(c, Vector2(cx - 26.0, floor_y - 28.0), (u - 0.36) / 0.36, 7, 24.0, Color(0.74, 0.96, 1.0))
			_pill_tag(c, Vector2(126.0, tag_y), "抗冰·免疫冰冻!", Color(0.22, 0.56, 0.86), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"pyrobug":
			if u < 0.34:
				_bullet(c, Vector2(lerpf(62.0, cx - 24.0, u / 0.34), floor_y - 28.0), "fire")
			elif u < 0.62:
				c.draw_arc(Vector2(cx - 18.0, floor_y - 28.0), 26.0, PI * 0.6, PI * 1.4, 14, Color(1.0, 0.55, 0.18, 0.85), 3.4)
			else:
				_shockwave(c, Vector2(82.0, floor_y - 14.0), clampf((u - 0.62) / 0.34, 0.0, 1.0), Color(1.0, 0.36, 0.12), 54.0, 26.0)
			_pill_tag(c, Vector2(126.0, tag_y), "抗火减伤 55%" if u < 0.62 else "死亡灼伤近身!", Color(0.88, 0.34, 0.16), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"bombbeetle":
			if u >= 0.58:
				var bu2 := clampf((u - 0.58) / 0.38, 0.0, 1.0)
				c.draw_circle(Vector2(88.0, floor_y - 22.0), 16.0 + bu2 * 44.0, Color(1.0, 0.42, 0.12, 0.45 * (1.0 - bu2)))
				_sparks(c, Vector2(88.0, floor_y - 22.0), bu2, 10, 52.0, Color(1.0, 0.68, 0.18))
			_pill_tag(c, Vector2(126.0, tag_y), "贴近蓄能…" if u < 0.58 else "自爆重创周围!", Color(0.90, 0.24, 0.16), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"shadowmoth":
			if u < 0.48:
				_bullet(c, Vector2(lerpf(62.0, size.x - 16.0, u / 0.48), floor_y - 54.0), "air")
			_pill_tag(c, Vector2(126.0, tag_y), "间歇隐身飞行" if u < 0.48 else "靠近显形突袭!", Color(0.46, 0.34, 0.72), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"crystalcrab", "mirrorbug":
			var sx := cx - 28.0
			if u < 0.38:
				_bullet(c, Vector2(lerpf(62.0, sx, u / 0.38), floor_y - 28.0), "seed")
			else:
				var ru := clampf((u - 0.38) / 0.36, 0.0, 1.0)
				c.draw_arc(Vector2(sx, floor_y - 28.0), 24.0, PI * 0.65, PI * 1.35, 16, Color(0.68, 0.95, 1.0, 0.92 * (1.0 - ru)), 3.8)
				_bullet(c, Vector2(sx - ru * 42.0, floor_y - 28.0 - ru * 34.0), "seed")
			_pill_tag(c, Vector2(126.0, tag_y), "晶壳折射减伤!" if id == "crystalcrab" else "晶镜正面吸伤!", Color(0.20, 0.60, 0.84), Color(1, 0.98, 0.9), 12, 1.0, pending)
		"leechslug":
			if u > 0.42 and u < 0.88:
				var lu := (u - 0.42) / 0.46
				for i in 3:
					var ph := fmod(lu * 2.0 + float(i) * 0.33, 1.0)
					var op := p_left.lerp(Vector2(cx - 42.0, floor_y - 26.0), ph) + Vector2(0, -sin(ph * PI) * 18.0)
					c.draw_circle(op, 4.0, Color(0.32, 0.95, 0.46, 0.9))
				c.draw_string(G.font_bold, Vector2(cx - 64.0, floor_y - 54.0 - lu * 12.0), "+HP", HORIZONTAL_ALIGNMENT_CENTER, 48.0, 13, Color(0.22, 0.88, 0.36, 1.0 - lu * 0.5))
			_pill_tag(c, Vector2(126.0, tag_y), "啃咬吸血回复!", Color(0.24, 0.66, 0.34), Color(1, 0.98, 0.9), 12, 1.0, pending)

# ---------------- 4. 全部 8 位首领的 24 个三阶段技能前景演出 ----------------
static func _draw_boss_fg(c: Control, id: String, sk: int, cx: float, size: Vector2, floor_y: float, t: float, u: float, pending: bool) -> void:
	var p1 := Vector2(36.0, floor_y - 20.0)
	var p2 := Vector2(74.0, floor_y - 20.0)
	var tag_y := 74.0 if pending else 46.0
	match id:
		"king":
			if sk == 0:
				if u > 0.46:
					_shockwave(c, Vector2(cx - 10.0, floor_y), clampf((u - 0.46) / 0.46, 0.0, 1.0), Color(1.0, 0.44, 0.16), 110.0, 24.0)
				_pill_tag(c, Vector2(106.0, tag_y), "震地冲击波!", Color(0.88, 0.38, 0.14), Color(1, 0.98, 0.9), 11, 1.0, pending)
			elif sk == 1:
				if u > 0.24:
					var su := clampf((u - 0.24) / 0.68, 0.0, 1.0)
					for i in 3:
						_mini_pest(c, "ant", Vector2(cx - 14.0 - su * (48.0 + float(i) * 18.0), floor_y - 4.0 + float(i) * 5.0), floor_y, 38.0, t * 20.0 + float(i))
				_pill_tag(c, Vector2(106.0, tag_y), "号令召唤蚁群×3", Color(0.78, 0.54, 0.14), Color(1, 0.98, 0.9), 11, 1.0, pending)
			else:
				if u > 0.42:
					_shockwave(c, Vector2(cx - 14.0, floor_y), clampf((u - 0.42) / 0.46, 0.0, 1.0), Color(1.0, 0.22, 0.16), 116.0, 26.0)
				_pill_tag(c, Vector2(106.0, tag_y), "狂暴加速连踏!", Color(0.86, 0.18, 0.16), Color(1, 0.98, 0.9), 11, 1.0, pending)
		"longhorn":
			if sk == 0:
				c.draw_arc(Vector2(cx - 16.0, floor_y - 34.0), 42.0, PI * 0.65, PI * 1.35, 16, Color(0.55, 0.80, 1.0, 0.78), 4.0)
				if u > 0.26:
					var su2 := clampf((u - 0.26) / 0.66, 0.0, 1.0)
					_mini_pest(c, "beetle", Vector2(cx - 24.0 - su2 * 44.0, floor_y), floor_y, 44.0, t * 14.0)
					_mini_pest(c, "ant", Vector2(cx - 8.0 - su2 * 64.0, floor_y + 4.0), floor_y, 36.0, t * 20.0)
				_pill_tag(c, Vector2(106.0, tag_y), "重甲40%减伤+召唤", Color(0.32, 0.50, 0.76), Color(1, 0.98, 0.9), 11, 1.0, pending)
			elif sk == 1:
				if u > 0.18 and u < 0.62:
					var bu := (u - 0.18) / 0.44
					var bp := Vector2(cx - 10.0, floor_y - 74.0).lerp(p2, bu) + Vector2(0, -sin(bu * PI) * 32.0)
					c.draw_circle(bp, 8.0, Color(0.28, 0.24, 0.22))
					c.draw_circle(bp + Vector2(-2, -6), 3.2, Color(1.0, 0.68, 0.16))
				elif u >= 0.62:
					_sparks(c, p2, clampf((u - 0.62) / 0.34, 0.0, 1.0), 9, 36.0, Color(1.0, 0.48, 0.14))
				_pill_tag(c, Vector2(106.0, tag_y), "破甲升空投弹!", Color(0.88, 0.42, 0.14), Color(1, 0.98, 0.9), 11, 1.0, pending)
			else:
				if u > 0.34:
					_shockwave(c, Vector2(cx - 10.0, floor_y), clampf((u - 0.34) / 0.48, 0.0, 1.0), Color(1.0, 0.26, 0.16), 112.0, 24.0)
				_pill_tag(c, Vector2(106.0, tag_y), "落地狂暴重啃!", Color(0.86, 0.18, 0.16), Color(1, 0.98, 0.9), 11, 1.0, pending)
		"termqueen":
			if sk == 0:
				if u > 0.22:
					var su3 := clampf((u - 0.22) / 0.68, 0.0, 1.0)
					for i in 3:
						_mini_pest(c, "termite", Vector2(cx - 18.0 - su3 * (44.0 + float(i) * 18.0), floor_y - 3.0 + float(i) * 4.0), floor_y, 38.0, t * 18.0 + float(i))
				_pill_tag(c, Vector2(106.0, tag_y), "召唤白蚁卫队", Color(0.76, 0.50, 0.18), Color(1, 0.98, 0.9), 11, 1.0, pending)
			elif sk == 1:
				if u < 0.32:
					_sparks(c, Vector2(cx, floor_y), u / 0.32, 7, 28.0, Color(0.62, 0.42, 0.20))
				elif u > 0.50 and u < 0.84:
					_sparks(c, Vector2(cx - 34.0, floor_y), (u - 0.50) / 0.34, 9, 36.0, Color(0.62, 0.42, 0.20))
				_pill_tag(c, Vector2(106.0, tag_y), "钻地隐没换路!", Color(0.56, 0.36, 0.18), Color(1, 0.98, 0.9), 11, 1.0, pending)
			else:
				if u > 0.20:
					var eu := clampf((u - 0.20) / 0.72, 0.0, 1.0)
					_mini_pest(c, "maggot", Vector2(cx - 24.0 - eu * 48.0, floor_y - sin(minf(1.0, eu * 2.0) * PI) * 26.0), floor_y, 36.0, t * 18.0)
					_mini_pest(c, "maggot", Vector2(cx - 8.0 - eu * 32.0, floor_y - sin(minf(1.0, maxf(0.0, eu - 0.15) * 2.0) * PI) * 24.0), floor_y, 36.0, t * 18.0 + 1.4)
				_pill_tag(c, Vector2(106.0, tag_y), "狂暴产卵孵化!", Color(0.84, 0.24, 0.38), Color(1, 0.98, 0.9), 11, 1.0, pending)
		"boss_mantis":
			if sk == 0:
				if u > 0.24:
					var su4 := clampf((u - 0.24) / 0.68, 0.0, 1.0)
					_mini_pest(c, "shadowmoth", Vector2(cx - 20.0 - su4 * 54.0, floor_y - 34.0), floor_y, 44.0, t * 16.0, 0.85, Color.WHITE, false)
					_mini_pest(c, "flea", Vector2(cx - 12.0 - su4 * 46.0, floor_y - sin(su4 * PI * 2.0) * 20.0), floor_y, 38.0, t * 18.0)
				_pill_tag(c, Vector2(106.0, tag_y), "召唤影翼蛾+跳蚤", Color(0.24, 0.64, 0.38), Color(1, 0.98, 0.9), 11, 1.0, pending)
			elif sk == 1:
				if u > 0.36:
					var su5 := clampf((u - 0.36) / 0.48, 0.0, 1.0)
					_slash(c, Vector2(lerpf(cx - 20.0, 32.0, su5), floor_y - 26.0), su5, Color(0.24, 0.96, 0.56), 44.0)
				_pill_tag(c, Vector2(106.0, tag_y), "跨行瞬移镰风斩!", Color(0.18, 0.72, 0.44), Color(1, 0.98, 0.9), 11, 1.0, pending)
			else:
				if u > 0.22:
					var su6 := fmod((u - 0.22) * 2.2, 1.0)
					_slash(c, Vector2(72.0, floor_y - 28.0), su6, Color(1.0, 0.36, 0.28), 42.0)
					_slash(c, Vector2(44.0, floor_y - 22.0), fmod(su6 + 0.4, 1.0), Color(0.32, 0.98, 0.58), 36.0)
				_pill_tag(c, Vector2(106.0, tag_y), "狂暴双镰连斩!", Color(0.86, 0.22, 0.20), Color(1, 0.98, 0.9), 11, 1.0, pending)
		"boss_crab":
			if sk == 0:
				if u > 0.24:
					var su7 := clampf((u - 0.24) / 0.68, 0.0, 1.0)
					_mini_pest(c, "crystalcrab", Vector2(cx - 22.0 - su7 * 44.0, floor_y), floor_y, 44.0, t * 14.0)
					_mini_pest(c, "strider", Vector2(cx - 6.0 - su7 * 62.0, floor_y + 4.0), floor_y, 40.0, t * 18.0)
				_pill_tag(c, Vector2(106.0, tag_y), "礁甲减伤+召水军", Color(0.18, 0.54, 0.78), Color(1, 0.98, 0.9), 11, 1.0, pending)
			elif sk == 1:
				var wu := clampf((u - 0.16) / 0.66, 0.0, 1.0)
				if u > 0.16:
					var wx := lerpf(cx - 10.0, 18.0, wu)
					c.draw_arc(Vector2(wx, floor_y - 10.0), 34.0, PI * 0.85, PI * 1.65, 18, Color(0.36, 0.88, 1.0, 0.92 * (1.0 - wu * 0.5)), 8.0)
					c.draw_arc(Vector2(wx + 12.0, floor_y - 6.0), 26.0, PI * 0.85, PI * 1.65, 14, Color(0.86, 0.98, 1.0, 0.88 * (1.0 - wu * 0.5)), 3.5)
				_pill_tag(c, Vector2(106.0, tag_y), "潮汐巨浪减速整行!", Color(0.14, 0.62, 0.88), Color(1, 0.98, 0.9), 11, 1.0, pending)
			else:
				if u > 0.46:
					_shockwave(c, Vector2(cx - 22.0, floor_y), clampf((u - 0.46) / 0.46, 0.0, 1.0), Color(0.32, 0.86, 1.0), 112.0, 26.0)
				_pill_tag(c, Vector2(106.0, tag_y), "狂暴双钳重砸!", Color(0.86, 0.28, 0.18), Color(1, 0.98, 0.9), 11, 1.0, pending)
		"boss_moth":
			if sk == 0:
				if u > 0.24:
					var su8 := clampf((u - 0.24) / 0.68, 0.0, 1.0)
					_mini_pest(c, "wasp", Vector2(cx - 24.0 - su8 * 52.0, floor_y - 36.0), floor_y, 40.0, t * 18.0, 1.0, Color.WHITE, false)
					_mini_pest(c, "broodfly", Vector2(cx - 4.0 - su8 * 38.0, floor_y - 24.0), floor_y, 42.0, t * 16.0, 1.0, Color.WHITE, false)
				_pill_tag(c, Vector2(106.0, tag_y), "空中召唤飞虫群", Color(0.46, 0.36, 0.82), Color(1, 0.98, 0.9), 11, 1.0, pending)
			elif sk == 1:
				var pu := clampf((u - 0.16) / 0.72, 0.0, 1.0)
				if u > 0.16:
					c.draw_arc(Vector2(cx, floor_y - 44.0), 20.0 + pu * 116.0, 0.0, TAU, 28, Color(1.0, 0.82, 0.32, 0.86 * (1.0 - pu)), 3.2)
					for i in 8:
						var sp := Vector2(cx - 90.0 + float(i) * 20.0, floor_y - 60.0 + fmod(t * 36.0 + float(i) * 14.0, 50.0))
						c.draw_circle(sp, 3.0, Color(1.0, 0.86, 0.44, 0.9))
				_pill_tag(c, Vector2(106.0, tag_y), "幻影鳞粉全场加速!", Color(0.82, 0.56, 0.14), Color(1, 0.98, 0.9), 11, 1.0, pending)
			else:
				if u > 0.18 and u < 0.58:
					var lu := (u - 0.18) / 0.40
					for pt in [p1, p2]:
						var bp := Vector2(cx - 10.0, floor_y - 54.0).lerp(pt, lu) + Vector2(0, -sin(lu * PI) * 28.0)
						c.draw_circle(bp, 7.5, Color(0.86, 0.56, 1.0, 0.92))
						c.draw_circle(bp, 3.5, Color(1, 1, 0.92))
				elif u >= 0.58:
					_sparks(c, p1, clampf((u - 0.58) / 0.34, 0.0, 1.0), 7, 28.0, Color(0.86, 0.48, 1.0))
					_sparks(c, p2, clampf((u - 0.58) / 0.34, 0.0, 1.0), 7, 28.0, Color(0.46, 0.92, 1.0))
				_pill_tag(c, Vector2(106.0, tag_y), "极光风暴星羽轰炸!", Color(0.64, 0.28, 0.88), Color(1, 0.98, 0.9), 11, 1.0, pending)
		"boss_beetle":
			if sk == 0:
				if u < 0.34:
					_bullet(c, Vector2(lerpf(66.0, cx - 28.0, u / 0.34), floor_y - 34.0), "fire")
				else:
					var su9 := clampf((u - 0.34) / 0.58, 0.0, 1.0)
					c.draw_arc(Vector2(cx - 24.0, floor_y - 34.0), 34.0, PI * 0.65, PI * 1.35, 16, Color(1.0, 0.52, 0.16, 0.85 * (1.0 - su9 * 0.5)), 4.0)
					_mini_pest(c, "pyrobug", Vector2(cx - 22.0 - su9 * 44.0, floor_y), floor_y, 40.0, t * 16.0)
				_pill_tag(c, Vector2(106.0, tag_y), "抗火55%+召炎虫", Color(0.86, 0.38, 0.14), Color(1, 0.98, 0.9), 11, 1.0, pending)
			elif sk == 1:
				if u > 0.16 and u < 0.58:
					var mu3 := (u - 0.16) / 0.42
					for pt2 in [p1, p2]:
						var mp := Vector2(pt2.x + 56.0, 26.0).lerp(pt2, mu3)
						c.draw_line(mp, mp + Vector2(18.0, -24.0), Color(1.0, 0.48, 0.12, 0.78), 5.0, true)
						c.draw_circle(mp, 9.0, Color(1.0, 0.34, 0.10))
						c.draw_circle(mp, 4.5, Color(1.0, 0.92, 0.52))
				elif u >= 0.58:
					_sparks(c, p1, clampf((u - 0.58) / 0.36, 0.0, 1.0), 8, 34.0, Color(1.0, 0.42, 0.12))
					_sparks(c, p2, clampf((u - 0.58) / 0.36, 0.0, 1.0), 8, 34.0, Color(1.0, 0.58, 0.14))
				_pill_tag(c, Vector2(106.0, tag_y), "双熔岩陨石轰炸!", Color(0.92, 0.28, 0.12), Color(1, 0.98, 0.9), 11, 1.0, pending)
			else:
				c.draw_arc(Vector2(cx, floor_y - 34.0), 46.0, 0.0, TAU, 28, Color(1.0, 0.58, 0.22, 0.85), 3.6)
				c.draw_circle(Vector2(cx, floor_y - 34.0), 46.0, Color(1.0, 0.44, 0.14, 0.14))
				if u > 0.50:
					_shockwave(c, Vector2(cx - 10.0, floor_y), clampf((u - 0.50) / 0.44, 0.0, 1.0), Color(1.0, 0.32, 0.12), 116.0, 26.0)
				_pill_tag(c, Vector2(106.0, tag_y), "1200熔岩盾+震地!", Color(0.86, 0.18, 0.16), Color(1, 0.98, 0.9), 11, 1.0, pending)
		"boss_centipede":
			if sk == 0:
				if u > 0.24:
					var su10 := clampf((u - 0.24) / 0.68, 0.0, 1.0)
					_mini_pest(c, "drummer", Vector2(cx - 24.0 - su10 * 44.0, floor_y), floor_y, 42.0, t * 14.0)
					_mini_pest(c, "aegisbug", Vector2(cx - 6.0 - su10 * 56.0, floor_y + 4.0), floor_y, 40.0, t * 14.0 + 1.0)
				_pill_tag(c, Vector2(106.0, tag_y), "召唤古甲虫潮", Color(0.42, 0.58, 0.24), Color(1, 0.98, 0.9), 11, 1.0, pending)
			elif sk == 1:
				if u < 0.28:
					_sparks(c, Vector2(cx, floor_y), u / 0.28, 7, 26.0, Color(0.56, 0.40, 0.20))
				elif u > 0.54:
					var vu := clampf((u - 0.54) / 0.42, 0.0, 1.0)
					for i in 5:
						var vp := Vector2(36.0 + float(i) * 26.0, floor_y - 22.0 - sin(t * 4.0 + float(i)) * 6.0)
						c.draw_circle(vp, 18.0 + vu * 10.0, Color(0.54, 0.26, 0.78, 0.34 * (1.0 - vu * 0.3)))
						c.draw_circle(vp + Vector2(4, -4), 10.0, Color(0.42, 0.88, 0.34, 0.28 * (1.0 - vu * 0.3)))
				_pill_tag(c, Vector2(106.0, tag_y), "掘地换路+毒雾腐蚀!", Color(0.52, 0.26, 0.74), Color(1, 0.98, 0.9), 11, 1.0, pending)
			else:
				c.draw_arc(Vector2(cx, floor_y - 34.0), 46.0, 0.0, TAU, 28, Color(0.76, 0.94, 0.44, 0.85), 3.6)
				if u > 0.48:
					_shockwave(c, Vector2(cx - 12.0, floor_y), clampf((u - 0.48) / 0.46, 0.0, 1.0), Color(0.95, 0.26, 0.32), 118.0, 26.0)
				_pill_tag(c, Vector2(106.0, tag_y), "古甲护盾+终极震地!", Color(0.86, 0.18, 0.24), Color(1, 0.98, 0.9), 11, 1.0, pending)
