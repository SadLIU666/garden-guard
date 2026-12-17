extends RefCounted
# 界面小工具：按钮样式、面板、背景

const DU = preload("res://scripts/draw_util.gd")

static func _box(col: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = border
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 3)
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
	var back := button("返回", Vector2(140, 56), 24)
	back.position = Vector2(30, 24)
	back.pressed.connect(func():
		# v2.0.1：连点 / 触摸+鼠标重复事件只认第一次
		if not alive(back) or back.has_meta("done"):
			return
		back.set_meta("done", true)
		call_safe(on_back))
	root.add_child(back)

static func button(text: String, min_size: Vector2 = Vector2(240, 60), font_size: int = 28) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_font_override("font", G.font_bold)
	b.add_theme_stylebox_override("normal", _box(Color(0.36, 0.62, 0.25), Color(0.2, 0.38, 0.12)))
	b.add_theme_stylebox_override("hover", _box(Color(0.45, 0.74, 0.3), Color(0.25, 0.45, 0.15)))
	b.add_theme_stylebox_override("pressed", _box(Color(0.28, 0.5, 0.18), Color(0.18, 0.32, 0.1)))
	b.add_theme_stylebox_override("disabled", _box(Color(0.4, 0.4, 0.38), Color(0.28, 0.28, 0.26)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(1, 0.98, 0.88))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 0.8))
	b.add_theme_color_override("font_disabled_color", Color(0.8, 0.8, 0.78))
	b.add_theme_color_override("font_outline_color", Color(0.15, 0.25, 0.08))
	b.add_theme_constant_override("outline_size", 4)
	b.pressed.connect(func(): G.play("click"))
	_juice(b)
	return b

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
	for bd in buttons:
		var b := button(bd[0])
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
