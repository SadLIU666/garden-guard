extends Control
# 奖励画面：获得新植物 / 卡槽 / 露珠 / 无尽模式

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")

const C := Vector2(640, 300)

var reward: Dictionary = {}
var on_close: Callable
var t := 0.0
var btn: Button

static func reward_title(rw: Dictionary) -> String:
	if rw.has("plant"):
		return "获得新植物！"
	if rw.has("slot"):
		return "卡槽 +1！"
	if rw.has("dew"):
		return "开局露珠增加！"
	if rw.has("endless"):
		return "无尽模式开启！"
	if rw.has("skin"):
		return "获得新皮肤！"
	if rw.has("seeds"):
		return "获得花种！"
	return "获得奖励！"

static func reward_name(rw: Dictionary) -> String:
	if rw.has("plant"):
		return str(D.PLANTS[rw["plant"]]["name"])
	if rw.has("slot"):
		return "多一个植物卡槽"
	if rw.has("dew"):
		return "每关开局露珠 +%d" % int(rw["dew"])
	if rw.has("endless"):
		return "无尽花园"
	if rw.has("skin"):
		return "「%s」皮肤" % str(D.skin_def(str(rw["skin"]))["name"])
	if rw.has("seeds"):
		return "花种 ×%d" % int(rw["seeds"])
	return ""

static func reward_desc(rw: Dictionary) -> String:
	if rw.has("plant"):
		return str(D.PLANTS[rw["plant"]]["desc"])
	if rw.has("slot"):
		return "以后每一关都能多带一种植物上场（最多 %d 个）。" % D.MAX_SLOTS
	if rw.has("dew"):
		return "以后每一关开始时，都会多给你 %d 露珠。" % int(rw["dew"])
	if rw.has("endless"):
		return "害虫一波接一波，永不停歇。看看你能守住多少波！在关卡选择的最后找到它。"
	if rw.has("skin"):
		return "%s。在「植物皮肤」里给植物换上。" % str(D.skin_def(str(rw["skin"]))["desc"])
	if rw.has("seeds"):
		return "花种可以用来升级植物、解锁皮肤。"
	return ""

