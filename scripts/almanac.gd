extends Control
# 图鉴：查看每个角色的功能、数值和克制关系

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")

const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)
const PAPER := Color(0.96, 0.9, 0.72)
const GOOD := Color(0.3, 0.62, 0.22)
const BAD := Color(0.78, 0.3, 0.22)

var on_close: Callable = Callable()
var tab := "plant"
var sel := ""
var t := 0.0
var ids: Array = []
var tab_btns := {}
var cards := {}
var left_panel: PanelContainer
var grid: GridContainer
var right_panel: PanelContainer
var detail_vb: VBoxContainer
var detail_scroll: ScrollContainer
var matrix_panel: Control
var matrix: Control
var pair_vb: VBoxContainer
var count_lbl: Label
var search: LineEdit
var grid_scroll: ScrollContainer
var cur_stage: Stage = null

# ---------------- 小工具 ----------------
static func sb(col: Color, border: Color, radius: int = 14, bw: int = 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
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

static func chip(text: String, bg: Color, fg: Color, size: int = 16) -> Control:
	var pc := PanelContainer.new()
	var s := sb(bg, bg.darkened(0.25), 10, 2)
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", s)
	pc.add_child(lbl(text, size, fg, true))
	return pc

# ---------------- 构建界面 ----------------
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tab = G.arg_value("--almanac-tab", "plant")
	var title := UI.label("图鉴", 58, Color(1.0, 0.92, 0.35), true, 14)
	title.position = Vector2(36, 8)
	title.size = Vector2(150, 76)
	add_child(title)
	var x := 210.0
	for tb in A.TABS:
		var w := 170.0 if tb[0] == "counter" else 118.0
		var b := UI.button(tb[1], Vector2(w, 50), 24)
		b.position = Vector2(x, 24)
		b.size = Vector2(w, 50)
		var tid: String = tb[0]
		b.pressed.connect(func(): _set_tab(tid))
		add_child(b)
		tab_btns[tid] = b
		x += w + 10.0
	count_lbl = UI.label("", 22, Color(1, 1, 0.9), true, 6)
	count_lbl.position = Vector2(x + 4, 32)
	count_lbl.size = Vector2(200, 36)
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(count_lbl)
	# GB-56：16:9 开启帧率时右上角 FPS 徽章约占 x 1185~1268，返回按钮右缘须留在其左侧
	var back := UI.button_variant("← 返回", Vector2(116, 50), 22, "back")
	back.position = Vector2(1058, 24)
	back.size = Vector2(116, 50)
	back.pressed.connect(close)
	add_child(back)
	_build_left()
	_build_right()
	_build_matrix()
	var sid := G.arg_value("--almanac-sel", "")
	if sid != "":
		tab = _tab_of(sid)
	_set_tab(tab, sid)
	var hv := G.arg_value("--almanac-hover", "")
	if hv != "":
		var pr := hv.split(",")
		matrix.hr = A.ids_of("plant").find(pr[0])
		matrix.hc = (A.ids_of("pest") + A.ids_of("boss")).find(pr[1])
		_on_pair_hover(pr[0], pr[1])
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	var sc := int(G.arg_value("--almanac-scroll", "0"))
	if sc > 0:
		await get_tree().create_timer(0.5).timeout
		detail_scroll.scroll_vertical = sc

func close() -> void:
	G.play("click")
	if on_close.is_valid():
		on_close.call()
	else:
		queue_free()

func _build_left() -> void:
	left_panel = PanelContainer.new()
	left_panel.position = Vector2(28, 92)
	left_panel.size = Vector2(404, 604)
	var s: StyleBox = UI.wood("wood_panel", 22.0).duplicate()
	# v2.1.1：木框边厚约 22px，内容留出 ≥30px，避免文字压在木框上
	s.content_margin_left = 40
	s.content_margin_right = 38
	s.content_margin_top = 40
	s.content_margin_bottom = 40
	left_panel.add_theme_stylebox_override("panel", s)
	add_child(left_panel)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 6)
	left_panel.add_child(lvb)
	# v2.0：搜索框（名字、定位、介绍里的关键字都能搜）
	search = LineEdit.new()
	search.placeholder_text = "搜索：名字 / 定位，如 对空、水生、首领"
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 17)
	search.custom_minimum_size = Vector2(300, 40)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.96, 0.92, 0.80, 0.95)
	ssb.border_color = Color(0.56, 0.40, 0.22)
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(10)
	ssb.content_margin_left = 12
	ssb.content_margin_right = 8
	ssb.content_margin_top = 5
	ssb.content_margin_bottom = 5
	for sn in ["normal", "focus", "read_only"]:
		search.add_theme_stylebox_override(sn, ssb)
	search.add_theme_color_override("font_color", Color(0.26, 0.15, 0.04))
	search.add_theme_color_override("font_placeholder_color", Color(0.46, 0.34, 0.20, 0.92))
	search.add_theme_color_override("caret_color", Color(0.26, 0.15, 0.04))
	search.text_changed.connect(func(_tx: String): _set_tab(tab, sel))
	lvb.add_child(search)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvb.add_child(sc)
	grid_scroll = sc
	UI.touch_scroll(sc)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)

func _build_right() -> void:
	right_panel = PanelContainer.new()
	right_panel.position = Vector2(444, 92)
	right_panel.size = Vector2(808, 604)
	var s: StyleBox = UI.wood("wood_panel", 22.0).duplicate()
	# v2.1.1：木框边厚约 32-40px，四边都留 ≥40px
	s.content_margin_left = 42
	s.content_margin_right = 40
	s.content_margin_top = 40
	s.content_margin_bottom = 40
	right_panel.add_theme_stylebox_override("panel", s)
	add_child(right_panel)
	detail_scroll = ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(detail_scroll)
	right_panel.add_child(detail_scroll)
	detail_vb = VBoxContainer.new()
	detail_vb.custom_minimum_size = Vector2(690, 0)
	detail_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_vb.add_theme_constant_override("separation", 10)
	detail_scroll.add_child(detail_vb)

