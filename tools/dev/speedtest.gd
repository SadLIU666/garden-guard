extends Node
# v2.1.1 倍速自动检查：每关设 ×3，用真实时间衡量游戏时间推进倍率。
var main = null
var fails := 0
var total := 0
const D_ = preload("res://scripts/data.gd")

class Clock extends Node:
	var t := 0.0
	func _process(d: float) -> void:
		t += d

var clock: Clock

func _ready() -> void:
	clock = Clock.new()
	add_child(clock)
	_run()

func w(sec: float) -> void:
	var t0 := Time.get_ticks_usec()
	while float(Time.get_ticks_usec() - t0) / 1e6 < sec:
		await get_tree().process_frame

func now() -> float:
	return float(Time.get_ticks_usec()) / 1e6

func measure(sec: float) -> Array:
	var g = main.current
	var c0: float = clock.t
	var r0 := now()
	var e = null
	if g != null and g.get("enemies") != null:
		g.spawn_enemy("snail", int(g.active_rows[0]) if g.active_rows.size() > 0 else 0, 1180.0)
		var arr: Array = g.enemies
		if arr.size() > 0 and is_instance_valid(arr[arr.size() - 1]):
			e = arr[arr.size() - 1]
	var ex0: float = e.position.x if e != null else 0.0
	await w(sec)
	var real := now() - r0
	var gr := (clock.t - c0) / real
	var pr := -1.0
	if e != null and is_instance_valid(e):
		pr = absf(e.position.x - ex0) / real
		pass  # 不手动释放，避免游戏仍引用
	return [gr, pr]

func enter_play() -> void:
	var g = main.current
	if g.state == "choose":
		g.choose_done(g.cards if g.cards.size() > 0 else ["dew"])
	var guard := 0
	while g.state == "intro" and guard < 900:
		await get_tree().process_frame
		guard += 1
	await w(0.3)

func report(tag: String, m: Array, expect: float) -> bool:
	total += 1
	var gr: float = m[0]
	var ok := gr >= expect * 0.85 and gr <= expect * 1.15
	if not ok:
		fails += 1
	print("UITEST SPEED %s expect=x%.1f game_ratio=%.2f pest_px_s=%.1f scale=%.2f on=%s %s" % [tag, expect, gr, m[1], Engine.time_scale, str(G.battle_speed_on), "OK" if ok else "FAIL"])
	return ok

func start_case(kind: String) -> void:
	match kind:
		"endless":
			main.start_level(D_.LEVELS.size())
		"daily":
			main.start_daily()
		"weekly":
			main.start_weekly()
		"custom":
			main.play_custom({"name": "测试关卡"})
		"weather":
			main.start_level(D_.WEATHER_IDX)

func _run() -> void:
	await get_tree().process_frame
	var n: int = D_.LEVELS.size()
	print("UITEST SPEED levels=", n)
	G.tut_done = false
	G.game_speed = 3.0
	main.start_level(0)
	await w(4.2)
	var g = main.current
	if g.tut != null:
		report("L1 tutorial-active", await measure(1.2), 1.0)
		g.tutorial_done(true)
		await w(0.3)
		report("L1 after-tutorial", await measure(1.5), 3.0)
	else:
		report("L1 (no tutorial)", await measure(1.5), 3.0)
	G.tut_done = true
	main.show_select()
	await w(0.4)
	main.start_level(0)
	for i in n:
		if i > 0:
			main.start_level(i)
		await w(0.2)
		await enter_play()
		var lv: Dictionary = main.current.level
		var flags := []
		for k in ["conveyor", "fog", "night", "roof", "snow", "boss", "puzzle", "rain", "water"]:
			if lv.has(k) and lv[k]:
				flags.append(k)
		report("L%d %s [%s]" % [i + 1, str(lv.get("id", "")), ",".join(flags)], await measure(1.3), 3.0)
	for kind in ["endless", "daily", "weekly", "custom", "weather"]:
		main.show_fun()
		await w(0.3)
		start_case(kind)
		await w(0.2)
		await enter_play()
		report("mode:" + kind, await measure(1.3), 3.0)
		main.current.restart()
		await w(0.2)
		await enter_play()
		report("mode:" + kind + " restart", await measure(1.2), 3.0)
	main.show_select()
	await w(0.3)
	G.game_speed = 1.0
	main.start_level(12)
	await enter_play()
	main.start_level(13)
	await enter_play()
	var gg = main.current
	for s in [1.5, 2.0, 3.0]:
		gg.speed_btn.pressed.emit()
		await w(0.2)
		report("button btn='%s'" % gg.speed_btn.text, await measure(1.2), s)
	var ev := InputEventKey.new()
	ev.keycode = KEY_F
	ev.pressed = true
	Input.parse_input_event(ev)
	await w(0.3)
	report("F key (wrap) speed=x%.1f" % G.game_speed, await measure(1.2), G.game_speed)
	for s in [1.5, 2.0, 3.0]:
		main.show_title()
		await w(0.3)
		G.game_speed = s
		main.start_level(30)
		main.start_level(31)
		await enter_play()
		report("saved speed x%.1f chained" % s, await measure(1.2), s)
	G.game_speed = 3.0
	main.start_level(40)
	main.start_level(41)
	await enter_play()
	gg = main.current
	gg.toggle_pause()
	await w(0.6)
	gg.toggle_pause()
	await w(0.3)
	report("after pause/resume", await measure(1.2), 3.0)
	gg.open_settings()
	await w(0.5)
	report("settings dialog open", await measure(1.0), 3.0)
	main.show_title()
	await w(0.4)
	total += 1
	var okr: bool = is_equal_approx(Engine.time_scale, 1.0) and not G.battle_speed_on
	if not okr:
		fails += 1
	print("UITEST SPEED menu reset scale=%.2f %s" % [Engine.time_scale, "OK" if okr else "FAIL"])
	# v2.2：帧率无关性——在 30/120 FPS 下 ×3 倍速仍约 3 倍游戏时间
	for cap in [30, 120]:
		Engine.max_fps = cap
		G.fps_cap = cap
		G.game_speed = 3.0
		main.show_title()
		await w(0.3)
		main.start_level(10)
		main.start_level(11)
		await enter_play()
		report("fps%d x3 chained" % cap, await measure(1.4), 3.0)
	# v2.2：×1 正常速度下，30/60/120 FPS 的游戏时间推进都应约等于真实时间
	for cap in [30, 60, 120]:
		Engine.max_fps = cap
		G.fps_cap = cap
		G.game_speed = 1.0
		main.show_title()
		await w(0.3)
		main.start_level(10)
		await enter_play()
		report("fps%d x1 game time" % cap, await measure(2.0), 1.0)
	Engine.max_fps = 60
	G.fps_cap = 60
	print("UITEST SPEED SUMMARY total=%d fails=%d" % [total, fails])
	get_tree().quit(1 if fails > 0 else 0)
