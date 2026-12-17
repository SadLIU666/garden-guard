extends "res://scripts/fun_base.gd"
# v2.1 趣味模式「翻牌护花园」：翻开两张一样的植物卡，就把它种进花盆帮你打害虫

const LANE_Y := 262.0        # 害虫脚下的位置
const GATE_X := 70.0
const SHOOTERS := ["burr", "cone", "puff", "reed", "acorn", "thistle", "pear", "bubble", "nettle", "crystal", "pome", "prism"]
const SPECIALS := ["dew", "frost", "chili"]
const PESTS := {"snail": [70.0, 24.0], "ant": [45.0, 40.0], "beetle": [170.0, 20.0], "hopper": [90.0, 32.0], "aphid": [30.0, 46.0], "ladybug": [130.0, 26.0]}

var round_i := 0
var cards: Array = []        # {id, up, done, flip}
var picked: Array = []
var back_t := 0.0
var peek_t := 0.0
var hearts := 3
var misses := 0
var kills := 0
var pots: Array = []         # {id, lv, cd, atk}
var pests: Array = []        # {kind, x, hp, mhp, speed, hit}
var shots: Array = []        # {pos, key}
var spawn_t := 4.0
var freeze_t := 0.0
var burn_t := 0.0
var round_t := 0.0
var banner := ""
var banner_t := 0.0
var _last_ms := -1000
var _last_pos := Vector2(-999, -999)
var auto_seen := {}
var auto_t := 0.0
var rng := RandomNumberGenerator.new()

func _setup() -> void:
	mode = "memory"
	title_text = "翻牌护花园"
	music = "fun"
	rules = "上面的小路上害虫正往花园门口爬，下面是一排扣着的植物卡。\n每次翻两张：一样就把这株植物种进花盆，它会自动打害虫；不一样就翻回去，记住位置！\n特殊卡：露珠 = 偷看全部卡片并回 1 颗心；冰霜 = 冻住所有害虫；辣椒 = 烧光小路上的害虫。\n害虫走到门口会扣 1 颗心，撑过 3 轮翻牌就赢了。"

func _start() -> void:
	rng.randomize()
	spawn_t = 4.0
	hearts = 3
	misses = 0
	kills = 0
	pots = []
	pests = []
	shots = []
	round_i = 0
	_deal()

func _deal() -> void:
	var n: int = [6, 8, 10][round_i]
	var pool: Array = SHOOTERS.duplicate()
	pool.shuffle()
	var ids: Array = pool.slice(0, n - 1)
	ids.append(SPECIALS[round_i])
	cards = []
	for id in ids:
		for k in 2:
			cards.append({"id": id, "up": false, "done": false, "flip": 0.0})
	cards.shuffle()
	picked = []
	auto_seen = {}
	round_t = 0.0
	peek_t = 1.2 if round_i == 0 else 0.0
	banner = "第 %d 轮：%d 对卡片" % [round_i + 1, n]
	banner_t = 1.6
	G.play("card", 0.0)

func _grid() -> Vector2i:
	return [Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 4)][clampi(round_i, 0, 2)]

func card_rect(i: int) -> Rect2:
	var g := _grid()
	var ch := 90.0
	var cw := 80.0
	var gap := 10.0
	var w := float(g.x) * cw + float(g.x - 1) * gap
	var h := float(g.y) * ch + float(g.y - 1) * gap
	var x0 := 640.0 - w * 0.5
	var y0 := 300.0 + (412.0 - h) * 0.5
	return Rect2(x0 + float(i % g.x) * (cw + gap), y0 + float(i / g.x) * (ch + gap), cw, ch)

func _gui_input(ev: InputEvent) -> void:
	var pos := Vector2.INF
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pos = ev.position
	elif ev is InputEventScreenTouch and ev.pressed:
		pos = ev.position
	if pos == Vector2.INF or state != "play":
		return
	var now := Time.get_ticks_msec()
	if now - _last_ms < 120 and pos.distance_to(_last_pos) < 40.0:
		return
	_last_ms = now
	_last_pos = pos
	for i in cards.size():
		if card_rect(i).has_point(pos):
			_pick(i)
			return

