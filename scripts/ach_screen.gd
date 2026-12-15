extends Control
# 成就列表 + 无尽模式本地排行榜 + 每日挑战纪录
const ACH = preload("res://scripts/achievements.gd")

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
	_header("成就")
	var got := 0
	for a in ACH.LIST:
		if G.ach.has(a["id"]):
			got += 1
	var info := UI.label("已达成 %d / %d　·　每个成就奖励花种 +%d　·　当前花种 %d" % [got, ACH.LIST.size(), ACH.SEEDS, G.seeds], 22, Color(1, 1, 0.9), true, 6)
	info.position = Vector2(0, 92)
	info.size = Vector2(1280, 34)
	add_child(info)
	var sc := ScrollContainer.new()
	sc.position = Vector2(40, 136)
	sc.size = Vector2(800, 564)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	for a in ACH.LIST:
		var done: bool = G.ach.has(a["id"])
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(380, 84)
		pc.add_theme_stylebox_override("panel", card_box(Color(0.98, 0.93, 0.7) if done else Color(0.78, 0.76, 0.7), Color(0.75, 0.55, 0.12) if done else Color(0.45, 0.42, 0.38)))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		pc.add_child(hb)
		var star := UI.label("★" if done else "☆", 40, Color(1, 0.72, 0.1) if done else Color(0.5, 0.48, 0.45), true)
		star.custom_minimum_size = Vector2(44, 0)
		hb.add_child(star)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		hb.add_child(vb)
		var n := UI.label(str(a["name"]), 24, INK if done else Color(0.3, 0.28, 0.26), true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(n)
		var desc := str(a["desc"])
		if a.has("stat") and not done:
			desc += "（%d / %d）" % [mini(int(G.stats.get(a["stat"], 0)), int(a["need"])), int(a["need"])]
		elif done:
			desc += "　" + str(G.ach[a["id"]])
		var dl := UI.label(desc, 16, INK2 if done else Color(0.35, 0.33, 0.3))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(296, 0)
		vb.add_child(dl)
		grid.add_child(pc)
	# 右侧：排行榜
	var side := PanelContainer.new()
	side.position = Vector2(860, 136)
	side.custom_minimum_size = Vector2(380, 564)
	var sb := card_box()
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	side.add_theme_stylebox_override("panel", sb)
	add_child(side)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	side.add_child(sv)
	sv.add_child(UI.label("无尽模式排行榜", 28, Color(0.45, 0.25, 0.08), true))
	if G.endless_scores.is_empty():
		var e := UI.label("还没有纪录。\n通关第五章后开启无尽模式。", 20, INK2)
		e.custom_minimum_size = Vector2(330, 80)
		sv.add_child(e)
	for i in G.endless_scores.size():
		var r: Dictionary = G.endless_scores[i]
		var row := HBoxContainer.new()
		var c := [Color(0.95, 0.7, 0.1), Color(0.65, 0.65, 0.7), Color(0.75, 0.45, 0.2)]
		var rk := UI.label("%d" % (i + 1), 24, c[i] if i < 3 else INK, true)
		rk.custom_minimum_size = Vector2(40, 0)
		row.add_child(rk)
		var wv := UI.label("第 %d 波" % int(r["wave"]), 22, INK, true)
		wv.custom_minimum_size = Vector2(130, 0)
		wv.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(wv)
		var dt := UI.label(str(r.get("date", "")), 18, INK2)
		row.add_child(dt)
		sv.add_child(row)
	var sep := HSeparator.new()
	sv.add_child(sep)
	sv.add_child(UI.label("每日挑战", 26, Color(0.45, 0.25, 0.08), true))
	var dw := int(G.stats.get("daily_wins", 0))
	var today_s: String = ("今天已完成 %s" % "★".repeat(int(G.daily_best[G.today()]))) if G.daily_best.has(G.today()) else "今天还没有完成"
	var dlb := UI.label("累计完成 %d 天\n%s" % [dw, today_s], 20, INK2)
	sv.add_child(dlb)

