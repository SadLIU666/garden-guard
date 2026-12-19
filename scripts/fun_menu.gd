extends Control
# v2.1 趣味模式入口：四个原创小玩法

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")

const MODES := [
	{"id": "memory", "name": "翻牌护花园", "desc": "翻开两张一样的植物卡，把它种进花盆打害虫。考验记性！"},
	{"id": "rhythm", "name": "露珠节拍", "desc": "露珠跟着音乐落下，在碰到花的瞬间按键接住它。"},
	{"id": "bee", "name": "小蜜蜂授粉", "desc": "操控小蜜蜂飞向发光的花，躲开蜘蛛和大胡蜂。"},
	{"id": "weather", "name": "天气大乱斗", "desc": "晴天、大风、雷雨、寒潮、花粉季轮番来，借天气守花园。"},
	{"id": "net", "name": "捕虫网大扫除", "desc": "拖动捕虫网兜住飞虫，躲开带刺的球。"},
	{"id": "acorn", "name": "滚滚橡果", "desc": "瞄准角度把橡果滚下山坡，撞飞害虫。"},
	{"id": "shadow", "name": "虫影快答", "desc": "看害虫剪影，选出最克制它的植物。"},
]
const WEATHER_RULES := "固定的 8 株植物阵容，9 波害虫。\n每 22 秒天气就会变一次：\n晴天：天上掉的露珠更多　大风：把害虫往回吹\n雷雨：雷电随机劈害虫　寒潮：害虫变慢，但会冻住一行植物\n花粉季：卡片冷却加倍快\n守住花园就能拿星星，星星越多奖励越多。"

var main = null
var on_close: Callable
var t := 0.0