func _pick(i: int) -> void:
	if i < 0 or i >= cards.size() or back_t > 0.0 or peek_t > 0.0:
		return
	var c: Dictionary = cards[i]
	if c["up"] or c["done"] or picked.has(i) or picked.size() >= 2:
		return
	c["up"] = true
	c["flip"] = 0.18
	picked.append(i)
	# 自动试玩模拟真人：偶尔记不住刚看过的卡
	if not auto or rng.randf() > 0.3:
		auto_seen[i] = c["id"]
	G.play("flip", 0.02, 0.95 + rng.randf() * 0.1)
	if picked.size() == 2:
		var a: Dictionary = cards[picked[0]]
		var b: Dictionary = cards[picked[1]]
		if a["id"] == b["id"]:
			a["done"] = true
			b["done"] = true
			_matched(str(a["id"]))
			picked = []
		else:
			misses += 1
			back_t = 0.75
			G.play("mismatch", 0.05)

func _matched(id: String) -> void:
	G.play("match", 0.02)
	match id:
		"dew":
			hearts = mini(3, hearts + 1)
			peek_t = 1.3
			_say("露珠：回 1 颗心，偷看全部卡片！")
			G.play("heal", 0.05)
		"frost":
			freeze_t = 4.5
			_say("冰霜：害虫全被冻住了！")
			G.play("frost_wave", 0.05)
		"chili":
			burn_t = 0.6
			for p in pests:
				p["hp"] = 0.0
			_say("辣椒：小路烧干净了！")
			G.play("boom", 0.05)
		_:
			var found := false
			for p in pots:
				if p["id"] == id:
					p["lv"] = int(p["lv"]) + 1
					found = true
					_say("%s 升级了！" % D.PLANTS[id]["name"])
			if not found:
				if pots.size() >= 5:
					pots.remove_at(0)
				pots.append({"id": id, "lv": 1, "cd": 0.3, "atk": -1.0})
				_say("种下了 %s" % D.PLANTS[id]["name"])
			G.play("plant", 0.05)
	if cards.all(func(c): return c["done"]):
		round_i += 1
		if round_i >= 3:
			cards = []
			_win()
		else:
			_deal()

func _say(s: String) -> void:
	banner = s
	banner_t = 1.3

func pot_pos(i: int) -> Vector2:
	return Vector2(120.0 + float(i) * 78.0, LANE_Y + 2.0)

func _tick(delta: float) -> void:
	round_t += delta
	banner_t = maxf(0.0, banner_t - delta)
	peek_t = maxf(0.0, peek_t - delta)
	burn_t = maxf(0.0, burn_t - delta)
	for c in cards:
		c["flip"] = maxf(0.0, float(c["flip"]) - delta)
	if back_t > 0.0:
		back_t -= delta
		if back_t <= 0.0:
			for i in picked:
				cards[i]["up"] = false
				cards[i]["flip"] = 0.18
			picked = []
	# 出怪
	spawn_t -= delta
	if spawn_t <= 0.0:
		var kinds := ["snail", "ant", "aphid"]
		if round_i >= 1:
			kinds += ["beetle", "hopper"]
		if round_i >= 2:
			kinds += ["ladybug", "beetle"]
		var k: String = kinds[rng.randi_range(0, kinds.size() - 1)]
		var st: Array = PESTS[k]
		var hp: float = float(st[0]) * (1.0 + 0.25 * float(round_i))
		pests.append({"kind": k, "x": 1250.0, "hp": hp, "mhp": hp, "speed": float(st[1]) * 1.35, "hit": 0.0})
		spawn_t = rng.randf_range(3.2, 4.8) - float(round_i) * 0.7
	# 害虫前进
	freeze_t = maxf(0.0, freeze_t - delta)
	for p in pests:
		p["hit"] = maxf(0.0, float(p["hit"]) - delta)
		if freeze_t <= 0.0:
			p["x"] = float(p["x"]) - float(p["speed"]) * delta
		if float(p["x"]) < GATE_X and float(p["hp"]) > 0.0:
			p["hp"] = 0.0
			p["gate"] = true
			hearts -= 1
			G.play("alarm", 0.1)
			_say("害虫溜进花园了！")
	for p in pests:
		if float(p["hp"]) <= 0.0 and not p.has("gate"):
			kills += 1
			G.play("die", 0.05)
	pests = pests.filter(func(p): return float(p["hp"]) > 0.0)
	if hearts <= 0:
		_finish(0, kills * 50 + round_i * 1000, "花园失守了…", "撑到了第 %d 轮。多记一记卡片位置，再来一次吧！" % (round_i + 1))
		return
	# 花盆植物：逐帧攻击动画，第 FIRE_FRAME 帧从发射口射出
	for i in pots.size():
		var pt: Dictionary = pots[i]
		if float(pt["atk"]) >= 0.0:
			var f0 := int(float(pt["atk"]) * G.ANIM_FPS)
			pt["atk"] = float(pt["atk"]) + delta
			var f1 := int(float(pt["atk"]) * G.ANIM_FPS)
			if f0 < G.FIRE_FRAME and f1 >= G.FIRE_FRAME:
				var key := str(pt["id"])
				var mz := G.spr_pt(key, "muzzle", 0, G.FIRE_FRAME, Vector2(18, -44) / 0.8) * 0.8
				shots.append({"pos": pot_pos(i) + Vector2(0, -22) + mz, "dmg": 22.0 + 10.0 * float(int(pt["lv"]) - 1), "key": "proj_cone" if key == "cone" else ("proj_puff" if key == "puff" else "proj_seed")})
				G.play("shoot_seed", 0.06)
			if f1 >= maxi(8, G.spr_atk_frames(str(pt["id"]))):
				pt["atk"] = -1.0
		else:
			pt["cd"] = float(pt["cd"]) - delta
			if pt["cd"] <= 0.0 and not pests.is_empty():
				pt["atk"] = 0.0
				pt["cd"] = maxf(0.55, 1.25 - 0.15 * float(int(pt["lv"]) - 1))
	for s in shots:
		s["pos"] = s["pos"] + Vector2(560.0 * delta, 0)
		for p in pests:
			if absf(float(p["x"]) - s["pos"].x) < 22.0:
				p["hp"] = float(p["hp"]) - float(s["dmg"])
				p["hit"] = 0.12
				s["dead"] = true
				G.play("hit_soft", 0.05)
				break
	shots = shots.filter(func(s): return not s.has("dead") and s["pos"].x < 1300.0)

