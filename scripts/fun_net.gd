extends "res://scripts/fun_base.gd"
# 捕虫网大扫除：滑动捕捉飞虫，躲开刺球

var pests: Array = []
var score_n := 0
var lives := 3
var spawn_t := 0.8
var net_pos := Vector2(640, 400)
var dragging := false
var time_left := 45.0

func _setup() -> void:
	mode = "net"
	title_text = "捕虫网大扫除"
	rules = "手指或鼠标拖动捕虫网，兜住飞来的小虫。\n金色小虫加分更多，碰到带刺的球会掉血。\n45 秒内尽量多抓！\n★1：抓 12 只　★2：抓 22 只　★3：抓 32 只且不掉光生命"

func _start() -> void:
	score_n = 0
	lives = 3
	time_left = 45.0
	pests.clear()
	spawn_t = 0.5

func _star_of() -> int:
	if score_n >= 32 and lives > 0:
		return 3
	if score_n >= 22:
		return 2
	if score_n >= 12:
		return 1
	return 0

func _tick(delta: float) -> void:
	time_left -= delta
	spawn_t -= delta
	if spawn_t <= 0.0:
		spawn_t = maxf(0.35, 0.9 - t * 0.01)
		_spawn()
	for p in pests:
		p["p"] = p["p"] + p["v"] * delta
		p["bob"] = float(p.get("bob", 0.0)) + delta
	pests = pests.filter(func(p): return p["p"].y < 760 and p["p"].x > -40 and p["p"].x < 1320)
	if time_left <= 0.0 or lives <= 0:
		var st := _star_of()
		var hd := "打扫干净！" if st >= 2 else "时间到"
		_finish(st, score_n, hd, "捕到 %d 只，剩余生命 %d" % [score_n, lives])

func _spawn() -> void:
	var kind := "gold" if randf() < 0.12 else ("thorn" if randf() < 0.22 else "bug")
	var x := randf_range(80, 1200)
	var v := Vector2(randf_range(-40, 40), randf_range(70, 140) + t * 1.5)
	pests.append({"kind": kind, "p": Vector2(x, -30), "v": v, "bob": randf() * 6.0, "r": 28.0 if kind != "gold" else 32.0})

func _gui_input(ev: InputEvent) -> void:
	if state != "play":
		return
	if ev is InputEventMouseButton:
		dragging = ev.pressed
		if ev.pressed:
			net_pos = ev.position
			_try_catch()
	elif ev is InputEventMouseMotion and (dragging or ev.button_mask != 0):
		net_pos = ev.position
		_try_catch()
	elif ev is InputEventScreenTouch:
		dragging = ev.pressed
		net_pos = ev.position
		if ev.pressed:
			_try_catch()
	elif ev is InputEventScreenDrag:
		net_pos = ev.position
		_try_catch()

func _try_catch() -> void:
	var keep: Array = []
	for p in pests:
		if p["p"].distance_to(net_pos) < p["r"] + 36.0:
			if p["kind"] == "thorn":
				lives -= 1
				G.play("deny")
			else:
				score_n += 3 if p["kind"] == "gold" else 1
				G.play("match" if p["kind"] == "gold" else "pop")
		else:
			keep.append(p)
	pests = keep

func _auto_tick(_d: float) -> void:
	# 自动试玩：追最近的非刺球
	var best = null
	var bd: float = 1e9
	for p in pests:
		if p["kind"] == "thorn":
			continue
		var d: float = p["p"].distance_to(net_pos)
		if d < bd:
			bd = d
			best = p
	if best != null:
		net_pos = net_pos.lerp(best["p"], 0.35)
		_try_catch()
	elif pests.size() > 0:
		net_pos = net_pos.lerp(pests[0]["p"] + Vector2(0, 80), 0.2)

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	if state != "play":
		return
	draw_string(ThemeDB.fallback_font, Vector2(40, 120), "分数 %d　生命 %d　剩余 %.0f 秒" % [score_n, lives, time_left], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 0.9))
	for p in pests:
		var c: Vector2 = p["p"] + Vector2(0, sin(float(p["bob"]) * 4.0) * 6.0)
		match p["kind"]:
			"gold":
				draw_circle(c, 22, Color(1.0, 0.85, 0.2))
				G.draw_spr(self, "aphid", int(t * 8), c, 0.7)
			"thorn":
				draw_circle(c, 20, Color(0.7, 0.25, 0.2))
				G.draw_spr(self, "burr", int(t * 6), c, 0.55)
			_:
				G.draw_spr(self, "moth", int(t * 10), c, 0.65)
	# 网
	draw_arc(net_pos, 42, 0, TAU, 32, Color(0.95, 0.95, 0.85, 0.85), 3.0)
	draw_arc(net_pos, 28, 0, TAU, 24, Color(0.7, 0.9, 1.0, 0.35), 2.0)
	draw_line(net_pos + Vector2(30, 10), net_pos + Vector2(70, 50), Color(0.45, 0.3, 0.12), 5.0)
