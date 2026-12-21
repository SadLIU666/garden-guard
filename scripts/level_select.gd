extends Control
# 关卡选择：按章节分页的关卡地图

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const ChooseS = preload("res://scripts/choose.gd")
const RewardS = preload("res://scripts/reward.gd")

const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)
const NODE_POS := [Vector2(150, 372), Vector2(380, 252), Vector2(615, 360), Vector2(850, 240), Vector2(1095, 340)]
const CH_NUM := ["第一章", "第二章", "第三章", "第四章", "第五章", "第六章", "第七章", "第八章", "第九章", "第十章", "第十一章", "第十二章", "第十三章"]
# v2.0：10 关的章节用蛇形两排
const NODE_POS10 := [Vector2(130, 205), Vector2(370, 232), Vector2(610, 205), Vector2(850, 232), Vector2(1090, 205),
	Vector2(1090, 362), Vector2(850, 385), Vector2(610, 362), Vector2(370, 385), Vector2(130, 362), Vector2(130, 362)]
const ENDLESS_CH := 4

var main = null
var chapter := -1
var sel := 0
var t := 0.0
var tabs: Array = []
var tab_sc: ScrollContainer = null
var tab_prev_btn: Button = null
var tab_next_btn: Button = null
var info: Control = null
var chap_lbl: Label
var hover_node := -1
var _log: Texture2D = null
var _leaf: Texture2D = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var nxt: int = G.next_level()
	if G.has_arg("--sel"):
		nxt = clampi(int(G.arg_value("--sel", "1")) - 1, 0, D.LEVELS.size())
	if chapter < 0 or chapter >= D.CHAPTERS.size():
		chapter = int(D.level_at(nxt)["ch"])
	sel = nxt if int(D.level_at(nxt)["ch"]) == chapter else _first_of(chapter)
	chap_lbl = UI.label("", 40, Color(1.0, 0.93, 0.4), true, 10)
	chap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	chap_lbl.position = Vector2(28, 12)
	chap_lbl.size = Vector2(470, 58)
	add_child(chap_lbl)
	tab_prev_btn = UI.button_variant("◀", Vector2(40, 40), 18, "secondary")
	tab_prev_btn.position = Vector2(16, 82)
	tab_prev_btn.pressed.connect(func(): _scroll_tabs(-390))
	add_child(tab_prev_btn)
	tab_sc = ScrollContainer.new()
	tab_sc.position = Vector2(62, 80)
	tab_sc.size = Vector2(1156, 48)
	tab_sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	UI.touch_scroll(tab_sc, true)
	add_child(tab_sc)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	tab_sc.add_child(hb)
	for c in D.CHAPTERS.size():
		var b := UI.button_variant("%d %s" % [c + 1, D.CHAPTERS[c]["name"]], Vector2(124, 40), 16, "back")
		var cc := c
		b.pressed.connect(func(): _goto(cc))
		hb.add_child(b)
		tabs.append(b)
	tab_next_btn = UI.button_variant("▶", Vector2(40, 40), 18, "secondary")
	tab_next_btn.position = Vector2(1224, 82)
	tab_next_btn.pressed.connect(func(): _scroll_tabs(390))
	add_child(tab_next_btn)
	var set_b := UI.button_variant("设置", Vector2(122, 48), 20, "secondary")
	UI.attach_btn_icon(set_b, "settings", 24)
	set_b.position = Vector2(796, 16)
	set_b.pressed.connect(func():
		var st = load("res://scripts/settings.gd").new()
		st.on_close = Callable()
		add_child(st))
	add_child(set_b)
	var alm := UI.button_variant("图鉴", Vector2(112, 48), 21, "secondary")
	alm.position = Vector2(928, 16)
	alm.pressed.connect(func(): main.show_almanac("select"))
	add_child(alm)
	var back := UI.button_variant("← 返回", Vector2(122, 48), 21, "back")
	back.position = Vector2(1050, 16)
	back.pressed.connect(func(): main.show_title())
	add_child(back)
	_refresh()

func _first_of(c: int) -> int:
	for i in D.LEVELS.size():
		if int(D.LEVELS[i]["ch"]) == c:
			return i
	return 0

func _chapter_levels(c: int) -> Array:
	var res := []
	for i in D.LEVELS.size():
		if int(D.LEVELS[i]["ch"]) == c:
			res.append(i)
	if c == ENDLESS_CH:
		res.append(D.LEVELS.size())
	return res

func _chapter_open(c: int) -> bool:
	return G.level_open(_first_of(c))

