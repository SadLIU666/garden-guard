extends Control
# v2.1 趣味模式的公共部分：规则卡、结算面板、星星、自动试玩
const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")

var main = null
var mode := ""
var title_text := ""
var rules := ""
var state := "intro"   # intro / play / end
var t := 0.0
var auto := false
var stars := 0
var score := 0
var music := "fun"
var _auto_quit := 0.0

class StarsBox extends Control:
	var n := 0
	var tt := 0.0
	func _init() -> void:
		custom_minimum_size = Vector2(300, 90)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(d: float) -> void:
		tt += d
		queue_redraw()
	func _draw() -> void:
		for i in 3:
			var c := Vector2(60 + i * 90, 46 - (8 if i == 1 else 0))
			var on := i < n and tt > 0.25 * float(i + 1)
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI / 2.0 + float(k) * PI / 5.0
				var r := 34.0 if k % 2 == 0 else 15.0
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			draw_colored_polygon(pts, Color(1, 0.82, 0.2) if on else Color(0.45, 0.4, 0.35, 0.5))
			pts.append(pts[0])
			draw_polyline(pts, Color(0.55, 0.32, 0.05), 3.0)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	auto = G.has_arg("--fun-auto")
	_setup()
	UI.header(self, title_text, _back)
	G.play_music(music)
	if auto:
		_begin()
	else:
		_show_intro()

# 子类覆盖
func _setup() -> void:
	pass
func _start() -> void:
	pass
func _tick(_delta: float) -> void:
	pass
func _auto_tick(_delta: float) -> void:
	pass

func _intro_extra() -> Control:
	var l := UI.label("最佳成绩：%s" % _best_text(), 22, Color(0.5, 0.3, 0.08), true)
	return l

func _best_text() -> String:
	var s := G.fun_stars(mode)
	if s <= 0 and G.fun_score(mode) <= 0:
		return "还没玩过"
	return "%d 星 · %d 分" % [s, G.fun_score(mode)]

func _show_intro() -> void:
	state = "intro"
	var p := UI.panel(title_text, rules, [["开始游戏", _begin], ["返回", _back]], _intro_extra(), true)
	p.name = "FunIntro"
	add_child(p)

func _begin() -> void:
	state = "play"
	t = 0.0
	_start()

func _back() -> void:
	if main != null:
		main.show_fun()

func _process(delta: float) -> void:
	t += delta
	if _auto_quit > 0.0:
		_auto_quit -= delta
		if _auto_quit <= 0.0:
			get_tree().quit()
	if state == "play":
		if auto:
			_auto_tick(delta)
		_tick(delta)
	queue_redraw()

func _finish(got: int, sc: int, head: String, sub: String) -> void:
	if state == "end":
		return
	state = "end"
	stars = got
	score = sc
	if auto:
		print("FUN RESULT mode=", mode, " stars=", got, " score=", sc, " ", sub.replace("\n", " "))
		_auto_quit = 0.4
		return
	var gain := G.fun_won(mode, got, sc)
	G.play("win" if got > 0 else "lose", 0.0)
	var sb := StarsBox.new()
	sb.n = got
	var s2 := sub
	if gain > 0:
		s2 += "\n新的星星奖励：花种 +%d" % gain
	var p := UI.panel(head, s2, [["再玩一次", func(): main.start_fun(mode)], ["返回趣味模式", _back]], sb, true)
	p.name = "FunEnd"
	add_child(p)

func draw_bg_tex(i: int, dim: float = 0.0) -> void:
	var o := G.off()
	if not G.bg_tex.is_empty():
		var bt: Texture2D = G.bg_tex[clampi(i, 0, G.bg_tex.size() - 1)]
		draw_texture_rect(bt, Rect2(-o, Vector2(1280, 720) + o * 2.0), false)
	if dim > 0.0:
		draw_rect(Rect2(-o, Vector2(1280, 720) + o * 2.0), Color(0.05, 0.08, 0.03, dim))

func draw_hearts(pos: Vector2, n: int, mx: int = 3) -> void:
	for i in mx:
		var c := pos + Vector2(i * 40, 0)
		var col := Color(0.95, 0.3, 0.35) if i < n else Color(0.4, 0.35, 0.35, 0.5)
		draw_circle(c + Vector2(-8, -4), 10, col)
		draw_circle(c + Vector2(8, -4), 10, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-17, 0), c + Vector2(17, 0), c + Vector2(0, 18)]), col)

func draw_pill(r: Rect2, text: String, fs: int = 22, bg: Color = Color(0.25, 0.14, 0.06, 0.8), fg: Color = Color(1, 0.95, 0.8)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(int(r.size.y * 0.5))
	draw_style_box(sb, r)
	draw_string(G.font_bold, Vector2(r.position.x, r.position.y + r.size.y * 0.5 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, fg)
