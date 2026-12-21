extends RefCounted
# 界面小工具：按钮样式、面板、背景

const DU = preload("res://scripts/draw_util.gd")

static var _ui_icon_cache := {}

static func ui_icon(name: String) -> Texture2D:
	if not _ui_icon_cache.has(name):
		var p := "res://art/ui/%s_icon.png" % name
		_ui_icon_cache[name] = load(p) if ResourceLoader.exists(p) else null
	return _ui_icon_cache[name]

static func attach_btn_icon(btn: Button, icon_name: String, icon_sz: int = 24) -> void:
	var tex := ui_icon(icon_name)
	if tex == null or btn == null:
		return
	btn.icon = tex
	btn.expand_icon = true
	btn.add_theme_constant_override("icon_max_width", icon_sz)
	btn.add_theme_constant_override("h_separation", 5)

static func coin_row(lbl: Label, icon_sz: int = 28, centered: bool = true) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER if centered else BoxContainer.ALIGNMENT_BEGIN
	hb.add_theme_constant_override("separation", 6)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := ui_icon("coin")
	if tex != null:
		var ic := TextureRect.new()
		ic.texture = tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(icon_sz, icon_sz)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ic)
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(lbl)
	return hb

static func _box(col: Color, border: Color, compact: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = border
	sb.set_border_width_all(2 if compact else 3)
	sb.set_corner_radius_all(10 if compact else 14)
	sb.content_margin_left = 10 if compact else 16
	sb.content_margin_right = 10 if compact else 16
	sb.content_margin_top = 3 if compact else 7
	sb.content_margin_bottom = 3 if compact else 7
	sb.shadow_color = Color(0, 0, 0, 0.24 if compact else 0.34)
	sb.shadow_size = 2 if compact else 4
	sb.shadow_offset = Vector2(0, 2 if compact else 3)
	return sb

# ---------------- v1.2：木纹 + 叶子 风格 ----------------
const WOOD_MARGIN := {"wood_panel": 40, "wood_card": 20, "wood_card_sel": 20, "wood_card_off": 20, "wood_bar": 18}
static var _wood_cache := {}
static func wood(name: String = "wood_panel", pad: float = -1.0) -> StyleBoxTexture:
	var key := "%s_%d" % [name, int(pad)]
	if _wood_cache.has(key):
		return _wood_cache[key]
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://art/ui/%s.png" % name)
	var m := float(WOOD_MARGIN.get(name, 20))
	sb.texture_margin_left = m
	sb.texture_margin_right = m
	sb.texture_margin_top = m
	sb.texture_margin_bottom = m
	var cm := pad if pad >= 0.0 else (m * 0.85 if name == "wood_panel" else m * 0.6)
	sb.content_margin_left = cm + 6.0
	sb.content_margin_right = cm + 6.0
	sb.content_margin_top = cm
	sb.content_margin_bottom = cm
	_wood_cache[key] = sb
	return sb

# 面板左上角/右上角的叶子装饰（不挡点击）
static func leaf_deco(target: Control, both: bool = true, s: float = 1.0) -> void:
	var d := LeafDeco.new()
	d.both = both
	d.k = s
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(d)

class LeafDeco extends Control:
	var both := true
	var k := 1.0
	var tex: Texture2D = null
	func _ready() -> void:
		tex = load("res://art/ui/leaf_corner.png")
		# 放在容器里会被铺满内容区；这里改成跟随父节点的整块区域
		if get_parent() is Container:
			get_parent().sort_children.connect(_fit)
		_fit()
	func _fit() -> void:
		var p := get_parent() as Control
		if p == null:
			return
		position = Vector2.ZERO
		size = p.size
	func _draw() -> void:
		if tex == null:
			return
		var sz := tex.get_size() * 0.85 * k
		draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.28, -sz.y * 0.42), sz), false)
		if both:
			draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))
			draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.28, -sz.y * 0.42), sz), false)
			draw_set_transform_matrix(Transform2D.IDENTITY)