func _goto(c: int) -> void:
	if c < 0 or c >= D.CHAPTERS.size():
		return
	G.play("click")
	chapter = c
	sel = _first_of(c)
	for i in _chapter_levels(c):
		if G.level_open(i) and not G.cleared.has(i) and i < D.LEVELS.size():
			sel = i
			break
	_refresh()

func _scroll_tabs(dx: int) -> void:
	if tab_sc == null:
		return
	G.play("click")
	var max_x := maxi(0, D.CHAPTERS.size() * 130 - int(tab_sc.size.x))
	tab_sc.scroll_horizontal = clampi(tab_sc.scroll_horizontal + dx, 0, max_x)

func _scroll_tab_into_view(c: int) -> void:
	if tab_sc == null:
		return
	var target := c * 130 - int(tab_sc.size.x * 0.5) + 62
	var max_x := maxi(0, D.CHAPTERS.size() * 130 - int(tab_sc.size.x))
	tab_sc.scroll_horizontal = clampi(target, 0, max_x)

func _refresh() -> void:
	chap_lbl.text = "%s · %s" % [CH_NUM[chapter], D.CHAPTERS[chapter]["name"]]
	for c in tabs.size():
		var open_c := _chapter_open(c)
		tabs[c].disabled = not open_c
		if c == chapter:
			var sel_st := UI._box(Color(0.99, 0.82, 0.30), Color(0.58, 0.34, 0.05), true)
			var sel_hv := UI._box(Color(1.0, 0.88, 0.42), Color(0.64, 0.38, 0.06), true)
			tabs[c].add_theme_stylebox_override("normal", sel_st)
			tabs[c].add_theme_stylebox_override("hover", sel_hv)
			tabs[c].add_theme_stylebox_override("pressed", sel_st)
			tabs[c].add_theme_stylebox_override("disabled", sel_st)
			tabs[c].add_theme_color_override("font_color", Color(0.28, 0.14, 0.02))
			tabs[c].add_theme_color_override("font_hover_color", Color(0.22, 0.10, 0.01))
			tabs[c].add_theme_color_override("font_pressed_color", Color(0.25, 0.12, 0.01))
			tabs[c].add_theme_constant_override("outline_size", 0)
		else:
			UI.apply_button_variant(tabs[c], "back" if open_c else "ghost", true)
		tabs[c].modulate = Color.WHITE if open_c else Color(0.75, 0.75, 0.75)
	call_deferred("_scroll_tab_into_view", chapter)
	_build_info()

func _node_pos(k: int) -> Vector2:
	var many := _chapter_levels(chapter).size() > 6
	var base: Vector2 = NODE_POS10[mini(k, 10)] if many else NODE_POS[mini(k, 4)]
	return base + Vector2(0, sin(t * 1.4 + float(k)) * 3.0)

