extends Control
# 选择植物：拥有的植物比卡槽多时，开战前挑选要带的植物
# v2.6：新增 5 大定位快速筛选标签 + 本关特殊害虫克制高亮徽章 + 推荐阵容

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")

const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

const ROLE_TABS := [
	["all", "全部"],
	["dew", "产露"],
	["atk", "输出"],
	["ctrl", "控制"],
	["def", "防御"],
	["sup", "辅助"],
]

const PLANT_ROLE := {
	# 产露 (6)
	"dew": "dew", "twin": "dew", "honey": "dew", "moss": "dew", "sunbell": "dew", "lotusbank": "dew",
	# 防御 (6)
	"shell": "def", "bamboo": "def", "pear": "def", "armor": "def", "ironbark": "def", "shieldmoss": "def",
	# 辅助 (5)
	"aloe": "sup", "marigold": "sup", "lantern": "sup", "healbell": "sup", "warhorn": "sup",
	# 控制 (12)
	"frost": "ctrl", "bubble": "ctrl", "mint": "ctrl", "crystal": "ctrl", "fan": "ctrl", "netfern": "ctrl",
	"snare": "ctrl", "voltivy": "ctrl", "gluepod": "ctrl", "gustreed": "ctrl", "charmorchid": "ctrl", "frostbell": "ctrl",
	# 输出 (31)
	"burr": "atk", "chili": "atk", "puff": "atk", "vine": "atk", "bell": "atk", "hive": "atk",
	"berry": "atk", "thistle": "atk", "reed": "atk", "glow": "atk", "cone": "atk", "thump": "atk",
	"pome": "atk", "prism": "atk", "acorn": "atk", "puffball": "atk", "hyacinth": "atk", "caltrop": "atk",
	"burrking": "atk", "nettle": "atk", "ember": "atk", "corona": "atk", "crossbow": "atk", "piercer": "atk",
	"ricochet": "atk", "mortar": "atk", "starflower": "atk", "snaptrap": "atk", "popcorn": "atk", "coralspike": "atk", "glowcap": "atk",
}

const INVIS_PESTS := ["mantis", "shadowmoth"]
const FLY_PESTS := ["dragonfly", "hornet", "eggfly", "snowmoth", "balloon", "wasp", "broodfly", "dewthief", "moth"]
const DIG_PESTS := ["mole", "cutworm", "tunnelworm"]
const ARMOR_PESTS := ["ladybug", "tortoise", "dung", "armadillo", "aegisbug", "mirrorbug", "weevil", "goliath"]
const WATER_PESTS := ["diver", "strider", "crystalcrab"]

var game = null
var pool: Array = []
var slots := 6
var t := 0.0
var cur_role := "all"
var role_btns := {}
var counter_map := {}   # pid -> [tag_text, Color]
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

