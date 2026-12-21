extends Control
# v1.2 关卡编辑器：摆害虫波次、挑植物、设规则，保存到本地后直接试玩
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")
const UI = preload("res://scripts/ui.gd")
const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

var main = null
var on_close: Callable
var t := 0.0
var data: Dictionary = {}
var cur := 0
var slot := 0
var left_vb: VBoxContainer
var mid_vb: VBoxContainer
var right_vb: VBoxContainer
var bottom: HBoxContainer
var name_edit: LineEdit
var msg: Label
var msg_t := 0.0

func _process(delta: float) -> void:
	t += delta
	if msg_t > 0.0:
		msg_t -= delta
		msg.modulate.a = clampf(msg_t, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	var o := G.off()
	draw_rect(Rect2(-o, Vector2(1280, 720) + o * 2.0), Color(0.05, 0.08, 0.03, 0.5))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not G.editor_state.is_empty():
		data = (G.editor_state["data"] as Dictionary).duplicate(true)
		slot = int(G.editor_state["slot"])
	else:
		var all := G.custom_load_all()
		data = (all[0] as Dictionary).duplicate(true) if all[0] != null else D.empty_custom()
	UI.header(self, "关卡编辑器", func():
		_remember()
		if on_close.is_valid():
			on_close.call())
	left_vb = _panel(Vector2(16, 100), Vector2(372, 508), true)
	mid_vb = _panel(Vector2(398, 100), Vector2(500, 508))
	right_vb = _panel(Vector2(908, 100), Vector2(356, 508))
	bottom = HBoxContainer.new()
	bottom.position = Vector2(16, 622)
	bottom.add_theme_constant_override("separation", 8)
	add_child(bottom)
	msg = UI.label("", 22, Color(1, 0.95, 0.6), true, 6)
	msg.position = Vector2(0, 92)
	msg.size = Vector2(1280, 30)
	msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	msg.z_index = 5
	add_child(msg)
	_rebuild()

func _panel(pos: Vector2, sz: Vector2, scrollable: bool = false) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.position = pos
	pc.size = sz
	pc.custom_minimum_size = sz
	pc.clip_contents = true
	pc.add_theme_stylebox_override("panel", UI.wood("wood_panel", 20.0))
	# GB-56：木框厚度约 40px，底部内容边距加大，避免底部提示文字压在木框上
	var psb: StyleBox = pc.get_theme_stylebox("panel").duplicate()
	psb.content_margin_bottom = 52.0
	pc.add_theme_stylebox_override("panel", psb)
	add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	if scrollable:
		var sc := ScrollContainer.new()
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		UI.touch_scroll(sc)
		pc.add_child(sc)
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(vb)
	else:
		pc.add_child(vb)
	return vb

func _say(s: String) -> void:
	msg.text = s
	msg_t = 2.5

func _remember() -> void:
	G.editor_state = {"data": data.duplicate(true), "slot": slot}

func _clear(c: Node) -> void:
	for k in c.get_children():
		c.remove_child(k)
		k.queue_free()

func _rebuild() -> void:
	_build_left()
	_build_mid()
	_build_right()
	_build_bottom()

func _title(vb: VBoxContainer, s: String) -> void:
	var l := UI.label(s, 26, INK, true)
	vb.add_child(l)

func _small(text: String, on: bool, w: float = 0.0, h: float = 48.0) -> Button:
	return UI.button_variant(text, Vector2(w, h), 17, "primary" if on else "ghost")

# ---------------- 左：关卡设置 ----------------
func _build_left() -> void:
	_clear(left_vb)
	_title(left_vb, "关卡设置")
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 8)
	nh.add_child(_lb("名称"))
	name_edit = LineEdit.new()
	name_edit.text = str(data.get("name", "我的关卡"))
	name_edit.max_length = 12
	name_edit.custom_minimum_size = Vector2(240, 36)
	name_edit.add_theme_font_size_override("font_size", 20)
	name_edit.text_changed.connect(func(s: String): data["name"] = s)
	nh.add_child(name_edit)
	left_vb.add_child(nh)
	left_vb.add_child(_lb("场景"))
	var sg := GridContainer.new()
	sg.columns = 3
	sg.add_theme_constant_override("h_separation", 4)
	sg.add_theme_constant_override("v_separation", 4)
	for i in D.THEME_NAMES.size():
		var ii := i
		var b := _small(D.THEME_NAMES[i], int(data.get("ch", 0)) == i, 102, 30)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func():
			data["ch"] = ii
			_build_left())
		sg.add_child(b)
	left_vb.add_child(sg)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	dh.add_child(_lb("初始露珠"))
	var mb := _small("－", true, 52, 40)
	var vl := UI.label(str(int(data.get("start", 200))), 26, Color(0.15, 0.35, 0.6), true)
	vl.custom_minimum_size = Vector2(70, 0)
	var pb := _small("＋", true, 52, 40)
	mb.pressed.connect(func():
		data["start"] = maxi(50, int(data.get("start", 200)) - 25)
		vl.text = str(int(data["start"])))
	pb.pressed.connect(func():
		data["start"] = mini(1000, int(data.get("start", 200)) + 25)
		vl.text = str(int(data["start"])))
	dh.add_child(mb)
	dh.add_child(vl)
	dh.add_child(pb)
	left_vb.add_child(dh)
	left_vb.add_child(_lb("特殊规则（点一下开关）"))
	var rg := GridContainer.new()
	rg.columns = 3
	rg.add_theme_constant_override("h_separation", 4)
	rg.add_theme_constant_override("v_separation", 4)
	for r in [["fog", "浓雾"], ["speed", "害虫加速"], ["no_sky", "不掉露珠"], ["no_carts", "没有小车"], ["rows3", "只有 3 行"]]:
		var key: String = r[0]
		var on: bool = data.get(key, false)
		var b := _small(("✓ " if on else "") + str(r[1]), on, 102, 32)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func():
			data[key] = not data.get(key, false)
			_build_left())
		rg.add_child(b)
	left_vb.add_child(rg)

