extends Control
# 新手教学：第 1-1 关一步步带玩家收集露珠、种植、了解铲子和喷水小车

const UI = preload("res://scripts/ui.gd")

var game = null
var step := 0
var t := 0.0
var box: PanelContainer
var text_lbl: Label
var next_btn: Button
var skip_btn: Button

const STEPS := [
	["欢迎来到花园！天上掉下了一颗露珠，点击它把它收集起来。", "dew"],
	["露珠是种植物用的。点击左上角的「晨露花」卡片。", "card_dew"],
	["再点击草坪上发光的格子，把晨露花种下去。", "plant_dew"],
	["晨露花会不断产出露珠。现在选「刺球藤」，种在发光的格子里。", "plant_burr"],
	["种错了也没关系：点「铲子」，再点植物，就能把它铲掉。", "next"],
	["最左边是喷水小车：害虫走到尽头时它会冲出去清空整行，但每行只能用一次。", "next"],
	["害虫要来了！多种晨露花攒露珠，再用刺球藤守住每一行。坚持到最后一波就胜利！", "done"],
]

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.94, 0.78, 0.97)
	sb.border_color = Color(0.5, 0.33, 0.15)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	box.add_theme_stylebox_override("panel", sb)
	box.position = Vector2(330, 540)
	box.custom_minimum_size = Vector2(620, 0)
	add_child(box)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	box.add_child(vb)
	var head := UI.label("新手教学", 20, Color(0.3, 0.55, 0.15), true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(head)
	text_lbl = UI.label("", 24, Color(0.35, 0.22, 0.08), true)
	text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.custom_minimum_size = Vector2(580, 0)
	vb.add_child(text_lbl)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	skip_btn = UI.button("跳过教学", Vector2(140, 46), 20)
	skip_btn.pressed.connect(func(): _finish(true))
	hb.add_child(skip_btn)
	next_btn = UI.button("知道了", Vector2(140, 46), 20)
	next_btn.pressed.connect(_advance)
	hb.add_child(next_btn)
	_enter(0)

func _enter(i: int) -> void:
	step = i
	text_lbl.text = STEPS[i][0]
	var need: String = STEPS[i][1]
	next_btn.visible = need == "next" or need == "done"
	next_btn.text = "开始！" if need == "done" else "知道了"
	match i:
		0:
			game.spawn_dew(Vector2(640, 330), 25, false)
		1:
			game.dew = maxi(game.dew, 50)
		3:
			game.dew = maxi(game.dew, 100)
			game.cd["burr"] = 0.0
	box.reset_size()
	box.position.y = (720.0 - box.size.y - 14.0) if i != 5 else 130.0
	var tw := box.create_tween()
	box.modulate.a = 0.0
	tw.tween_property(box, "modulate:a", 1.0, 0.25)

func _advance() -> void:
	if STEPS[step][1] == "done":
		_finish(false)
	elif step + 1 < STEPS.size():
		_enter(step + 1)

func on_event(ev: String) -> void:
	if ev == STEPS[step][1]:
		G.play("unlock", 0.0)
		_advance()

func _finish(skipped: bool) -> void:
	game.tutorial_done(skipped)
	queue_free()

func target_rect() -> Rect2:
	match step:
		0:
			for d in game.dews:
				if is_instance_valid(d) and not d.collected:
					return Rect2(d.position - Vector2(36, 42), Vector2(72, 72))
			return Rect2()
		1:
			return game.card_rect(0)
		2:
			return Rect2(game.cell_center(2, 0) - Vector2(game.CW, game.CH) * 0.5, Vector2(game.CW, game.CH))
		3:
			if game.selected == "burr":
				return Rect2(game.cell_center(2, 1) - Vector2(game.CW, game.CH) * 0.5, Vector2(game.CW, game.CH))
			return game.card_rect(1)
		4:
			return game.shovel_rect()
		5:
			return Rect2(Vector2(game.LAWN_X - 110, game.row_y(2) - 40), Vector2(100, 80))
	return Rect2()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if step == 0 and int(t * 10) % 10 == 0 and target_rect().size.x <= 0.0:
		game.spawn_dew(Vector2(640, 330), 25, false)

func _draw() -> void:
	var r := target_rect()
	if r.size.x <= 0.0:
		return
	var dim := Color(0, 0, 0, 0.45)
	var big := Rect2(-800, -200, 2880, 1120)
	# 四块暗幕围出聚光区域
	draw_rect(Rect2(big.position, Vector2(big.size.x, r.position.y - big.position.y)), dim)
	draw_rect(Rect2(Vector2(big.position.x, r.end.y), Vector2(big.size.x, big.end.y - r.end.y)), dim)
	draw_rect(Rect2(Vector2(big.position.x, r.position.y), Vector2(r.position.x - big.position.x, r.size.y)), dim)
	draw_rect(Rect2(Vector2(r.end.x, r.position.y), Vector2(big.end.x - r.end.x, r.size.y)), dim)
	var pulse := 0.5 + 0.5 * sin(t * 6.0)
	draw_rect(r.grow(3.0 + pulse * 3.0), Color(1, 0.95, 0.35, 0.9), false, 4.0)
	# 跳动的箭头
	var tip := Vector2(r.get_center().x, r.position.y - 8.0 - absf(sin(t * 4.0)) * 14.0)
	if r.position.y < 120.0:
		tip = Vector2(r.get_center().x, r.end.y + 8.0 + absf(sin(t * 4.0)) * 14.0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-18, 28), tip + Vector2(18, 28)]), Color(1, 0.85, 0.2))
		draw_rect(Rect2(tip + Vector2(-7, 28), Vector2(14, 26)), Color(1, 0.85, 0.2))
	else:
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-18, -28), tip + Vector2(18, -28)]), Color(1, 0.85, 0.2))
		draw_rect(Rect2(tip + Vector2(-7, -54), Vector2(14, 26)), Color(1, 0.85, 0.2))