static func compute_counters(lv: Dictionary) -> Dictionary:
	var res := {}
	var pests := level_pests(lv)
	var has_invis := int(lv.get("fog", 0)) > 0
	var has_fly := false
	var has_dig := false
	var has_armor := false
	var has_water := bool(lv.get("water", false))
	var has_boss := D.boss_key(lv) != ""
	for pe in pests:
		if INVIS_PESTS.has(pe): has_invis = true
		if FLY_PESTS.has(pe): has_fly = true
		if DIG_PESTS.has(pe): has_dig = true
		if ARMOR_PESTS.has(pe): has_armor = true
		if WATER_PESTS.has(pe): has_water = true
	var assign := func(pids: Array, tag: String, col: Color):
		for pid in pids:
			if not res.has(pid):
				res[pid] = [tag, col]
	if has_invis:
		assign.call(["lantern", "puffball", "glowcap", "fan"], "克隐", Color(0.56, 0.28, 0.78))
	if has_fly:
		assign.call(["thistle", "netfern", "fan", "gustreed", "starflower", "hive", "bell", "voltivy", "bamboo"], "克飞", Color(0.16, 0.50, 0.80))
	if has_dig:
		assign.call(["thump", "berry", "nettle"], "克地", Color(0.68, 0.42, 0.14))
	if has_armor:
		assign.call(["reed", "prism", "piercer", "ember", "bell", "voltivy", "pome", "cone", "mortar"], "破甲", Color(0.80, 0.28, 0.16))
	if has_water:
		assign.call(["hyacinth", "caltrop", "coralspike"], "克水", Color(0.10, 0.58, 0.62))
	if has_boss:
		assign.call(["chili", "corona", "burrking", "marigold", "warhorn", "starflower", "piercer"], "克王", Color(0.82, 0.56, 0.08))
	return res

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var lv: Dictionary = game.level
	counter_map = compute_counters(lv)

	# 左边：植物挑选区（锁定 868×560，留出 12px 间距绝不压住右侧面板）
	var left := PanelContainer.new()
	left.position = Vector2(20, 146)
	left.size = Vector2(868, 560)
	left.custom_minimum_size = Vector2(868, 560)
	left.clip_contents = true
	var lp_sb: StyleBoxTexture = UI.wood("wood_panel", 24.0).duplicate()
	lp_sb.content_margin_left = 32
	lp_sb.content_margin_right = 28
	lp_sb.content_margin_top = 20
	lp_sb.content_margin_bottom = 20
	left.add_theme_stylebox_override("panel", lp_sb)
	add_child(left)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	left.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(lbl("选择植物", 28, INK, true))
	count_lbl = lbl("", 21, Color(0.18, 0.48, 0.12), true)
	count_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(count_lbl)
	var tip := lbl("点击加入或取出（最多 %d 种）· 高亮角标为本关克制" % slots, 15, INK2)
	tip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tip)
	vb.add_child(head)

	# 定位筛选栏：全部 / 产露 / 输出 / 控制 / 防御 / 辅助
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 6)
	for rd in ROLE_TABS:
		var rk: String = rd[0]
		var rname: String = rd[1]
		var fb := UI.button_variant(rname, Vector2(78, 30), 15, "primary" if rk == cur_role else "ghost")
		fb.pressed.connect(func(): _set_role(rk))
		filter_row.add_child(fb)
		role_btns[rk] = fb
	vb.add_child(filter_row)

	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.custom_minimum_size = Vector2(800, 424)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)
	vb.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	for pid in pool:
		var c := PCard.new()
		c.id = pid
		c.owner_ui = self
		if counter_map.has(pid):
			var cm: Array = counter_map[pid]
			c.counter_tag = str(cm[0])
			c.counter_col = cm[1]
		c.custom_minimum_size = Vector2(104, 144)
		c.picked.connect(_toggle)
		c.hovered.connect(_show_info)
		grid.add_child(c)
		cards_ui[pid] = c

	# 右边：关卡信息与出战操作区（锁定 360×560，全部控件稳稳落在 y <= 692 内）
	var right := PanelContainer.new()
	right.position = Vector2(900, 146)
	right.size = Vector2(360, 560)
	right.custom_minimum_size = Vector2(360, 560)
	right.clip_contents = true
	var rp_sb: StyleBoxTexture = UI.wood("wood_panel", 22.0).duplicate()
	rp_sb.content_margin_left = 32
	rp_sb.content_margin_right = 30
	rp_sb.content_margin_top = 24
	rp_sb.content_margin_bottom = 24
	right.add_theme_stylebox_override("panel", rp_sb)
	add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	right.add_child(rv)

	var title_lbl := lbl("%s  %s" % [lv["id"], lv["name"]], 24, INK, true)
	title_lbl.clip_text = true
	title_lbl.custom_minimum_size = Vector2(296, 0)
	rv.add_child(title_lbl)

	var rules: Array = D.rules_of(lv)
	if not rules.is_empty():
		var rf := HFlowContainer.new()
		rf.add_theme_constant_override("h_separation", 5)
		rf.add_theme_constant_override("v_separation", 4)
		for r in rules:
			rf.add_child(_chip(str(r[0])))
		rv.add_child(rf)

	rv.add_child(lbl("本关害虫", 16, INK2, true))
	var pg := GridContainer.new()
	pg.columns = 6
	pg.add_theme_constant_override("h_separation", 5)
	pg.add_theme_constant_override("v_separation", 5)
	for pe in level_pests(lv):
		var ic := PestIcon.new()
		ic.id = pe
		ic.custom_minimum_size = Vector2(44, 44)
		ic.tooltip_text = str(D.ENEMIES[pe]["name"]) if A.is_unlocked(pe) else "？？？"
		pg.add_child(ic)
	rv.add_child(pg)

	var sep := HSeparator.new()
	sep.modulate = Color(0.65, 0.5, 0.3, 0.55)
	rv.add_child(sep)

	info_name = lbl("", 19, Color(0.20, 0.45, 0.10), true)
	rv.add_child(info_name)
	var default_hint := "点击植物查看说明与加入阵容。" if G.is_touch() else "点击或悬停植物查看说明。"
	info_desc = lbl(default_hint, 15, INK2, false, 296)
	info_desc.max_lines_visible = 2
	rv.add_child(info_desc)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sp)

	start_btn = UI.button_variant("开始战斗！", Vector2(296, 46), 23, "primary")
	start_btn.pressed.connect(_start)
	rv.add_child(start_btn)

	var quick_row := HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 6)
	var last_b := UI.button_variant("沿用上次", Vector2(145, 35), 16, "secondary")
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
	var rec_b := UI.button_variant("推荐阵容", Vector2(145, 35), 16, "secondary")
	rec_b.pressed.connect(func():
		# 每次点击都按本关重新计算，与当前已选 / 清空状态无关
		var arr: Array = G.recommend_lineup(game.level_idx, game.level, pool, slots)
		if not arr.is_empty():
			game.cards = arr.duplicate()
			G.play("card")
			_changed()
			_show_recommend_tip(arr)
		else:
			G.play("deny", 0.1))
	quick_row.add_child(last_b)
	quick_row.add_child(rec_b)
	rv.add_child(quick_row)

	var pre_hdr := lbl("阵容预设", 14, INK2, true)
	rv.add_child(pre_hdr)

	var pr_load := HBoxContainer.new()
	pr_load.add_theme_constant_override("separation", 6)
	var pr_save := HBoxContainer.new()
	pr_save.add_theme_constant_override("separation", 6)
	for pi in 3:
		var idx := pi
		var lb := UI.button_variant("预设%d" % (pi + 1), Vector2(94, 29), 15, "ghost")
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
		pr_load.add_child(lb)
		var sb2 := UI.button_variant("存预设%d" % (pi + 1), Vector2(94, 28), 14, "ghost")
		sb2.pressed.connect(func():
			if not game.cards.is_empty():
				G.deck_presets[idx] = game.cards.duplicate()
				G.save_game()
				G.play("unlock", 0.1)
				info_name.text = "已保存到预设 %d" % (idx + 1))
		pr_save.add_child(sb2)
	rv.add_child(pr_load)
	rv.add_child(pr_save)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var clear := UI.button_variant("清空", Vector2(112, 38), 18, "ghost")
	clear.pressed.connect(func():
		game.cards = []
		_changed())
	row.add_child(clear)
	var back := UI.button_variant("← " + game._back_label(), Vector2(176, 38), 18, "back")
	back.pressed.connect(func(): game._back())
	row.add_child(back)
	rv.add_child(row)

	_changed()
	if G.arg_value("--choose-hover", "") != "":
		_show_info(G.arg_value("--choose-hover", "bamboo"))