class Preview extends Control:
	var id := ""
	var tt := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
	func _process(d: float) -> void:
		tt += d
		queue_redraw()
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.62, 0.82, 0.52)
		sb.set_corner_radius_all(12)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		# v2.2：预览按 180 高绘制，卡片变矮时整体等比缩小，避免盖住标题
		var k := minf(size.y / 180.0, size.x / 250.0)
		draw_set_transform(Vector2((size.x - 250.0 * k) * 0.5, 0), 0.0, Vector2(k, k))
		var f := int(tt * G.ANIM_FPS)
		match id:
			"memory":
				for i in 3:
					var r := Rect2(18 + i * 78, 18, 66, 78)
					draw_rect(r.grow(2), Color(0.35, 0.22, 0.1))
					if i == 1:
						draw_rect(r, Color(0.42, 0.66, 0.34))
						draw_circle(r.get_center(), 12, Color(0.98, 0.86, 0.35))
					else:
						draw_rect(r, Color(0.98, 0.94, 0.78))
						G.draw_spr_fit(self, "burr", r.grow(-6), 0.0)
				G.draw_spr(self, "snail", f, Vector2(196, 168), 0.7)
				G.draw_spr(self, "cone", f, Vector2(60, 168), 0.7)
			"rhythm":
				var fl := ["dew", "marigold", "bell", "hyacinth"]
				for i in 4:
					var x := 36.0 + i * 64.0
					draw_rect(Rect2(x - 26, 6, 52, 168), Color(1, 1, 1, 0.12))
					G.draw_spr(self, fl[i], f + i * 2, Vector2(x, 172), 0.55)
					var y := fposmod(tt * 70.0 + i * 37.0, 110.0) + 20.0
					G.draw_spr(self, "proj_dew", 0, Vector2(x, y), 0.6)
			"bee":
				G.draw_spr(self, "marigold", f, Vector2(190, 170), 0.7)
				draw_circle(Vector2(190, 128), 34, Color(1, 1, 0.8, 0.4))
				G.draw_spr(self, "spider", f, Vector2(70, 120), 0.6)
				draw_line(Vector2(70, 0), Vector2(70, 80), Color(1, 1, 1, 0.7), 1.5)
				var bp := Vector2(140, 80 + sin(tt * 3.0) * 10.0)
				G.draw_spr(self, "proj_bee", 0, bp, 1.0)
			"net":
				draw_arc(Vector2(140, 100), 36, 0, TAU, 24, Color(0.9, 0.9, 0.8), 3.0)
				G.draw_spr(self, "moth", f, Vector2(60, 80), 0.55)
				G.draw_spr(self, "aphid", f, Vector2(200, 90), 0.55)
			"acorn":
				G.draw_spr(self, "acorn", 0, Vector2(70, 140), 0.7)
				G.draw_spr(self, "snail", f, Vector2(190, 120), 0.6)
			"shadow":
				draw_circle(Vector2(140, 100), 50, Color(0.1, 0.1, 0.1, 0.85))
				G.draw_spr(self, "beetle", f, Vector2(140, 100), 0.8)
			"weather":
				var ks := ["sun", "wind", "storm", "cold", "pollen"]
				var cur := int(tt / 1.2) % ks.size()
				var tex: Texture2D = G.weather_icon(ks[cur])
				if tex != null:
					draw_texture_rect(tex, Rect2(size.x * 0.5 - 62, 4, 124, 124), false)
				G.draw_spr(self, "bell", f, Vector2(60, 176), 0.6)
				G.draw_spr(self, "beetle", f, Vector2(205, 176), 0.6)

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	var o := G.off()
	draw_rect(Rect2(-o, Vector2(1280, 720) + o * 2.0), Color(0.05, 0.08, 0.03, 0.35))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	G.play_music("fun")
	UI.header(self, "趣味模式", func():
		if on_close.is_valid():
			on_close.call())
	var tot := 0
	for m in MODES:
		tot += G.fun_stars(m["id"])
	var info := UI.label("趣味星星 %d / 21　·　每拿到一颗新星奖励 2 颗花种　·　花种 %d" % [tot, G.seeds], 22, Color(1, 1, 0.9), true, 6)
	info.position = Vector2(0, 100)
	info.size = Vector2(1280, 36)
	add_child(info)
	for i in MODES.size():
		var m: Dictionary = MODES[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UI.wood("wood_card", 10.0))
		card.position = Vector2(40.0 + float(i % 4) * 310.0, 142.0 + float(i / 4) * 274.0)
		card.custom_minimum_size = Vector2(290, 260)
		card.size = Vector2(290, 260)
		card.clip_contents = true
		add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)
		var pv := Preview.new()
		pv.id = m["id"]
		pv.custom_minimum_size = Vector2(250, 58)
		vb.add_child(pv)
		var nl := UI.label(m["name"], 24, Color(0.42, 0.22, 0.06), true)
		vb.add_child(nl)
		var dl := UI.label(m["desc"], 15, Color(0.35, 0.28, 0.18))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(246, 38)
		vb.add_child(dl)
		var st := G.fun_stars(m["id"])
		var sl := UI.label("★".repeat(st) + "☆".repeat(3 - st), 20, Color(0.85, 0.55, 0.05), true)
		vb.add_child(sl)
		var bl := UI.label(("最高分 %d" % G.fun_score(m["id"])) if G.fun_score(m["id"]) > 0 else "还没玩过", 16, Color(0.45, 0.35, 0.22))
		vb.add_child(bl)
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(sp)
		var b := UI.button_variant("开始", Vector2(184, 36), 20, "primary")
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.name = "Play_" + str(m["id"])
		var mid: String = m["id"]
		b.pressed.connect(func(): _open(mid))
		vb.add_child(b)

func _open(mid: String) -> void:
	if main == null or not UI.alive(self):
		return
	if mid == "weather":
		if has_node("WeatherIntro"):
			return
		var p := UI.panel("天气大乱斗", WEATHER_RULES, [["开始游戏", func(): main.start_level(D.WEATHER_IDX)], ["返回", Callable()]], null, true)
		p.name = "WeatherIntro"
		add_child(p)
	else:
		main.start_fun(mid)
