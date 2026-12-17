extends "res://scripts/fun_base.gd"
# v2.1 趣味模式「小蜜蜂授粉」：操控小蜜蜂飞到发光的花上授粉，躲开蜘蛛、胡蜂和蛛网

const FLOWERS := ["marigold", "hyacinth", "bell", "dew", "glow", "thistle", "mint", "lantern", "pome"]
const SPOTS := [Vector2(170, 300), Vector2(420, 230), Vector2(700, 270), Vector2(1000, 230), Vector2(1140, 420), Vector2(880, 520), Vector2(560, 470), Vector2(260, 560), Vector2(1080, 650), Vector2(420, 660)]
const DURATION := 60.0
const SPEED := 420.0
const GOALS := [10, 18, 26]

var bee := Vector2(640, 420)
var vel := Vector2.ZERO
var aim := Vector2(640, 420)
var face := 1.0
var hearts := 3
var inv_t := 0.0
var target := 0
var gold := -1
var gold_t := 0.0
var gold_next := 12.0
var spiders: Array = []   # {x, y0, amp, ph}
var hornets: Array = []   # {y, x, dir}
var webs: Array = []      # Vector2
var flower_of: Array = []
var pops: Array = []
var time_left := DURATION
var pollinated := 0
var rng := RandomNumberGenerator.new()
var keys_used := false

func _setup() -> void:
	mode = "bee"
	title_text = "小蜜蜂授粉"
	music = "fun"
	rules = "小蜜蜂会跟着你的鼠标 / 手指飞（也可以用 WASD 或方向键）。\n飞到发光的那朵花上就完成一次授粉，金色的花算 3 次！\n小心吊在丝上的蜘蛛和巡逻的大胡蜂，碰到会掉 1 颗心；蛛网会让你飞得很慢。\n60 秒内授粉 10 / 18 / 26 次分别拿 1 / 2 / 3 颗星。"

func _start() -> void:
	rng.randomize()
	bee = Vector2(640, 420)
	aim = bee
	hearts = 3
	pollinated = 0
	score = 0
	time_left = DURATION
	flower_of = []
	for i in SPOTS.size():
		flower_of.append(FLOWERS[i % FLOWERS.size()])
	spiders = [{"x": 560.0, "y0": 330.0, "amp": 150.0, "ph": 0.0}, {"x": 860.0, "y0": 380.0, "amp": 170.0, "ph": 2.0}, {"x": 300.0, "y0": 420.0, "amp": 120.0, "ph": 4.0}]
	hornets = []
	webs = [Vector2(780, 380), Vector2(330, 420)]
	target = 2
	_new_target()

func _new_target() -> void:
	var cands := []
	for i in SPOTS.size():
		if i != target and i != gold and (SPOTS[i] as Vector2).distance_to(bee) > 280.0:
			cands.append(i)
	if cands.is_empty():
		cands = range(SPOTS.size())
	target = cands[rng.randi_range(0, cands.size() - 1)]

func _gui_input(ev: InputEvent) -> void:
	if state != "play":
		return
	if ev is InputEventMouseMotion or (ev is InputEventMouseButton and ev.pressed):
		aim = ev.position
		keys_used = false
	elif ev is InputEventScreenDrag or (ev is InputEventScreenTouch and ev.pressed):
		aim = ev.position
		keys_used = false