func _build_matrix() -> void:
	matrix_panel = PanelContainer.new()
	matrix_panel.position = Vector2(28, 92)
	matrix_panel.size = Vector2(1224, 604)
	var s: StyleBox = UI.wood("wood_panel", 22.0).duplicate()
	s.content_margin_left = 24
	s.content_margin_right = 18
	s.content_margin_left = 40
	s.content_margin_right = 38
	s.content_margin_top = 40
	s.content_margin_bottom = 40
	matrix_panel.add_theme_stylebox_override("panel", s)
	add_child(matrix_panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	matrix_panel.add_child(hb)
	matrix = Matrix.new()
	matrix.custom_minimum_size = Vector2(942, 556)
	matrix.clip_contents = true
	matrix.hovered.connect(_on_pair_hover)
	matrix.picked.connect(func(p: String, e: String):
		G.play("click")
		_set_tab("plant", p))
	hb.add_child(matrix)
	pair_vb = VBoxContainer.new()
	pair_vb.custom_minimum_size = Vector2(196, 0)
	pair_vb.add_theme_constant_override("separation", 10)
	hb.add_child(pair_vb)
	_on_pair_hover("", "")

func _on_pair_hover(p: String, e: String) -> void:
	for c in pair_vb.get_children():
		c.queue_free()
	pair_vb.add_child(lbl("怎么看这张表", 26, INK, true))
	var legend := [[GOOD, "行（植物）占优：害虫容易被它克制"], [BAD, "列（害虫）占优：植物容易吃亏"], [Color(0.75, 0.7, 0.55), "没有特别的克制关系"]]
	for lg in legend:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		var cr := ColorRect.new()
		cr.color = lg[0]
		cr.custom_minimum_size = Vector2(22, 22)
		hb.add_child(cr)
		hb.add_child(lbl(lg[1], 16, INK2, false, 160))
		pair_vb.add_child(hb)
	pair_vb.add_child(HSeparator.new())
	if p == "":
		pair_vb.add_child(lbl("把鼠标移到格子上，就能看到为什么。\n点击格子可以跳到这株植物的详情。\n滚动鼠标滚轮查看更多植物。", 16, INK2, false, 190))
		return
	var pu := A.is_unlocked(p)
	var eu := A.is_unlocked(e)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	var i1 := Icon.new()
	i1.id = p
	i1.pending = not pu
	i1.custom_minimum_size = Vector2(70, 70)
	row.add_child(i1)
	row.add_child(lbl("VS", 22, INK, true))
	var i2 := Icon.new()
	i2.id = e
	i2.pending = not eu
	i2.custom_minimum_size = Vector2(70, 70)
	row.add_child(i2)
	pair_vb.add_child(row)
	if not (pu and eu):
		pair_vb.add_child(lbl("（还有角色未解锁，资料可以先看）", 16, INK2, false, 190))
	var pr: Dictionary = A.pair_between(p, e)
	var verdict := "没有特别的克制关系"
	var vc := INK2
	if pr["win"] == "plant":
		verdict = "%s 克制 %s" % [A.name_of(p), A.name_of(e)]
		vc = GOOD
	elif pr["win"] == "pest":
		verdict = "%s 克制 %s" % [A.name_of(e), A.name_of(p)]
		vc = BAD
	pair_vb.add_child(lbl(verdict, 22, vc, true, 190))
	if str(pr["reason"]) != "":
		pair_vb.add_child(lbl(str(pr["reason"]), 20, INK, false, 190))
	else:
		pair_vb.add_child(lbl("它们之间主要看谁先出手、血量和位置，没有特别的机制。", 18, INK2, false, 190))

# ---------------- 切换标签 ----------------
func _tab_of(id: String) -> String:
	match A.kind_of(id):
		"plant": return "plant"
		"boss": return "boss"
		"item": return "item"
	return "pest"

func _style_tabs() -> void:
	for k in tab_btns:
		var b: Button = tab_btns[k]
		if k == tab:
			var on := UI._box(Color(1.0, 0.82, 0.3), Color(0.6, 0.38, 0.1))
			b.add_theme_stylebox_override("normal", on)
			b.add_theme_stylebox_override("hover", on)
			b.add_theme_stylebox_override("pressed", on)
			b.add_theme_color_override("font_color", Color(0.4, 0.22, 0.05))
			b.add_theme_color_override("font_hover_color", Color(0.4, 0.22, 0.05))
			b.add_theme_color_override("font_outline_color", Color(1, 0.95, 0.6))
		else:
			b.add_theme_stylebox_override("normal", UI._box(Color(0.36, 0.62, 0.25), Color(0.2, 0.38, 0.12)))
			b.add_theme_stylebox_override("hover", UI._box(Color(0.45, 0.74, 0.3), Color(0.25, 0.45, 0.15)))
			b.add_theme_stylebox_override("pressed", UI._box(Color(0.28, 0.5, 0.18), Color(0.18, 0.32, 0.1)))
			b.add_theme_color_override("font_color", Color(1, 0.98, 0.88))
			b.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
			b.add_theme_color_override("font_outline_color", Color(0.15, 0.25, 0.08))

func _set_tab(tb: String, select_id: String = "") -> void:
	tab = tb
	_style_tabs()
	var is_counter := tb == "counter"
	left_panel.visible = not is_counter
	right_panel.visible = not is_counter
	matrix_panel.visible = is_counter
	if is_counter:
		var n := 0
		var tot := 0
		for id in A.ids_of("plant") + A.ids_of("pest") + A.ids_of("boss"):
			tot += 1
			if A.is_unlocked(id):
				n += 1
		count_lbl.text = "已解锁 %d / %d" % [n, tot]
		matrix.queue_redraw()
		return
	for c in grid.get_children():
		c.queue_free()
	cards.clear()
	ids = A.ids_of(tb)
	var all_n := ids.size()
	var q := search.text.strip_edges() if search != null else ""
	if q != "":
		ids = ids.filter(func(i): return A.name_of(i).contains(q) or A.role_of(i).contains(q) or A.flavor_of(i).contains(q) or A.tip_of(i).contains(q))
	var n2 := 0
	for id in ids:
		var cd := Card.new()
		cd.id = id
		cd.pending = not A.is_unlocked(id)
		cd.owner_ui = self
		cd.custom_minimum_size = Vector2(112, 136)
		cd.picked.connect(_on_card)
		grid.add_child(cd)
		cards[id] = cd
		if not cd.pending:
			n2 += 1
	count_lbl.text = "已解锁 %d / %d" % [n2, ids.size()] if q == "" else "找到 %d / %d" % [ids.size(), all_n]
	if ids.is_empty():
		return
	if select_id == "" or not ids.has(select_id):
		select_id = ids[0]
	_show_detail(select_id)

func _on_card(id: String) -> void:
	G.play("click")
	_show_detail(id)

func _goto(id: String) -> void:
	G.play("click")
	_set_tab(_tab_of(id), id)

# ---------------- 详情 ----------------
func _section(title_text: String) -> void:
	var l := lbl(title_text, 28, INK, true)
	detail_vb.add_child(l)
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 6)
	detail_vb.add_child(sep)

