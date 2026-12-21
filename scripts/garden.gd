extends Control
# v2.3 花园养成：种植、浇水互动、成熟收获、花园限定皮肤里程碑、稀有盆栽图鉴

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")

var main = null
var on_close: Callable
var t := 0.0
var sel := ""
var msg := ""
var msg_t := 0.0
var drops: Array = []   # 浇水水滴粒子 [[pos, vel, life]]

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	G.garden_ensure_v23()
	G.play_music("menu")
	UI.header(self, "花园养成", func():
		if on_close.is_valid():
			on_close.call())
	_build()

func _build() -> void:
	G.garden_ensure_v23()
	for c in get_children():
		if c is PanelContainer or c.name == "GardenUI":
			c.queue_free()
	var root := Control.new()
	root.name = "GardenUI"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var hv: int = int(G.garden.get("harvests", 0))
	var rp_n: int = (G.garden.get("rare_pots", []) as Array).size()
	var tip := UI.label("种花、每日浇水加速成长，成熟收获花种，累计收获解锁限定皮肤（%d/3 星辉 · %d/6 珊瑚）！" % [mini(hv, 3), mini(hv, 6)], 19, Color(1, 1, 0.9), true, 6)
	tip.position = Vector2(40, 92)
	tip.size = Vector2(1200, 34)
	root.add_child(tip)
	var seeds_l := UI.label("花种 %d" % G.seeds, 26, Color(1, 0.92, 0.4), true, 8)
	seeds_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var seeds_row := UI.coin_row(seeds_l, 30, false)
	seeds_row.position = Vector2(40, 130)
	seeds_row.size = Vector2(205, 40)
	root.add_child(seeds_row)
	var claim := UI.button("领取今日花种" if G.garden_daily_ready() else "今日已领取", Vector2(210, 46), 21)
	claim.position = Vector2(250, 126)
	claim.disabled = not G.garden_daily_ready()
	claim.pressed.connect(_claim)
	root.add_child(claim)
	var pots_btn := UI.button("稀有盆栽图鉴 (%d/%d)" % [rp_n, G.RARE_POTS.size()], Vector2(260, 46), 20)
	pots_btn.position = Vector2(480, 126)
	pots_btn.pressed.connect(_show_rare_pots)
	root.add_child(pots_btn)

	# 12 plots 3x4
	var plots: Array = G.garden["plots"]
	var td := Time.get_date_string_from_system()
	for i in plots.size():
		var r := i / 4
		var c := i % 4
		var pl: Dictionary = plots[i]
		var pid := str(pl.get("plant", ""))
		var gr := int(pl.get("growth", 0))
		var b := Button.new()
		b.position = Vector2(80 + c * 235, 194 + r * 148)
		b.size = Vector2(215, 132)
		b.add_theme_stylebox_override("normal", UI.wood("wood_card"))
		b.add_theme_stylebox_override("hover", UI.wood("wood_card_sel"))
		b.add_theme_stylebox_override("pressed", UI.wood("wood_card_sel"))
		if pid == "":
			b.text = "空花圃\n点我种植"
		else:
			var st_txt := "★可收获！" if gr >= 2 else ("已浇水 成长%d/2" % gr if str(pl.get("watered", "")) == td else "待浇水 成长%d/2" % gr)
			b.text = "\n\n%s Lv.%d\n%s" % [A.name_of(pid), int(pl.get("level", 0)), st_txt]
		b.add_theme_font_size_override("font_size", 17)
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
			ic.position = Vector2(b.position.x + 68, b.position.y + 6)
			ic.size = Vector2(78, 62)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(ic)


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
		var gr := int(pl.get("growth", 0))
		var btns: Array = []
		if gr >= 2:
			btns.append(["收获花种！", func(): _harvest(i)])
		else:
			btns.append(["浇水成长", func(): _water(i)])
		btns.append(["升级（%d种）" % cost, func(): _upgrade(i, cost)])
		btns.append(["铲掉", func(): _clear(i)])
		btns.append(["取消", Callable()])
		var p := UI.panel(A.name_of(pl["plant"]), "Lv.%d · 成长进度 %d/2（满 2 可收获花种与限定外观进度）" % [int(pl.get("level", 0)), gr], btns, null, true)
		add_child(p)
		return
	_pick_plant(i)