func _node_r(idx: int) -> float:
	var lv: Dictionary = D.level_at(idx)
	var many := _chapter_levels(chapter).size() > 6
	var big: bool = lv.get("finale", false) or D.boss_key(lv) != "" or lv.get("endless", false)
	if many:
		return 46.0 if big else 38.0
	return 56.0 if big else 46.0

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		hover_node = _node_at(e.position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover_node >= 0 else Control.CURSOR_ARROW
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var idx := _node_at(e.position)
		if idx >= 0:
			if idx == sel and G.level_open(idx):
				_start()
			else:
				sel = idx
				G.play("click")
				_build_info()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and e is InputEventKey:
		if e.keycode == KEY_LEFT:
			_goto(chapter - 1)
		elif e.keycode == KEY_RIGHT and _chapter_open(chapter + 1 if chapter + 1 < D.CHAPTERS.size() else chapter):
			_goto(chapter + 1)
		elif e.keycode == KEY_ENTER:
			_start()

func _node_at(p: Vector2) -> int:
	var lvls := _chapter_levels(chapter)
	for k in lvls.size():
		if p.distance_to(_node_pos(k)) < _node_r(lvls[k]) + (22.0 if G.is_touch() else 8.0):
			return lvls[k]
	return -1

func _start() -> void:
	if not G.level_open(sel):
		return
	G.play("click")
	main.start_level(sel)

func _build_info() -> void:
	if info != null:
		info.queue_free()
	var lv: Dictionary = D.level_at(sel)
	var open: bool = G.level_open(sel)
	var pc := PanelContainer.new()
	pc.position = Vector2(20, 470)
	pc.size = Vector2(1240, 238)
	pc.add_theme_stylebox_override("panel", UI.wood("wood_panel", 30.0))
	add_child(pc)
	UI.leaf_deco(pc, true, 0.8)
	info = pc
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 22)
	pc.add_child(hb)
	# 左：名称、说明、规则
	var lvb := VBoxContainer.new()
	lvb.custom_minimum_size = Vector2(500, 0)
	lvb.add_theme_constant_override("separation", 4)
	hb.add_child(lvb)
	var head := "无尽模式 · %s" % lv["name"] if lv.get("endless", false) else "第 %s 关　%s" % [lv["id"], lv["name"]]
	lvb.add_child(ChooseS.lbl(head, 30, INK, true))
	lvb.add_child(ChooseS.lbl(str(lv["sub"]), 18, INK2, false, 490))
	var rules: Array = D.rules_of(lv)
	for r in rules.slice(0, 3):
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 8)
		var chip := _chip(str(r[0]))
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rh.add_child(chip)
		rh.add_child(ChooseS.lbl(str(r[1]), 16, INK2, false, 380))
		lvb.add_child(rh)
	if rules.is_empty():
		lvb.add_child(ChooseS.lbl("普通关卡 · %d 波害虫" % int(lv.get("waves", 0)), 17, INK2))
	# 中：害虫
	var mvb := VBoxContainer.new()
	mvb.custom_minimum_size = Vector2(330, 0)
	mvb.add_theme_constant_override("separation", 6)
	hb.add_child(mvb)
	mvb.add_child(ChooseS.lbl("会遇到的害虫", 20, INK2, true))
	var pg := GridContainer.new()
	pg.columns = 5
	pg.add_theme_constant_override("h_separation", 6)
	pg.add_theme_constant_override("v_separation", 6)
	for pe in ChooseS.level_pests(lv):
		var ic := ChooseS.PestIcon.new()
		ic.id = pe
		ic.custom_minimum_size = Vector2(58, 58)
		pg.add_child(ic)
	mvb.add_child(pg)
	# 右：奖励和开始
	var rvb := VBoxContainer.new()
	rvb.custom_minimum_size = Vector2(320, 0)
	rvb.add_theme_constant_override("separation", 6)
	hb.add_child(rvb)
	var rw: Dictionary = lv.get("reward", {})
	var rh2 := HBoxContainer.new()
	rh2.add_theme_constant_override("separation", 10)
	var ri := RewardIcon.new()
	ri.reward = rw
	ri.done = G.cleared.has(sel)
	ri.custom_minimum_size = Vector2(84, 84)
	rh2.add_child(ri)
	var rtv := VBoxContainer.new()
	rtv.add_child(ChooseS.lbl("通关奖励" if not ri.done else "通关奖励（已获得）", 17, INK2, true))
	if lv.get("endless", false):
		rtv.add_child(ChooseS.lbl("最佳纪录：第 %d 波" % G.endless_best, 22, Color(0.45, 0.25, 0.6), true))
	else:
		rtv.add_child(ChooseS.lbl(RewardS.reward_name(rw), 22, Color(0.25, 0.45, 0.1), true, 220))
		var st := int(G.stars.get(sel, 0))
		var stxt := "★".repeat(st) + "☆".repeat(3 - st)
		var sl := ChooseS.lbl(stxt, 24, Color(0.95, 0.65, 0.1), true)
		sl.tooltip_text = "★ 守住花园\n★ 没有用到喷水小车\n★ 没有损失植物"
		sl.mouse_filter = Control.MOUSE_FILTER_STOP
		rtv.add_child(sl)
	rh2.add_child(rtv)
	rvb.add_child(rh2)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(sp)
	var go := UI.button("开始！" if open else "未解锁", Vector2(300, 58), 28)
	go.disabled = not open
	go.pressed.connect(_start)
	rvb.add_child(go)