func _show_detail(id: String) -> void:
	sel = id
	for c in cards.values():
		c.queue_redraw()
	for ch in detail_vb.get_children():
		ch.queue_free()
	detail_scroll.scroll_vertical = 0
	var locked := not A.is_unlocked(id)   # v2.1：未解锁也公开全部资料，只是加上“怎么获得”的标记
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 18)
	detail_vb.add_child(head)
	var stage_col := VBoxContainer.new()
	stage_col.add_theme_constant_override("separation", 6)
	stage_col.custom_minimum_size = Vector2(250, 260)
	head.add_child(stage_col)
	var stage := Stage.new()
	stage.id = id
	stage.pending = locked
	var is_boss_entry := A.kind_of(id) == "boss"
	stage.custom_minimum_size = Vector2(250, 224 if is_boss_entry else 260)
	var cli_bs := G.arg_value("--almanac-boss-skill", "")
	if is_boss_entry and cli_bs != "":
		stage.boss_skill_idx = posmod(int(cli_bs), 3)
	cur_stage = stage
	stage_col.add_child(stage)
	if is_boss_entry:
		var bbar := _build_boss_skill_bar(id, stage)
		stage_col.add_child(bbar)
	var info := VBoxContainer.new()
	info.custom_minimum_size = Vector2(470, 0)
	info.add_theme_constant_override("separation", 8)
	head.add_child(info)
	info.add_child(lbl(A.name_of(id), 46, INK, true))
	if locked:
		var lk := chip("未解锁 · " + A.lock_hint(id), Color(0.98, 0.78, 0.35), Color(0.45, 0.22, 0.04), 20)
		lk.name = "LockBadge"
		info.add_child(lk)
		info.add_child(lbl("还没获得，先认识一下！通关对应关卡后才能带上战场。" if A.kind_of(id) == "plant" else "还没在关卡里遇到过它，先了解一下它的本事吧。", 17, Color(0.55, 0.3, 0.08), false, 460))
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 8)
	var kind := A.kind_of(id)
	var kn := {"plant": "植物", "pest": "害虫", "boss": "首领", "item": "道具"}
	var kc := {"plant": Color(0.55, 0.8, 0.4), "pest": Color(0.9, 0.55, 0.4), "boss": Color(0.9, 0.7, 0.2), "item": Color(0.55, 0.75, 0.9)}
	tags.add_child(chip(kn[kind], kc[kind], Color(0.2, 0.12, 0.04)))
	if A.role_of(id) != "":
		tags.add_child(chip(A.role_of(id), Color(0.9, 0.82, 0.62), Color(0.4, 0.25, 0.1)))
	info.add_child(tags)
	info.add_child(lbl(A.flavor_of(id), 19, INK2, false, 460))
	var ab := PanelContainer.new()
	ab.add_theme_stylebox_override("panel", sb(Color(0.88, 0.95, 0.78), Color(0.45, 0.65, 0.28), 12, 3))
	ab.add_child(lbl("能力：" + A.desc_of(id), 20, Color(0.2, 0.4, 0.1), true, 440))
	info.add_child(ab)
	if kind == "plant" and D.NECTAR_SKILLS.has(id):
		var ns: Dictionary = D.NECTAR_SKILLS[id]
		var nb := PanelContainer.new()
		nb.add_theme_stylebox_override("panel", sb(Color(1.0, 0.95, 0.78), Color(0.92, 0.68, 0.16), 12, 3))
		nb.add_child(lbl("黄金花蜜大招【%s】：%s" % [ns["name"], ns["desc"]], 18, Color(0.45, 0.24, 0.02), true, 440))
		info.add_child(nb)
	_section("数值")
	for rw in A.stats(id):
		detail_vb.add_child(_stat_row(rw))
	if kind != "item":
		_section("克制关系")
		var cn: Dictionary = A.counters(id)
		_counter_block("克制（它们怕它）" if kind == "plant" else "克制（容易被它压制的植物）", cn["wins"], true, kind)
		_counter_block("被克制（遇到它们要小心）" if kind == "plant" else "被克制（对付它的好办法）", cn["loses"], false, kind)
	if A.tip_of(id) != "":
		_section("小贴士")
		var tp := PanelContainer.new()
		tp.add_theme_stylebox_override("panel", sb(Color(1.0, 0.95, 0.7), Color(0.85, 0.65, 0.2), 12, 3))
		tp.add_child(lbl(A.tip_of(id), 20, INK, false, 720))
		detail_vb.add_child(tp)
	_detail_tail_space()

