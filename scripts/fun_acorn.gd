extends "res://scripts/fun_base.gd"
# 滚滚橡果：瞄准角度，把橡果滚出去撞飞害虫

var pests: Array = []
var balls: Array = []
var aim := -0.6
var shots := 8
var cleared := 0
var charging := false

func _setup() -> void:
	mode = "acorn"
	title_text = "滚滚橡果"
	rules = "调整角度，点一下把橡果滚下山坡。\n撞飞害虫得分，橡果会弹来弹去。\n一共 8 颗橡果。\n★1：清 6 只　★2：清 10 只　★3：清 14 只"

func _start() -> void:
	shots = 8
	cleared = 0
	balls.clear()
	pests.clear()
	for i in 12:
		pests.append({"p": Vector2(420 + (i % 4) * 160, 220 + (i / 4) * 110), "alive": true, "kind": ["snail", "ant", "beetle"][i % 3]})

func _star_of() -> int:
	if cleared >= 14:
		return 3
	if cleared >= 10:
		return 2
	if cleared >= 6:
		return 1
	return 0

func _tick(delta: float) -> void:
	aim = -0.95 + 0.7 * (0.5 + 0.5 * sin(t * 1.4))
	for b in balls:
		b["v"].y += 420.0 * delta
		b["p"] += b["v"] * delta
		if b["p"].x < 40 or b["p"].x > 1240:
			b["v"].x *= -0.85
			b["p"].x = clampf(b["p"].x, 40, 1240)
		if b["p"].y > 680:
			b["v"].y *= -0.55
			b["p"].y = 680
			b["v"].x *= 0.9
		b["life"] = float(b.get("life", 3.0)) - delta
		for p in pests:
			if not p["alive"]:
				continue
			if b["p"].distance_to(p["p"]) < 46:
				p["alive"] = false
				cleared += 1
				b["v"] += (b["p"] - p["p"]).normalized() * 80.0
				G.play("acorn_thunk")
	balls = balls.filter(func(b): return float(b.get("life", 0)) > 0.0 and b["v"].length() > 18.0)
	if shots <= 0 and balls.is_empty():
		var st := _star_of()
		_finish(st, cleared, "滚得真好！" if st >= 2 else "橡果用完了", "撞飞 %d 只害虫" % cleared)

func _gui_input(ev: InputEvent) -> void:
	if state != "play" or shots <= 0:
		return
	var press := false
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		press = true
	elif ev is InputEventScreenTouch and ev.pressed:
		press = true
	if press:
		_shoot()

func _shoot() -> void:
	shots -= 1
	var dir := Vector2(cos(aim), sin(aim))
	balls.append({"p": Vector2(120, 560), "v": dir * 620.0, "life": 4.0})
	G.play("lob")

func _auto_tick(_d: float) -> void:
	if shots > 0 and balls.size() < 2 and int(t * 2.0) % 2 == 0:
		_shoot()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	if state != "play":
		return
	draw_string(ThemeDB.fallback_font, Vector2(40, 120), "撞飞 %d　剩余橡果 %d" % [cleared, shots], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 0.9))
	# 坡
	draw_colored_polygon(PackedVector2Array([Vector2(40, 700), Vector2(200, 520), Vector2(200, 700)]), Color(0.45, 0.32, 0.18, 0.5))
	for p in pests:
		if p["alive"]:
			G.draw_spr(self, p["kind"], int(t * 8), p["p"], 0.75)
	for b in balls:
		G.draw_spr(self, "acorn", 0, b["p"], 0.7)
	# 瞄准
	var origin := Vector2(120, 560)
	var tip := origin + Vector2(cos(aim), sin(aim)) * 120.0
	draw_line(origin, tip, Color(1, 0.9, 0.4, 0.8), 4.0)
	G.draw_spr(self, "acorn", 0, origin, 0.8)
