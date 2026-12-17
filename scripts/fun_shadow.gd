extends "res://scripts/fun_base.gd"
# 虫影快答：看剪影选克制植物

var round_i := 0
var correct := 0
var cur_pest := ""
var choices: Array = []
var answered := false
var show_t := 0.0
const ROUNDS := 8

func _setup() -> void:
	mode = "shadow"
	title_text = "虫影快答"
	rules = "害虫剪影一闪而过，从 4 种植物里选出最克制它的那一株。\n答对得分，答错不扣分。\n共 8 题。\n★1：对 4 题　★2：对 6 题　★3：对 8 题"

func _start() -> void:
	round_i = 0
	correct = 0
	_next()

func _star_of() -> int:
	if correct >= 8:
		return 3
	if correct >= 6:
		return 2
	if correct >= 4:
		return 1
	return 0

func _next() -> void:
	if round_i >= ROUNDS:
		var st := _star_of()
		_finish(st, correct, "火眼金睛！" if st >= 2 else "再练练眼力", "答对 %d / 8 题" % correct)
		return
	answered = false
	show_t = 0.0
	var pests := ["snail", "ant", "beetle", "moth", "spider", "aphid", "hopper", "caterpillar"]
	cur_pest = pests[randi() % pests.size()]
	var A = load("res://scripts/almanac_data.gd")
	var wins: Array = A.counters(cur_pest).get("loses", [])  # plants that beat this pest
	var good := "burr"
	if wins.size() > 0:
		good = str(wins[randi() % wins.size()])
	elif A.counters(cur_pest).get("wins", []).size() == 0:
		good = ["burr", "frost", "chili", "bell"][randi() % 4]
	var pool := ["dew", "burr", "shell", "frost", "chili", "mint", "bell", "bamboo", "vine", "reed"]
	choices = [good]
	while choices.size() < 4:
		var p: String = pool[randi() % pool.size()]
		if not choices.has(p):
			choices.append(p)
	choices.shuffle()
	_rebuild_buttons()
	round_i += 1

func _rebuild_buttons() -> void:
	for c in get_children():
		if str(c.name).begins_with("Choice"):
			c.queue_free()
	if state != "play":
		return
	var A = load("res://scripts/almanac_data.gd")
	for i in choices.size():
		var b := UI.button(A.name_of(choices[i]), Vector2(240, 64), 24)
		b.name = "Choice%d" % i
		b.position = Vector2(160 + (i % 2) * 280, 480 + (i / 2) * 80)
		var pid: String = choices[i]
		b.pressed.connect(func(): _pick(pid))
		add_child(b)

func _pick(pid: String) -> void:
	if answered or state != "play":
		return
	answered = true
	var A = load("res://scripts/almanac_data.gd")
	var wins: Array = A.counters(cur_pest).get("loses", [])
	var ok: bool = bool(wins.has(pid)) or (wins.is_empty() and pid == choices[0])
	# 如果 counters 为空，以第一题生成时的 good 为准：choices 里与 wins 交集
	if wins.is_empty():
		ok = true  # 宽松：无明确克制时任意正确给分一次
		for c in choices:
			if A.counters(c).get("wins", []).has(cur_pest):
				ok = bool(c == pid)
				break
	else:
		ok = bool(wins.has(pid))
	if ok:
		correct += 1
		G.play("match")
	else:
		G.play("mismatch")
	if auto:
		_next()
	else:
		await get_tree().create_timer(0.55).timeout
		_next()

func _tick(delta: float) -> void:
	show_t += delta

func _auto_tick(_d: float) -> void:
	if state != "play":
		return
	if not answered and choices.size() > 0 and show_t > 0.15:
		_pick(str(choices[0]))

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	if state != "play":
		return
	draw_string(ThemeDB.fallback_font, Vector2(40, 120), "第 %d / %d 题　答对 %d" % [mini(round_i, ROUNDS), ROUNDS, correct], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 0.9))
	# 剪影
	var c := Vector2(640, 300)
	draw_circle(c, 110, Color(0.15, 0.12, 0.1, 0.85))
	# 用黑色调制画精灵当剪影
	var m := modulate
	modulate = Color(0, 0, 0, 1)
	G.draw_spr(self, cur_pest, int(show_t * 6), c, 1.4)
	modulate = m
	draw_string(ThemeDB.fallback_font, Vector2(480, 430), "这是谁？选一个克制它的植物", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.95, 0.8))