func _build_boss_skill_bar(id: String, stage: Stage) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.custom_minimum_size = Vector2(250, 32)
	var sks: Array = Stage.PEST_DEMO.boss_skills(id)
	var btns: Array = []
	var refresh := func(active_idx: int) -> void:
		for i in btns.size():
			var b: Button = btns[i]
			if i == active_idx:
				var on := sb(Color(1.0, 0.84, 0.34), Color(0.62, 0.38, 0.10), 9, 2)
				on.content_margin_left = 3
				on.content_margin_right = 3
				on.content_margin_top = 2
				on.content_margin_bottom = 2
				b.add_theme_stylebox_override("normal", on)
				b.add_theme_stylebox_override("hover", on)
				b.add_theme_stylebox_override("pressed", on)
				b.add_theme_color_override("font_color", Color(0.38, 0.20, 0.04))
				b.add_theme_color_override("font_hover_color", Color(0.38, 0.20, 0.04))
			else:
				var off := sb(Color(0.92, 0.84, 0.64), Color(0.58, 0.42, 0.22), 9, 2)
				off.content_margin_left = 3
				off.content_margin_right = 3
				off.content_margin_top = 2
				off.content_margin_bottom = 2
				var hov := sb(Color(0.98, 0.90, 0.72), Color(0.72, 0.50, 0.20), 9, 2)
				hov.content_margin_left = 3
				hov.content_margin_right = 3
				hov.content_margin_top = 2
				hov.content_margin_bottom = 2
				b.add_theme_stylebox_override("normal", off)
				b.add_theme_stylebox_override("hover", hov)
				b.add_theme_stylebox_override("pressed", off)
				b.add_theme_color_override("font_color", INK)
				b.add_theme_color_override("font_hover_color", INK)
	for i in sks.size():
		var b := Button.new()
		b.text = str(sks[i]["short"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", G.font_bold)
		b.add_theme_font_size_override("font_size", 12)
		var idx := i
		b.pressed.connect(func(): stage.select_boss_skill(idx))
		hb.add_child(b)
		btns.append(b)
	stage.boss_skill_changed.connect(refresh)
	refresh.call(stage.boss_skill_idx)
	return hb

func _stat_row(rw: Dictionary) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var l := lbl(str(rw["label"]), 19, INK2, true)
	l.custom_minimum_size = Vector2(104, 0)
	hb.add_child(l)
	var bar := Bar.new()
	bar.ratio = float(rw["bar"])
	bar.col = rw["col"]
	bar.custom_minimum_size = Vector2(130, 20)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(bar)
	var v := lbl(str(rw["text"]), 19, INK, false, 480)
	hb.add_child(v)
	return hb

func _counter_block(title_text: String, list: Array, good: bool, kind: String) -> void:
	var col := GOOD if good else BAD
	detail_vb.add_child(lbl(title_text, 22, col, true))
	if list.is_empty():
		var msg := "暂时没有特别克制的对手"
		if not good:
			msg = "暂时没有特别克制它的对手"
		if kind == "plant" and sel == "dew":
			msg = "晨露花不参与战斗，需要其他植物保护它"
		detail_vb.add_child(lbl(msg, 18, Color(0.6, 0.55, 0.45), false, 700))
		return
	var gc := GridContainer.new()
	gc.columns = 2
	gc.add_theme_constant_override("h_separation", 10)
	gc.add_theme_constant_override("v_separation", 8)
	for it in list:
		gc.add_child(_counter_chip(str(it[0]), str(it[1]), good))
	detail_vb.add_child(gc)

func _counter_chip(oid: String, reason: String, good: bool) -> Control:
	var locked := not A.is_unlocked(oid)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(364, 70)
	var bg := Color(0.88, 0.96, 0.8) if good else Color(0.98, 0.88, 0.82)
	var bd := Color(0.45, 0.7, 0.3) if good else Color(0.82, 0.42, 0.3)
	pc.add_theme_stylebox_override("panel", sb(bg, bd, 12, 2))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	pc.add_child(hb)
	var ic := Icon.new()
	ic.id = oid
	ic.pending = locked
	ic.custom_minimum_size = Vector2(56, 56)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ic)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	hb.add_child(vb)
	if true:
		vb.add_child(lbl(A.name_of(oid) + ("（未解锁 · %s）" % A.short_hint(oid) if locked else ""), 18, INK, true))
		vb.add_child(lbl(reason, 16, INK2, false, 270))
		pc.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pc.tooltip_text = "点击查看 " + A.name_of(oid)
		pc.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:
					pc.set_meta("down", true)
				elif pc.get_meta("down", false):
					pc.set_meta("down", false)
					if Rect2(Vector2.ZERO, pc.size).has_point(e.position):
						_goto(oid))
		pc.mouse_entered.connect(func(): pc.modulate = Color(1.06, 1.06, 1.0))
		pc.mouse_exited.connect(func(): pc.modulate = Color.WHITE)
	return pc