func _set_role(rk: String) -> void:
	cur_role = rk
	G.play("click")
	for k in role_btns.keys():
		UI.apply_button_variant(role_btns[k], "primary" if k == rk else "ghost", true)
	for pid in cards_ui.keys():
		var c: Control = cards_ui[pid]
		var pr := str(PLANT_ROLE.get(pid, "atk"))
		c.visible = (rk == "all" or pr == rk)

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
	var s := sb(Color(0.95, 0.78, 0.38), Color(0.72, 0.48, 0.18), 9, 2)
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	s.content_margin_left = 8
	s.content_margin_right = 8
	pc.add_theme_stylebox_override("panel", s)
	pc.add_child(lbl(text, 14, Color(0.35, 0.18, 0.04), true))
	return pc

func _toggle(pid: String) -> void:
	_show_info(pid)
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

func _show_recommend_tip(arr: Array) -> void:
	var R = preload("res://scripts/recommend.gd")
	info_name.text = "推荐阵容 · %d 种" % arr.size()
	info_desc.text = R.summary(game.level, arr)
	_fit_info_desc()

# 说明文字超过两行时逐级缩小字号，保证完整显示、不被裁切
func _fit_info_desc() -> void:
	var f: Font = info_desc.get_theme_font("font")
	var fs := 15
	while fs > 11 and f.get_multiline_string_size(info_desc.text, HORIZONTAL_ALIGNMENT_LEFT, 296, fs).y > fs * 2.9:
		fs -= 1
	info_desc.add_theme_font_size_override("font_size", fs)