func _chip(text: String) -> Control:
	var pc := PanelContainer.new()
	var s := ChooseS.sb(Color(0.95, 0.75, 0.35), Color(0.75, 0.5, 0.2), 10, 2)
	s.content_margin_top = 1
	s.content_margin_bottom = 1
	s.content_margin_left = 8
	s.content_margin_right = 8
	pc.add_theme_stylebox_override("panel", s)
	pc.add_child(ChooseS.lbl(text, 15, Color(0.35, 0.18, 0.04), true))
	return pc

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var th := int(D.CHAPTERS[chapter]["theme"])
	var tex: Texture2D = G.bg_tex[clampi(th, 0, G.bg_tex.size() - 1)]
	var o := G.off()
	G.draw_mirror(self, tex, o.x, 0.0)
	draw_rect(Rect2(-o.x, 0, 1280 + o.x * 2.0, 720), Color(0, 0, 0, 0.18))
	draw_style_box(UI.wood("wood_bar"), Rect2(-o.x + 4, 4, 1280 + o.x * 2.0 - 8, 130))
	draw_string(G.font_bold, Vector2(450, 35), "★ %d / %d" % [G.total_stars(), D.LEVELS.size() * 3], HORIZONTAL_ALIGNMENT_RIGHT, 326, 28, Color(1.0, 0.85, 0.25))
	draw_string(G.font_bold, Vector2(450, 64), "植物 %d / %d  卡槽 %d" % [G.owned.size(), D.PLANT_ORDER.size(), G.slots], HORIZONTAL_ALIGNMENT_RIGHT, 326, 18, Color(1, 1, 0.9))
	var lvls := _chapter_levels(chapter)
	# 小路
	for k in lvls.size() - 1:
		var a := _node_pos(k)
		var b := _node_pos(k + 1)
		var mid := (a + b) * 0.5 + Vector2(0, 50 if k % 2 == 0 else -50)
		if absf(a.x - b.x) < 20.0:
			mid = (a + b) * 0.5 + Vector2(70, 0)
		var open: bool = G.level_open(lvls[k + 1])
		for j in 15:
			var u := float(j + 1) / 16.0
			var p := a.lerp(mid, u).lerp(mid.lerp(b, u), u)
			if j % 2 == 1:
				continue
			draw_set_transform(p, 0.0, Vector2(1.0, 0.7))
			draw_circle(Vector2(1, 2), 9.0, Color(0.2, 0.14, 0.06, 0.45))
			draw_circle(Vector2.ZERO, 8.0, Color(0.95, 0.9, 0.78) if open else Color(0.7, 0.68, 0.62))
			draw_circle(Vector2(-2, -2), 3.5, Color(1, 1, 1, 0.35))
			draw_set_transform_matrix(Transform2D.IDENTITY)
	for k in lvls.size():
		_draw_node(lvls[k], _node_pos(k))

