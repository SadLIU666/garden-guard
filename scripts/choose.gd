extends Control
# 选择植物：拥有的植物比卡槽多时，开战前挑选要带的植物

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")

const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

var game = null
var pool: Array = []
var slots := 6
var t := 0.0
var cards_ui := {}
var count_lbl: Label
var info_name: Label
var info_desc: Label
var start_btn: Button

static func sb(col: Color, border: Color, radius: int = 18, bw: int = 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

static func lbl(text: String, size: int, col: Color, bold: bool = false, wrap_w: float = 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", G.font_bold)
	if wrap_w > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(wrap_w, 0)
	return l

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var lv: Dictionary = game.level
	# 左边：植物
	var left := PanelContainer.new()
	left.position = Vector2(20, 146)
	left.size = Vector2(868, 560)
	left.add_theme_stylebox_override("panel", UI.wood("wood_panel", 24.0))
	add_child(left)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	left.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(lbl("选择植物", 32, INK, true))
	count_lbl = lbl("", 22, Color(0.2, 0.45, 0.12), true)
	count_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(count_lbl)
	var tip := lbl("点击植物加入或取出，最多带 %d 种" % slots, 18, INK2)
	tip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tip)
	vb.add_child(head)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(832, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)
	vb.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	for pid in pool:
		var c := PCard.new()
		c.id = pid
		c.owner_ui = self
		c.custom_minimum_size = Vector2(110, 150)
		c.picked.connect(_toggle)
		c.hovered.connect(_show_info)
		grid.add_child(c)
		cards_ui[pid] = c
	# 右边：关卡信息
	var right := PanelContainer.new()
	right.position = Vector2(900, 146)
	right.size = Vector2(360, 560)
	right.add_theme_stylebox_override("panel", UI.wood("wood_panel", 24.0))
	add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)
	rv.add_child(lbl("%s  %s" % [lv["id"], lv["name"]], 28, INK, true))
	var rules: Array = D.rules_of(lv)
	if not rules.is_empty():
		var rf := HFlowContainer.new()
		rf.add_theme_constant_override("h_separation", 6)
		rf.add_theme_constant_override("v_separation", 6)
		for r in rules:
			rf.add_child(_chip(str(r[0])))
		rv.add_child(rf)
	rv.add_child(lbl("本关害虫", 20, INK2, true))
	var pg := GridContainer.new()
	pg.columns = 5
	pg.add_theme_constant_override("h_separation", 6)
	pg.add_theme_constant_override("v_separation", 6)
	for pe in level_pests(lv):
		var ic := PestIcon.new()
		ic.id = pe
		ic.custom_minimum_size = Vector2(58, 58)
		ic.tooltip_text = str(D.ENEMIES[pe]["name"]) if A.is_unlocked(pe) else "？？？"
		pg.add_child(ic)
	rv.add_child(pg)
	rv.add_child(HSeparator.new())
	info_name = lbl("", 22, Color(0.25, 0.45, 0.1), true)
	rv.add_child(info_name)
	info_desc = lbl("把鼠标移到植物上查看说明。", 17, INK2, false, 320)
	rv.add_child(info_desc)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sp)
	start_btn = UI.button("开始战斗！", Vector2(320, 62), 30)
	start_btn.pressed.connect(_start)
	rv.add_child(start_btn)
	# v2.3 沿用上次阵容 + 3 套自定义预设
	var last_b := UI.button("沿用上次阵容", Vector2(320, 40), 19)
	last_b.pressed.connect(func():
		var arr := []
		for pid in G.loadout:
			if pool.has(pid) and arr.size() < slots:
				arr.append(pid)
		if not arr.is_empty():
			game.cards = arr
			G.play("card")
			_changed()
		else:
			G.play("deny", 0.1))
	rv.add_child(last_b)
	var pr_row := HBoxContainer.new()
	pr_row.custom_minimum_size = Vector2(320, 34)
	pr_row.add_theme_constant_override("separation", 4)
	for pi in 3:
		var idx := pi
		var lb := UI.button("预设%d" % (pi + 1), Vector2(0, 34), 14)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb.size_flags_stretch_ratio = 1.6
		lb.pressed.connect(func():
			var arr2 := []
			for pid in G.deck_presets[idx]:
				if pool.has(pid) and arr2.size() < slots:
					arr2.append(pid)
			if not arr2.is_empty():
				game.cards = arr2
				G.play("card")
				_changed()
			else:
				G.play("deny", 0.1))
		pr_row.add_child(lb)
		var sb2 := UI.button("存", Vector2(0, 34), 14)
		sb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb2.size_flags_stretch_ratio = 1.0
		sb2.pressed.connect(func():
			if not game.cards.is_empty():
				G.deck_presets[idx] = game.cards.duplicate()
				G.save_game()
				G.play("unlock", 0.1)
				info_name.text = "已保存到预设 %d" % (idx + 1))
		pr_row.add_child(sb2)
	rv.add_child(pr_row)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var clear := UI.button("清空", Vector2(155, 46), 22)
	clear.pressed.connect(func():
		game.cards = []
		_changed())
	row.add_child(clear)
	var back := UI.button("返回选关", Vector2(155, 46), 22)
	back.pressed.connect(func(): game.main.show_select(int(lv["ch"])))
	row.add_child(back)
	rv.add_child(row)
	_changed()
	if G.arg_value("--choose-hover", "") != "":
		_show_info(G.arg_value("--choose-hover", "bamboo"))

