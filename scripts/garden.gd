extends Control
# v2.2 花园养成：花种装饰小花园，已种植物每天领花种

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")

var main = null
var on_close: Callable
var t := 0.0
var sel := ""
var msg := ""
var msg_t := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	G.garden_init()
	G.play_music("menu")
	UI.header(self, "花园养成", func():
		if on_close.is_valid():
			on_close.call())
	_build()

func _build() -> void:
	for c in get_children():
		if c is PanelContainer or c.name == "GardenUI":
			c.queue_free()
	var root := Control.new()
	root.name = "GardenUI"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var tip := UI.label("用花种把植物种进花圃。每天可领取一次花种奖励（种得越多领得越多）。", 20, Color(1, 1, 0.9), true, 6)
	tip.position = Vector2(40, 96)
	tip.size = Vector2(1200, 36)
	root.add_child(tip)
	var seeds_l := UI.label("花种 %d" % G.seeds, 26, Color(1, 0.92, 0.4), true, 8)
	seeds_l.position = Vector2(40, 132)
	seeds_l.size = Vector2(240, 40)
	root.add_child(seeds_l)
	var claim := UI.button("领取今日花种" if G.garden_daily_ready() else "今日已领取", Vector2(220, 48), 22)
	claim.position = Vector2(280, 128)
	claim.disabled = not G.garden_daily_ready()
	claim.pressed.connect(_claim)
	root.add_child(claim)
	# 12 plots 3x4
	var plots: Array = G.garden["plots"]
	for i in plots.size():
		var r := i / 4
		var c := i % 4
		var b := Button.new()
		b.position = Vector2(80 + c * 220, 200 + r * 150)
		b.size = Vector2(200, 130)
		b.add_theme_stylebox_override("normal", UI.wood("wood_card"))
		b.add_theme_stylebox_override("hover", UI.wood("wood_card_sel"))
		b.add_theme_stylebox_override("pressed", UI.wood("wood_card_sel"))
		var pid := str(plots[i].get("plant", ""))
		b.text = ("空花圃\n点我种植" if pid == "" else A.name_of(pid) + "\nLv.%d" % int(plots[i].get("level", 0)))
		b.add_theme_font_size_override("font_size", 22)
		# v2.2：默认按钮字色偏浅，在羊皮纸底上看不清，改为深棕色
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(st, Color(0.36, 0.22, 0.08))
		var ii := i
		b.pressed.connect(func(): _tap_plot(ii))
		root.add_child(b)
		if pid != "":
			var ic := TextureRect.new()
			ic.texture = G.spr_tex(pid, 0)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.position = Vector2(b.position.x + 60, b.position.y + 8)
			ic.size = Vector2(80, 70)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(ic)
	var back := UI.button("返回标题", Vector2(180, 50), 24)
	back.position = Vector2(1040, 640)
	back.pressed.connect(func():
		if on_close.is_valid():
			on_close.call())
	root.add_child(back)

func _claim() -> void:
	var n := G.garden_claim()
	if n > 0:
		_toast("领到 %d 颗花种！" % n)
		G.play("unlock")
	else:
		_toast("今天已经领过了，明天再来")
	_build()

func _tap_plot(i: int) -> void:
	var plots: Array = G.garden["plots"]
	var pl: Dictionary = plots[i]
	if str(pl.get("plant", "")) != "":
		var cost := 4 + int(pl.get("level", 0)) * 3
		var p := UI.panel(A.name_of(pl["plant"]), "升级花费 %d 花种，每日多领 1 颗。" % cost, [
			["升级", func(): _upgrade(i, cost)],
			["铲掉（不退花种）", func(): _clear(i)],
			["取消", Callable()]
		], null, true)
		add_child(p)
		return
	_pick_plant(i)

func _pick_plant(i: int) -> void:
	var opts: Array = []
	for pid in G.owned:
		var cost := G.garden_plant_cost(pid)
		opts.append([A.name_of(pid) + "（%d 花种）" % cost, func(): _plant(i, pid, cost)])
	opts.append(["取消", Callable()])
	var p := UI.panel("选择植物", "把已解锁的植物种进花圃，每天领花种。", opts.slice(0, mini(8, opts.size())), null, true)
	add_child(p)

func _plant(i: int, pid: String, cost: int) -> void:
	if G.seeds < cost:
		_toast("花种不够")
		return
	G.seeds -= cost
	G.garden["plots"][i] = {"plant": pid, "planted": Time.get_date_string_from_system(), "level": 0}
	G.save_game()
	G.play("plant")
	_toast("种下了 %s" % A.name_of(pid))
	_build()

func _upgrade(i: int, cost: int) -> void:
	if G.seeds < cost:
		_toast("花种不够")
		return
	G.seeds -= cost
	G.garden["plots"][i]["level"] = int(G.garden["plots"][i].get("level", 0)) + 1
	G.save_game()
	G.play("unlock")
	_toast("升级成功")
	_build()

func _clear(i: int) -> void:
	G.garden["plots"][i] = {"plant": "", "planted": "", "level": 0}
	G.save_game()
	G.play("shovel")
	_build()

func _toast(m: String) -> void:
	msg = m
	msg_t = 2.0

func _process(delta: float) -> void:
	t += delta
	msg_t = maxf(0.0, msg_t - delta)
	queue_redraw()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	if msg_t > 0.0:
		var a := clampf(msg_t, 0.0, 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(40, 680), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 1, 0.85, a))
