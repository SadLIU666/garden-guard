extends Control
# v2.2 设置：分组（画面/声音/操作/存档），手机可拖动滚动，安全关闭

const UI = preload("res://scripts/ui.gd")
const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

var on_close: Callable
var in_game := false
var confirm: Control = null
var diff_lbl: Label = null
var scroll: ScrollContainer = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = G.BASE
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_ready_update_auto")
	var cc := CenterContainer.new()
	cc.position = Vector2.ZERO
	cc.size = G.BASE
	add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(780, 650)
	pc.add_theme_stylebox_override("panel", UI.wood("wood_panel", 28.0))
	cc.add_child(pc)
	UI.leaf_deco(pc)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	pc.add_child(outer)
	outer.add_child(UI.label("设置", 36, Color(0.45, 0.25, 0.08), true))
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 504)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(scroll)
	outer.add_child(scroll)
	if G.arg_value("--settings-scroll", "") != "":
		var sv := int(G.arg_value("--settings-scroll", "0"))
		scroll.call_deferred("set_v_scroll", sv)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vb)

	_section(vb, "画面")
	var g1 := _grid(vb)
	var desktop := not OS.has_feature("web") and not OS.has_feature("mobile")
	if desktop:
		_toggle(g1, "全屏", G.fullscreen, func(on):
			G.fullscreen = on
			G.apply_display()
			G.save_game())
		_choice(g1, "窗口大小", ["1280×720", "1600×900", "1920×1080", "2560×1440"], clampi(G.win_size, 0, G.WIN_SIZES.size() - 1), func(i):
			G.win_size = i
			G.apply_display()
			G.save_game())
		_toggle(g1, "垂直同步", G.vsync, func(on):
			G.vsync = on
			G.apply_display()
			G.save_game())
	_choice(g1, "画质", G.QUALITY_NAMES, clampi(G.quality, 0, 3), func(i):
		G.quality = i
		G.apply_quality()
		G.save_game())
	_choice(g1, "帧率", ["30", "60", "90", "120"], maxi(0, G.FPS_OPTIONS.find(G.fps_cap)), func(i):
		G.fps_cap = int(G.FPS_OPTIONS[i])
		G.apply_fps()
		G.save_game())
	_toggle(g1, "显示帧率", G.show_fps, func(on):
		G.show_fps = on
		G.save_game()
		if get_tree().root.has_node("Main"):
			var m = get_tree().root.get_node("Main")
			if m.has_method("refresh_fps_hud"):
				m.refresh_fps_hud())
	_toggle(g1, "屏幕震动", G.shake_on, func(on):
		G.shake_on = on
		G.save_game())
	_toggle(g1, "触觉震动", G.haptic_on, func(on):
		G.haptic_on = on
		if on:
			G.haptic(18)
		G.save_game())
	_toggle(g1, "开场动画", G.intro_enabled, func(on):
		G.intro_enabled = on
		G.save_game())

	_section(vb, "声音")
	var g2 := _grid(vb)
	_slider(g2, "音乐音量", G.music_vol, func(v):
		G.music_vol = v
		G.apply_volume()
		G.save_game())
	_slider(g2, "音效音量", G.volume, func(v):
		G.volume = v
		G.sfx_on = v > 0.001
		G.apply_volume()
		G.play("click")
		G.save_game())

	_section(vb, "操作")
	var g3 := _grid(vb)
	_choice(g3, "操作方式", ["点击", "拖拽"], 1 if G.drag_plant else 0, func(i):
		G.drag_plant = (i == 1)
		G.save_game())
	_choice(g3, "难度", ["简单", "普通", "困难"], G.difficulty, func(i):
		G.difficulty = i
		if diff_lbl != null:
			diff_lbl.text = "难度：" + str(G.D.DIFFS[i]["desc"]) + "　·　花园守卫战 %s" % G.VERSION
		G.save_game())
	_toggle(g3, "伤害数字", G.dmg_nums, func(on):
		G.dmg_nums = on
		G.save_game())
	_toggle(g3, "自动收集露珠", G.auto_dew, func(on):
		G.auto_dew = on
		G.save_game())
	_toggle(g3, "新角色提示", G.tips_on, func(on):
		G.tips_on = on
		G.save_game())
	_label(g3, "快捷键")
	var hk := UI.label("1-9/0选卡 · 空格/Esc暂停 · Q铲子 · 右键取消 · F/Tab/X切倍速", 15, INK2)
	hk.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hk.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hk.custom_minimum_size = Vector2(510, 34)
	g3.add_child(hk)

	_section(vb, "存档")
	var g4 := _grid(vb)
	_label(g4, "导出存档")
	var ex := UI.button("复制存档码", Vector2(200, 40), 20)
	ex.pressed.connect(_export_save)
	g4.add_child(ex)
	_label(g4, "导入存档")
	var im := UI.button("粘贴并导入", Vector2(200, 40), 20)
	im.pressed.connect(_import_save)
	g4.add_child(im)
	_section(vb, "关于")
	var g5 := _grid(vb)
	_label(g5, "版本")
	var vl := UI.label(G.VERSION, 20, INK)
	g5.add_child(vl)
	_label(g5, "检查更新")
	var ub := UI.button("检查更新", Vector2(200, 40), 20)
	ub.name = "CheckUpdate"
	ub.pressed.connect(_check_update)
	g5.add_child(ub)
	var tip := UI.label("换手机时：先导出复制存档码，再到新设备粘贴导入。网页和安卓都支持。", 16, INK2)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(640, 0)
	vb.add_child(tip)
	# 底部留白：滚到底时最后几项（关于/检查更新）不会被下方按钮挡住
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 70)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pad)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	outer.add_child(hb)
	var fb := UI.button_variant("反馈问题", Vector2(156, 48), 21, "ghost")
	fb.pressed.connect(G.open_feedback)
	hb.add_child(fb)
	if not in_game:
		var rs := UI.button_variant("重置进度", Vector2(156, 48), 21, "danger")
		rs.pressed.connect(_ask_reset)
		hb.add_child(rs)
	var cl := UI.button_variant("完成", Vector2(160, 48), 22, "primary")
	cl.pressed.connect(_close)
	hb.add_child(cl)
	diff_lbl = UI.label("难度：" + str(G.D.DIFFS[G.difficulty]["desc"]) + "　·　花园守卫战 %s" % G.VERSION, 16, INK2)
	outer.add_child(diff_lbl)