# ---------------- 输入 ----------------
func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed):
		return
	var k: int = e.keycode
	if k == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()
		return
	if k == KEY_BRACKETLEFT or k == KEY_BRACKETRIGHT:
		var keys: Array = []
		for tb in A.TABS:
			keys.append(tb[0])
		var i: int = keys.find(tab) + (1 if k == KEY_BRACKETRIGHT else -1)
		_set_tab(keys[posmod(i, keys.size())])
		G.play("click")
		return
	if tab != "counter" and not ids.is_empty():
		var i2 := ids.find(sel)
		var step := 0
		if k == KEY_RIGHT: step = 1
		elif k == KEY_LEFT: step = -1
		elif k == KEY_DOWN: step = 3
		elif k == KEY_UP: step = -3
		if step != 0:
			var ni := clampi(i2 + step, 0, ids.size() - 1)
			_show_detail(ids[ni])
			G.play("click")

func _process(delta: float) -> void:
	t += delta

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	var o := G.off()
	draw_rect(Rect2(-o.x, -o.y, 1280 + o.x * 2.0, 720 + o.y * 2.0), Color(0.04, 0.1, 0.02, 0.5))
	draw_rect(Rect2(-o.x, -o.y, 1280 + o.x * 2.0, 84 + o.y), Color(0.3, 0.19, 0.08, 0.92))
	draw_rect(Rect2(-o.x, 80, 1280 + o.x * 2.0, 6), Color(0.2, 0.12, 0.05))

# ---------------- 自定义控件 ----------------
class Icon extends Control:
	const A = preload("res://scripts/almanac_data.gd")
	const UI2 = preload("res://scripts/ui.gd")
	var id := ""
	var locked := false
	var pending := false
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(sb2(), r)
		A.draw_entry(self, id, r.grow(-4), 0.0, locked)
		if pending:
			UI2.draw_padlock(self, Vector2(size.x - 11, 12), 0.7)
	func sb2() -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.72, 0.86, 0.55, 0.55)
		s.set_corner_radius_all(10)
		return s

class Bar extends Control:
	var ratio := -1.0
	var col := Color(0.45, 0.72, 0.3)
	func _draw() -> void:
		if ratio < 0.0:
			return
		var r := Rect2(Vector2(0, 2), Vector2(size.x, size.y - 4))
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.45, 0.33, 0.2, 0.35)
		bg.set_corner_radius_all(7)
		draw_style_box(bg, r)
		var w := maxf(10.0, r.size.x * clampf(ratio, 0.0, 1.0))
		var fg := StyleBoxFlat.new()
		fg.bg_color = col
		fg.set_corner_radius_all(7)
		draw_style_box(fg, Rect2(r.position, Vector2(w, r.size.y)))
		draw_rect(Rect2(r.position + Vector2(5, 2), Vector2(maxf(0.0, w - 10.0), 3)), Color(1, 1, 1, 0.35))

class Card extends Control:
	signal picked(id: String)
	const A = preload("res://scripts/almanac_data.gd")
	const UI2 = preload("res://scripts/ui.gd")
	var id := ""
	var locked := false
	var pending := false
	var hover := false
	var owner_ui = null
	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	func _ready() -> void:
		mouse_entered.connect(func():
			hover = true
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
		var selected: bool = owner_ui != null and owner_ui.sel == id
		var s := StyleBoxFlat.new()
		s.bg_color = Color(1.0, 0.95, 0.75) if (selected or hover) else Color(0.9, 0.82, 0.6)
		s.border_color = Color(0.95, 0.65, 0.1) if selected else Color(0.55, 0.38, 0.18)
		s.set_border_width_all(5 if selected else 3)
		s.set_corner_radius_all(14)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var area := Rect2(10, 10, size.x - 20, 84)
		var gs := StyleBoxFlat.new()
		gs.bg_color = Color(0.66, 0.84, 0.5, 0.85)
		gs.set_corner_radius_all(10)
		draw_style_box(gs, area)
		var ph: float = 0.0
		if hover and owner_ui != null:
			ph = float(owner_ui.t) * 1.5
		A.draw_entry(self, id, area.grow(-4), ph, locked)
		var nm := A.name_of(id)
		if pending:
			# v2.1：未解锁也显示真身和名字，右上角挂锁 + 底部写怎么获得
			UI2.draw_padlock(self, Vector2(area.end.x - 12, area.position.y + 13), 0.85)
			draw_string(G.font_bold, Vector2(0, 112), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16 if nm.length() <= 5 else 13, Color(0.35, 0.22, 0.08))
			draw_string(G.font_bold, Vector2(0, 129), A.short_hint(id), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.7, 0.36, 0.05))
		else:
			var fs := 18 if nm.length() <= 5 else 15
			draw_string(G.font_bold, Vector2(0, 124), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, Color(0.35, 0.22, 0.08))