func _tick(delta: float) -> void:
	time_left -= delta
	inv_t = maxf(0.0, inv_t - delta)
	# 键盘
	var kv := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if Input.is_physical_key_pressed(KEY_A):
		kv.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		kv.x += 1.0
	if Input.is_physical_key_pressed(KEY_W):
		kv.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		kv.y += 1.0
	var want := Vector2.ZERO
	if kv.length() > 0.1:
		keys_used = true
		want = kv.normalized() * SPEED
		aim = bee
	elif not keys_used:
		var d := aim - bee
		want = d.limit_length(SPEED) if d.length() > 8.0 else Vector2.ZERO
		if d.length() < 120.0:
			want = d * 3.5
	var slow := 1.0
	for w in webs:
		if bee.distance_to(w) < 62.0:
			slow = 0.42
	vel = vel.lerp(want * slow, minf(1.0, delta * 10.0))
	bee += vel * delta
	bee.x = clampf(bee.x, 30, 1250)
	bee.y = clampf(bee.y, 112, 700)
	if absf(vel.x) > 20.0:
		face = signf(vel.x)
	# 危险
	if time_left < DURATION - 15.0 and hornets.size() < 1:
		hornets.append({"y": 300.0, "x": -60.0, "dir": 1.0})
	if time_left < DURATION - 35.0 and hornets.size() < 2:
		hornets.append({"y": 560.0, "x": 1340.0, "dir": -1.0})
	for h in hornets:
		h["x"] = float(h["x"]) + float(h["dir"]) * 170.0 * delta
		if float(h["x"]) > 1360.0 or float(h["x"]) < -80.0:
			h["dir"] = -float(h["dir"])
			h["y"] = rng.randf_range(200, 640)
	if inv_t <= 0.0:
		for sp in spiders:
			if bee.distance_to(spider_pos(sp)) < 40.0:
				_hurt()
				break
		for h in hornets:
			if bee.distance_to(Vector2(float(h["x"]), float(h["y"]))) < 40.0:
				_hurt()
				break
	# 授粉
	if bee.distance_to(SPOTS[target] + Vector2(0, -40)) < 48.0:
		pollinated += 1
		score += 100
		pops.append({"p": SPOTS[target] + Vector2(0, -90), "text": "+1", "t": 0.8})
		G.play("pollinate", 0.02)
		_new_target()
	gold_next -= delta
	if gold < 0 and gold_next <= 0.0:
		var c := []
		for i in SPOTS.size():
			if i != target:
				c.append(i)
		gold = c[rng.randi_range(0, c.size() - 1)]
		gold_t = 6.0
		G.play("golden", 0.1)
	if gold >= 0:
		gold_t -= delta
		if bee.distance_to(SPOTS[gold] + Vector2(0, -40)) < 48.0:
			pollinated += 3
			score += 350
			pops.append({"p": SPOTS[gold] + Vector2(0, -90), "text": "金色 +3", "t": 1.0})
			G.play("pollinate", 0.02, 1.3)
			gold = -1
			gold_next = rng.randf_range(9.0, 13.0)
		elif gold_t <= 0.0:
			gold = -1
			gold_next = rng.randf_range(9.0, 13.0)
	for p in pops:
		p["t"] = float(p["t"]) - delta
	pops = pops.filter(func(p): return float(p["t"]) > 0.0)
	if time_left <= 0.0 or hearts <= 0:
		var st := 0
		for g in GOALS:
			if pollinated >= g:
				st += 1
		score += hearts * 150
		var head := "授粉完成！" if hearts > 0 else "小蜜蜂累坏了…"
		_finish(st, score, head, "授粉 %d 次 · 剩余爱心 %d · 得分 %d" % [pollinated, hearts, score])

func _hurt() -> void:
	hearts -= 1
	inv_t = 1.5
	vel = -vel.normalized() * 300.0
	G.play("bee_hurt", 0.1)

func spider_pos(sp: Dictionary) -> Vector2:
	return Vector2(float(sp["x"]), float(sp["y0"]) + sin(t * 0.9 + float(sp["ph"])) * float(sp["amp"]))

func _auto_tick(_delta: float) -> void:
	var goal: Vector2 = SPOTS[gold] if gold >= 0 and (SPOTS[gold] as Vector2).distance_to(bee) < 500.0 else SPOTS[target]
	goal += Vector2(0, -40)
	var dir := (goal - bee).normalized()
	var push := Vector2.ZERO
	var hz := []
	for sp in spiders:
		hz.append(spider_pos(sp))
	for h in hornets:
		hz.append(Vector2(float(h["x"]), float(h["y"])))
	for w in webs:
		hz.append(w)
	for p in hz:
		var d: Vector2 = bee - p
		if d.length() < 130.0:
			push += d.normalized() * (130.0 - d.length()) / 40.0
	aim = bee + (dir + push).normalized() * minf(140.0, bee.distance_to(goal))