# 奖励图标：植物精灵 / 卡槽 / 露珠 / 无尽
static func draw_icon(ci: CanvasItem, rw: Dictionary, rect: Rect2, phase: float = 0.0, mod: Color = Color.WHITE) -> void:
	var c := rect.get_center()
	var s := minf(rect.size.x, rect.size.y)
	if rw.has("plant"):
		G.draw_spr_fit(ci, rw["plant"], rect, phase, mod)
	elif rw.has("slot"):
		var cr := Rect2(c - Vector2(s * 0.32, s * 0.42), Vector2(s * 0.64, s * 0.84))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.95, 0.88, 0.62) * mod
		sb.border_color = Color(0.5, 0.33, 0.12) * mod
		sb.set_border_width_all(maxi(2, int(s * 0.04)))
		sb.set_corner_radius_all(int(s * 0.1))
		ci.draw_style_box(sb, cr)
		ci.draw_string(G.font_bold, Vector2(cr.position.x, c.y + s * 0.16), "+1", HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, int(s * 0.42), Color(0.3, 0.6, 0.15) * mod)
	elif rw.has("dew"):
		G.draw_spr_fit(ci, "proj_dew", Rect2(c - Vector2(s * 0.3, s * 0.42), Vector2(s * 0.6, s * 0.6)), phase, mod)
		ci.draw_string(G.font_bold, Vector2(rect.position.x, c.y + s * 0.44), "+%d" % int(rw["dew"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, int(s * 0.3), Color(0.15, 0.4, 0.75) * mod)
	elif rw.has("seeds"):
		# 一颗饱满的花种 + 数量
		var sc := c + Vector2(0, -s * 0.08)
		var pts := PackedVector2Array()
		for i in 24:
			var a := TAU * float(i) / 24.0
			var rr := s * 0.26 * (1.0 + 0.35 * maxf(0.0, -sin(a)))
			pts.append(sc + Vector2(cos(a) * s * 0.24, sin(a) * rr))
		ci.draw_colored_polygon(pts, Color(0.62, 0.4, 0.2) * mod)
		ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.38, 0.22, 0.1) * mod, maxf(1.5, s * 0.035), true)
		ci.draw_circle(sc + Vector2(-s * 0.08, -s * 0.1), s * 0.06, Color(1, 0.92, 0.75, 0.8) * mod)
		ci.draw_line(sc + Vector2(0, -s * 0.34), sc + Vector2(s * 0.1, -s * 0.46), Color(0.35, 0.65, 0.2) * mod, maxf(2.0, s * 0.05), true)
		ci.draw_string(G.font_bold, Vector2(rect.position.x, c.y + s * 0.46), "×%d" % int(rw["seeds"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, int(s * 0.3), Color(0.45, 0.28, 0.1) * mod)
	elif rw.has("skin"):
		# 调色盘：用皮肤的主色画三个颜料点
		var d: Dictionary = D.skin_def(str(rw["skin"]))
		var col := Color(0.55, 0.8, 0.45)
		if float(d.get("set_hue", -1.0)) >= 0.0:
			col = Color.from_hsv(float(d["set_hue"]), 0.6, 0.95)
		elif d.has("tint"):
			var tt: Array = d["tint"]
			col = Color(float(tt[0]) * 0.8, float(tt[1]) * 0.85, float(tt[2]) * 0.95)
		elif d.has("shift"):
			col = Color.from_hsv(fposmod(0.3 + float(d["shift"]), 1.0), 0.55 * float(d.get("sat", 1.0)), 0.9)
		ci.draw_circle(c, s * 0.4, Color(0.95, 0.86, 0.68) * mod)
		ci.draw_arc(c, s * 0.4, 0, TAU, 32, Color(0.55, 0.36, 0.16) * mod, maxf(2.0, s * 0.04), true)
		ci.draw_circle(c + Vector2(s * 0.14, s * 0.16), s * 0.08, Color(0.75, 0.62, 0.45) * mod)
		ci.draw_circle(c + Vector2(-s * 0.16, -s * 0.08), s * 0.11, col * mod)
		ci.draw_circle(c + Vector2(s * 0.06, -s * 0.2), s * 0.09, col.lightened(0.3) * mod)
		ci.draw_circle(c + Vector2(-s * 0.08, s * 0.18), s * 0.09, col.darkened(0.25) * mod)
	elif rw.has("endless"):
		ci.draw_circle(c, s * 0.44, Color(0.45, 0.25, 0.65) * mod)
		ci.draw_arc(c, s * 0.44, 0, TAU, 40, Color(1, 0.85, 0.4) * mod, maxf(2.0, s * 0.05), true)
		ci.draw_string(G.font_bold, Vector2(rect.position.x, c.y + s * 0.2), "∞", HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, int(s * 0.62), Color(1, 0.92, 0.5) * mod)

func _ready() -> void:
	G.reward_screen_open = true
	G.move_toasts_for_reward()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var title := UI.label(reward_title(reward), 58, Color(1.0, 0.9, 0.3), true, 12)
	title.position = Vector2(0, 40)
	title.size = Vector2(1280, 80)
	add_child(title)
	var board := Panel.new()
	board.add_theme_stylebox_override("panel", UI.wood("wood_panel"))
	board.position = Vector2(270, 458)
	board.size = Vector2(740, 170)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	UI.leaf_deco(board)
	var nm := UI.label(reward_name(reward), 44, Color(1, 1, 1), true, 10)
	nm.position = Vector2(0, 470)
	nm.size = Vector2(1280, 60)
	add_child(nm)
	var role := ""
	if reward.has("plant"):
		role = A.role_of(reward["plant"])
	if role != "":
		var rl := UI.label(role, 22, Color(0.75, 0.42, 0.05), true, 0)
		rl.position = Vector2(0, 528)
		rl.size = Vector2(1280, 30)
		add_child(rl)
	var ds := UI.label(reward_desc(reward), 22, Color(0.35, 0.24, 0.12), false, 0)
	ds.position = Vector2(290, 560)
	ds.size = Vector2(700, 60)
	ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(ds)
	btn = UI.button("太好了！", Vector2(240, 58), 28)
	btn.position = Vector2(520, 640)
	btn.pressed.connect(func():
		if btn.disabled:
			return
		btn.disabled = true
		G.play("click")
		UI.call_safe(on_close))
	add_child(btn)
	if reward.has("plant"):
		var hint := UI.label("已收入图鉴", 18, Color(0.8, 1.0, 0.7), true, 5)
		hint.position = Vector2(980, 650)
		hint.size = Vector2(240, 30)
		add_child(hint)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	G.play("collect", 0.0, 0.8)

var _log: Texture2D = null

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	var o := G.off()
	draw_rect(Rect2(-o.x, -o.y, 1280 + o.x * 2.0, 720 + o.y * 2.0), Color(0.04, 0.06, 0.02, 0.82))
	# 旋转光芒
	var n := 18
	for i in n:
		var a0 := t * 0.35 + TAU * float(i) / float(n)
		var a1 := a0 + TAU / float(n) * 0.5
		var pts := PackedVector2Array([C, C + Vector2.from_angle(a0) * 900.0, C + Vector2.from_angle(a1) * 900.0])
		draw_colored_polygon(pts, Color(1.0, 0.85, 0.35, 0.13))
	for i in 6:
		draw_circle(C, 200.0 - float(i) * 28.0, Color(1.0, 0.9, 0.5, 0.06 + float(i) * 0.03))
	# 底座
	draw_set_transform(C + Vector2(0, 128), 0.0, Vector2(1.0, 0.3))
	if _log == null:
		_log = load("res://art/ui/node_log.png")
	draw_circle(Vector2(0, 30), 124, Color(0.25, 0.16, 0.07))
	draw_texture_rect(_log, Rect2(-128, -128, 256, 256), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 弹出
	var k := clampf(t / 0.55, 0.0, 1.0)
	var pop := 1.0 + 2.70158 * pow(k - 1.0, 3) + 1.70158 * pow(k - 1.0, 2)
	var sz := 300.0 * maxf(0.05, pop)
	var bob := sin(t * 2.2) * 6.0
	var rc := Rect2(C - Vector2(sz * 0.5, sz * 0.5 + 10.0 - bob), Vector2(sz, sz))
	draw_icon(self, reward, rc, t * G.ANIM_FPS)
	# 闪光
	for i in 14:
		var ang := t * (0.6 + float(i % 3) * 0.2) + float(i) * 0.9
		var rr := 170.0 + sin(t * 1.7 + float(i)) * 30.0
		var p := C + Vector2(cos(ang) * rr, sin(ang) * rr * 0.75)
		var tw := 0.5 + 0.5 * sin(t * 5.0 + float(i) * 1.3)
		_star(p, 5.0 + tw * 6.0, Color(1, 0.95, 0.6, 0.4 + tw * 0.6))

func _star(p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var rad := r if i % 2 == 0 else r * 0.3
		pts.append(p + Vector2.from_angle(PI * 0.25 * float(i) - PI * 0.5) * rad)
	draw_colored_polygon(pts, col)

func _exit_tree() -> void:
	G.reward_screen_open = false