class Stage extends Control:
	signal boss_skill_changed(idx: int)
	const A = preload("res://scripts/almanac_data.gd")
	const UI2 = preload("res://scripts/ui.gd")
	const DEMO = preload("res://scripts/almanac_demo.gd")
	const PEST_DEMO = preload("res://scripts/almanac_pest_demo.gd")
	var id := ""
	var locked := false
	var pending := false
	var t := 0.0
	var click_t := -1.0
	var demo_t := 0.0          # v2.5.5 植物弹道 + v2.5.9 全害虫/首领技能演示计时
	var demo_hit := 0.0
	var last_id := ""
	var boss_skill_idx := 0
	func _init() -> void:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		clip_contents = true
	func select_boss_skill(idx: int) -> void:
		boss_skill_idx = posmod(idx, 3)
		click_t = 0.0
		demo_t = 0.01
		demo_hit = 0.0
		boss_skill_changed.emit(boss_skill_idx)
		G.play(PEST_DEMO.demo_sound(id, "boss", boss_skill_idx), 0.05)
	func trigger_demo() -> void:
		var kind := A.kind_of(id)
		if kind == "boss":
			select_boss_skill(boss_skill_idx + 1)
			return
		click_t = 0.0
		demo_t = 0.01
		demo_hit = 0.0
		G.play(DEMO.demo_sound(id, kind, boss_skill_idx), 0.05)
	func _process(delta: float) -> void:
		t += delta
		var kind := A.kind_of(id)
		if id != last_id:
			last_id = id
			var cli_dt := G.arg_value("--almanac-demo-t", "")
			demo_t = (float(cli_dt) if cli_dt != "" else 0.01) if not locked else 0.0
			demo_hit = 0.0
		if click_t >= 0.0:
			click_t += delta
			if click_t > 0.65:
				click_t = -1.0
		if not locked and (kind == "pest" or kind == "boss"):
			var dur := PEST_DEMO.demo_duration(kind)
			demo_t += delta
			if demo_t >= dur:
				demo_t = fmod(demo_t, dur) + 0.01
				if kind == "boss":
					boss_skill_idx = (boss_skill_idx + 1) % 3
					boss_skill_changed.emit(boss_skill_idx)
		elif demo_t > 0.0:
			demo_t += delta
			if demo_t > DEMO.DEMO_DURATION:
				demo_t = 0.0
		demo_hit = maxf(0.0, demo_hit - delta * 2.2)
		queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not locked:
			trigger_demo()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.72, 0.9, 0.98)
		s.border_color = Color(0.5, 0.33, 0.15)
		s.set_border_width_all(5)
		s.set_corner_radius_all(20)
		draw_style_box(s, r)
		var g := StyleBoxFlat.new()
		g.bg_color = Color(0.52, 0.76, 0.34)
		g.set_corner_radius_all(14)
		draw_style_box(g, Rect2(7, size.y * 0.6, size.x - 14, size.y * 0.4 - 7))
		for i in 4:
			var tx := 22.0 + float(i) * (size.x - 44.0) / 4.0
			var tile := StyleBoxFlat.new()
			tile.bg_color = Color(0.58, 0.82, 0.4) if i % 2 == 0 else Color(0.5, 0.74, 0.33)
			tile.set_corner_radius_all(8)
			draw_style_box(tile, Rect2(tx, size.y * 0.7, (size.x - 44.0) / 4.0 - 4.0, size.y * 0.22))
		draw_circle(Vector2(size.x - 40, 38), 20, Color(1, 0.95, 0.6, 0.55))
		var key := A.sprite_key(id)
		var kind := A.kind_of(id)
		var is_plant := (kind == "plant")
		var is_enemy := (kind == "pest" or kind == "boss")
		# 植物演示偏左，害虫/首领演示偏右（面朝左侧目标植物），道具居中
		var floor_y := size.y * 0.8
		var area := Rect2(26, 22, size.x - 52, size.y * 0.74 - 22)
		if is_plant:
			area = Rect2(14, 24, size.x * 0.54, size.y * 0.72 - 24)
		elif kind == "pest":
			area = Rect2(size.x * 0.44, floor_y - 118.0, size.x * 0.50, 122.0)
		elif kind == "boss":
			area = Rect2(size.x * 0.36, floor_y - 122.0, size.x * 0.58, 126.0)
		var cx := area.position.x + area.size.x * 0.5
		if not locked and is_enemy:
			PEST_DEMO.draw_bg(self, id, kind, area, size, floor_y, t, demo_t, boss_skill_idx)
		var phase := 0.0
		var atk := -1
		var extra := 1.0
		var bob := 0.0
		if not locked:
			if is_plant:
				phase = t * G.ANIM_FPS
				var cyc := fmod(t, 3.2)
				var na := G.spr_atk_frames(key)
				if click_t >= 0.0:
					var f := int(click_t * G.ANIM_FPS)
					atk = f if f < na else -1
				elif cyc > 2.4 and na > 0:
					var f2 := int((cyc - 2.4) * G.ANIM_FPS)
					atk = f2 if f2 < na else -1
					if demo_t <= 0.0:
						demo_t = 0.01
			elif is_enemy:
				phase = t * (15.0 if (id == "ant" or id == "caterpillar_small") else 12.0)
			elif id == "dewdrop":
				extra = 1.0 + sin(t * 4.0) * 0.06
				bob = sin(t * 2.4) * 4.0
			else:
				bob = sin(t * 2.4) * 2.0
		var pst := {}
		if not locked and is_enemy:
			pst = PEST_DEMO.get_state(id, kind, t, demo_t, boss_skill_idx)
		var off: Vector2 = pst.get("offset", Vector2.ZERO)
		var sc_v: Vector2 = pst.get("scale", Vector2.ONE)
		var rot: float = float(pst.get("rot", 0.0))
		var alpha: float = float(pst.get("alpha", 1.0))
		var tint: Color = pst.get("tint", Color.WHITE)
		var flip_x: bool = bool(pst.get("flip_x", false))
		var hide_main: bool = bool(pst.get("hide_main", false))
		var sh_sc: float = float(pst.get("shadow_scale", 1.0))
		var spr_ov: String = str(pst.get("spr", ""))
		var pivot := Vector2(cx + off.x, floor_y + off.y)
		if not hide_main:
			var sh_w := (52.0 if is_plant else (50.0 if kind == "pest" else 64.0)) * sh_sc
			G.draw_shadow(self, Vector2(cx + off.x, floor_y), sh_w, 10.5 * sh_sc, 0.45 * alpha)
			var sx := sc_v.x * (-1.0 if flip_x else 1.0)
			var sy := sc_v.y
			if click_t >= 0.0 and click_t < 0.45:
				var k := sin(click_t / 0.45 * PI) * 0.12
				sx *= (1.0 + k)
				sy *= (1.0 - k)
			if not is_equal_approx(sx, 1.0) or not is_equal_approx(sy, 1.0) or not is_equal_approx(rot, 0.0):
				var xf := Transform2D(rot, Vector2(sx, sy), 0.0, Vector2.ZERO)
				xf.origin = pivot - xf.basis_xform(pivot)
				draw_set_transform_matrix(xf)
			var tgt := area
			tgt.position += Vector2(off.x, off.y + bob)
			if is_enemy and not locked:
				var draw_key := spr_ov if spr_ov != "" else key
				var ex := extra * (0.62 if (id == "caterpillar_small" and spr_ov == "") else 1.0)
				G.draw_spr_fit(self, draw_key, tgt, phase, Color(tint.r, tint.g, tint.b, alpha), atk, ex)
			else:
				A.draw_entry(self, id, tgt, phase, locked, atk, extra)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		if not locked and is_plant:
			DEMO.draw_plant_demo(self, id, area, size, floor_y, t, demo_t)
		elif not locked and is_enemy:
			PEST_DEMO.draw_fg(self, id, kind, area, size, floor_y, t, demo_t, boss_skill_idx, pending)
		elif not locked and demo_t > 0.0:
			DEMO.draw_other_demo(self, id, kind, cx, floor_y, demo_t)
		var hint := "点击演示技能与弹道" if is_plant else ("点击重放技能演示" if kind == "pest" else ("点击切换招式 · 下方可直选" if kind == "boss" else "点一下试试效果"))
		draw_string(G.font, Vector2(0, size.y - 12), hint, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14 if kind == "boss" else 15, Color(0.2, 0.35, 0.1, 0.85))
		if pending:
			UI2.draw_lock_badge(self, Vector2(size.x * 0.5, 22), A.short_hint(id), 15)