func _water(i: int) -> void:
	var res := G.garden_water(i)
	if res["ok"]:
		G.play("hit_water")
		G.stat_add("garden_water", 1)
		var r := i / 4
		var c := i % 4
		var origin := Vector2(188 + c * 235, 224 + r * 148)
		for k in 12:
			drops.append([origin + Vector2(randf_range(-30, 30), randf_range(-20, 0)), Vector2(randf_range(-40, 40), randf_range(-90, -20)), 0.8])
		var extra := ("，意外发现稀有盆栽「%s」！" % str(res["pot"])) if str(res["pot"]) != "" else ""
		_toast("浇水成功！成长 %d/2%s" % [int(res["growth"]), extra])
	else:
		_toast(str(res["msg"]))
	_build()

func _harvest(i: int) -> void:
	var res := G.garden_harvest(i)
	if res["ok"]:
		G.play("unlock")
		var m := "收获成功！花种 +%d" % int(res["seeds"])
		if str(res["skin"]) != "":
			m += " · 解锁限定皮肤「%s」！" % str(res["skin"])
		if str(res["pot"]) != "":
			m += " · 发现稀有盆栽「%s」！" % str(res["pot"])
		_toast(m)
	else:
		_toast(str(res["msg"]))
	_build()

func _show_rare_pots() -> void:
	var owned_pots: Array = G.garden.get("rare_pots", [])
	var lines: Array = []
	for rp in G.RARE_POTS:
		var got := owned_pots.has(rp["id"])
		lines.append("%s %s —— %s" % ["★" if got else "☆", rp["name"], rp["desc"] if got else "（浇水或收获时有几率发现）"])
	var p := UI.panel("稀有盆栽图鉴（%d / %d）" % [owned_pots.size(), G.RARE_POTS.size()], "\n".join(lines), [["知道了", Callable()]], null, true)
	add_child(p)

func _pick_plant(i: int) -> void:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, 290)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)
	var gr := GridContainer.new()
	gr.columns = 3
	gr.add_theme_constant_override("h_separation", 8)
	gr.add_theme_constant_override("v_separation", 8)
	sc.add_child(gr)
	var p := UI.panel("选择植物", "把已解锁的植物种进花圃，浇水成熟可收获花种与稀有盆栽（当前花种 %d）。" % G.seeds, [["取消", Callable(), "back"]], sc, true)
	for pid in G.owned:
		var pid_s: String = pid
		var cost := G.garden_plant_cost(pid_s)
		var afford := G.seeds >= cost
		var b := UI.button_variant("%s\n%d 花种" % [A.name_of(pid_s), cost], Vector2(174, 58), 16, "primary" if afford else "ghost")
		b.pressed.connect(func():
			if UI.alive(p):
				UI.close(p)
			_plant(i, pid_s, cost))
		gr.add_child(b)
	add_child(p)

func _plant(i: int, pid: String, cost: int) -> void:
	if G.seeds < cost:
		_toast("花种不够")
		return
	G.seeds -= cost
	G.garden["plots"][i] = {"plant": pid, "planted": Time.get_date_string_from_system(), "level": 0, "watered": "", "growth": 0}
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
	G.garden["plots"][i] = {"plant": "", "planted": "", "level": 0, "watered": "", "growth": 0}
	G.save_game()
	G.play("shovel")
	_build()

func _toast(m: String) -> void:
	msg = m
	msg_t = 2.6

func _process(delta: float) -> void:
	t += delta
	msg_t = maxf(0.0, msg_t - delta)
	for i in range(drops.size() - 1, -1, -1):
		drops[i][0] += drops[i][1] * delta
		drops[i][1].y += 280.0 * delta
		drops[i][2] -= delta
		if drops[i][2] <= 0.0:
			drops.remove_at(i)
	queue_redraw()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	for d in drops:
		draw_circle(d[0], 5.0, Color(0.45, 0.88, 1.0, clampf(d[2], 0.0, 1.0)))
	if msg_t > 0.0:
		var a := clampf(msg_t, 0.0, 1.0)
		draw_string(G.font_bold, Vector2(40, 680), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 0.85, a))