func _lb(s: String) -> Label:
	var l := UI.label(s, 20, INK2, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(0, 24)
	return l

# ---------------- 中：害虫波次 ----------------
func _waves() -> Array:
	if not data.has("wave_list") or (data["wave_list"] as Array).is_empty():
		data["wave_list"] = [[]]
	return data["wave_list"]

func _build_mid() -> void:
	_clear(mid_vb)
	var wl := _waves()
	cur = clampi(cur, 0, wl.size() - 1)
	_title(mid_vb, "害虫波次（共 %d 波）" % wl.size())
	var wf := HFlowContainer.new()
	wf.add_theme_constant_override("h_separation", 5)
	wf.add_theme_constant_override("v_separation", 5)
	for i in wl.size():
		var ii := i
		var b := _small(str(i + 1), i == cur, 48, 46)
		b.pressed.connect(func():
			cur = ii
			_build_mid())
		wf.add_child(b)
	if wl.size() < D.EDITOR_MAX_WAVES:
		var ab := _small("＋波", true, 70, 46)
		ab.pressed.connect(func():
			wl.insert(cur + 1, [])
			cur += 1
			_build_mid())
		wf.add_child(ab)
	if wl.size() > 1:
		var rb := UI.button_variant("删波", Vector2(70, 46), 17, "danger")
		rb.pressed.connect(func():
			wl.remove_at(cur)
			cur = maxi(0, cur - 1)
			_build_mid())
		wf.add_child(rb)
	mid_vb.add_child(wf)
	var w: Array = wl[cur]
	mid_vb.add_child(_lb("第 %d 波：%d 只（点下面的害虫可以拿掉一只）" % [cur + 1, w.size()]))
	var cf := HFlowContainer.new()
	cf.custom_minimum_size = Vector2(440, 64)
	cf.add_theme_constant_override("h_separation", 4)
	cf.add_theme_constant_override("v_separation", 4)
	var counts := {}
	var order := []
	for k in w:
		if not counts.has(k):
			order.append(k)
		counts[k] = int(counts.get(k, 0)) + 1
	for k in order:
		var kk: String = k
		var ic := _icon_btn(kk, false, Vector2(60, 58), int(counts[k]))
		ic.pressed.connect(func():
			w.erase(kk)
			_build_mid())
		cf.add_child(ic)
	if w.is_empty():
		var hint := UI.label("这一波还是空的 —— 从下面点害虫加进来", 17, INK2)
		cf.add_child(hint)
	mid_vb.add_child(cf)
	mid_vb.add_child(_lb("点害虫加到这一波"))
	var pg := GridContainer.new()
	pg.columns = 7
	pg.add_theme_constant_override("h_separation", 4)
	pg.add_theme_constant_override("v_separation", 4)
	for k in D.EDITOR_PESTS:
		var kk: String = k
		var b := _icon_btn(kk, false, Vector2(62, 58))
		b.tooltip_text = A.name_of(kk)
		b.pressed.connect(func():
			if w.size() >= D.EDITOR_MAX_PER_WAVE:
				_say("一波最多 %d 只害虫" % D.EDITOR_MAX_PER_WAVE)
				return
			if kk == "king" and w.has("king"):
				_say("一波只能有一只蝗虫大王")
				return
			w.append(kk)
			_build_mid())
		pg.add_child(b)
	mid_vb.add_child(_scroll(pg, mid_vb))

# v2.0：植物/害虫多了，列表放进可滚动区域（滚轮、拖动条、触屏拖动都行）
func _scroll(c: Control, _vb: VBoxContainer) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)
	sc.custom_minimum_size = Vector2(0, 120)
	sc.add_child(c)
	return sc