class Matrix extends Control:
	signal hovered(plant: String, pest: String)
	signal picked(plant: String, pest: String)
	const A = preload("res://scripts/almanac_data.gd")
	const UI2 = preload("res://scripts/ui.gd")
	const CELL := Vector2(42, 42)   # v2.0：40×40 的矩阵，可以上下左右滚动
	var hscroll := 0.0
	var dragging := false
	var lpress := false
	var ldrag := false
	var lstart := Vector2.ZERO
	var vel := Vector2.ZERO
	var fling := Vector2.ZERO
	var last_us := 0
	const HEAD := 68.0
	const LEFT := 66.0
	var scroll := 0.0
	var rows: Array = []
	var cols: Array = []
	var hr := -1
	var hc := -1
	func _init() -> void:
		rows = A.ids_of("plant")
		cols = A.ids_of("pest") + A.ids_of("boss")
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_exited.connect(func():
			hr = -1
			hc = -1
			hovered.emit("", "")
			queue_redraw())
	func _cell_at(p: Vector2) -> Vector2i:
		var c := int(floor((p.x - LEFT + hscroll) / CELL.x))
		if p.x < LEFT:
			return Vector2i(-1, -1)
		if p.y < HEAD:
			return Vector2i(-1, -1)
		var r := int(floor((p.y - HEAD + scroll) / CELL.y))
		if c < 0 or c >= cols.size() or r < 0 or r >= rows.size():
			return Vector2i(-1, -1)
		return Vector2i(c, r)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseMotion:
			var ce := _cell_at(e.position)
			if ce.x != hc or ce.y != hr:
				hc = ce.x
				hr = ce.y
				queue_redraw()
				if hr >= 0:
					hovered.emit(rows[hr], cols[hc])
				else:
					hovered.emit("", "")
		if e is InputEventMouseMotion and dragging:
			_scroll_by(-e.relative.x, -e.relative.y)
		# v2.1：左键 / 手指按住拖动滚动（超过 10 像素才算拖动，否则算点选），松手有惯性
		if e is InputEventMouseMotion and lpress:
			if not ldrag and e.position.distance_to(lstart) > 10.0:
				ldrag = true
			if ldrag:
				_scroll_by(-e.relative.x, -e.relative.y)
				var now := Time.get_ticks_usec()
				var dt := maxf(0.004, float(now - last_us) / 1000000.0)
				vel = vel.lerp(-e.relative / dt, 0.5)
				last_us = now
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
			dragging = e.pressed
		if e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP):
			var d := CELL.y * 1.5 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -CELL.y * 1.5
			if e.shift_pressed:
				_scroll_by(d, 0.0)
			else:
				_scroll_by(0.0, d)
			accept_event()
		elif e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_LEFT or e.button_index == MOUSE_BUTTON_WHEEL_RIGHT):
			_scroll_by(CELL.x * 1.5 if e.button_index == MOUSE_BUTTON_WHEEL_RIGHT else -CELL.x * 1.5, 0.0)
			accept_event()
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				lpress = true
				ldrag = false
				lstart = e.position
				vel = Vector2.ZERO
				fling = Vector2.ZERO
				last_us = Time.get_ticks_usec()
			else:
				if lpress and not ldrag:
					var ce2 := _cell_at(e.position)
					if ce2.x >= 0:
						picked.emit(rows[ce2.y], cols[ce2.x])
				elif ldrag and Time.get_ticks_usec() - last_us < 120000 and vel.length() > 120.0:
					fling = vel
				lpress = false
				ldrag = false
	func _process(delta: float) -> void:
		if lpress or fling.length() < 30.0:
			return
		var b := Vector2(hscroll, scroll)
		_scroll_by(fling.x * delta, fling.y * delta)
		if b.is_equal_approx(Vector2(hscroll, scroll)):
			fling = Vector2.ZERO
		fling *= exp(-3.2 * delta)
	func _scroll_by(dx: float, dy: float) -> void:
		var my := maxf(0.0, float(rows.size()) * CELL.y - (size.y - HEAD))
		var mxx := maxf(0.0, float(cols.size()) * CELL.x - (size.x - LEFT - 8.0))
		scroll = clampf(scroll + dy, 0.0, my)
		hscroll = clampf(hscroll + dx, 0.0, mxx)
		queue_redraw()
	func _draw() -> void:
		if G.arg_value("--matrix-hscroll", "") != "":
			hscroll = float(G.arg_value("--matrix-hscroll", "0"))
		if G.arg_value("--matrix-scroll", "") != "":
			scroll = float(G.arg_value("--matrix-scroll", "0"))
		for r in rows.size():
			var ry := HEAD + float(r) * CELL.y - scroll
			if ry + CELL.y < HEAD - 2.0 or ry > size.y:
				continue
			var rr := Rect2(2, ry + 2, LEFT - 6, CELL.y - 4)
			var lk2 := false
			var bgs2 := StyleBoxFlat.new()
			bgs2.bg_color = Color(1.0, 0.9, 0.5, 0.7) if r == hr else Color(0.72, 0.86, 0.55, 0.5)
			bgs2.set_corner_radius_all(10)
			draw_style_box(bgs2, rr)
			A.draw_entry(self, rows[r], rr.grow(-3), 0.0, lk2)
			if not A.is_unlocked(rows[r]):
				UI2.draw_padlock(self, Vector2(rr.end.x - 8, rr.position.y + 9), 0.55)
			for c in cols.size():
				var rc := Rect2(LEFT + float(c) * CELL.x - hscroll + 2, ry + 2, CELL.x - 4, CELL.y - 4)
				if rc.position.x < LEFT - 2.0 or rc.position.x > size.x:
					continue
				var s := StyleBoxFlat.new()
				s.set_corner_radius_all(8)
				var open := true
				var pr: Dictionary = A.pair_between(rows[r], cols[c]) if open else {"win": ""}
				var win := str(pr["win"])
				if not open:
					s.bg_color = Color(0.62, 0.58, 0.5, 0.55)
				elif win == "plant":
					s.bg_color = Color(0.5, 0.78, 0.38)
				elif win == "pest":
					s.bg_color = Color(0.9, 0.5, 0.4)
				else:
					s.bg_color = Color(0.9, 0.84, 0.66, 0.6)
				if r == hr or c == hc:
					s.bg_color = s.bg_color.lightened(0.18)
				if r == hr and c == hc:
					s.border_color = Color(0.95, 0.6, 0.1)
					s.set_border_width_all(3)
				draw_style_box(s, rc)
				var ctr := rc.get_center()
				if not open:
					draw_string(G.font_bold, Vector2(rc.position.x, ctr.y + 8), "?", HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, 22, Color(0.3, 0.25, 0.15, 0.7))
				elif win == "plant":
					draw_polyline(PackedVector2Array([ctr + Vector2(-9, 1), ctr + Vector2(-3, 8), ctr + Vector2(10, -8)]), Color(1, 1, 1), 4.0, true)
				elif win == "pest":
					draw_line(ctr + Vector2(-8, -8), ctr + Vector2(8, 8), Color(1, 1, 1), 4.0, true)
					draw_line(ctr + Vector2(8, -8), ctr + Vector2(-8, 8), Color(1, 1, 1), 4.0, true)
		# 表头固定在上方
		draw_rect(Rect2(0, 0, size.x, HEAD), Color(0.96, 0.9, 0.72))
		for c in cols.size():
			var cr := Rect2(LEFT + float(c) * CELL.x - hscroll + 3, 2, CELL.x - 6, HEAD - 6)
			if cr.position.x < LEFT - 2.0 or cr.position.x > size.x:
				continue
			var lk := false
			var hl: bool = c == hc
			var bgs := StyleBoxFlat.new()
			bgs.bg_color = Color(1.0, 0.9, 0.5, 0.7) if hl else Color(0.72, 0.86, 0.55, 0.5)
			bgs.set_corner_radius_all(10)
			draw_style_box(bgs, cr)
			A.draw_entry(self, cols[c], cr.grow(-3), 0.0, lk)
			if not A.is_unlocked(cols[c]):
				UI2.draw_padlock(self, Vector2(cr.end.x - 7, cr.position.y + 9), 0.55)
		# 左上角提示
		draw_string(G.font, Vector2(2, 24), "拖动/滚轮", HORIZONTAL_ALIGNMENT_CENTER, LEFT - 4, 13, Color(0.4, 0.3, 0.15))
		draw_string(G.font, Vector2(2, 44), "Shift↔", HORIZONTAL_ALIGNMENT_CENTER, LEFT - 4, 13, Color(0.4, 0.3, 0.15))
		var mxx := float(cols.size()) * CELL.x - (size.x - LEFT - 8.0)
		if mxx > 0.0:
			var tw := (size.x - LEFT) * (size.x - LEFT) / (float(cols.size()) * CELL.x)
			var tx := LEFT + (size.x - LEFT - tw) * (hscroll / mxx)
			draw_rect(Rect2(LEFT, size.y - 14, size.x - LEFT, 12), Color(0.35, 0.22, 0.1, 0.25))
			draw_rect(Rect2(tx, size.y - 14, tw, 12), Color(0.86, 0.64, 0.28))
		var mx := float(rows.size()) * CELL.y - (size.y - HEAD)
		if mx > 0.0:
			var th := (size.y - HEAD) * (size.y - HEAD) / (float(rows.size()) * CELL.y)
			var ty := HEAD + (size.y - HEAD - th) * (scroll / mx)
			draw_rect(Rect2(size.x - 14, HEAD, 12, size.y - HEAD), Color(0.35, 0.22, 0.1, 0.25))
			draw_rect(Rect2(size.x - 14, ty, 12, th), Color(0.86, 0.64, 0.28))

func _detail_tail_space() -> void:
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 12)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_vb.add_child(sp)