static func level_pests(lv: Dictionary) -> Array:
	var res := []
	for pe in lv["pool"]:
		if not res.has(pe[0]):
			res.append(pe[0])
	if D.boss_key(lv) != "":
		res.append(D.boss_key(lv))
	return res

func _chip(text: String) -> Control:
	var pc := PanelContainer.new()
	var s := sb(Color(0.95, 0.75, 0.35), Color(0.75, 0.5, 0.2), 10, 2)
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	s.content_margin_left = 8
	s.content_margin_right = 8
	pc.add_theme_stylebox_override("panel", s)
	pc.add_child(lbl(text, 16, Color(0.35, 0.18, 0.04), true))
	return pc

func _toggle(pid: String) -> void:
	var sel: Array = game.cards
	if sel.has(pid):
		sel.erase(pid)
		G.play("click")
	elif sel.size() < slots:
		sel.append(pid)
		G.play("plant", 0.05)
	else:
		G.play("click")
		_flash_count()
		return
	game.cards = sel
	_changed()

func _flash_count() -> void:
	var tw := count_lbl.create_tween()
	count_lbl.modulate = Color(1.5, 0.5, 0.4)
	tw.tween_property(count_lbl, "modulate", Color.WHITE, 0.4)

func _changed() -> void:
	game._setup_cards()
	count_lbl.text = "%d / %d" % [game.cards.size(), slots]
	start_btn.disabled = game.cards.is_empty()
	for c in cards_ui.values():
		c.queue_redraw()

func _show_info(pid: String) -> void:
	var pd: Dictionary = D.PLANTS[pid]
	info_name.text = "%s   %d 露珠" % [pd["name"], int(pd["cost"])]
	var txt := str(pd["desc"])
	if pid == "glow" and not game.is_night():
		txt += "\n（本关是白天，月光菇会一直睡觉！）"
	info_desc.text = txt

var _started := false

func _start() -> void:
	if _started or game == null or not is_instance_valid(game) or game.cards.is_empty():
		return
	_started = true
	G.play("click")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func():
		if is_instance_valid(game):
			game.choose_done(game.cards)
		UI.close(self))

func _gui_input(e: InputEvent) -> void:
	# 点卡片栏上已选的植物：取出
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in game.cards.size():
			if game.card_rect(i).has_point(e.position):
				_toggle(game.cards[i])
				return

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var o := G.off()
	draw_rect(Rect2(-o.x, 134, 1280 + o.x * 2.0, 586 + o.y), Color(0.05, 0.1, 0.03, 0.55))

class PCard extends Control:
	signal picked(id: String)
	signal hovered(id: String)
	const D = preload("res://scripts/data.gd")
	var id := ""
	var owner_ui = null
	var hover := false
	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	func _ready() -> void:
		mouse_entered.connect(func():
			hover = true
			hovered.emit(id)
			queue_redraw())
		mouse_exited.connect(func():
			hover = false
			queue_redraw())
	var _down := false
	# v2.1：松手时才算点选（拖动列表时不会误触）
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_down = true
			elif _down:
				_down = false
				if Rect2(Vector2.ZERO, size).has_point(e.position):
					picked.emit(id)
	func _draw() -> void:
		var on: bool = owner_ui != null and owner_ui.game.cards.has(id)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1.0, 0.96, 0.78) if hover else Color(0.93, 0.86, 0.64)
		s.border_color = Color(0.55, 0.38, 0.18)
		s.set_border_width_all(3)
		s.set_corner_radius_all(12)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var area := Rect2(8, 8, size.x - 16, 92)
		var gs := StyleBoxFlat.new()
		gs.bg_color = Color(0.66, 0.84, 0.5)
		gs.set_corner_radius_all(9)
		draw_style_box(gs, area)
		var ph: float = owner_ui.t * G.ANIM_FPS if hover and owner_ui != null else 0.0
		G.draw_spr_fit(self, id, area.grow(-4), ph, Color(0.55, 0.55, 0.55, 0.8) if on else Color.WHITE)
		var pd: Dictionary = D.PLANTS[id]
		var nm := str(pd["name"])
		draw_string(G.font_bold, Vector2(0, 120), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17 if nm.length() <= 4 else 14, Color(0.35, 0.22, 0.08))
		draw_string(G.font_bold, Vector2(0, 141), str(pd["cost"]), HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(0.15, 0.35, 0.6))
		if on:
			draw_circle(Vector2(size.x - 20, 22), 15, Color(0.3, 0.65, 0.2))
			draw_polyline(PackedVector2Array([Vector2(size.x - 28, 22), Vector2(size.x - 22, 28), Vector2(size.x - 12, 15)]), Color.WHITE, 3.5, true)

class PestIcon extends Control:
	const A = preload("res://scripts/almanac_data.gd")
	var id := ""
	func _draw() -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.85, 0.7, 0.55, 0.6)
		s.set_corner_radius_all(9)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var lk := not A.is_unlocked(id)
		A.draw_entry(self, id, Rect2(Vector2.ZERO, size).grow(-4), 0.0, lk)
		if lk:
			draw_string(G.font_bold, Vector2(0, size.y * 0.68), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(size.y * 0.5), Color(1, 0.95, 0.7))
