extends Control
# v1.2 植物皮肤：用花种解锁，给植物换颜色（战斗、图鉴、选关预览都会用上）
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")
const UI = preload("res://scripts/ui.gd")
const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

var main = null
var on_close: Callable
var t := 0.0
var sel := ""
var grid: GridContainer
var detail: VBoxContainer
var seeds_lbl: Label

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	var o := G.off()
	draw_rect(Rect2(-o, Vector2(1280, 720) + o * 2.0), Color(0.05, 0.08, 0.03, 0.45))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	UI.header(self, "植物皮肤", func():
		if on_close.is_valid():
			on_close.call())
	seeds_lbl = UI.label("", 23, Color(1, 0.95, 0.6), true, 6)
	var seeds_bar := UI.coin_row(seeds_lbl, 28, true)
	seeds_bar.position = Vector2(0, 76)   # GB-56：上移 16px，避开左侧面板右上角的装饰绿叶
	seeds_bar.size = Vector2(1280, 36)
	add_child(seeds_bar)
	var left := PanelContainer.new()
	left.position = Vector2(28, 136)
	left.size = Vector2(700, 566)
	left.add_theme_stylebox_override("panel", UI.wood("wood_panel"))
	add_child(left)
	UI.leaf_deco(left)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)
	sc.custom_minimum_size = Vector2(640, 520)
	left.add_child(sc)
	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	var side := PanelContainer.new()
	side.position = Vector2(748, 136)
	side.size = Vector2(504, 566)
	side.custom_minimum_size = Vector2(504, 566)
	side.clip_contents = true
	side.add_theme_stylebox_override("panel", UI.wood("wood_panel", 20.0))
	# GB-56：木框厚度约 40px，底部内容边距加大，避免底部说明文字压在木框上
	var ssb: StyleBox = side.get_theme_stylebox("panel").duplicate()
	ssb.content_margin_bottom = 52.0
	side.add_theme_stylebox_override("panel", ssb)
	add_child(side)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 6)
	side.add_child(detail)
	sel = G.arg_value("--skin-sel", "")
	if sel == "" or not D.PLANTS.has(sel):
		for id in D.PLANT_ORDER:
			if G.has_plant(id) or G.has_arg("--force-unlock"):
				sel = id
				break
	_rebuild()

func _own(id: String) -> bool:
	return G.has_plant(id) or G.has_arg("--force-unlock")

func _rebuild() -> void:
	seeds_lbl.text = "花种：%d　（皮肤只改变外观，不影响强弱；通关拿星、每日/每周挑战、成就都能获得花种）" % G.seeds
	for c in grid.get_children():
		c.queue_free()
	for id in D.PLANT_ORDER:
		grid.add_child(_cell(id))
	for c in detail.get_children():
		c.queue_free()
	if sel == "":
		detail.add_child(UI.label("还没有植物", 24, INK2))
		return
	detail.add_child(UI.label(A.name_of(sel), 30, Color(0.45, 0.25, 0.08), true))
	var pv := SkinPreview.new()
	pv.id = sel
	pv.skin = G.skin_of(sel)
	pv.big = true
	pv.custom_minimum_size = Vector2(440, 134)
	detail.add_child(pv)
	var cur := G.skin_of(sel)
	var ssc := ScrollContainer.new()
	ssc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ssc.custom_minimum_size = Vector2(448, 170)   # GB-56：给下方「当前：…」「点皮肤：…」两行说明留出空间，避免被面板底部裁切
	ssc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(ssc)
	detail.add_child(ssc)
	var gr := GridContainer.new()
	gr.columns = 5
	gr.add_theme_constant_override("h_separation", 6)
	gr.add_theme_constant_override("v_separation", 6)
	ssc.add_child(gr)
	for sd in D.SKINS:
		var sid: String = sd["id"]
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		var b := Button.new()
		b.custom_minimum_size = Vector2(80, 82)
		b.focus_mode = Control.FOCUS_NONE
		var st := UI.wood("wood_card_sel" if sid == cur else "wood_card")
		for k in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(k, st)
		var ic := SkinPreview.new()
		ic.id = sel
		ic.skin = sid
		# v2.1：没买的皮肤也直接显示上色后的样子，右上角挂锁
		ic.locked = false
		ic.pending = not G.owns_skin(sel, sid)
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		b.pressed.connect(func(): _pick(sid))
		vb.add_child(b)
		var nm := str(sd["name"])
		if not G.owns_skin(sel, sid):
			nm += " %d种" % int(sd["cost"])
		var l := UI.label(nm, 16, INK, true)
		vb.add_child(l)
		gr.add_child(vb)
	var sdef: Dictionary = D.skin_def(cur)
	var dl := UI.label("当前：%s —— %s" % [sdef["name"], sdef["desc"]], 18, INK2)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.custom_minimum_size = Vector2(440, 0)
	detail.add_child(dl)
	var tip := UI.label("点皮肤：已拥有就换上；没拥有就用花种解锁。", 16, INK2)
	if not _own(sel):
		tip.text = "还没获得这株植物（%s），获得后才能解锁和换皮肤。" % A.lock_hint(sel)
		tip.add_theme_color_override("font_color", Color(0.7, 0.36, 0.05))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(440, 0)
	detail.add_child(tip)

