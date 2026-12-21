extends RefCounted
# 战斗 HUD、顶栏 3D 软胶图标自动挂载、铲子槽、天气卡、花蜜槽、Boss 血条与结算面板

const D = preload("res://scripts/data.gd")
const DU = preload("res://scripts/draw_util.gd")
const UI = preload("res://scripts/ui.gd")
const RewardS = preload("res://scripts/reward.gd")

static var _ui_icons: Dictionary = {}

# 自动检测 res://art/ui/<name>_icon.png，存在即加载 3D 软胶图标，不存在则返回 null 自动回退
static func ui_icon(name: String) -> Texture2D:
	if not _ui_icons.has(name):
		var p := "res://art/ui/%s_icon.png" % name
		_ui_icons[name] = load(p) if ResourceLoader.exists(p) else null
	return _ui_icons[name]

static func draw_shovel_icon(ci: CanvasItem, c: Vector2, size: float, rot: float = 0.0, scale_xy: Vector2 = Vector2.ONE, mod: Color = Color.WHITE) -> void:
	var tex := ui_icon("shovel")
	if tex == null:
		return
	ci.draw_set_transform(c, rot, scale_xy)
	ci.draw_texture_rect(tex, Rect2(-size * 0.5, -size * 0.5, size, size), false, mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _apply_btn_icon(btn: Button, icon_name: String, icon_sz: int = 24) -> void:
	var tex := ui_icon(icon_name)
	if tex == null:
		return
	btn.icon = tex
	btn.expand_icon = true
	btn.add_theme_constant_override("icon_max_width", icon_sz)
	btn.add_theme_constant_override("h_separation", 4)

static func _attach_pause_settings_icon(node: Node) -> void:
	var tex := ui_icon("settings")
	if tex == null:
		return
	for ch in node.get_children():
		if ch is Button and (ch as Button).text == "设置":
			_apply_btn_icon(ch as Button, "settings", 26)
			return
		_attach_pause_settings_icon(ch)

static func build_ui(game) -> void:
	game.ui_layer = CanvasLayer.new()
	game.ui_layer.layer = 10
	game.ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	game.add_child(game.ui_layer)
	game.ui = Control.new()
	game.ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.size = G.BASE
	game.ui.position = G.off()
	game.ui_layer.add_child(game.ui)
	var tb := G.is_touch()
	var wide := G.off().x >= 100.0
	var pb_sz := (Vector2(116, 60) if tb else Vector2(104, 48)) if wide else (Vector2(96, 56) if tb else Vector2(88, 46))
	var pb_pos := (Vector2(1154, 14) if tb else Vector2(1164, 20)) if wide else (Vector2(1076, 14) if tb else Vector2(1084, 20))
	game.pause_btn = UI.button("暂停", pb_sz, 20 if ui_icon("pause") != null else (22 if not wide else 24))
	game.pause_btn.position = pb_pos
	_apply_btn_icon(game.pause_btn, "pause", 24 if wide else 20)
	game.pause_btn.pressed.connect(game.toggle_pause)
	game.ui.add_child(game.pause_btn)

	var sb_sz := (Vector2(116, 56) if tb else Vector2(104, 46)) if wide else (Vector2(96, 52) if tb else Vector2(88, 44))
	var sb_pos := (Vector2(1154, 78) if tb else Vector2(1164, 74)) if wide else (Vector2(1076, 76) if tb else Vector2(1084, 74))
	game.speed_btn = UI.button(G.speed_text(), sb_sz, 20 if ui_icon("speed") != null else (22 if not wide else 24))
	game.speed_btn.position = sb_pos
	_apply_btn_icon(game.speed_btn, "speed", 22 if wide else 18)
	for stn in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxTexture = UI.wood("wood_card_sel" if stn == "pressed" else "wood_card", 6.0).duplicate()
		if stn == "hover":
			sb.modulate_color = Color(1.12, 1.1, 1.05)
		game.speed_btn.add_theme_stylebox_override(stn, sb)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		game.speed_btn.add_theme_color_override(cn, Color(0.36, 0.2, 0.07))
	game.speed_btn.add_theme_constant_override("outline_size", 0)
	game.speed_btn.tooltip_text = "游戏速度：点击切换 ×1 / ×1.5 / ×2 / ×3（快捷键 F）"
	game.speed_btn.focus_mode = Control.FOCUS_NONE
	game.speed_btn.pressed.connect(game._cycle_speed)
	game.ui.add_child(game.speed_btn)

	game.banner = UI.label("", 72, Color.WHITE, true, 16)
	game.banner.position = Vector2(0, 300)
	game.banner.size = Vector2(1280, 140)
	game.banner.pivot_offset = Vector2(640, 70)
	game.banner.visible = false
	game.banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(game.banner)

	var pause_btns: Array = [["继续", game.toggle_pause], ["图鉴", game.open_almanac], ["设置", game.open_settings]]
	if game.can_rechoose():
		pause_btns.append(["重新选卡", game.rechoose_cards])
	pause_btns.append(["重新开始", game.restart])
	pause_btns.append([game._back_label(), game._back])
	game.pause_panel = UI.panel("游戏暂停", "休息一下，害虫们也停下来了。", pause_btns)
	_attach_pause_settings_icon(game.pause_panel)
	game.pause_panel.visible = false
	game.ui.add_child(game.pause_panel)
	if G.has_arg("--test-pause"):
		game.get_tree().create_timer(2.5, true, false, true).timeout.connect(func():
			game.toggle_pause()
			if G.has_arg("--test-almanac"):
				game.open_almanac())

static func _shovel_box(ci: CanvasItem, r: Rect2, bg: Color, border: Color, bw: int, radius: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(int(round(radius)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)

static func dashed_round_rect(ci: CanvasItem, r: Rect2, rad: float, col: Color, w: float, dash: float, gap: float, t: float) -> void:
	var pts := PackedVector2Array()
	var rr := minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var corners := [
		[r.position + Vector2(rr, rr), PI, PI * 1.5],
		[Vector2(r.end.x - rr, r.position.y + rr), PI * 1.5, TAU],
		[r.end - Vector2(rr, rr), 0.0, PI * 0.5],
		[Vector2(r.position.x + rr, r.end.y - rr), PI * 0.5, PI],
	]
	for cnr in corners:
		var cc: Vector2 = cnr[0]
		for i in 7:
			var a: float = lerpf(cnr[1], cnr[2], float(i) / 6.0)
			pts.append(cc + Vector2(cos(a), sin(a)) * rr)
	pts.append(pts[0])
	var period := dash + gap
	var phase := fmod(t * 18.0, period)
	var acc := -phase
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		if seg <= 0.001:
			continue
		var d := 0.0
		while d < seg:
			var t0 := fmod(acc + d + period * 4.0, period)
			var step: float
			if t0 < dash:
				step = minf(dash - t0, seg - d)
				ci.draw_line(a.lerp(b, d / seg), a.lerp(b, (d + step) / seg), col, w)
			else:
				step = minf(period - t0, seg - d)
			d += maxf(step, 0.01)
		acc += seg

static func draw_shovel_slot(game, ci: CanvasItem, sr: Rect2) -> void:
	var active: bool = game.selected == "shovel"
	var mp: Vector2 = game.get_global_mouse_position() - game.position
	var hov: bool = (not game.touch) and game.state == "play" and sr.has_point(mp)
	var k := sr.size.x / 84.0
	var c := sr.get_center()
	var sc := 1.0
	if hov:
		sc += 0.05
	if active:
		sc += 0.02 + 0.015 * sin(game.fog_t * 5.0)
	var r := Rect2(c - sr.size * sc * 0.5, sr.size * sc)
	var rad := 14.0 * k
	_shovel_box(ci, Rect2(r.position + Vector2(0, 4.0 * k), r.size), Color(0.16, 0.09, 0.03, 0.32), Color(0, 0, 0, 0), 0, rad)
	if active:
		var glow: float = 0.55 + 0.35 * sin(float(game.fog_t) * 6.0)
		for i in 3:
			var g := float(3 - i) * 3.0 * k
			_shovel_box(ci, r.grow(g), Color(1.0, 0.55, 0.3, 0.0), Color(1.0, 0.62, 0.32, 0.16 * glow + 0.06 * float(i)), 3, rad + g)
	var frame := Color(0.56, 0.36, 0.18) if not hov else Color(0.64, 0.42, 0.21)
	if active:
		frame = Color(0.93, 0.45, 0.30)
	_shovel_box(ci, r, frame, Color(0.30, 0.19, 0.09), 3, rad)
	var inner := r.grow(-5.0 * k)
	var cream := Color(0.97, 0.92, 0.78) if not hov else Color(1.0, 0.96, 0.84)
	if active:
		cream = Color(1.0, 0.89, 0.76)
	_shovel_box(ci, inner, cream, Color(0.40, 0.25, 0.11, 0.55), 2, rad - 4.0 * k)
	var hi := StyleBoxFlat.new()
	hi.bg_color = Color(1, 1, 1, 0.28 if not active else 0.34)
	hi.set_corner_radius_all(int(round(rad - 5.0 * k)))
	hi.corner_radius_bottom_left = 2
	hi.corner_radius_bottom_right = 2
	ci.draw_style_box(hi, Rect2(inner.position + Vector2(3, 3) * k, Vector2(inner.size.x - 6.0 * k, inner.size.y * 0.30)))
	var lab_h := 19.0 * k
	var lab := Rect2(inner.position.x + 2.0 * k, inner.end.y - lab_h - 2.0 * k, inner.size.x - 4.0 * k, lab_h)
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.90, 0.80, 0.60, 0.95) if not active else Color(0.93, 0.42, 0.28, 0.96)
	lsb.corner_radius_bottom_left = int(round(rad - 5.0 * k))
	lsb.corner_radius_bottom_right = int(round(rad - 5.0 * k))
	lsb.corner_radius_top_left = 4
	lsb.corner_radius_top_right = 4
	ci.draw_style_box(lsb, lab)
	var txt := "铲除中" if active else "铲除"
	var fs := int(round(13.0 * k))
	ci.draw_string(G.font_bold, Vector2(lab.position.x, lab.position.y + lab.size.y * 0.5 + float(fs) * 0.36), txt, HORIZONTAL_ALIGNMENT_CENTER, lab.size.x, fs, Color(1.0, 0.96, 0.88) if active else Color(0.36, 0.21, 0.08))
	var icon_area := Rect2(inner.position, Vector2(inner.size.x, inner.size.y - lab_h))
	var ic := icon_area.get_center() + Vector2(0, 1.0 * k)
	var isize := minf(icon_area.size.x, icon_area.size.y) * 1.12
	var rot := 0.0
	var sq := Vector2.ONE
	if hov:
		rot = -0.10 + 0.03 * sin(game.fog_t * 9.0)
		var q := sin(game.fog_t * 9.0) * 0.025
		sq = Vector2(1.0 + q, 1.0 - q)
	if active:
		rot = 0.12 * sin(game.fog_t * 7.0)
	draw_shovel_icon(ci, ic + Vector2(1.5, 2.5) * k, isize, rot, sq, Color(0.25, 0.14, 0.05, 0.22))
	draw_shovel_icon(ci, ic, isize, rot, sq)
	if not game.touch:
		var bs := maxf(16.0, 18.0 * k)
		var br := Rect2(r.position + Vector2(-4.0, -5.0) * k, Vector2(bs, bs))
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.36, 0.22, 0.09) if not active else Color(0.80, 0.32, 0.20)
		bsb.border_color = Color(1.0, 0.93, 0.72)
		bsb.set_border_width_all(2)
		bsb.set_corner_radius_all(int(round(bs * 0.5)))
		ci.draw_style_box(bsb, br)
		ci.draw_string(G.font_bold, Vector2(br.position.x, br.position.y + bs * 0.5 + 5.0 * k), "Q", HORIZONTAL_ALIGNMENT_CENTER, bs, int(round(maxf(11.0, 12.0 * k))), Color(1.0, 0.95, 0.8))

static func draw_shovel_cell(game, ci: CanvasItem, hr: Rect2, ok: bool, pulse: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = true
	sb.set_corner_radius_all(12)
	if ok:
		sb.bg_color = Color(1.0, 0.52, 0.36, 0.20 + 0.06 * pulse)
		sb.border_color = Color(1.0, 0.50, 0.32, 0.0)
		sb.set_border_width_all(0)
		ci.draw_style_box(sb, hr)
		var col := Color(1.0, 0.46, 0.28, 0.65 + 0.35 * pulse)
		var edge := Color(1.0, 0.86, 0.55, 0.55 + 0.3 * pulse)
		dashed_round_rect(ci, hr.grow(1.5), 12.0, edge, 6.0, 12.0, 6.0, game.fog_t)
		dashed_round_rect(ci, hr, 12.0, col, 4.0, 12.0, 6.0, game.fog_t)
	else:
		sb.bg_color = Color(0.35, 0.22, 0.12, 0.10)
		sb.border_color = Color(0.45, 0.30, 0.16, 0.35)
		sb.set_border_width_all(2)
		ci.draw_style_box(sb, hr)

static func draw_shovel_cursor(game, ci: CanvasItem) -> void:
	if game.touch and not game.dragging:
		return
	var m: Vector2 = game.drag_target_pos() if game.dragging else (game.get_global_mouse_position() - game.position)
	var on_plant := false
	if game.hover.x >= 0 and game.hover.y >= 0 and game.hover.y < game.ROWS and game.hover.x < game.COLS:
		on_plant = game.grid[game.hover.y][game.hover.x] != null
	var wig: float = (0.16 * sin(float(game.fog_t) * 16.0)) if on_plant else (0.03 * sin(float(game.fog_t) * 3.0))
	var rot := -0.35 + wig
	var size := 78.0
	var c := m + Vector2(20, -22)
	draw_shovel_icon(ci, c + Vector2(2, 3), size, rot, Vector2.ONE, Color(0.15, 0.08, 0.02, 0.28))
	draw_shovel_icon(ci, c, size, rot)

static func draw_top_bar(game, ci: CanvasItem) -> void:
	var ox := G.off().x + 20.0
	ci.draw_rect(Rect2(-ox, -20, 1280 + ox * 2.0, 152), Color(0.5, 0.33, 0.18))
	for i in 4:
		ci.draw_line(Vector2(-ox, float(i) * 38.0), Vector2(1280 + ox, float(i) * 38.0), Color(0.42, 0.27, 0.14), 3.0)
	ci.draw_rect(Rect2(-ox, 128, 1280 + ox * 2.0, 6), Color(0.35, 0.22, 0.1))
	# 露珠计数框（自动挂载 3D 软胶露珠图标，不存在时回退 proj_dew）
	ci.draw_rect(Rect2(10, 10, 104, 112), Color(0.3, 0.2, 0.1))
	ci.draw_rect(Rect2(14, 14, 96, 104), Color(0.93, 0.86, 0.68))
	var dew_tex := ui_icon("dew")
	if dew_tex != null:
		var ds: float = 58.0 + float(game.dew_bump) * 8.0
		ci.draw_texture_rect(dew_tex, Rect2(game.DEW_POS - Vector2(ds * 0.5, ds * 0.5 - 2.0), Vector2(ds, ds)), false)
	else:
		G.draw_spr(ci, "proj_dew", 0, game.DEW_POS, 1.9)
	# 卡片底
	if game.conveyor:
		var br := Rect2(game.CARD_X - 8, game.CARD_Y - 4, game.card_rect(8).position.x - game.CARD_X + 4, game.CARD_H + 8)
		ci.draw_rect(br, Color(0.22, 0.2, 0.2))
		var off: float = fmod(float(game.belt_scroll), 30.0)
		for i in 40:
			var x := br.end.x - float(i) * 30.0 + off - 30.0
			if x < br.position.x or x > br.end.x - 10:
				continue
			ci.draw_polyline(PackedVector2Array([Vector2(x + 10, br.end.y - 14), Vector2(x, br.end.y - 8), Vector2(x + 10, br.end.y - 2)]), Color(0.5, 0.48, 0.45), 3.0)
		for i in range(game.cards.size(), 8):
			ci.draw_rect(game.card_rect(i), Color(1, 1, 1, 0.08), false, 2.0)
	for i in game.cards.size():
		var rc: Rect2 = game.card_rect(i)
		ci.draw_rect(rc.grow(3), Color(0.3, 0.2, 0.1))
		ci.draw_rect(rc, Color(0.95, 0.9, 0.75))
		ci.draw_rect(Rect2(rc.position + Vector2(5, 5), Vector2(rc.size.x - 10, 72)), Color(0.72, 0.86, 0.6))
	draw_shovel_slot(game, ci, game.shovel_slot_rect())

static func draw_weather_card(game, ci: CanvasItem) -> void:
	var wd: Dictionary = game.WEATHERS[game.weather]
	var r := Rect2(10, game.CARD_Y + game.CARD_H + 14, 228, 66)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.94, 0.8, 0.95)
	sb.border_color = Color(0.45, 0.28, 0.1)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	ci.draw_style_box(sb, r)
	var tex: Texture2D = G.weather_icon(game.weather)
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(r.position + Vector2(6, 3), Vector2(60, 60)), false)
	ci.draw_string(G.font_bold, r.position + Vector2(72, 30), str(wd["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.4, 0.22, 0.06))
	var k: float = clampf(float(game.weather_t) / 22.0, 0.0, 1.0)
	ci.draw_rect(Rect2(r.position + Vector2(72, 42), Vector2(140, 10)), Color(0.5, 0.4, 0.3, 0.4))
	ci.draw_rect(Rect2(r.position + Vector2(72, 42), Vector2(140 * k, 10)), wd["col"].darkened(0.15))
	ci.draw_string(G.font, r.position + Vector2(150, 30), "%d 秒" % int(ceil(game.weather_t)), HORIZONTAL_ALIGNMENT_RIGHT, 70, 16, Color(0.45, 0.32, 0.18))

static func draw_nectar_drop(ci: CanvasItem, c: Vector2, sc: float, tt: float) -> void:
	var pulse := 1.0 + sin(tt * 6.0) * 0.08
	ci.draw_circle(c, 22.0 * sc * pulse, Color(1.0, 0.85, 0.2, 0.24))
	ci.draw_circle(c, 15.0 * sc * pulse, Color(1.0, 0.9, 0.35, 0.42))
	var pts := PackedVector2Array([
		c + Vector2(0, -16 * sc),
		c + Vector2(11 * sc, 2 * sc),
		c + Vector2(7 * sc, 13 * sc),
		c + Vector2(0, 15 * sc),
		c + Vector2(-7 * sc, 13 * sc),
		c + Vector2(-11 * sc, 2 * sc),
	])
	ci.draw_colored_polygon(pts, Color(1.0, 0.78, 0.12))
	ci.draw_circle(c + Vector2(-3.5 * sc, 2 * sc), 4.0 * sc, Color(1.0, 0.97, 0.78, 0.9))

static func draw_nectar_hud(game, ci: CanvasItem) -> void:
	for nd in game.nectar_drops:
		var p: Vector2 = nd["pos"]
		var bob := sin(float(nd["t"]) * 4.5) * 4.0
		DU.ellipse(ci, p + Vector2(0, 16), 14, 5, Color(0, 0, 0, 0.25))
		draw_nectar_drop(ci, p + Vector2(0, -6 + bob), 1.05, float(nd["t"]))
	if game.nectar_burst_flash > 0.0:
		ci.draw_rect(Rect2(-G.off().x - 20, -20, 1320 + G.off().x * 2.0, 760), Color(1.0, 0.9, 0.35, 0.18 * game.nectar_burst_flash))
	var nr: Rect2 = game.nectar_rect()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.28, 0.18, 0.06, 0.92) if game.selected != "nectar" else Color(0.55, 0.38, 0.08, 0.96)
	sb.border_color = Color(1.0, 0.88, 0.3) if game.selected == "nectar" else Color(0.78, 0.6, 0.25)
	sb.set_border_width_all(3 if game.selected == "nectar" else 2)
	sb.set_corner_radius_all(18)
	ci.draw_style_box(sb, nr)
	draw_nectar_drop(ci, nr.position + Vector2(28, 30), 0.9, game.fog_t)
	ci.draw_string(G.font_bold, nr.position + Vector2(50, 26), "黄金花蜜 [E]" if not game.touch else "黄金花蜜", HORIZONTAL_ALIGNMENT_LEFT, 160, 16, Color(1.0, 0.93, 0.65))
	if game.sandbox:
		ci.draw_string(G.font_bold, nr.position + Vector2(54, 49), "无限爆发", HORIZONTAL_ALIGNMENT_LEFT, 160, 17, Color(1.0, 0.88, 0.3))
	else:
		for i in game.NECTAR_MAX:
			var cx := nr.position.x + 68.0 + float(i) * 44.0
			var cy := nr.position.y + 44.0
			var full: bool = i < game.nectar
			ci.draw_circle(Vector2(cx, cy), 12.0, Color(0.18, 0.11, 0.04))
			ci.draw_circle(Vector2(cx, cy), 9.5, Color(1.0, 0.82, 0.18) if full else Color(0.35, 0.26, 0.16))
			if full:
				ci.draw_circle(Vector2(cx - 2.5, cy - 2.5), 3.0, Color(1.0, 0.98, 0.8))

static func draw_boss_overlay(game, ci: CanvasItem) -> void:
	if game.boss_rage_flash > 0.0:
		ci.draw_rect(Rect2(-G.off().x - 20, -20, 1320 + G.off().x * 2.0, 760), Color(1.0, 0.22, 0.12, 0.22 * game.boss_rage_flash))
	if game.boss != null and is_instance_valid(game.boss) and not game.boss.dead:
		var br := Rect2(310, 134, 660, 38)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.18, 0.05, 0.04, 0.92)
		bsb.border_color = Color(1.0, 0.35, 0.2) if game.boss.boss_enraged else Color(0.95, 0.75, 0.28)
		bsb.set_border_width_all(3)
		bsb.set_corner_radius_all(10)
		ci.draw_style_box(bsb, br)
		var ratio: float = clampf(float(game.boss.hp) / maxf(1.0, float(game.boss.max_hp)), 0.0, 1.0)
		var inner := Rect2(br.position + Vector2(174, 9), Vector2(br.size.x - 312, 20))
		ci.draw_rect(inner, Color(0.28, 0.12, 0.1))
		var fill_col := Color(0.95, 0.25, 0.18) if game.boss.boss_enraged else Color(0.95, 0.62, 0.15)
		ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x * ratio, inner.size.y)), fill_col)
		ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x * ratio, 6)), Color(1.0, 0.9, 0.6, 0.65))
		var mx := inner.position.x + inner.size.x * 0.5
		ci.draw_line(Vector2(mx, inner.position.y - 3), Vector2(mx, inner.end.y + 3), Color(1.0, 0.95, 0.75), 2.5)
		var bnm := str(D.ENEMIES[game.boss.kind]["name"])
		var tag := "【狂暴】" if game.boss.boss_enraged else "【首领】"
		ci.draw_string(G.font_bold, br.position + Vector2(12, 26), tag + bnm, HORIZONTAL_ALIGNMENT_LEFT, 166, 16, Color(1.0, 0.45, 0.35) if game.boss.boss_enraged else Color(1.0, 0.9, 0.55))
		ci.draw_string(G.font_bold, Vector2(inner.end.x + 8, br.position.y + 26), "%d / %d" % [int(ceil(maxf(0.0, game.boss.hp))), int(game.boss.max_hp)], HORIZONTAL_ALIGNMENT_RIGHT, 128, 15, Color(1.0, 0.95, 0.85))
	if game.boss_intro_t > 0.0 and D.ENEMIES.has(game.boss_intro_kind):
		var a: float = clampf(minf((2.4 - float(game.boss_intro_t)) * 4.0, float(game.boss_intro_t) * 2.2), 0.0, 1.0)
		var hr := Rect2(260, 224, 760, 104)
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color(0.22, 0.04, 0.04, 0.9 * a)
		hsb.border_color = Color(1.0, 0.8, 0.25, 0.95 * a)
		hsb.set_border_width_all(4)
		hsb.set_corner_radius_all(16)
		ci.draw_style_box(hsb, hr)
		var info: Array = game.BOSS_INFO.get(game.boss_intro_kind, ["强力首领", "全力守卫花园防线！"])
		var head := "⚠ 首领降临 · %s（%s）" % [D.ENEMIES[game.boss_intro_kind]["name"], info[0]]
		ci.draw_string(G.font_bold, hr.position + Vector2(0, 48), head, HORIZONTAL_ALIGNMENT_CENTER, hr.size.x, 30, Color(1.0, 0.9, 0.35, a))
		ci.draw_string(G.font, hr.position + Vector2(0, 82), str(info[1]), HORIZONTAL_ALIGNMENT_CENTER, hr.size.x, 20, Color(1.0, 0.92, 0.82, a))