func _icon_btn(id: String, off: bool, sz: Vector2, count: int = 0) -> Button:
	var b := Button.new()
	b.custom_minimum_size = sz
	b.focus_mode = Control.FOCUS_NONE
	var st := UI.wood("wood_card_off" if off else "wood_card", 4.0)
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(k, st)
	var ic := Icon.new()
	ic.id = id
	ic.count = count
	ic.off = off
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	b.pressed.connect(func(): G.play("click"))
	UI._juice(b)
	return b

# ---------------- 右：植物 ----------------
func _build_right() -> void:
	_clear(right_vb)
	var fx: Array = data.get("fixed", [])
	data["fixed"] = fx
	_title(right_vb, "带哪些植物（%d / %d）" % [fx.size(), D.MAX_SLOTS])
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	for id in D.PLANT_ORDER:
		var pid: String = id
		var own := G.has_plant(pid) or G.has_arg("--force-unlock")
		var on := fx.has(pid)
		# v2.2：编辑器可选全部植物；未获得的只显示小锁标记，仍可选用试玩
		var b := _icon_btn(pid, not own, Vector2(74, 74), -1 if on else 0)
		if not own:
			b.tooltip_text = "尚未获得（编辑器里仍可选用）"
		b.pressed.connect(func():
			if fx.has(pid):
				fx.erase(pid)
			elif fx.size() >= D.MAX_SLOTS:
				_say("最多带 %d 种植物" % D.MAX_SLOTS)
				return
			else:
				fx.append(pid)
			_build_right())
		g.add_child(b)
	var rsc := _scroll(g, right_vb)
	rsc.custom_minimum_size = Vector2(0, 290)   # GB-56：给下方提示「全部植物可选…」留出空间，避免被面板底部裁切
	right_vb.add_child(rsc)
	var tip := UI.label("全部植物可选；挂锁表示尚未在主线获得", 14, INK2)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(296, 0)
	right_vb.add_child(tip)

# ---------------- 下：存档位 / 试玩 ----------------
func _build_bottom() -> void:
	_clear(bottom)
	var all := G.custom_load_all()
	for i in G.CUSTOM_SLOTS:
		var ii := i
		var nm := "空" if all[i] == null else str((all[i] as Dictionary).get("name", "关"))
		if nm.length() > 2:
			nm = nm.substr(0, 2)
		var b := UI.button_variant("%d·%s" % [i + 1, nm], Vector2(72, 52), 14, "secondary" if i == slot else "ghost")
		b.pressed.connect(func():
			slot = ii
			_build_bottom())
		bottom.add_child(b)
	var sv := UI.button_variant("保存", Vector2(68, 52), 17, "secondary")
	sv.pressed.connect(func():
		G.custom_save(slot, data.duplicate(true))
		_say("已保存到槽位 %d" % (slot + 1))
		_build_bottom())
	bottom.add_child(sv)
	var ld := UI.button_variant("读取", Vector2(68, 52), 17, "secondary")
	ld.pressed.connect(func():
		var a2 := G.custom_load_all()
		if a2[slot] == null:
			_say("槽位 %d 是空的" % (slot + 1))
			return
		data = (a2[slot] as Dictionary).duplicate(true)
		cur = 0
		_say("已读取槽位 %d" % (slot + 1))
		_rebuild())
	bottom.add_child(ld)
	var dl := UI.button_variant("删除", Vector2(64, 52), 17, "danger")
	dl.pressed.connect(func():
		var a3 := G.custom_load_all()
		if a3[slot] == null:
			_say("槽位 %d 已经是空的" % (slot + 1))
			return
		var p := UI.panel("确认删除槽位？", "将清空槽位 %d 中保存的自制关卡，无法恢复。" % (slot + 1), [["确认删除", func():
			G.custom_delete(slot)
			_say("已清空槽位 %d" % (slot + 1))
			_build_bottom(), "danger"], ["取消", Callable(), "back"]], null, true)
		add_child(p))
	bottom.add_child(dl)
	var ex := UI.button_variant("分享码", Vector2(82, 52), 16, "ghost")
	ex.pressed.connect(_export_code)
	bottom.add_child(ex)
	var im := UI.button_variant("导入码", Vector2(82, 52), 16, "ghost")
	im.pressed.connect(_import_code)
	bottom.add_child(im)
	var nw := UI.button_variant("新建", Vector2(68, 52), 17, "ghost")
	nw.pressed.connect(func():
		var has_pests := false
		for w in _waves():
			if not (w as Array).is_empty():
				has_pests = true
				break
		if has_pests:
			var p := UI.panel("新建空白关卡？", "当前编辑区的波次和配置将被重置为默认空白关卡。", [["确认新建", func():
				data = D.empty_custom()
				cur = 0
				_rebuild(), "danger"], ["取消", Callable(), "back"]], null, true)
			add_child(p)
		else:
			data = D.empty_custom()
			cur = 0
			_rebuild())
	bottom.add_child(nw)
	var go := UI.button_variant("试玩！", Vector2(102, 52), 21, "primary")
	go.pressed.connect(_play)
	bottom.add_child(go)

