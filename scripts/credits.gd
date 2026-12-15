extends Control
# 制作人员

const UI = preload("res://scripts/ui.gd")
const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

var main = null
var on_close: Callable
var t := 0.0

func _header(title: String) -> void:
	var tl := UI.label(title, 52, Color(1.0, 0.92, 0.35), true, 12)
	tl.position = Vector2(0, 18)
	tl.size = Vector2(1280, 70)
	add_child(tl)
	var back := UI.button("返回", Vector2(140, 52), 24)
	back.position = Vector2(30, 26)
	back.pressed.connect(func():
		if on_close.is_valid():
			on_close.call())
	add_child(back)

static func card_box(bg: Color = Color(0.96, 0.9, 0.72), border: Color = Color(0.5, 0.33, 0.15)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	var o := G.off()
	draw_rect(Rect2(-o, Vector2(1280, 720) + o * 2.0), Color(0.05, 0.08, 0.03, 0.45))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_header("制作人员")
	var pc := PanelContainer.new()
	var sb := card_box()
	sb.content_margin_left = 50
	sb.content_margin_right = 50
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	pc.add_theme_stylebox_override("panel", sb)
	pc.position = Vector2(290, 120)
	pc.custom_minimum_size = Vector2(700, 0)
	add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pc.add_child(vb)
	var lines := [
		["花园守卫战 " + G.VERSION, 40, true],
		["出品：SadLIU666", 26, true],
		["游戏设计 · 程序 · 关卡：SadLIU666 与 AI 助手 Grok Bot", 22, false],
		["美术：原创 3D 模型（Blender 程序化建模并渲染）", 22, false],
		["音乐与音效：原创作曲与拟音合成（乐器音色：FluidR3_GM 音色库，Frank Wen，MIT 许可）", 20, false],
		["引擎：Godot Engine（MIT 许可）", 22, false],
		["字体：思源黑体 / Noto Sans CJK（SIL Open Font License）", 22, false],
		["所有植物、害虫、关卡与美术均为原创。", 20, false],
		["感谢游玩！遇到问题或有建议，欢迎点「反馈」告诉我们。", 20, false],
	]
	for l in lines:
		var lb := UI.label(l[0], l[1], Color(0.45, 0.25, 0.08) if l[2] else INK, l[2])
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size = Vector2(600, 0)
		vb.add_child(lb)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	vb.add_child(hb)
	var gh := UI.button("项目主页", Vector2(200, 54), 24)
	gh.pressed.connect(func(): OS.shell_open(G.REPO_URL))
	hb.add_child(gh)
	var fb := UI.button("反馈", Vector2(200, 54), 24)
	fb.pressed.connect(G.open_feedback)
	hb.add_child(fb)