func _pick(sid: String) -> void:
	if not _own(sel):
		G.play("deny", 0.1)
		return
	if G.owns_skin(sel, sid):
		G.skin_sel[sel] = sid
		G.save_game()
		G.play("click")
		_rebuild()
		return
	var d: Dictionary = D.skin_def(sid)
	var cost := int(d["cost"])
	var p: Control
	if G.seeds < cost:
		p = UI.panel("花种不够", "解锁「%s」需要 %d 颗花种，现在有 %d 颗。" % [d["name"], cost, G.seeds], [["知道了", Callable()]], null, true)
	else:
		p = UI.panel("解锁皮肤？", "用 %d 颗花种给 %s 解锁「%s」皮肤？" % [cost, A.name_of(sel), d["name"]], [["解锁", func():
			if G.buy_skin(sel, sid):
				G.play("unlock", 0.0)
			_rebuild()], ["再想想", Callable()]], null, true)
	add_child(p)

func _cell(id: String) -> Control:
	var own := _own(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(120, 124)
	b.focus_mode = Control.FOCUS_NONE
	var st := UI.wood("wood_card_sel" if id == sel else ("wood_card" if own else "wood_card_off"))
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, st)
	var ic := SkinPreview.new()
	ic.id = id
	ic.skin = G.skin_of(id)
	ic.pending = not own
	ic.label = true
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	# v2.1：没获得的植物也能点开看皮肤效果（只是不能解锁/换上）
	b.pressed.connect(func():
		sel = id
		G.play("click")
		_rebuild())
	return b

class SkinPreview extends Control:
	const A2 = preload("res://scripts/almanac_data.gd")
	const UI3 = preload("res://scripts/ui.gd")
	var id := ""
	var skin := "base"
	var locked := false
	var label := false
	var big := false
	var pending := false
	var t := 0.0
	func _ready() -> void:
		if not locked:
			material = G.skin_mat(skin)
		if label:
			# 名字用子节点 Label 显示，不受皮肤着色器影响
			var l := Label.new()
			l.text = A2.name_of(id) if not locked else "？？？"
			l.add_theme_font_override("font", G.font_bold)
			l.add_theme_font_size_override("font_size", 16)
			l.add_theme_color_override("font_color", Color(0.35, 0.22, 0.08))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			l.offset_top = -30
			l.offset_bottom = -4
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(l)
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2(10, 8), size - Vector2(20, 36 if label else 16))
		if big:
			G.draw_shadow(self, Vector2(size.x * 0.5, size.y - 14), 70.0, 12.0, 0.45)
		A2.draw_entry(self, id, r, t * G.ANIM_FPS if big else 0.0, locked)
		if locked and not label:
			draw_string(G.font_bold, Vector2(0, size.y * 0.62), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 34, Color(1, 0.95, 0.7, 0.95))
		if pending:
			UI3.draw_padlock(self, Vector2(size.x - 16, 16), 0.75)