func _draw() -> void:
	draw_bg_tex(1, 0.25)
	# 花
	for i in SPOTS.size():
		var p: Vector2 = SPOTS[i]
		var glow := i == target or i == gold
		if glow:
			var col := Color(1, 0.85, 0.2, 0.5) if i == gold else Color(1, 1, 0.8, 0.45)
			var pulse := 52.0 + 8.0 * float(int(t * 6.0) % 2)
			draw_circle(p + Vector2(0, -40), pulse, col)
		G.draw_shadow(self, p, 34, 9)
		# 介绍/结算画面在 _start 之前绘制，此时 flower_of 还是空的
		var fk: String = flower_of[i] if i < flower_of.size() else FLOWERS[i % FLOWERS.size()]
		G.draw_spr(self, fk, int(t * G.ANIM_FPS + i * 3), p, 0.8, Color(1, 0.9, 0.45) if i == gold else Color.WHITE)
		if i == gold:
			draw_pill(Rect2(p + Vector2(-34, 8), Vector2(68, 26)), "%d 秒" % int(ceil(gold_t)), 16, Color(0.6, 0.4, 0.05, 0.85))
	# 蛛网
	for w in webs:
		for k in 8:
			var a := float(k) * TAU / 8.0
			draw_line(w, w + Vector2(cos(a), sin(a)) * 62.0, Color(1, 1, 1, 0.55), 1.5)
		for rr in [20.0, 38.0, 56.0]:
			draw_arc(w, rr, 0, TAU, 16, Color(1, 1, 1, 0.45), 1.5)
	# 蜘蛛（吊丝）
	for sp in spiders:
		var sp_p := spider_pos(sp)
		draw_line(Vector2(sp_p.x, 96), sp_p + Vector2(0, -30), Color(1, 1, 1, 0.7), 1.5)
		G.draw_spr(self, "spider", int(t * G.ANIM_FPS), sp_p + Vector2(0, 22), 0.7)
	# 胡蜂
	for h in hornets:
		var hp := Vector2(float(h["x"]), float(h["y"]))
		draw_set_transform(hp, 0.0, Vector2(-float(h["dir"]), 1.0))
		G.draw_spr(self, "hornet", int(t * G.ANIM_FPS), Vector2(0, 24), 0.7)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 目标箭头
	if state == "play":
		var tp: Vector2 = SPOTS[target] + Vector2(0, -40)
		var dv := tp - bee
		if dv.length() > 140.0:
			var a := bee + dv.normalized() * 70.0
			var n := dv.normalized()
			draw_colored_polygon(PackedVector2Array([a + n * 16.0, a + n.orthogonal() * 10.0, a - n.orthogonal() * 10.0]), Color(1, 0.95, 0.4, 0.9))
	# 小蜜蜂：两种翅膀姿势逐帧切换
	var blink := inv_t > 0.0 and int(t * 12.0) % 2 == 0
	if not blink:
		G.draw_shadow(self, bee + Vector2(0, 46), 22, 6, 0.2)
		draw_set_transform(bee, 0.0, Vector2(face, 1.0))
		var up := int(t * 24.0) % 2 == 0
		var wc := Color(0.9, 0.97, 1.0, 0.85)
		if up:
			_wing(Vector2(-6, -24), Vector2(16, 24), -0.5, wc)
			_wing(Vector2(8, -22), Vector2(14, 22), 0.4, wc)
		else:
			_wing(Vector2(-10, -10), Vector2(22, 12), -0.2, wc)
			_wing(Vector2(10, -8), Vector2(20, 11), 0.2, wc)
		G.draw_spr(self, "proj_bee", 0, Vector2(0, 14), 1.1)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for p in pops:
		draw_string(G.font_bold, p["p"] + Vector2(-60, -(1.0 - float(p["t"])) * 40.0), str(p["text"]), HORIZONTAL_ALIGNMENT_CENTER, 120, 28, Color(1, 0.9, 0.3, clampf(float(p["t"]) * 2.0, 0, 1)))
	# HUD
	draw_hearts(Vector2(1110, 128), hearts)
	draw_pill(Rect2(40, 104, 240, 42), "授粉 %d 次" % pollinated, 24)
	var nxt := 0
	for g in GOALS:
		if pollinated < g:
			nxt = g
			break
	draw_pill(Rect2(40, 152, 240, 32), ("下一颗星：%d 次" % nxt) if nxt > 0 else "三星达成！", 17)
	draw_pill(Rect2(880, 104, 180, 42), "%d 秒" % int(ceil(maxf(0.0, time_left))), 24, Color(0.6, 0.15, 0.1, 0.85) if time_left < 10.0 else Color(0.25, 0.14, 0.06, 0.8))

func _wing(c: Vector2, rad: Vector2, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 14:
		var a := float(k) * TAU / 14.0
		pts.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y).rotated(rot))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.5, 0.6, 0.7, 0.8), 1.5)