func _show_info(pid: String) -> void:
	info_desc.add_theme_font_size_override("font_size", 15)
	var pd: Dictionary = D.PLANTS[pid]
	var tag := ""
	if counter_map.has(pid):
		tag = " · " + str(counter_map[pid][0])
	info_name.text = "%s  %d露珠%s" % [pd["name"], int(pd["cost"]), tag]
	var txt := str(pd["desc"])
	if pid == "glow" and not game.is_night():
		txt += "（白天会睡觉）"
	info_desc.text = txt

func _start() -> void:
	if game.cards.is_empty():
		return
	var sel: Array = game.cards.duplicate()
	UI.close(self)
	game.choose_done(sel)

func _process(delta: float) -> void:
	t += delta
	for c in cards_ui.values():
		if c.hover:
			c.queue_redraw()

class PCard extends Control:
	signal picked(id: String)
	signal hovered(id: String)
	var id := ""
	var owner_ui = null
	var hover := false
	var _down := false
	var counter_tag := ""
	var counter_col := Color(0.82, 0.56, 0.08)
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func():
			hover = true
			hovered.emit(id)
			queue_redraw())
		mouse_exited.connect(func():
			hover = false
			_down = false
			queue_redraw())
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
		var is_counter := counter_tag != ""
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1.0, 0.96, 0.80) if hover else (Color(0.95, 0.90, 0.72) if on else (Color(0.98, 0.92, 0.72) if is_counter else Color(0.94, 0.87, 0.67)))
		s.border_color = Color(0.28, 0.62, 0.20) if on else (counter_col if is_counter else (Color(0.70, 0.48, 0.20) if hover else Color(0.55, 0.38, 0.18)))
		s.set_border_width_all(3)
		s.set_corner_radius_all(11)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var area := Rect2(7, 7, size.x - 14, 86)
		var gs := StyleBoxFlat.new()
		gs.bg_color = Color(0.68, 0.85, 0.52)
		gs.set_corner_radius_all(8)
		draw_style_box(gs, area)
		var ph: float = owner_ui.t * G.ANIM_FPS if hover and owner_ui != null else 0.0
		G.draw_spr_fit(self, id, area.grow(-4), ph, Color(0.58, 0.58, 0.58, 0.85) if on else Color.WHITE)
		var pd: Dictionary = D.PLANTS[id]
		var nm := str(pd["name"])
		var nm_fs := 16 if nm.length() <= 4 else 15
		draw_string(G.font_bold, Vector2(0, 113), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x, nm_fs, Color(0.32, 0.19, 0.07))
		draw_string(G.font_bold, Vector2(0, 134), str(pd["cost"]), HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.12, 0.36, 0.68))
		if is_counter:
			var bs := StyleBoxFlat.new()
			bs.bg_color = counter_col
			bs.border_color = Color(1.0, 0.98, 0.90, 0.92)
			bs.set_border_width_all(1)
			bs.set_corner_radius_all(6)
			draw_style_box(bs, Rect2(5, 5, 38, 20))
			draw_string(G.font_bold, Vector2(5, 20), counter_tag, HORIZONTAL_ALIGNMENT_CENTER, 38, 12, Color(1.0, 0.99, 0.94))
		if on:
			var cc := Vector2(size.x - 16, 17)
			draw_circle(cc, 12.5, Color(1.0, 0.98, 0.90))
			draw_circle(cc, 10.5, Color(0.24, 0.62, 0.18))
			draw_polyline(PackedVector2Array([cc + Vector2(-5.5, 0.0), cc + Vector2(-1.2, 4.2), cc + Vector2(5.5, -4.2)]), Color.WHITE, 2.8, true)

class PestIcon extends Control:
	const A = preload("res://scripts/almanac_data.gd")
	var id := ""
	func _draw() -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.86, 0.72, 0.56, 0.65)
		s.border_color = Color(0.62, 0.45, 0.28, 0.45)
		s.set_border_width_all(1)
		s.set_corner_radius_all(8)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var lk := not A.is_unlocked(id)
		A.draw_entry(self, id, Rect2(Vector2.ZERO, size).grow(-3), 0.0, lk)
		if lk:
			draw_string(G.font_bold, Vector2(0, size.y * 0.68), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(size.y * 0.48), Color(1, 0.95, 0.7))
