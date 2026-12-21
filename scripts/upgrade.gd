extends Control
# 植物升级：用花种提升已拥有植物的攻击/产出速度和生命
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")

const UI = preload("res://scripts/ui.gd")
const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

var main = null
var on_close: Callable
var t := 0.0

func _header(title: String) -> void:
	UI.header(self, title, func():
		if on_close.is_valid():
			on_close.call())

static func card_box(bg: Color = Color(0.96, 0.9, 0.72), border: Color = Color(0.5, 0.33, 0.15)) -> StyleBox:
	# v1.2：统一成木框卡片（选中 = 金色木框，未拥有/未达成 = 灰色）
	if border.r > 0.7 and border.g > 0.5:
		return UI.wood("wood_card_sel").duplicate()
	if bg.r < 0.8 and absf(bg.r - bg.g) < 0.06:
		return UI.wood("wood_card_off").duplicate()
	return UI.wood("wood_card").duplicate()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	var o := G.off()
	draw_rect(Rect2(-o, Vector2(1280, 720) + o * 2.0), Color(0.05, 0.08, 0.03, 0.45))

var sel := ""
var grid: GridContainer
var detail: VBoxContainer
var seeds_lbl: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_header("植物升级")
	seeds_lbl = UI.label("", 24, Color(1, 0.95, 0.6), true, 6)
	var seeds_bar := UI.coin_row(seeds_lbl, 28, true)
	seeds_bar.position = Vector2(0, 92)
	seeds_bar.size = Vector2(1280, 36)
	add_child(seeds_bar)
	var sc := ScrollContainer.new()
	sc.position = Vector2(40, 140)
	sc.size = Vector2(720, 560)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)
	add_child(sc)
	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	var side := PanelContainer.new()
	side.position = Vector2(790, 140)
	side.custom_minimum_size = Vector2(450, 540)
	var sb := card_box()
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 16
	side.add_theme_stylebox_override("panel", sb)
	add_child(side)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 10)
	side.add_child(detail)
	for id in D.PLANT_ORDER:
		if G.has_plant(id) and id != "chili":
			sel = id
			break
	_rebuild()

func _rebuild() -> void:
	seeds_lbl.text = "花种：%d　（每升 1 级：攻击/产出速度 +12%%，生命 +15%%；通关拿星、每日挑战、成就都能获得花种）" % G.seeds
	for c in grid.get_children():
		c.queue_free()
	for id in D.PLANT_ORDER:
		grid.add_child(_cell(id))
	for c in detail.get_children():
		c.queue_free()
	if sel == "":
		detail.add_child(UI.label("还没有可以升级的植物", 24, INK2))
		return
	detail.add_child(UI.label(A.name_of(sel), 36, Color(0.45, 0.25, 0.08), true))
	var tier := G.upg_tier(sel)
	var pips := UI.label("★".repeat(tier) + "☆".repeat(G.UPG_MAX - tier), 40, Color(1, 0.72, 0.1), true)
	detail.add_child(pips)
	var cur := "当前：速度 +%d%%　生命 +%d%%" % [int(round((G.upg_rate(sel) - 1.0) * 100.0)), int(round((G.upg_hp(sel) - 1.0) * 100.0))]
	detail.add_child(UI.label(cur, 22, INK, true))
	if tier < G.UPG_MAX:
		var nx := "下一级：速度 +%d%%　生命 +%d%%" % [int(round(0.12 * float(tier + 1) * 100.0)), int(round(0.15 * float(tier + 1) * 100.0))]
		detail.add_child(UI.label(nx, 22, Color(0.3, 0.55, 0.15), true))
		var cost := G.upg_cost(sel)
		var b := UI.button("升级（花种 %d）" % cost, Vector2(300, 64), 26)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not G.has_plant(sel):
			b.text = "获得后才能升级"
			b.disabled = true
			b.modulate = Color(0.7, 0.7, 0.7)
			detail.add_child(UI.label("未解锁 · " + A.lock_hint(sel), 20, Color(0.75, 0.38, 0.05), true))
		elif G.seeds < cost:
			b.disabled = true
			b.modulate = Color(0.7, 0.7, 0.7)
		b.pressed.connect(func():
			if G.try_upgrade(sel):
				G.play("unlock", 0.0)
				_rebuild())
		detail.add_child(b)
	else:
		detail.add_child(UI.label("已满级！", 28, Color(0.85, 0.5, 0.05), true))
	var role := UI.label(A.role_of(sel), 18, INK2)
	role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role.custom_minimum_size = Vector2(400, 0)
	detail.add_child(role)
	var pv := PlantPreview.new()
	pv.id = sel
	pv.custom_minimum_size = Vector2(400, 150)
	detail.add_child(pv)

func _cell(id: String) -> Control:
	var own := G.has_plant(id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(132, 132)
	b.focus_mode = Control.FOCUS_NONE
	var col := Color(0.98, 0.93, 0.72) if own else Color(0.6, 0.58, 0.55)
	if id == sel:
		col = Color(1.0, 0.97, 0.6)
	var sb := card_box(col, Color(0.9, 0.6, 0.1) if id == sel else Color(0.5, 0.33, 0.15))
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, sb)
	var ic := PlantPreview.new()
	ic.id = id
	ic.pending = not own
	ic.small = true
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	if id != "chili":
		# v2.1：没获得的植物也能点开看升级数值（获得后才能真正升级）
		b.pressed.connect(func():
			sel = id
			G.play("click")
			_rebuild())
	else:
		b.disabled = true
	return b

class PlantPreview extends Control:
	const A2 = preload("res://scripts/almanac_data.gd")
	const UI3 = preload("res://scripts/ui.gd")
	var id := ""
	var locked := false
	var small := false
	var pending := false
	var t := 0.0
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2(8, 4), size - Vector2(16, 34 if small else 8))
		A2.draw_entry(self, id, r, t, locked)
		if small:
			var f: Font = G.font_bold
			var nm := A2.name_of(id) if not locked else "？？？"
			if pending:
				UI3.draw_padlock(self, Vector2(18, 18), 0.75)
			draw_string(f, Vector2(0, size.y - 10), nm, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(0.35, 0.22, 0.08))
			var tr := G.upg_tier(id)
			for j in tr:
				var c := Vector2(size.x - 16 - j * 16, 16)
				draw_circle(c, 7, Color(0.45, 0.25, 0.05))
				draw_circle(c, 5.5, Color(1.0, 0.82, 0.2))