func _win() -> void:
	var st := 1
	if hearts >= 2:
		st += 1
	if misses <= 14:
		st += 1
	_finish(st, 3000 + kills * 50 + hearts * 300 - misses * 10, "花园守住了！", "3 轮翻牌全部完成！\n剩余爱心 %d · 翻错 %d 次 · 打倒害虫 %d 只" % [hearts, misses, kills])

# 自动试玩：记得看过的卡（像一个记性很好的玩家）
func _auto_tick(delta: float) -> void:
	auto_t -= delta
	if auto_t > 0.0 or back_t > 0.0 or peek_t > 0.0:
		return
	auto_t = 0.85
	if picked.size() == 1:
		var a: int = picked[0]
		for j in auto_seen:
			if j != a and not cards[j]["done"] and auto_seen[j] == cards[a]["id"]:
				_pick(j)
				return
		for j in cards.size():
			if j != a and not cards[j]["done"] and not auto_seen.has(j):
				_pick(j)
				return
		for j in cards.size():
			if j != a and not cards[j]["done"]:
				_pick(j)
				return
	else:
		var byid := {}
		for j in auto_seen:
			if cards[j]["done"]:
				continue
			var id: String = auto_seen[j]
			if byid.has(id):
				_pick(byid[id])
				return
			byid[id] = j
		for j in cards.size():
			if not cards[j]["done"] and not auto_seen.has(j):
				_pick(j)
				return

