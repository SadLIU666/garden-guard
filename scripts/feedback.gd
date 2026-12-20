extends Control
# v2.5.7 问题反馈：游戏内 QQ 联系弹窗（不再跳转 GitHub）
# 由 G.open_feedback() 创建；根节点带 meta "popup"，安卓返回键 / 浏览器后退由 main.gd 识别并关闭。

const UI = preload("res://scripts/ui.gd")
const QQ := "2091150661"

var pc: PanelContainer = null
var qq_box: PanelContainer = null
var copy_btn: Button = null
var close_btn: Button = null
var _copy_seq := 0
var _closing := false

func _ready() -> void:
	name = "FeedbackPopup"
	set_meta("popup", true)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = -1200
	offset_right = 1200
	offset_top = -600
	offset_bottom = 600
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 50

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.offset_left = 1200
	cc.offset_right = -1200
	cc.offset_top = 600
	cc.offset_bottom = -600
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)

	pc = PanelContainer.new()
	pc.name = "FeedbackCard"
	pc.add_theme_stylebox_override("panel", UI.wood("wood_panel", 40.0))
	pc.custom_minimum_size = Vector2(600, 0)
	cc.add_child(pc)
	UI.leaf_deco(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	pc.add_child(vb)

	vb.add_child(UI.label("问题反馈", 48, Color(0.45, 0.25, 0.08), true))

	var tip := UI.label("欢迎反馈 Bug、建议或玩法想法", 22, Color(0.5, 0.38, 0.22))
	vb.add_child(tip)

	# QQ 号醒目展示区：浅色圆角卡片
	qq_box = PanelContainer.new()
	qq_box.name = "QQBox"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 0.96, 0.84, 0.95)
	sb.border_color = Color(0.62, 0.44, 0.2, 0.85)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	qq_box.add_theme_stylebox_override("panel", sb)
	qq_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(qq_box)
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 2)
	qq_box.add_child(qv)
	qv.add_child(UI.label("如有问题，请联系", 24, Color(0.35, 0.22, 0.08), true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	qv.add_child(row)
	var ql := UI.label("QQ：", 40, Color(0.45, 0.25, 0.08), true)
	ql.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(ql)
	var num := UI.label(QQ, 46, Color(0.18, 0.48, 0.16), true)
	num.name = "QQNumber"
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(num)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(gap)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 22)
	vb.add_child(hb)
	copy_btn = UI.button_variant("复制 QQ 号", Vector2(220, 58), 26, "primary")
	copy_btn.name = "CopyQQButton"
	copy_btn.pressed.connect(_on_copy)
	hb.add_child(copy_btn)
	close_btn = UI.button_variant("关闭", Vector2(180, 58), 26, "back")
	close_btn.name = "CloseFeedbackButton"
	close_btn.pressed.connect(close_popup)
	hb.add_child(close_btn)

	# 入场：轻微放大淡入
	modulate.a = 0.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 1.0, 0.16)
	await get_tree().process_frame
	if UI.alive(pc):
		pc.pivot_offset = pc.size * 0.5
		pc.scale = Vector2(0.9, 0.9)
		var tw2 := pc.create_tween()
		tw2.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw2.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw2.tween_property(pc, "scale", Vector2.ONE, 0.22)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))

func _on_copy() -> void:
	if _closing:
		return
	# 剪贴板在各平台（含 Web）都由 DisplayServer 统一处理；不可用时也不报错
	DisplayServer.clipboard_set(QQ)
	_copy_seq += 1
	var seq := _copy_seq
	if UI.alive(copy_btn):
		copy_btn.text = "已复制 QQ 号"
	await get_tree().create_timer(1.5, true, false, true).timeout
	if seq == _copy_seq and not _closing and UI.alive(copy_btn):
		copy_btn.text = "复制 QQ 号"

func close_popup() -> void:
	if _closing or not UI.alive(self):
		return
	_closing = true
	set_meta("closing", true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_callback(func(): UI.close(self))

func _gui_input(e: InputEvent) -> void:
	# 点击遮罩空白处关闭（卡片内部的点击由卡片自己接收，不会到这里）
	var hit := false
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		hit = true
	elif e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
		hit = true
	if hit:
		accept_event()
		close_popup()

func _input(e: InputEvent) -> void:
	if _closing:
		return
	if e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo:
		var k := (e as InputEventKey).keycode
		if k == KEY_ESCAPE or k == KEY_BACK:
			get_viewport().set_input_as_handled()
			close_popup()