static func draw_hud(game, ci: CanvasItem) -> void:
	var f: Font = G.font_bold
	if game.conveyor:
		ci.draw_string(f, Vector2(14, 100), "传送带", HORIZONTAL_ALIGNMENT_CENTER, 96, 20, Color(0.3, 0.2, 0.08))
	else:
		ci.draw_string(f, Vector2(14, 104 + game.dew_bump * 2.0), str(game.dew), HORIZONTAL_ALIGNMENT_CENTER, 96, int(30 + game.dew_bump * 8.0), Color(0.3, 0.2, 0.08).lerp(Color(0.1, 0.45, 0.85), game.dew_bump))
	for i in game.cards.size():
		var id: String = game.cards[i]
		var rc: Rect2 = game.card_rect(i)
		var pd: Dictionary = D.PLANTS[id]
		var nfs := 15 if str(pd["name"]).length() <= 3 else 13
		if game.card_w < game.CARD_W:
			nfs = 14 if str(pd["name"]).length() <= 3 else 11
		ci.draw_string(G.font, rc.position + Vector2(0, 94), str(pd["name"]), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, nfs, Color(0.3, 0.2, 0.1))
		if game.conveyor:
			if game.sel_idx == i:
				ci.draw_rect(rc.grow(2), Color(1, 0.95, 0.3), false, 4.0)
			continue
		ci.draw_string(f, rc.position + Vector2(0, 110), str(pd["cost"]), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, 17, Color(0.15, 0.35, 0.6))
		var left := float(game.cd[id])
		var poor: bool = game.dew < int(pd["cost"])
		if poor or left > 0.0:
			ci.draw_rect(rc, Color(0.05, 0.05, 0.1, 0.45))
		if poor:
			ci.draw_rect(Rect2(rc.position + Vector2(4, 96), Vector2(rc.size.x - 8, 18)), Color(0.55, 0.1, 0.08, 0.85))
			ci.draw_string(f, rc.position + Vector2(0, 110), str(pd["cost"]), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, 17, Color(1, 0.85, 0.8))
		if left > 0.0:
			var k := left / float(pd["cd"])
			ci.draw_rect(Rect2(rc.position, Vector2(rc.size.x, rc.size.y * k)), Color(0, 0, 0, 0.4))
			ci.draw_line(rc.position + Vector2(2, rc.size.y * k), rc.position + Vector2(rc.size.x - 2, rc.size.y * k), Color(1, 1, 0.85, 0.7), 2.0)
			game.card_flash[id] = 0.35
			ci.draw_string(f, rc.position + Vector2(0, 58), "%d" % int(ceil(left)), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, 26, Color(1, 1, 1, 0.95))
		if left <= 0.0 and float(game.card_flash.get(id, 0.0)) > 0.0 and float(game.card_flash[id]) < 0.34:
			var cf := float(game.card_flash[id]) / 0.34
			ci.draw_rect(rc, Color(1, 1, 0.85, 0.55 * cf))
		if left <= 0.0 and not poor:
			ci.draw_rect(rc.grow(1), Color(1, 0.95, 0.55, 0.35 + 0.2 * sin(game.fog_t * 3.0)), false, 2.0)
		if game.selected == id:
			ci.draw_rect(rc.grow(3), Color(1, 0.95, 0.3, 0.75 + 0.25 * sin(game.fog_t * 8.0)), false, 5.0)
	if game.freeze_flash > 0.0:
		ci.draw_rect(Rect2(-G.off().x - 20, -20, 1320 + G.off().x * 2.0, 760), Color(0.7, 0.9, 1.0, 0.3 * game.freeze_flash))
	if game.wind_t > 0.0:
		for i in 18:
			var wy: float = game.LAWN_Y + fmod(float(i * 47), game.CH * game.ROWS)
			var wx: float = game.LAWN_X + fmod(float(i * 139) + (1.2 - game.wind_t) * 900.0, game.CW * game.COLS + 200.0)
			ci.draw_line(Vector2(wx, wy), Vector2(wx + 70, wy - 6), Color(1, 1, 1, 0.55 * game.wind_t), 3.0)
	var tip_id := ""
	var tip_i := -1
	var mp: Vector2 = game.get_global_mouse_position() - game.position
	if game.state == "play" and not game.touch and not game.dragging:
		for i in game.cards.size():
			if game.card_rect(i).has_point(mp):
				tip_id = game.cards[i]
				tip_i = i
	if tip_id != "" and D.PLANTS.has(tip_id):
		var pd2: Dictionary = D.PLANTS[tip_id]
		var desc: String = str(pd2["desc"])
		var tr := Rect2(game.card_rect(tip_i).position + Vector2(0, game.CARD_H + 10), Vector2(300, 74))
		tr.position.x = clampf(tr.position.x, 10.0, 1270.0 - tr.size.x)
		ci.draw_rect(tr.grow(3), Color(0.3, 0.2, 0.1, 0.95))
		ci.draw_rect(tr, Color(0.98, 0.94, 0.8, 0.97))
		ci.draw_string(G.font_bold, tr.position + Vector2(10, 22), "%s  ·  %d 露珠" % [pd2["name"], int(pd2["cost"])], HORIZONTAL_ALIGNMENT_LEFT, 280, 17, Color(0.35, 0.2, 0.08))
		ci.draw_multiline_string(G.font, tr.position + Vector2(10, 44), desc, HORIZONTAL_ALIGNMENT_LEFT, 280, 13, 2, Color(0.3, 0.25, 0.2))
	if game.msg_t > 0.0:
		var ma: float = minf(1.0, float(game.msg_t) * 2.0)
		var mw: float = f.get_string_size(str(game.msg), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0
		var mr := Rect2(game.LAWN_X + game.CW * game.COLS * 0.5 - mw * 0.5, game.CARD_Y + game.CARD_H + 26.0, mw, 36)
		var msb := StyleBoxFlat.new()
		msb.bg_color = Color(0.25, 0.12, 0.06, 0.82 * ma)
		msb.set_corner_radius_all(18)
		ci.draw_style_box(msb, mr)
		ci.draw_string(f, mr.position + Vector2(18, 26), game.msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.9, 0.75, ma))
	if game.fun_mode == "weather" and game.weather != "":
		draw_weather_card(game, ci)
	var sre: float = game.shovel_rect().end.x if not game.conveyor else game.card_rect(8).position.x + 80.0
	var px := maxf(820.0, sre + 16.0)
	var bw: float = minf(320.0, (float(game.pause_btn.position.x) - 14.0 if game.pause_btn != null else 1150.0) - px)
	var title_s: String = ("沙盒演武 · " + str(D.THEME_NAMES[game.theme_idx])) if game.sandbox else (("无尽模式 · " + str(game.level["name"])) if game.endless else ("%s · %s" % [game.level["id"], game.level["name"]]))
	if game.endless and not game.season_mod.is_empty():
		var ma2: Dictionary = game.season_mod.get("a", {})
		var mb2: Dictionary = game.season_mod.get("b", {})
		title_s += "　本周：" + str(ma2.get("name", "")) + " / " + str(mb2.get("name", ""))
	ci.draw_string(f, Vector2(px, 40), title_s, HORIZONTAL_ALIGNMENT_LEFT, maxf(80.0, bw), 22 if bw >= 300.0 else (17 if bw >= 165.0 else 14), Color(1, 0.95, 0.8))
	if not game.sandbox:
		var bar := Rect2(px, 58, bw, 22)
		ci.draw_rect(bar.grow(3), Color(0.25, 0.15, 0.06))
		ci.draw_rect(bar, Color(0.35, 0.3, 0.25))
		var prog := float(game.wave_idx) / float(maxi(1, game.waves.size()))
		if game.endless:
			prog = float(game.wave_idx % 10) / 10.0
		ci.draw_rect(Rect2(bar.position, Vector2(bar.size.x * prog, bar.size.y)), Color(0.55, 0.85, 0.3))
		for i in game.waves.size():
			if game.waves[i]["big"]:
				var fx := bar.position.x + bar.size.x * float(i + 1) / float(game.waves.size()) - 6.0
				ci.draw_line(Vector2(fx, 52), Vector2(fx, 84), Color(0.3, 0.2, 0.1), 2.0)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(fx, 52), Vector2(fx - 14, 57), Vector2(fx, 62)]), Color(0.9, 0.2, 0.2) if game.wave_idx > i else Color(0.85, 0.8, 0.7))
		DU.ellipse(ci, Vector2(bar.position.x + bar.size.x * prog, 69), 10, 8, Color(0.8, 0.2, 0.15))
		ci.draw_circle(Vector2(bar.position.x + bar.size.x * prog - 8, 66), 5, Color(0.8, 0.2, 0.15))
	if game.boss != null and is_instance_valid(game.boss):
		var bb := Rect2(px + 70, 94, bw - 70, 16)
		ci.draw_string(f, Vector2(px, 109), str(D.ENEMIES[game.boss.kind]["name"]).substr(0, 4), HORIZONTAL_ALIGNMENT_LEFT, 68, 15, Color(1, 0.85, 0.4))
		if game.boss.kind != "king":
			for ph in ([0.6, 0.25] if game.boss.kind == "longhorn" else [0.66, 0.33]):
				var phx: float = bb.position.x + bb.size.x * ph
				ci.draw_line(Vector2(phx, bb.position.y - 2), Vector2(phx, bb.end.y + 2), Color(0.3, 0.1, 0.05), 2.0)
		ci.draw_rect(bb.grow(3), Color(0.25, 0.08, 0.05))
		ci.draw_rect(bb, Color(0.35, 0.18, 0.12))
		ci.draw_rect(Rect2(bb.position, Vector2(bb.size.x * maxf(0.0, game.boss.hp) / game.boss.max_hp, bb.size.y)), Color(0.95, 0.68, 0.15))
		ci.draw_rect(Rect2(bb.position, Vector2(bb.size.x * maxf(0.0, game.boss.hp) / game.boss.max_hp, 5)), Color(1, 0.88, 0.45))
	elif not game.sandbox:
		var wt := ("关卡进度  第 %d / %d 波" if bw >= 300.0 else "第 %d / %d 波") % [game.wave_idx, game.waves.size()]
		if game.endless:
			wt = "第 %d 波 · 最佳 %d" % [game.wave_idx, G.endless_best]
		ci.draw_string(G.font, Vector2(px, 110), wt, HORIZONTAL_ALIGNMENT_LEFT, 330, 18, Color(1, 0.95, 0.8))
	draw_nectar_hud(game, ci)
	draw_boss_overlay(game, ci)
	if game.selected == "shovel":
		draw_shovel_cursor(game, ci)
	elif game.selected == "nectar":
		draw_nectar_drop(ci, game.get_global_mouse_position() - game.position, 1.15, game.fog_t)