# 页面标题 + 返回按钮（木牌风格）
static func header(root: Control, title: String, on_back: Callable) -> void:
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", wood("wood_bar"))
	bar.position = Vector2(400, 14)
	bar.size = Vector2(480, 76)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	leaf_deco(bar, true, 0.6)
	var tl := label(title, 46, Color(1.0, 0.92, 0.35), true, 12)
	tl.position = Vector2(0, 16)
	tl.size = Vector2(1280, 70)
	root.add_child(tl)
	var back := button_variant("← 返回", Vector2(142, 54), 22, "back")
	back.position = Vector2(30, 24)
	back.pressed.connect(func():
		# v2.0.1：连点 / 触摸+鼠标重复事件只认第一次
		if not alive(back) or back.has_meta("done"):
			return
		back.set_meta("done", true)
		call_safe(on_back))
	root.add_child(back)

static func apply_button_variant(b: Button, kind: String = "primary", compact: bool = false) -> void:
	var n_bg := Color(0.28, 0.64, 0.22)
	var n_bd := Color(0.14, 0.36, 0.09)
	var h_bg := Color(0.36, 0.75, 0.28)
	var h_bd := Color(0.18, 0.44, 0.12)
	var p_bg := Color(0.21, 0.50, 0.16)
	var p_bd := Color(0.12, 0.30, 0.08)
	var d_bg := Color(0.46, 0.47, 0.43)
	var d_bd := Color(0.31, 0.32, 0.29)
	var fc := Color(1.0, 0.99, 0.90)
	var fhc := Color(1.0, 1.0, 0.84)
	var fpc := Color(0.95, 0.95, 0.84)
	var fdc := Color(0.80, 0.80, 0.76)
	var foc := Color(0.10, 0.24, 0.06)
	var osz := 3 if compact else 4
	match kind:
		"secondary":
			n_bg = Color(0.76, 0.52, 0.18); n_bd = Color(0.46, 0.28, 0.07)
			h_bg = Color(0.86, 0.62, 0.24); h_bd = Color(0.54, 0.34, 0.09)
			p_bg = Color(0.62, 0.40, 0.12); p_bd = Color(0.38, 0.22, 0.05)
			d_bg = Color(0.54, 0.50, 0.43); d_bd = Color(0.36, 0.33, 0.28)
			fc = Color(1.0, 0.98, 0.88); fhc = Color(1.0, 1.0, 0.86); fpc = Color(0.96, 0.93, 0.82)
			foc = Color(0.28, 0.16, 0.04); osz = 3 if compact else 4
		"ghost":
			n_bg = Color(0.93, 0.87, 0.73); n_bd = Color(0.58, 0.43, 0.24)
			h_bg = Color(0.98, 0.93, 0.80); h_bd = Color(0.66, 0.48, 0.26)
			p_bg = Color(0.83, 0.75, 0.59); p_bd = Color(0.48, 0.34, 0.18)
			d_bg = Color(0.76, 0.72, 0.65); d_bd = Color(0.52, 0.49, 0.44)
			fc = Color(0.34, 0.20, 0.07); fhc = Color(0.24, 0.13, 0.03); fpc = Color(0.28, 0.16, 0.05)
			fdc = Color(0.52, 0.48, 0.42); foc = Color(0, 0, 0, 0); osz = 0
		"back":
			n_bg = Color(0.50, 0.35, 0.22); n_bd = Color(0.30, 0.19, 0.10)
			h_bg = Color(0.60, 0.43, 0.28); h_bd = Color(0.36, 0.24, 0.13)
			p_bg = Color(0.40, 0.27, 0.16); p_bd = Color(0.24, 0.15, 0.08)
			d_bg = Color(0.47, 0.43, 0.40); d_bd = Color(0.31, 0.28, 0.26)
			fc = Color(0.98, 0.94, 0.84); fhc = Color(1.0, 0.98, 0.90); fpc = Color(0.92, 0.88, 0.78)
			foc = Color(0.20, 0.12, 0.05); osz = 2 if compact else 3
		"danger":
			n_bg = Color(0.76, 0.30, 0.22); n_bd = Color(0.46, 0.15, 0.10)
			h_bg = Color(0.86, 0.38, 0.28); h_bd = Color(0.54, 0.18, 0.12)
			p_bg = Color(0.62, 0.22, 0.16); p_bd = Color(0.38, 0.12, 0.08)
			d_bg = Color(0.55, 0.44, 0.42); d_bd = Color(0.36, 0.28, 0.27)
			fc = Color(1.0, 0.96, 0.90); fhc = Color(1.0, 0.98, 0.92); fpc = Color(0.95, 0.90, 0.85)
			foc = Color(0.30, 0.08, 0.05); osz = 3 if compact else 4
	b.add_theme_stylebox_override("normal", _box(n_bg, n_bd, compact))
	b.add_theme_stylebox_override("hover", _box(h_bg, h_bd, compact))
	b.add_theme_stylebox_override("pressed", _box(p_bg, p_bd, compact))
	b.add_theme_stylebox_override("disabled", _box(d_bg, d_bd, compact))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fhc)
	b.add_theme_color_override("font_pressed_color", fpc)
	b.add_theme_color_override("font_disabled_color", fdc)
	b.add_theme_color_override("font_outline_color", foc)
	b.add_theme_constant_override("outline_size", osz)