func _draw() -> void:
	draw_bg_tex(1, 0.15)
	var o := G.off()
	# 小路
	draw_rect(Rect2(-o.x, 170, 1280 + o.x * 2.0, 118), Color(0.62, 0.48, 0.3, 0.9))
	draw_rect(Rect2(-o.x, 166, 1280 + o.x * 2.0, 6), Color(0.4, 0.62, 0.25))
	draw_rect(Rect2(-o.x, 286, 1280 + o.x * 2.0, 6), Color(0.4, 0.62, 0.25))
	# 花园门
	draw_rect(Rect2(20, 178, 44, 104), Color(0.55, 0.36, 0.18))
	for k in 4:
		draw_rect(Rect2(24 + k * 10, 184, 5, 92), Color(0.86, 0.7, 0.45))
	# 花盆
	for i in 5:
		var pp := pot_pos(i)
		draw_colored_polygon(PackedVector2Array([pp + Vector2(-26, -26), pp + Vector2(26, -26), pp + Vector2(19, 8), pp + Vector2(-19, 8)]), Color(0.78, 0.45, 0.28) if i < pots.size() else Color(0.6, 0.45, 0.35, 0.5))
		draw_rect(Rect2(pp + Vector2(-29, -32), Vector2(58, 9)), Color(0.66, 0.36, 0.2))
	for i in pots.size():
		var pt: Dictionary = pots[i]
		var key := str(pt["id"])
		var atk := int(float(pt["atk"]) * G.ANIM_FPS) if float(pt["atk"]) >= 0.0 else -1
		G.draw_spr(self, key, int(t * G.ANIM_FPS + i * 3), pot_pos(i) + Vector2(0, -22), 0.8, Color.WHITE, atk)
		if int(pt["lv"]) > 1:
			draw_string(G.font_bold, pot_pos(i) + Vector2(-20, 30), "Lv%d" % int(pt["lv"]), HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color(1, 0.95, 0.5))
	# 害虫
	for p in pests:
		var feet := Vector2(float(p["x"]), LANE_Y)
		G.draw_shadow(self, feet, 26, 8)
		var mod := Color(0.7, 0.85, 1.0) if freeze_t > 0.0 else (Color(1, 0.6, 0.6) if float(p["hit"]) > 0.0 else Color.WHITE)
		G.draw_spr(self, str(p["kind"]), 0 if freeze_t > 0.0 else int(t * G.ANIM_FPS), feet, 0.75, mod)
		var hw := 40.0
		draw_rect(Rect2(feet + Vector2(-hw * 0.5, -78), Vector2(hw, 5)), Color(0, 0, 0, 0.4))
		draw_rect(Rect2(feet + Vector2(-hw * 0.5, -78), Vector2(hw * float(p["hp"]) / float(p["mhp"]), 5)), Color(0.95, 0.35, 0.3))
	for s in shots:
		G.draw_spr(self, str(s["key"]), 0, s["pos"], 0.55)
	if burn_t > 0.0:
		draw_rect(Rect2(-o.x, 170, 1280 + o.x * 2.0, 118), Color(1, 0.45, 0.1, burn_t))
	if freeze_t > 0.0:
		draw_rect(Rect2(-o.x, 170, 1280 + o.x * 2.0, 118), Color(0.7, 0.9, 1.0, 0.22))
	# 卡片
	for i in cards.size():
		var c: Dictionary = cards[i]
		var r := card_rect(i)
		var f := float(c["flip"])
		var sx := absf(cos((1.0 - f / 0.18) * PI)) if f > 0.0 else 1.0
		var face: bool = c["up"] or c["done"] or peek_t > 0.0
		if f > 0.09:
			face = not face
		var rr := Rect2(r.position + Vector2(r.size.x * (1.0 - sx) * 0.5, 0), Vector2(r.size.x * sx, r.size.y))
		draw_rect(rr.grow(3), Color(0.35, 0.22, 0.1))
		if face:
			draw_rect(rr, Color(0.98, 0.94, 0.78) if not c["done"] else Color(0.78, 0.9, 0.62))
			if sx > 0.3:
				var sp := str(c["id"])
				G.draw_spr_fit(self, sp, Rect2(rr.position + Vector2(6, 6), rr.size - Vector2(12, 24)), 0.0)
				if SPECIALS.has(sp):
					draw_rect(rr, Color(1, 0.8, 0.2), false, 4.0)
		else:
			draw_rect(rr, Color(0.42, 0.66, 0.34))
			draw_rect(rr.grow(-7), Color(0.52, 0.76, 0.4), false, 3.0)
			if sx > 0.5:
				draw_circle(rr.get_center(), 14, Color(0.98, 0.86, 0.35))
				for k in 6:
					var a := float(k) * TAU / 6.0
					draw_circle(rr.get_center() + Vector2(cos(a), sin(a)) * 18.0, 9, Color(1, 1, 1, 0.9))
				draw_circle(rr.get_center(), 9, Color(0.95, 0.7, 0.2))
	# HUD
	draw_hearts(Vector2(1110, 128), hearts)
	draw_pill(Rect2(900, 108, 170, 40), "第 %d / 3 轮" % mini(round_i + 1, 3), 22)
	draw_pill(Rect2(200, 108, 220, 40), "翻错 %d 次" % misses, 20)
	if banner_t > 0.0:
		draw_pill(Rect2(440, 108, 400, 44), banner, 22, Color(0.98, 0.9, 0.55, 0.95), Color(0.4, 0.22, 0.06))