static func stars_box(game) -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for i in 3:
		var st := UI.label("★", 46, Color(1.0, 0.82, 0.15) if i < game.won_stars else Color(0.6, 0.55, 0.45), true, 4)
		row.add_child(st)
	vb.add_child(row)
	var lines := [["守住花园", true], ["没有用到喷水小车", game.carts_used == 0], ["没有损失植物", game.plants_lost == 0]]
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 16)
	for ln in lines:
		var l := UI.label(("√ " if ln[1] else "× ") + str(ln[0]), 16, Color(0.25, 0.5, 0.12) if ln[1] else Color(0.6, 0.35, 0.25), true)
		hb.add_child(l)
	vb.add_child(hb)
	return vb

static func show_end_panel(game) -> void:
	G.set_end_panel_open(true)
	if game.state == "won" and not game.won_reward.is_empty():
		var rp = RewardS.new()
		rp.reward = game.won_reward
		rp.on_close = func():
			rp.queue_free()
			game.won_reward = {}
			show_end_panel(game)
		game.ui.add_child(rp)
		game.pause_btn.visible = false
		if game.speed_btn != null:
			game.speed_btn.visible = false
		return
	var title := "守住花园啦！" if game.state == "won" else "害虫闯进屋里了……"
	var sub := "干得漂亮！" if game.state == "won" else "别灰心，换个阵容再来一次吧。"
	var btns: Array = []
	var extra: Control = null
	if game.endless:
		title = "无尽挑战结束"
		sub = "坚持了 %d 波　·　最佳记录 %d 波" % [game.wave_idx, G.endless_best]
		if game.wave_idx > 0:
			sub += "　·　获得 %d 颗花种" % (game.wave_idx / 2)
		btns = [["再来一次", game.restart], ["返回选关", game._back]]
	elif game.daily:
		if game.state == "won":
			title = "每日挑战完成！"
			sub = "今日 %s 挑战成功！" % G.today_str()
			extra = stars_box(game)
		else:
			title = "今日挑战未通过"
			sub = "今天随时可以再来挑战一次。"
		btns = [["再玩一次", game.restart], ["返回标题", game._back]]
	elif game.weekly:
		if game.state == "won":
			title = "本周挑战完成！"
			sub = "成功通过 %s 的限时特别规则！" % G.week_str()
			extra = stars_box(game)
		else:
			title = "本周挑战未通过"
			sub = "这周随时可以再来挑战。"
		btns = [["再玩一次", game.restart], ["返回标题", game._back]]
	elif game.custom:
		title = "自制关卡通过！" if game.state == "won" else "自制关卡未通过"
		sub = "关卡《%s》" % str(game.level["name"])
		if game.state == "won":
			extra = stars_box(game)
		btns = [["再玩一次", game.restart], ["返回编辑器", game._back]]
	elif game.fun_mode == "weather":
		title = "天气大乱斗过关！" if game.state == "won" else "没扛住恶劣天气……"
		sub = "狂风、暴雪、花粉雨一起上的滋味怎么样？"
		if game.state == "won":
			extra = stars_box(game)
		btns = [["再来一局", game.restart], ["返回趣味模式", game._back]]
	elif game.state == "won":
		var all_done: bool = int(game.level_idx) >= D.LEVELS.size() - 1
		sub = "你已经通关了全部关卡，是真正的花园守护神！" if all_done else "准备好迎接下一关的挑战了吗？"
		if game.won_seeds > 0:
			sub += "\n获得 %d 颗花种（累计 %d 颗，可在「升级」页面强化植物）" % [game.won_seeds, G.seeds]
		extra = stars_box(game)
		if not all_done:
			btns.append(["下一关", func(): game.main.start_level(game.level_idx + 1)])
		btns.append(["再玩一次", game.restart])
		btns.append(["返回选关", game._back])
	else:
		var fails := int(G.level_fails.get(game.level_idx, 0))
		if fails >= 2:
			sub = "已经卡了 %d 次——可以点「推荐阵容」一键换上克制植物，或在设置里切换「简单」难度。" % fails
			btns = [["使用推荐阵容重开", game._apply_hint_and_retry], ["再试一次", game.restart], ["返回选关", game._back]]
		else:
			btns = [["再试一次", game.restart], ["返回选关", game._back]]
	# 战后「本局最佳植物 / 输出榜」卡片
	var stats_box: Control = game.battle_stats.build_end_card()
	if extra != null:
		var wrap := VBoxContainer.new()
		wrap.add_theme_constant_override("separation", 6)
		extra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		wrap.add_child(extra)
		stats_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		wrap.add_child(stats_box)
		extra = wrap
	else:
		extra = stats_box
	game.end_panel = UI.panel(title, sub, btns, extra, true)
	game.ui.add_child(game.end_panel)
	game._fit_end_panel.call_deferred(game.end_panel)
	game.pause_btn.visible = false
	if game.speed_btn != null:
		game.speed_btn.visible = false