func _draw_node(idx: int, c: Vector2) -> void:
	var lv: Dictionary = D.level_at(idx)
	var open: bool = G.level_open(idx)
	var done: bool = G.cleared.has(idx)
	var r := _node_r(idx)
	var big := r > 50.0
	G.draw_shadow(self, c + Vector2(0, r * 0.85), r * 0.95, r * 0.3, 0.35)
	if idx == sel:
		var pr := r + 10.0 + sin(t * 4.0) * 3.0
		draw_arc(c, pr, 0, TAU, 48, Color(1, 0.95, 0.4, 0.9), 5.0, true)
	var fill := Color(0.62, 0.6, 0.56)
	if lv.get("endless", false):
		fill = Color(0.55, 0.32, 0.75) if open else Color(0.5, 0.45, 0.55)
	elif done:
		fill = Color(0.48, 0.78, 0.3)
	elif open:
		fill = Color(1.0, 0.8, 0.28).lerp(Color(1.0, 0.9, 0.5), 0.5 + 0.5 * sin(t * 3.0))
	if idx == hover_node:
		fill = fill.lightened(0.12)
	# v1.2：木桩年轮做关卡节点；状态用外圈颜色和叶环表示
	if open:
		draw_arc(c, r + 4.0, 0, TAU, 48, fill, 7.0, true)
	if _log == null:
		_log = load("res://art/ui/node_log.png")
	var lm := Color.WHITE if open else Color(0.62, 0.6, 0.58)
	if lv.get("endless", false):
		lm = Color(0.85, 0.7, 1.0) if open else Color(0.6, 0.55, 0.65)
	if idx == hover_node:
		lm = lm.lightened(0.15)
	draw_texture_rect(_log, Rect2(c - Vector2(r, r) * 1.08, Vector2(r, r) * 2.16), false, lm)
	if done:
		if _leaf == null:
			_leaf = load("res://art/ui/leaf_single.png")
		for i in 9:
			var a := -PI * 0.95 + float(i) * PI * 0.9 / 8.0 + PI * 0.5
			var lp := c + Vector2.from_angle(a) * (r + 6.0)
			draw_set_transform(lp, a + PI * 0.5 + (0.35 if i % 2 == 0 else -0.35), Vector2(0.42, 0.42))
			draw_texture_rect(_leaf, Rect2(Vector2(-45, -25), Vector2(90, 50)), false)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if not open:
		# 小锁
		draw_rect(Rect2(c + Vector2(-16, -6), Vector2(32, 26)), Color(0.4, 0.38, 0.35))
		draw_arc(c + Vector2(0, -6), 11, PI, TAU, 16, Color(0.4, 0.38, 0.35), 5.0, true)
		draw_circle(c + Vector2(0, 6), 4, Color(0.85, 0.82, 0.75))
	elif lv.get("endless", false):
		draw_string(G.font_bold, Vector2(c.x - r, c.y + 22), "∞", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 62, Color(1, 0.92, 0.5))
	else:
		draw_string_outline(G.font_bold, Vector2(c.x - r, c.y + 11), str(lv["id"]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 32 if big else 28, 6, Color(1, 0.95, 0.8, 0.85))
		draw_string(G.font_bold, Vector2(c.x - r, c.y + 11), str(lv["id"]), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 32 if big else 28, Color(0.3, 0.17, 0.04))
	# 首领 / 关底标记
	var bk := D.boss_key(lv)
	if bk != "":
		G.draw_spr_fit(self, bk, Rect2(c + Vector2(-r - 62, -30), Vector2(64, 64)), t * G.ANIM_FPS)
	if big and not lv.get("endless", false):
		var tag := "小首领" if lv.get("mini", false) else ("首领" if bk != "" else "关底")
		_tag(c + Vector2(0, -r - 16), tag, Color(0.85, 0.25, 0.2), Color(1, 1, 1))
	# 奖励气泡
	var rw: Dictionary = lv.get("reward", {})
	if not rw.is_empty() and not lv.get("endless", false):
		var bc := c + Vector2(r * 0.85, -r * 0.8)
		draw_circle(bc, 26, Color(0.35, 0.2, 0.06))
		draw_circle(bc, 23, Color(1, 0.98, 0.88) if not done else Color(0.85, 0.95, 0.75))
		RewardS.draw_icon(self, rw, Rect2(bc - Vector2(21, 23), Vector2(42, 42)), 0.0, Color(1, 1, 1, 0.55) if done else Color.WHITE)
		if done:
			draw_polyline(PackedVector2Array([bc + Vector2(-9, 0), bc + Vector2(-2, 8), bc + Vector2(11, -8)]), Color(0.2, 0.55, 0.1), 4.0, true)
	# 星星
	if not lv.get("endless", false):
		var st := int(G.stars.get(idx, 0))
		for i in 3:
			var sp := c + Vector2((float(i) - 1.0) * 24.0, r + 16.0 + (4.0 if i == 1 else 0.0))
			_star(sp, 11.0, Color(1.0, 0.82, 0.15) if i < st else Color(0.4, 0.36, 0.3, 0.8))
	else:
		_tag(c + Vector2(0, r + 20), "最佳 %d 波" % G.endless_best, Color(0.4, 0.25, 0.55), Color(1, 0.95, 0.8))
	# 规则
	var rules: Array = D.rules_of(lv)
	if not rules.is_empty() and not lv.get("endless", false):
		var txt := str(rules[0][0])
		if rules.size() > 1:
			txt += " +%d" % (rules.size() - 1)
		_tag(c + Vector2(0, r + 40), txt, Color(0.95, 0.75, 0.35), Color(0.35, 0.18, 0.04))

func _tag(c: Vector2, text: String, bg: Color, fg: Color) -> void:
	var w := G.font_bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 18.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.border_color = bg.darkened(0.35)
	sb.set_border_width_all(2)
	draw_style_box(sb, Rect2(c - Vector2(w * 0.5, 12), Vector2(w, 24)))
	draw_string(G.font_bold, Vector2(c.x - w * 0.5, c.y + 6), text, HORIZONTAL_ALIGNMENT_CENTER, w, 16, fg)

func _star(p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(p + Vector2.from_angle(PI * 0.2 * float(i) - PI * 0.5) * rad)
	draw_colored_polygon(pts, Color(0.3, 0.18, 0.05))
	var pts2 := PackedVector2Array()
	for q in pts:
		pts2.append(p + (q - p) * 0.78)
	draw_colored_polygon(pts2, col)

class RewardIcon extends Control:
	const RewardS = preload("res://scripts/reward.gd")
	const UI2 = preload("res://scripts/ui.gd")
	var reward: Dictionary = {}
	var done := false
	func _draw() -> void:
		draw_style_box(UI2.wood("wood_card_sel" if not done else "wood_card"), Rect2(Vector2.ZERO, size))
		RewardS.draw_icon(self, reward, Rect2(Vector2.ZERO, size).grow(-8), 0.0)
