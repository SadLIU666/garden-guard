extends Control
# 成就列表 + 无尽模式本地排行榜 + 每日挑战纪录（v2.4 扩容至 50 项 + 一键领取奖励）
const ACH = preload("res://scripts/achievements.gd")

const UI = preload("res://scripts/ui.gd")
const INK := Color(0.35, 0.22, 0.08)
const INK2 := Color(0.5, 0.38, 0.22)

var main = null
var on_close: Callable
var t := 0.0
var content_root: Control = null
var toast_lbl: Label = null
var toast_t := 0.0

func _header(title: String) -> void:
	UI.header(self, title, func():
		if on_close.is_valid():
			on_close.call())

static func card_box(bg: Color = Color(0.96, 0.9, 0.72), border: Color = Color(0.5, 0.33, 0.15)) -> StyleBox:
	if border.r > 0.7 and border.g > 0.5:
		return UI.wood("wood_card_sel").duplicate()
	if bg.r < 0.8 and absf(bg.r - bg.g) < 0.06:
		return UI.wood("wood_card_off").duplicate()
	return UI.wood("wood_card").duplicate()

func _process(delta: float) -> void:
	t += delta
	if toast_t > 0.0:
		toast_t -= delta
		if toast_lbl != null:
			toast_lbl.modulate.a = clampf(toast_t, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
	var o := G.off()
	draw_rect(Rect2(-o, Vector2(1280, 720) + o * 2.0), Color(0.05, 0.08, 0.03, 0.45))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_header("成就")
	content_root = Control.new()
	content_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	content_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content_root)
	toast_lbl = UI.label("", 22, Color(1.0, 0.95, 0.55), true, 6)
	toast_lbl.position = Vector2(0, 62)
	toast_lbl.size = Vector2(1280, 30)
	toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl.z_index = 6
	add_child(toast_lbl)
	_rebuild()

func _rebuild() -> void:
	for c in content_root.get_children():
		content_root.remove_child(c)
		c.queue_free()
	var got := 0
	for a in ACH.LIST:
		if G.ach.has(a["id"]):
			got += 1
	var pending := G.pending_ach_count()
	var info := UI.label("已达成 %d / %d　·　当前花种 %d" % [got, ACH.LIST.size(), G.seeds], 22, Color(1, 1, 0.9), true, 6)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var info_row := UI.coin_row(info, 26, false)
	info_row.position = Vector2(44, 92)
	info_row.size = Vector2(530, 36)
	content_root.add_child(info_row)

	# 顶部醒目「一键领取全部奖励」按钮
	var claim_btn := UI.button_variant("一键领取全部奖励（%d）" % pending if pending > 0 else "已全部领取", Vector2(260, 40), 18, "primary" if pending > 0 else "ghost")
	claim_btn.position = Vector2(580, 88)
	claim_btn.disabled = (pending == 0)
	claim_btn.pressed.connect(func():
		var res := G.claim_all_ach()
		if int(res["count"]) > 0:
			var s := "已领取 %d 项成就奖励：花种 +%d！" % [int(res["count"]), int(res["seeds"])]
			if not (res["bonuses"] as Array).is_empty():
				s += "　解锁 " + "、".join(res["bonuses"])
			toast_lbl.text = s
			toast_t = 3.2
			_rebuild())
	content_root.add_child(claim_btn)

	var sc := ScrollContainer.new()
	sc.position = Vector2(40, 138)
	sc.size = Vector2(800, 562)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)
	content_root.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	# 待领取排最前，已达成已领取其次，未达成在后
	var ordered: Array = []
	for pass_i in 3:
		for a in ACH.LIST:
			var done: bool = G.ach.has(a["id"])
			var claimed: bool = G.ach_claimed.has(a["id"])
			if (pass_i == 0 and done and not claimed) or (pass_i == 1 and done and claimed) or (pass_i == 2 and not done):
				ordered.append(a)
	for a in ordered:
		var id := str(a["id"])
		var done: bool = G.ach.has(id)
		var claimed: bool = G.ach_claimed.has(id)
		var can_claim := done and not claimed
		var pc := PanelContainer.new()
		pc.custom_minimum_size = Vector2(380, 92)
		pc.add_theme_stylebox_override("panel", card_box(Color(0.99, 0.94, 0.72) if done else Color(0.78, 0.76, 0.7), Color(0.85, 0.62, 0.12) if can_claim else (Color(0.55, 0.4, 0.18) if done else Color(0.45, 0.42, 0.38))))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		pc.add_child(hb)
		var star := UI.label("★" if done else "☆", 38, Color(1, 0.72, 0.1) if done else Color(0.5, 0.48, 0.45), true)
		star.custom_minimum_size = Vector2(40, 0)
		hb.add_child(star)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)
		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		var n := UI.label(str(a["name"]), 21, INK if done else Color(0.3, 0.28, 0.26), true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		top_row.add_child(n)
		var rw_txt := "+%d花种" % ACH.reward_seeds(a)
		if can_claim:
			rw_txt = "可领取 " + rw_txt
		elif claimed:
			rw_txt = "已领 " + rw_txt
		var rl := UI.label(rw_txt, 16, Color(0.78, 0.26, 0.04) if can_claim else (Color(0.16, 0.46, 0.14) if claimed else Color(0.56, 0.32, 0.06)), true)
		top_row.add_child(rl)
		vb.add_child(top_row)
		var desc := str(a["desc"])
		if a.has("stat") and not done:
			desc += "（%d / %d）" % [mini(int(G.stats.get(a["stat"], 0)), int(a["need"])), int(a["need"])]
		elif done:
			desc += "　" + str(G.ach[id])
		if a.has("bonus"):
			desc += " · " + str(a["bonus"])
		var dl := UI.label(desc, 15, INK2 if done else Color(0.35, 0.33, 0.3))
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.custom_minimum_size = Vector2(304, 0)
		vb.add_child(dl)
		grid.add_child(pc)

	# 右侧：排行榜 + 每日挑战
	var side := PanelContainer.new()
	side.position = Vector2(860, 138)
	side.custom_minimum_size = Vector2(380, 562)
	var sb := card_box()
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	side.add_theme_stylebox_override("panel", sb)
	content_root.add_child(side)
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