func _export_code() -> void:
	var raw := JSON.stringify(data)
	var code := "GG23:" + Marshalls.utf8_to_base64(raw)
	DisplayServer.clipboard_set(code)
	var te := LineEdit.new()
	te.text = code
	te.editable = false
	te.custom_minimum_size = Vector2(520, 40)
	var p := UI.panel("导出关卡分享码（已复制到剪贴板）", "把这段分享码发给好友，在编辑器点「导入码」即可游玩！", [["知道了", Callable()]], te, true)
	add_child(p)

func _import_code() -> void:
	var te := LineEdit.new()
	te.placeholder_text = "粘贴 GG23:... 分享码"
	te.custom_minimum_size = Vector2(520, 42)
	var p := UI.panel("导入关卡分享码", "粘贴别人分享的关卡码，导入到当前槽位。", [
		["导入", func():
			var s := te.text.strip_edges()
			if not s.begins_with("GG23:"):
				_say("分享码格式不对（需以 GG23: 开头）")
				return
			var dec := Marshalls.base64_to_utf8(s.substr(5))
			var parsed = JSON.parse_string(dec)
			if not (parsed is Dictionary) or not parsed.has("wave_list"):
				_say("分享码内容无效")
				return
			data = parsed
			cur = 0
			G.custom_save(slot, data.duplicate(true))
			_say("导入成功！已存入槽位 %d" % (slot + 1))
			_rebuild()],
		["取消", Callable()]
	], te, true)
	add_child(p)

func _play() -> void:
	var n := 0
	for w in _waves():
		n += (w as Array).size()
	if n == 0:
		_say("先放几只害虫再试玩吧")
		return
	if (data.get("fixed", []) as Array).is_empty():
		_say("至少带一种植物")
		return
	_remember()
	main.play_custom(data)

class Icon extends Control:
	const A2 = preload("res://scripts/almanac_data.gd")
	var id := ""
	var count := 0
	var off := false
	func _draw() -> void:
		A2.draw_entry(self, id, Rect2(Vector2(5, 4), size - Vector2(10, 10)), 0.0, false, -1, 1.0)
		if off:
			draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color(0.25, 0.22, 0.2, 0.28))
			var lc := Vector2(14, size.y - 14)
			draw_circle(lc, 11, Color(0.2, 0.15, 0.1, 0.85))
			draw_circle(lc, 9, Color(0.92, 0.78, 0.35))
			draw_rect(Rect2(lc + Vector2(-5, -1), Vector2(10, 7)), Color(0.35, 0.22, 0.08))
			draw_arc(lc + Vector2(0, -2), 4.5, PI, TAU, 10, Color(0.35, 0.22, 0.08), 2.0)
		if count > 0:
			var c := Vector2(size.x - 13, 13)
			draw_circle(c, 12, Color(0.45, 0.22, 0.06))
			draw_circle(c, 10, Color(1.0, 0.85, 0.3))
			draw_string(G.font_bold, Vector2(c.x - 12, c.y + 6), str(count), HORIZONTAL_ALIGNMENT_CENTER, 24, 16, Color(0.35, 0.18, 0.04))
		elif count < 0:
			var c2 := Vector2(size.x - 13, 13)
			draw_circle(c2, 12, Color(0.2, 0.45, 0.1))
			draw_polyline(PackedVector2Array([c2 + Vector2(-6, 0), c2 + Vector2(-2, 5), c2 + Vector2(6, -5)]), Color.WHITE, 3.0, true)
