extends Control
# 设置：音乐/音效音量、全屏、窗口大小、垂直同步、震屏、伤害数字、新角色提示、重置进度、反馈

const UI = preload("res://scripts/ui.gd")
const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

var on_close: Callable
var in_game := false
var confirm: Control = null
var diff_lbl: Label = null

static func panel_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.9, 0.72)
	sb.border_color = Color(0.5, 0.33, 0.15)
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(24)
	sb.content_margin_left = 36
	sb.content_margin_right = 36
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	return sb

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = G.BASE
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.position = Vector2.ZERO
	cc.size = G.BASE
	add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.wood("wood_panel", 24.0))
	cc.add_child(pc)
	UI.leaf_deco(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pc.add_child(vb)
	vb.add_child(UI.label("设置", 36, Color(0.45, 0.25, 0.08), true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 1)
	vb.add_child(grid)
	_choice(grid, "难度", ["简单", "普通", "困难"], G.difficulty, func(i):
		G.difficulty = i
		if diff_lbl != null:
			diff_lbl.text = "难度：" + str(G.D.DIFFS[i]["desc"]) + "　·　花园守卫战 %s" % G.VERSION)
	_slider(grid, "音乐音量", G.music_vol, func(v):
		G.music_vol = v
		G.apply_volume())
	_slider(grid, "音效音量", G.volume, func(v):
		G.volume = v
		G.sfx_on = v > 0.001
		G.apply_volume()
		G.play("click"))
	var desktop := not OS.has_feature("web") and not OS.has_feature("mobile")
	if desktop:
		_toggle(grid, "全屏", G.fullscreen, func(on):
			G.fullscreen = on
			G.apply_display())
		_choice(grid, "窗口大小", ["1280×720", "1600×900", "1920×1080"], G.win_size, func(i):
			G.win_size = i
			G.apply_display())
		_toggle(grid, "垂直同步", G.vsync, func(on):
			G.vsync = on
			G.apply_display())
	_toggle(grid, "屏幕震动", G.shake_on, func(on): G.shake_on = on)
	_toggle(grid, "伤害数字", G.dmg_nums, func(on): G.dmg_nums = on)
	_toggle(grid, "自动收集露珠", G.auto_dew, func(on): G.auto_dew = on)
	_toggle(grid, "新角色提示", G.tips_on, func(on): G.tips_on = on)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	vb.add_child(hb)
	var fb := UI.button("反馈问题", Vector2(170, 48), 22)
	fb.pressed.connect(G.open_feedback)
	hb.add_child(fb)
	if not in_game:
		var rs := UI.button("重置进度", Vector2(170, 48), 22)
		rs.add_theme_stylebox_override("normal", UI._box(Color(0.75, 0.35, 0.25), Color(0.45, 0.18, 0.1)))
		rs.pressed.connect(_ask_reset)
		hb.add_child(rs)
	var cl := UI.button("完成", Vector2(170, 48), 22)
	cl.pressed.connect(_close)
	hb.add_child(cl)
	diff_lbl = UI.label("难度：" + str(G.D.DIFFS[G.difficulty]["desc"]) + "　·　花园守卫战 %s" % G.VERSION, 16, INK2)
	vb.add_child(diff_lbl)

func _label(grid: GridContainer, text: String) -> void:
	var l := UI.label(text, 24, INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(170, 36)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grid.add_child(l)

func _slider(grid: GridContainer, text: String, v: float, cb: Callable) -> void:
	_label(grid, text)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = 100
	sl.step = 5
	sl.value = v * 100.0
	sl.custom_minimum_size = Vector2(260, 36)
	sl.focus_mode = Control.FOCUS_NONE
	var pct := UI.label("%d%%" % int(v * 100.0), 20, INK2, true)
	pct.custom_minimum_size = Vector2(60, 0)
	sl.value_changed.connect(func(x: float):
		pct.text = "%d%%" % int(x)
		cb.call(x / 100.0))
	hb.add_child(sl)
	hb.add_child(pct)
	grid.add_child(hb)

func _toggle(grid: GridContainer, text: String, on: bool, cb: Callable) -> void:
	_label(grid, text)
	var b := UI.button("开" if on else "关", Vector2(120, 36), 20)
	if not on:
		b.add_theme_stylebox_override("normal", UI._box(Color(0.55, 0.52, 0.45), Color(0.35, 0.32, 0.28)))
	b.pressed.connect(func():
		var now := b.text != "开"
		b.text = "开" if now else "关"
		if now:
			b.remove_theme_stylebox_override("normal")
			b.add_theme_stylebox_override("normal", UI._box(Color(0.36, 0.62, 0.25), Color(0.2, 0.38, 0.12)))
		else:
			b.add_theme_stylebox_override("normal", UI._box(Color(0.55, 0.52, 0.45), Color(0.35, 0.32, 0.28)))
		cb.call(now))
	grid.add_child(b)

func _choice(grid: GridContainer, text: String, opts: Array, cur: int, cb: Callable) -> void:
	_label(grid, text)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	var btns := []
	for i in opts.size():
		var b := UI.button(str(opts[i]), Vector2(0, 36), 18)
		btns.append(b)
		hb.add_child(b)
	var paint := func(sel: int):
		for j in btns.size():
			btns[j].modulate = Color(1.15, 1.1, 0.8) if j == sel else Color(0.75, 0.75, 0.75)
	paint.call(cur)
	for i in btns.size():
		var ii := i
		btns[i].pressed.connect(func():
			paint.call(ii)
			cb.call(ii))
	grid.add_child(hb)

func _ask_reset() -> void:
	confirm = UI.panel("确定重置进度？", "所有关卡、星星、植物、成就、升级和纪录都会清空，无法恢复。", [["确定重置", func():
		G.reset_progress()
		confirm.queue_free()
		_close()], ["取消", func(): confirm.queue_free()]])
	add_child(confirm)

func _close() -> void:
	G.save_game()
	if on_close.is_valid():
		on_close.call()

func _draw() -> void:
	draw_rect(Rect2(-900, -300, 3080, 1320), Color(0, 0, 0, 0.55))