static func button_variant(text: String, min_size: Vector2 = Vector2(240, 60), font_size: int = 28, kind: String = "primary") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_font_override("font", G.font_bold)
	var compact := (min_size.y > 0.0 and min_size.y <= 40.0) or font_size <= 17
	apply_button_variant(b, kind, compact)
	b.pressed.connect(func(): G.play("click"))
	_juice(b)
	return b

static func button(text: String, min_size: Vector2 = Vector2(240, 60), font_size: int = 28) -> Button:
	return button_variant(text, min_size, font_size, "primary")

# 按钮手感：悬停轻轻放大，按下压扁回弹
static func _juice(b: Control) -> void:
	b.resized.connect(func():
		if alive(b):
			b.pivot_offset = b.size * 0.5)
	var go := func(s: float, d: float):
		if not alive(b) or not b.is_inside_tree():
			return
		var tw := b.create_tween()
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2(s, s), d)
	b.mouse_entered.connect(func(): go.call(1.05, 0.15))
	b.mouse_exited.connect(func(): go.call(1.0, 0.15))
	b.button_down.connect(func(): go.call(0.93, 0.08))
	b.button_up.connect(func():
		if alive(b):
			go.call(1.05 if b.is_hovered() else 1.0, 0.18))

static func label(text: String, font_size: int, col: Color = Color.WHITE, bold: bool = false, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", G.font_bold)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0.12, 0.18, 0.06))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

# v2.0.1 防闪退：节点（以及它的所有上级）都还活着、没在等待释放
static func alive(n) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	var cur: Node = n
	while cur != null:
		if cur.is_queued_for_deletion():
			return false
		cur = cur.get_parent()
	return true

# v2.0.1 安全关闭：已释放 / 正在释放的节点直接忽略（防连点、触摸+模拟鼠标双击闪退）
static func close(n) -> void:
	if n != null and is_instance_valid(n) and n is Node and not n.is_queued_for_deletion():
		n.queue_free()

# 安全调用回调：Callable 已失效（所属对象被释放）就跳过
static func call_safe(cb: Callable) -> void:
	if cb.is_valid():
		cb.call()

# 全屏遮罩 + 居中面板
# auto_close=true：点任何按钮都先关掉弹窗再执行回调，并且只认第一次点击
static func panel(title: String, sub: String, buttons: Array, extra: Control = null, auto_close: bool = false) -> Control:
	var root := ColorRect.new()
	root.color = Color(0, 0, 0, 0.55)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	# 向四周多铺一圈，宽屏时也能盖住两侧（对称扩展，居中位置不变）
	root.offset_left = -1200
	root.offset_right = 1200
	root.offset_top = -600
	root.offset_bottom = 600
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_meta("popup", true)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", wood("wood_panel", 44.0))
	cc.add_child(pc)
	leaf_deco(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	pc.add_child(vb)
	var tl := label(title, 52, Color(0.45, 0.25, 0.08), true)
	vb.add_child(tl)
	if sub != "":
		var sl := label(sub, 24, Color(0.35, 0.28, 0.18))
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.custom_minimum_size = Vector2(460, 0)
		vb.add_child(sl)
	if extra != null:
		extra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(extra)
	for bi in buttons.size():
		var bd = buttons[bi]
		var btxt := str(bd[0])
		var kind := ""
		if bd.size() > 2 and bd[2] is String:
			kind = str(bd[2])
		else:
			if btxt.contains("重置") or btxt.contains("删除") or btxt.contains("铲掉"):
				kind = "danger"
			elif btxt.contains("返回") or btxt.contains("取消") or btxt.contains("关闭") or btxt.contains("再想想") or btxt == "关卡选择" or btxt == "趣味模式":
				kind = "back"
			elif btxt.contains("重新开始") or btxt.contains("再玩一次") or btxt.contains("再来一次") or btxt.contains("图鉴") or btxt.contains("设置") or btxt.contains("免费推荐"):
				kind = "secondary"
			elif bi == 0:
				kind = "primary"
			else:
				kind = "secondary"
		var b := button_variant(btxt, Vector2(250, 54), 26, kind)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var cb: Callable = bd[1] if bd.size() > 1 and bd[1] is Callable else Callable()
		if auto_close:
			b.pressed.connect(func():
				if not alive(root) or root.has_meta("closing"):
					return
				root.set_meta("closing", true)
				root.hide()
				close(root)
				call_safe(cb))
		else:
			b.pressed.connect(func():
				# 隐藏中（如暂停面板）或已在释放的弹窗不再响应
				if not alive(root) or not root.visible or root.has_meta("closing"):
					return
				call_safe(cb))
		vb.add_child(b)
	return root

# v2.1：小挂锁图标（未解锁但可以查看资料的角色）
static func draw_padlock(ci: CanvasItem, c: Vector2, s: float = 1.0) -> void:
	var dark := Color(0.42, 0.24, 0.05)
	ci.draw_circle(c + Vector2(0, 2) * s, 13.0 * s, Color(1.0, 0.95, 0.75, 0.92))
	ci.draw_arc(c + Vector2(0, -2) * s, 5.0 * s, PI, TAU, 10, dark, 2.6 * s, true)
	ci.draw_line(c + Vector2(-5, -2) * s, c + Vector2(-5, 2) * s, dark, 2.6 * s, true)
	ci.draw_line(c + Vector2(5, -2) * s, c + Vector2(5, 2) * s, dark, 2.6 * s, true)
	var body := StyleBoxFlat.new()
	body.bg_color = Color(0.95, 0.68, 0.18)
	body.border_color = dark
	body.set_border_width_all(maxi(1, int(2.0 * s)))
	body.set_corner_radius_all(int(3.0 * s))
	ci.draw_style_box(body, Rect2(c + Vector2(-8, 1) * s, Vector2(16, 12) * s))
	ci.draw_circle(c + Vector2(0, 6) * s, 1.8 * s, dark)

# v2.1：挂锁 + 文字的小徽章（居中在 c）
static func draw_lock_badge(ci: CanvasItem, c: Vector2, text: String, fs: int = 15) -> void:
	var f: Font = G.font_bold
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 46.0
	var h := float(fs) + 14.0
	var r := Rect2(c - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.88, 0.5, 0.95)
	sb.border_color = Color(0.6, 0.35, 0.08)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(int(h * 0.5))
	ci.draw_style_box(sb, r)
	draw_padlock(ci, Vector2(r.position.x + 17, c.y - 1), float(fs) / 22.0)
	ci.draw_string(f, Vector2(r.position.x + 32, c.y + float(fs) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.45, 0.24, 0.04))

# 音量条 + 静音按钮（标题和暂停菜单共用）
static func volume_row(dark: bool = true) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	var lb := label("音量", 24, Color(0.35, 0.22, 0.08) if dark else Color(1, 1, 0.9), true, 0 if dark else 6)
	hb.add_child(lb)
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = 100
	sl.step = 5
	sl.value = G.volume * 100.0
	sl.custom_minimum_size = Vector2(140, 32)
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.focus_mode = Control.FOCUS_NONE
	hb.add_child(sl)
	var mb := button("静音" if G.sfx_on else "取消静音", Vector2(96, 44), 18)
	hb.add_child(mb)
	sl.value_changed.connect(func(v: float):
		G.volume = v / 100.0
		G.apply_volume()
		G.play("click", 0.08))
	sl.drag_ended.connect(func(_c: bool): G.save_game())
	mb.pressed.connect(func():
		G.sfx_on = not G.sfx_on
		G.apply_volume()
		G.save_game()
		mb.text = "静音" if G.sfx_on else "取消静音")
	return hb

# 新植物解锁弹窗
static func unlock_panel(ids: Array, on_close: Callable) -> Control:
	var D = load("res://scripts/data.gd")
	var PlantS = load("res://scripts/plant.gd")
	var root := ColorRect.new()
	root.color = Color(0, 0, 0, 0.55)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", wood("wood_panel", 38.0))
	cc.add_child(pc)
	leaf_deco(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pc.add_child(vb)
	vb.add_child(label("新植物！", 52, Color(0.45, 0.25, 0.08), true))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	for id in ids:
		var pd: Dictionary = D.PLANTS[id]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(240, 150)
		var p = PlantS.new()
		p.setup(id)
		p.icon = true
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.position = Vector2(120, 78)
		p.scale = Vector2(1.45, 1.45)
		holder.add_child(p)
		col.add_child(holder)
		col.add_child(label(str(pd["name"]), 30, Color(0.3, 0.45, 0.12), true))
		var dl := label(str(pd["desc"]), 20, Color(0.35, 0.28, 0.18))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(240, 0)
		col.add_child(dl)
		col.add_child(label("花费 %d 露珠" % int(pd["cost"]), 20, Color(0.15, 0.35, 0.6), true))
		hb.add_child(col)
	var b := button("开始种植")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(on_close)
	vb.add_child(b)
	pc.pivot_offset = Vector2(300, 220)
	root.modulate.a = 0.0
	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.25)
	return root

# 标题/选关共用的花园背景
static func draw_bg(ci: CanvasItem, sz: Vector2, t: float) -> void:
	# 标题/选关背景：Blender 渲染的 3D 关卡场景
	var o := G.off()
	var full := sz + o * 2.0
	if G.title_tex != null:
		var cover := maxf(full.x / sz.x, full.y / sz.y)
		var k := (1.0 + 0.015 * sin(t * 0.25)) * cover
		var r := Rect2(sz * 0.5 - sz * 0.5 * k, sz * k)
		ci.draw_texture_rect(G.title_tex, r, false)
	else:
		ci.draw_rect(Rect2(-o, full), Color(0.4, 0.65, 0.3))
	var top := PackedVector2Array([Vector2(-o.x, -o.y), Vector2(sz.x + o.x, -o.y), Vector2(sz.x + o.x, 300), Vector2(-o.x, 300)])
	ci.draw_polygon(top, PackedColorArray([Color(0, 0, 0, 0.35), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))

# ---------------- v2.1：触摸拖动滚动 + 加宽滚动条 ----------------
# 在列表任意位置按住拖动就能滚（手指 1:1 跟随，松手有惯性）；移动超过 10 像素才算拖动，
# 一旦算拖动，按下的按钮会被取消，不会误触。
class DragScroll extends Node:
	const THRESH := 10.0
	const CANCEL_X := -100000.0
	var sc: ScrollContainer
	var horiz := false
	var pressing := false
	var dragging := false
	var start := Vector2.ZERO
	var last := Vector2.ZERO
	var vel := Vector2.ZERO
	var fling := Vector2.ZERO
	var acc := Vector2.ZERO
	var last_us := 0
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _inv() -> Transform2D:
		return sc.get_global_transform_with_canvas().affine_inverse()
	func _owns(p: Vector2) -> bool:
		var lp := _inv() * p
		if not Rect2(Vector2.ZERO, sc.size).has_point(lp):
			return false
		var h := get_viewport().gui_get_hovered_control()
		if h == null:
			return true
		if h is ScrollBar:
			return false
		return h == sc or sc.is_ancestor_of(h)
	func _input(e: InputEvent) -> void:
		if sc == null or not is_instance_valid(sc) or not sc.is_visible_in_tree():
			return
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.position.x <= CANCEL_X:
				return
			if e.pressed:
				if _owns(e.position):
					pressing = true
					dragging = false
					start = e.position
					last = e.position
					vel = Vector2.ZERO
					fling = Vector2.ZERO
					acc = Vector2(sc.scroll_horizontal, sc.scroll_vertical)
					last_us = Time.get_ticks_usec()
			else:
				if dragging:
					get_viewport().set_input_as_handled()
					if Time.get_ticks_usec() - last_us < 120000 and vel.length() > 120.0:
						fling = vel
				pressing = false
				dragging = false
		elif e is InputEventMouseMotion and pressing:
			if not dragging and (e.position - start).length() > THRESH:
				dragging = true
				_cancel_press()
				last = start
			if dragging:
				var d: Vector2 = _inv().basis_xform(e.position - last)
				_move(-d)
				var now := Time.get_ticks_usec()
				var dt := maxf(0.004, float(now - last_us) / 1000000.0)
				vel = vel.lerp(-d / dt, 0.5)
				last_us = now
				last = e.position
				get_viewport().set_input_as_handled()
	func _cancel_press() -> void:
		# 让按下的按钮在屏幕外“松开”，这样它不会触发
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = false
		ev.position = Vector2(CANCEL_X, CANCEL_X)
		ev.global_position = ev.position
		Input.parse_input_event(ev)
	func _move(d: Vector2) -> void:
		acc.y = clampf(acc.y + d.y, 0.0, maxf(0.0, sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page))
		sc.scroll_vertical = int(round(acc.y))
		if horiz:
			acc.x = clampf(acc.x + d.x, 0.0, maxf(0.0, sc.get_h_scroll_bar().max_value - sc.get_h_scroll_bar().page))
			sc.scroll_horizontal = int(round(acc.x))
	func _process(delta: float) -> void:
		if pressing or fling.length() < 30.0 or sc == null or not is_instance_valid(sc):
			return
		var before := acc
		_move(fling * delta)
		if before.is_equal_approx(acc):
			fling = Vector2.ZERO
		fling *= exp(-3.2 * delta)

static func scroll_style(bar: ScrollBar) -> void:
	var w := 26
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.35, 0.22, 0.1, 0.28)
	bg.set_corner_radius_all(13)
	bg.content_margin_left = w / 2
	bg.content_margin_right = w / 2
	bg.content_margin_top = w / 2
	bg.content_margin_bottom = w / 2
	var gr := StyleBoxFlat.new()
	gr.bg_color = Color(0.86, 0.64, 0.28)
	gr.border_color = Color(0.45, 0.28, 0.1)
	gr.set_border_width_all(2)
	gr.set_corner_radius_all(13)
	var gh := gr.duplicate()
	gh.bg_color = Color(0.95, 0.75, 0.35)
	var gp := gr.duplicate()
	gp.bg_color = Color(0.75, 0.52, 0.2)
	bar.add_theme_stylebox_override("scroll", bg)
	bar.add_theme_stylebox_override("scroll_focus", bg)
	bar.add_theme_stylebox_override("grabber", gr)
	bar.add_theme_stylebox_override("grabber_highlight", gh)
	bar.add_theme_stylebox_override("grabber_pressed", gp)
	if bar is VScrollBar:
		bar.custom_minimum_size.x = w
	else:
		bar.custom_minimum_size.y = w

# 给 ScrollContainer 加上拖动滚动、惯性、加宽的主题滚动条和合适的滚轮步长
static func touch_scroll(sc: ScrollContainer, horiz: bool = false) -> void:
	sc.scroll_deadzone = 100000   # 关掉引擎自带的拖动，统一用 DragScroll
	scroll_style(sc.get_v_scroll_bar())
	scroll_style(sc.get_h_scroll_bar())
	sc.get_v_scroll_bar().custom_step = 96.0
	sc.get_h_scroll_bar().custom_step = 96.0
	var ds := DragScroll.new()
	ds.name = "DragScroll"
	ds.sc = sc
	ds.horiz = horiz
	sc.add_child(ds)