func _section(vb: VBoxContainer, title: String) -> void:
	var l := UI.label("— " + title + " —", 22, Color(0.55, 0.35, 0.12), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(l)

func _grid(vb: VBoxContainer) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(grid)
	return grid

func _label(grid: GridContainer, text: String) -> void:
	var l := UI.label(text, 22, INK, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(148, 32)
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
	sl.custom_minimum_size = Vector2(240, 36)
	sl.focus_mode = Control.FOCUS_NONE
	var pct := UI.label("%d%%" % int(v * 100.0), 20, INK2, true)
	pct.custom_minimum_size = Vector2(56, 0)
	sl.value_changed.connect(func(x: float):
		pct.text = "%d%%" % int(x)
		cb.call(x / 100.0))
	hb.add_child(sl)
	hb.add_child(pct)
	grid.add_child(hb)

func _toggle(grid: GridContainer, text: String, on: bool, cb: Callable) -> void:
	_label(grid, text)
	var wrap := HBoxContainer.new()
	var b := UI.button_variant("开" if on else "关", Vector2(120, 32), 18, "primary" if on else "ghost")
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func():
		var now := b.text != "开"
		b.text = "开" if now else "关"
		UI.apply_button_variant(b, "primary" if now else "ghost", true)
		cb.call(now))
	wrap.add_child(b)
	grid.add_child(wrap)

func _choice(grid: GridContainer, text: String, opts: Array, cur: int, cb: Callable) -> void:
	_label(grid, text)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	var btns := []
	for i in opts.size():
		var b := UI.button_variant(str(opts[i]), Vector2(0, 32), 15, "ghost")
		btns.append(b)
		hb.add_child(b)
	var paint := func(sel: int):
		for j in btns.size():
			UI.apply_button_variant(btns[j], "primary" if j == sel else "ghost", true)
	paint.call(clampi(cur, 0, opts.size() - 1))
	for i in btns.size():
		var ii := i
		btns[i].pressed.connect(func():
			paint.call(ii)
			cb.call(ii))
	grid.add_child(hb)

func _make_save_dialog(title: String) -> Array:
	var root := ColorRect.new()
	root.color = Color(0, 0, 0, 0.58)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(cc)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(680, 390)
	pc.add_theme_stylebox_override("panel", UI.wood("wood_panel", 26.0))
	cc.add_child(pc)
	UI.leaf_deco(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)
	vb.add_child(UI.label(title, 30, Color(0.45, 0.25, 0.08), true))
	return [root, vb]

func _export_save() -> void:
	var code := G.export_save_code(true)
	DisplayServer.clipboard_set(code)
	var dlg := _make_save_dialog("导出存档码")
	var root: Control = dlg[0]
	var vb: VBoxContainer = dlg[1]
	var desktop := not OS.has_feature("web") and not OS.has_feature("mobile")
	var info_txt := "存档码已自动复制到剪贴板（带版本与校验和），换设备时整段粘贴导入即可。"
	if desktop and not G.has_arg("--no-save"):
		info_txt += "\n桌面端已同步备份可读 JSON：%s" % ProjectSettings.globalize_path(G.BACKUP_JSON_PATH)
	var info := UI.label(info_txt, 16, INK2)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(610, 0)
	vb.add_child(info)
	var te := TextEdit.new()
	te.text = code
	te.editable = false
	te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	te.custom_minimum_size = Vector2(610, 155)
	te.add_theme_font_size_override("font_size", 14)
	vb.add_child(te)
	var status := UI.label("已复制到剪贴板（共 %d 字符）" % code.length(), 15, Color(0.18, 0.48, 0.14), true)
	vb.add_child(status)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	var cp := UI.button_variant("再次复制", Vector2(160, 44), 20, "primary")
	cp.pressed.connect(func():
		DisplayServer.clipboard_set(code)
		G.play("click")
		status.text = "已重新复制到剪贴板！")
	var cl := UI.button_variant("关闭", Vector2(140, 44), 20, "ghost")
	cl.pressed.connect(func(): UI.close(root))
	hb.add_child(cp)
	hb.add_child(cl)
	vb.add_child(hb)
	confirm = root
	add_child(root)

func _import_save() -> void:
	var dlg := _make_save_dialog("导入存档")
	var root: Control = dlg[0]
	var vb: VBoxContainer = dlg[1]
	var info := UI.label("粘贴 GG1:... 存档码或备份 JSON 内容（支持跨设备互通），校验通过后将覆盖当前进度：", 16, INK2)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(610, 0)
	vb.add_child(info)
	var te := TextEdit.new()
	te.placeholder_text = "在此粘贴 GG1:... 存档码或 JSON 文本"
	te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	te.custom_minimum_size = Vector2(610, 155)
	te.add_theme_font_size_override("font_size", 14)
	var clip := DisplayServer.clipboard_get().strip_edges()
	if clip.begins_with("GG1:") or clip.begins_with("GGSAVE:") or clip.begins_with("{"):
		te.text = clip
	vb.add_child(te)
	var status := UI.label("", 15, Color(0.75, 0.20, 0.14), true)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(610, 24)
	vb.add_child(status)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 12)
	var paste_b := UI.button_variant("粘贴剪贴板", Vector2(150, 44), 18, "secondary")
	paste_b.pressed.connect(func():
		te.text = DisplayServer.clipboard_get().strip_edges()
		status.text = "已从剪贴板读取内容"
		status.add_theme_color_override("font_color", Color(0.18, 0.48, 0.14)))
	var ok_b := UI.button_variant("确认导入", Vector2(150, 44), 20, "primary")
	ok_b.pressed.connect(func():
		var err := G.import_save_code(te.text)
		if err != "":
			status.text = "导入失败：" + err
			status.add_theme_color_override("font_color", Color(0.75, 0.20, 0.14))
			G.play("deny", 0.08)
		else:
			G.apply_display()
			G.play("unlock", 0.1)
			UI.close(root)
			confirm = null
			add_child(UI.panel("导入成功", "存档已校验并恢复，进度与设置已立即生效。", [["好的", func(): _close()]], null, true)))
	var cancel_b := UI.button_variant("取消", Vector2(120, 44), 20, "ghost")
	cancel_b.pressed.connect(func(): UI.close(root))
	hb.add_child(paste_b)
	hb.add_child(ok_b)
	hb.add_child(cancel_b)
	vb.add_child(hb)
	confirm = root
	add_child(root)

func _ask_reset() -> void:
	confirm = UI.panel("确定重置进度？", "所有关卡、星星、植物、成就、升级和纪录都会清空，无法恢复。", [["确定重置", func():
		G.reset_progress()
		_close()], ["取消", Callable()]], null, true)
	add_child(confirm)

func _close() -> void:
	G.save_game()
	UI.close(self)
	if on_close.is_valid():
		UI.call_safe(on_close)

func _draw() -> void:
	draw_rect(Rect2(-900, -300, 3080, 1320), Color(0, 0, 0, 0.55))

func _check_update() -> void:
	var up = load("res://scripts/updater.gd").new()
	add_child(up)

func _ready_update_auto() -> void:
	if G.has_arg("--update-auto"):
		_check_update()

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		if confirm != null and UI.alive(confirm):
			UI.close(confirm)
		else:
			_close()
		get_viewport().set_input_as_handled()
