extends Control
# v2.6 温室禅意花园：阳光玻璃穹顶、三层立体木质花架与稀有花盆、实体工具栏、
# 浇水壶倒水动画、图形需求气泡、自动掉落发光花种与花园小蜗牛

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const A = preload("res://scripts/almanac_data.gd")
const FX = preload("res://scripts/garden_fx.gd")
const DU = preload("res://scripts/draw_util.gd")

const TOOLS := [
	{"id": "water", "name": "浇水壶", "tip": "点击植物浇水成长"},
	{"id": "fertilize", "name": "花肥", "tip": "加速成长或提升等级（每日免费2次）"},
	{"id": "music", "name": "音乐盒", "tip": "播放音乐让植物愉悦并更快产花种"},
	{"id": "harvest", "name": "收获篮", "tip": "收获盛放植物获取花种与外观"},
	{"id": "plant", "name": "种花", "tip": "点击空花盆种下新植物"},
	{"id": "shovel", "name": "铲子", "tip": "点击植物可确认铲除"},
]

const FERT_FREE_DAILY := 2
const FERT_COST := 2
const DROP_DAILY_CAP := 20
const SEED_BAG_POS := Vector2(396.0, 40.0)
const SNAIL_Y := 566.0

var main = null
var on_close: Callable
var t := 0.0
var tool := "water"
var hover_plot := -1
var hover_tool := -1

var msg := ""
var msg_t := 0.0

# 顶部 UI 节点引用（无需整页重建即可丝滑刷新数字）
var ui_root: Control = null
var seeds_lbl: Label = null
var claim_btn: Button = null
var pots_btn: Button = null
var skin_lbl: Label = null

# 植物动态状态（12 盆）
var plot_bounce: Array = []   # float 0..1
var plot_moist: Array = []    # float 0..1 泥土湿润度

# 浇水壶动画状态
var water_anim: Dictionary = {} # {"idx": int, "t": float, "dur": float}

# 粒子与漂浮特效
var particles: Array = []     # {pos, vel, life, max_life, kind, col, r}
var float_texts: Array = []   # {pos, text, col, life, max_life}
var flying_seeds: Array = []  # {start, ctrl, end, t, dur}
var dropped_seeds: Array = [] # {pos, start, target, hop_t, ph, plot_idx}
var drop_timer := 3.5

# 环境氛围：金色光尘 & 蝴蝶
var motes: Array = []
var butterflies: Array = []

# 花园小蜗牛
var snail_x := 360.0
var snail_dir := 1.0
var snail_boost := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_garden_ext()
	G.play_music("menu")
	_init_runtime_state()
	_build_top_bar()

func _ensure_garden_ext() -> void:
	G.garden_ensure_v23()
	var td := Time.get_date_string_from_system()
	if str(G.garden.get("fert_day", "")) != td:
		G.garden["fert_day"] = td
		G.garden["fert_free"] = 0
	if str(G.garden.get("drop_day", "")) != td:
		G.garden["drop_day"] = td
		G.garden["drop_count"] = 0
	if not G.garden.has("default_pot"):
		G.garden["default_pot"] = ""

func _init_runtime_state() -> void:
	plot_bounce.clear()
	plot_moist.clear()
	var td := Time.get_date_string_from_system()
	var plots: Array = G.garden["plots"]
	for i in plots.size():
		plot_bounce.append(0.0)
		var pl: Dictionary = plots[i]
		plot_moist.append(0.88 if str(pl.get("watered", "")) == td else 0.0)
	motes.clear()
	for k in 26:
		motes.append({
			"pos": Vector2(randf_range(-80.0, 1360.0), randf_range(70.0, 560.0)),
			"vel": Vector2(randf_range(-10.0, 14.0), randf_range(-14.0, -4.0)),
			"r": randf_range(1.6, 3.4),
			"a": randf_range(0.35, 0.78),
			"ph": randf_range(0.0, TAU),
		})
	butterflies = [
		{"pos": Vector2(310.0, 165.0), "base": Vector2(360.0, 175.0), "rx": 140.0, "ry": 42.0, "spd": 0.42, "dir": 1.0, "ph": 0.4, "col": Color(1.0, 0.84, 0.34, 0.90)},
		{"pos": Vector2(960.0, 310.0), "base": Vector2(940.0, 300.0), "rx": 120.0, "ry": 38.0, "spd": 0.36, "dir": -1.0, "ph": 2.7, "col": Color(0.66, 0.88, 1.0, 0.88)},
	]

func _build_top_bar() -> void:
	if ui_root != null and is_instance_valid(ui_root):
		ui_root.queue_free()
	ui_root = Control.new()
	ui_root.name = "GardenUI"
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui_root)

	# 顶部柔和玻璃木饰顶栏底条（左到 1164，给右上角 FPS 徽章留足安全空间）
	var top_bg := Panel.new()
	top_bg.position = Vector2(12, 10)
	top_bg.size = Vector2(1154, 58)
	top_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.16, 0.24, 0.14, 0.76)
	tsb.border_color = Color(0.84, 0.93, 0.74, 0.42)
	tsb.set_border_width_all(2)
	tsb.set_corner_radius_all(16)
	tsb.shadow_color = Color(0, 0, 0, 0.22)
	tsb.shadow_size = 5
	top_bg.add_theme_stylebox_override("panel", tsb)
	ui_root.add_child(top_bg)

	# 返回按钮
	var back := UI.button_variant("← 返回", Vector2(112, 44), 20, "back")
	back.position = Vector2(22, 17)
	back.pressed.connect(func():
		if not UI.alive(back) or back.has_meta("done"):
			return
		back.set_meta("done", true)
		UI.call_safe(on_close))
	ui_root.add_child(back)

	# 标题
	var title := UI.label("温室花园", 30, Color(1.0, 0.94, 0.48), true, 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.position = Vector2(148, 15)
	title.size = Vector2(166, 48)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(title)

	# 花种计数胶囊
	var seed_pill := PanelContainer.new()
	seed_pill.position = Vector2(318, 17)
	seed_pill.size = Vector2(154, 44)
	seed_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spsb := StyleBoxFlat.new()
	spsb.bg_color = Color(0.24, 0.17, 0.08, 0.82)
	spsb.border_color = Color(0.96, 0.82, 0.34, 0.72)
	spsb.set_border_width_all(2)
	spsb.set_corner_radius_all(12)
	spsb.content_margin_left = 10
	spsb.content_margin_right = 10
	spsb.content_margin_top = 4
	spsb.content_margin_bottom = 4
	seed_pill.add_theme_stylebox_override("panel", spsb)
	seeds_lbl = UI.label("花种 %d" % G.seeds, 21, Color(1.0, 0.93, 0.44), true, 4)
	seeds_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var srow := UI.coin_row(seeds_lbl, 24, false)
	seed_pill.add_child(srow)
	ui_root.add_child(seed_pill)

	# 领取今日花种按钮
	claim_btn = UI.button_variant("", Vector2(162, 44), 18, "primary")
	claim_btn.position = Vector2(484, 17)
	claim_btn.pressed.connect(_claim)
	ui_root.add_child(claim_btn)

	# 盆栽图鉴 / 换盆按钮
	pots_btn = UI.button_variant("", Vector2(182, 44), 18, "secondary")
	pots_btn.position = Vector2(658, 17)
	pots_btn.pressed.connect(_show_rare_pots)
	ui_root.add_child(pots_btn)

	# 限定皮肤里程碑徽章（止于 x=1154，绝不与 1182 的 FPS 徽章重叠）
	var skin_pill := PanelContainer.new()
	skin_pill.position = Vector2(852, 17)
	skin_pill.size = Vector2(302, 44)
	skin_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sksb := StyleBoxFlat.new()
	sksb.bg_color = Color(0.20, 0.30, 0.22, 0.84)
	sksb.border_color = Color(0.74, 0.92, 0.68, 0.55)
	sksb.set_border_width_all(2)
	sksb.set_corner_radius_all(12)
	sksb.content_margin_left = 10
	sksb.content_margin_right = 10
	sksb.content_margin_top = 4
	sksb.content_margin_bottom = 4
	skin_pill.add_theme_stylebox_override("panel", sksb)
	skin_lbl = UI.label("", 16, Color(0.95, 0.98, 0.86), true, 3)
	skin_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	skin_pill.add_child(skin_lbl)
	ui_root.add_child(skin_pill)

	_refresh_top_bar()

func _refresh_top_bar() -> void:
	_ensure_garden_ext()
	if seeds_lbl != null:
		seeds_lbl.text = "花种 %d" % G.seeds
	if claim_btn != null:
		var ready := G.garden_daily_ready()
		claim_btn.text = "领取今日花种" if ready else "今日已领取"
		claim_btn.disabled = not ready
	if pots_btn != null:
		var rp_n: int = (G.garden.get("rare_pots", []) as Array).size()
		pots_btn.text = "盆栽换盆 (%d/%d)" % [rp_n, G.RARE_POTS.size()]
	if skin_lbl != null:
		var hv: int = int(G.garden.get("harvests", 0))
		skin_lbl.text = "皮肤进度 · 星辉 %d/3 · 珊瑚 %d/6" % [mini(hv, 3), mini(hv, 6)]

func _fert_free_left() -> int:
	_ensure_garden_ext()
	return maxi(0, FERT_FREE_DAILY - int(G.garden.get("fert_free", 0)))

func _drop_left_today() -> int:
	_ensure_garden_ext()
	return maxi(0, DROP_DAILY_CAP - int(G.garden.get("drop_count", 0)))

func _mature_count() -> int:
	var n := 0
	for pl in G.garden["plots"]:
		if str(pl.get("plant", "")) != "" and int(pl.get("growth", 0)) >= 2:
			n += 1
	return n

# ---------------- 工具栏布局几何 ----------------
func _toolbar_rect() -> Rect2:
	return Rect2(246.0, 616.0, 788.0, 92.0)

func _tool_slot_rect(idx: int) -> Rect2:
	var tb := _toolbar_rect()
	var slot_w := 120.0
	var gap := 10.0
	var total_w := float(TOOLS.size()) * slot_w + float(TOOLS.size() - 1) * gap
	var x0 := tb.position.x + (tb.size.x - total_w) * 0.5
	return Rect2(x0 + float(idx) * (slot_w + gap), tb.position.y + 8.0, slot_w, 76.0)

# ---------------- 输入交互 ----------------
func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var mp: Vector2 = ev.position
		hover_tool = -1
		for k in TOOLS.size():
			if _tool_slot_rect(k).has_point(mp):
				hover_tool = k
				break
		hover_plot = -1
		if hover_tool == -1:
			for i in 12:
				if FX.plot_rect(i).has_point(mp):
					hover_plot = i
					break
		return

	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var pos: Vector2 = ev.position
		# 1. 优先判定点击掉落发光花种
		for k in range(dropped_seeds.size() - 1, -1, -1):
			var ds: Dictionary = dropped_seeds[k]
			if pos.distance_to(ds["pos"]) <= 28.0:
				_collect_dropped_seed(k, false)
				accept_event()
				return
		# 2. 判定点击小蜗牛（加速爬行）
		if pos.distance_to(Vector2(snail_x, SNAIL_Y)) <= 34.0:
			snail_boost = 4.5
			G.play("pop")
			_spawn_hearts(Vector2(snail_x, SNAIL_Y - 18.0), 4)
			_toast("小蜗牛干劲满满，加速帮捡花种！")
			accept_event()
			return
		# 3. 判定点击底部工具栏
		for k in TOOLS.size():
			if _tool_slot_rect(k).has_point(pos):
				var tid: String = str(TOOLS[k]["id"])
				if tid == "harvest" and tool == "harvest" and _mature_count() > 0:
					_harvest_all_mature()
				else:
					tool = tid
					G.play("click")
					_toast("%s：%s" % [str(TOOLS[k]["name"]), str(TOOLS[k]["tip"])])
				accept_event()
				return
		# 4. 判定点击 12 个花盆
		for i in 12:
			if FX.plot_rect(i).has_point(pos):
				_interact_plot(i)
				accept_event()
				return

func _interact_plot(i: int) -> void:
	var plots: Array = G.garden["plots"]
	var pl: Dictionary = plots[i]
	var pid := str(pl.get("plant", ""))
	if pid == "":
		if tool == "shovel":
			_toast("这个花盆已经是空的啦")
		else:
			_pick_plant(i)
		return

	var gr := int(pl.get("growth", 0))
	match tool:
		"water":
			if gr >= 2:
				_harvest(i)
			else:
				_water(i)
		"fertilize":
			_fertilize(i)
		"music":
			_play_music_box(i)
		"harvest":
			_harvest(i)
		"plant":
			_toast("这里已经种了 %s，换个空盆或用铲子清理吧" % A.name_of(pid))
		"shovel":
			_confirm_clear(i)

# ---------------- 核心照料逻辑 ----------------
func _claim() -> void:
	var n := G.garden_claim()
	if n > 0:
		_toast("领到今日花种 +%d！" % n)
		G.play("unlock")
		_spawn_float_text(SEED_BAG_POS + Vector2(36, 22), "+%d" % n, Color(1.0, 0.94, 0.42))
	else:
		_toast("今天已经领过了，明天再来")
	_refresh_top_bar()

func _water(i: int) -> void:
	var res := G.garden_water(i)
	if res["ok"]:
		G.play("hit_water")
		G.stat_add("garden_water", 1)
		water_anim = {"idx": i, "t": 0.0, "dur": 1.05}
		plot_bounce[i] = 1.0
		var base := FX.plot_base(i)
		_spawn_water_splash(base + Vector2(0.0, -FX.POT_H + 2.0))
		_spawn_hearts(base + Vector2(0.0, -96.0), 3)
		_spawn_float_text(base + Vector2(0.0, -118.0), "成长 %d/2" % int(res["growth"]), Color(0.55, 0.94, 1.0))
		var extra := ("，意外发现稀有盆栽「%s」！" % str(res["pot"])) if str(res["pot"]) != "" else ""
		_toast("浇水成功！成长 %d/2%s" % [int(res["growth"]), extra])
	else:
		# 已浇过水也给一点轻柔反馈
		plot_bounce[i] = 0.45
		_toast(str(res["msg"]))
	_refresh_top_bar()

func _fertilize(i: int) -> void:
	_ensure_garden_ext()
	var pl: Dictionary = G.garden["plots"][i]
	var pid := str(pl.get("plant", ""))
	if pid == "":
		return
	var free_left := _fert_free_left()
	var used_free := false
	if free_left > 0:
		G.garden["fert_free"] = int(G.garden.get("fert_free", 0)) + 1
		used_free = true
	else:
		if G.seeds < FERT_COST:
			_toast("花种不够（施肥需要 %d 颗花种）" % FERT_COST)
			return
		G.seeds -= FERT_COST

	var td := Time.get_date_string_from_system()
	pl["fert_day"] = td
	var gr := int(pl.get("growth", 0))
	var base := FX.plot_base(i)
	if gr < 2:
		pl["growth"] = mini(2, gr + 1)
		_spawn_float_text(base + Vector2(0.0, -118.0), "施肥成长 %d/2" % int(pl["growth"]), Color(1.0, 0.90, 0.36))
		_toast("撒下花肥！%s 茁壮成长（%s）" % [A.name_of(pid), "每日免费" if used_free else "-%d花种" % FERT_COST])
	else:
		pl["level"] = int(pl.get("level", 0)) + 1
		_spawn_float_text(base + Vector2(0.0, -118.0), "Lv.%d ↑" % int(pl["level"]), Color(1.0, 0.88, 0.30))
		_toast("%s 吸收花肥升至 Lv.%d！" % [A.name_of(pid), int(pl["level"])])
	G.save_game()
	G.play("unlock")
	plot_bounce[i] = 1.0
	_spawn_gold_leaves(base + Vector2(0.0, -82.0), 14)
	_refresh_top_bar()

func _play_music_box(i: int) -> void:
	_ensure_garden_ext()
	var pl: Dictionary = G.garden["plots"][i]
	var pid := str(pl.get("plant", ""))
	if pid == "":
		return
	var td := Time.get_date_string_from_system()
	var first_today := str(pl.get("happy_day", "")) != td
	pl["happy_day"] = td
	G.save_game()
	G.play("mint")
	plot_bounce[i] = 0.95
	var base := FX.plot_base(i)
	_spawn_music_notes(base + Vector2(0.0, -90.0), 7)
	if first_today and _drop_left_today() > 0 and dropped_seeds.size() < 5:
		_spawn_dropped_seed(i)
		_toast("%s 听着音乐开心极了，弹出一颗发光花种！" % A.name_of(pid))
	else:
		_toast("%s 心情愉悦，产花种速度提升！" % A.name_of(pid))

func _harvest(i: int) -> void:
	var res := G.garden_harvest(i)
	if res["ok"]:
		G.play("unlock")
		plot_bounce[i] = 1.0
		var base := FX.plot_base(i)
		var got := int(res["seeds"])
		_spawn_gold_leaves(base + Vector2(0.0, -78.0), 16)
		_spawn_float_text(base + Vector2(0.0, -118.0), "收获 +%d花种" % got, Color(1.0, 0.92, 0.36))
		for k in mini(got, 4):
			_launch_flying_seed(base + Vector2(randf_range(-24.0, 24.0), -80.0))
		var m := "收获成功！花种 +%d" % got
		if str(res["skin"]) != "":
			m += " · 解锁限定皮肤「%s」！" % str(res["skin"])
		if str(res["pot"]) != "":
			m += " · 发现稀有盆栽「%s」！" % str(res["pot"])
		_toast(m)
	else:
		_toast(str(res["msg"]))
	_refresh_top_bar()

func _harvest_all_mature() -> void:
	var total := 0
	var count := 0
	for i in 12:
		var pl: Dictionary = G.garden["plots"][i]
		if str(pl.get("plant", "")) != "" and int(pl.get("growth", 0)) >= 2:
			var res := G.garden_harvest(i)
			if res["ok"]:
				count += 1
				total += int(res["seeds"])
				plot_bounce[i] = 1.0
				var base := FX.plot_base(i)
				_spawn_gold_leaves(base + Vector2(0.0, -78.0), 10)
				_launch_flying_seed(base + Vector2(0.0, -78.0))
	if count > 0:
		G.play("unlock")
		_toast("一键收获 %d 盆，共得花种 +%d！" % [count, total])
		_refresh_top_bar()

func _confirm_clear(i: int) -> void:
	var pl: Dictionary = G.garden["plots"][i]
	var pid := str(pl.get("plant", ""))
	if pid == "":
		return
	var p := UI.panel(
		"铲除植物",
		"确定要把这盆「%s (Lv.%d)」铲掉并腾出花盆吗？" % [A.name_of(pid), int(pl.get("level", 0))],
		[["确认铲除", func(): _clear(i), "danger"], ["再想想", Callable(), "back"]],
		null,
		true
	)
	add_child(p)

func _clear(i: int) -> void:
	var prev_style := str(G.garden["plots"][i].get("pot_style", ""))
	G.garden["plots"][i] = {"plant": "", "planted": "", "level": 0, "watered": "", "growth": 0, "pot_style": prev_style}
	plot_moist[i] = 0.0
	G.save_game()
	G.play("shovel")
	_toast("已清空花盆，可以种下新植物啦")
	_refresh_top_bar()

# ---------------- 立绘选植物卡片弹窗 ----------------
func _pick_plant(i: int) -> void:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(690, 304)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)

	var gr := GridContainer.new()
	gr.columns = 4
	gr.add_theme_constant_override("h_separation", 12)
	gr.add_theme_constant_override("v_separation", 12)
	sc.add_child(gr)

	var p := UI.panel(
		"选择要种下的植物",
		"点击植物立绘卡片即可种入花盆（当前花种 %d）" % G.seeds,
		[["取消", Callable(), "back"]],
		sc,
		true
	)

	var coin_tex := UI.ui_icon("coin")
	for pid in G.owned:
		var pid_s: String = str(pid)
		var cost := G.garden_plant_cost(pid_s)
		var afford := G.seeds >= cost

		var card := Button.new()
		card.custom_minimum_size = Vector2(158, 152)
		card.focus_mode = Control.FOCUS_NONE
		var sb_n := StyleBoxFlat.new()
		sb_n.bg_color = Color(0.97, 0.94, 0.84) if afford else Color(0.84, 0.80, 0.72, 0.88)
		sb_n.border_color = Color(0.38, 0.66, 0.28) if afford else Color(0.56, 0.50, 0.42)
		sb_n.set_border_width_all(3)
		sb_n.set_corner_radius_all(14)
		sb_n.shadow_color = Color(0, 0, 0, 0.16)
		sb_n.shadow_size = 3
		sb_n.shadow_offset = Vector2(0, 2)
		var sb_h := sb_n.duplicate() as StyleBoxFlat
		sb_h.bg_color = Color(1.0, 0.98, 0.88) if afford else Color(0.86, 0.82, 0.74)
		sb_h.border_color = Color(0.94, 0.72, 0.18) if afford else Color(0.64, 0.54, 0.44)
		card.add_theme_stylebox_override("normal", sb_n)
		card.add_theme_stylebox_override("hover", sb_h)
		card.add_theme_stylebox_override("pressed", sb_h)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 8; vb.offset_right = -8; vb.offset_top = 8; vb.offset_bottom = -8
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 4)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(vb)

		var spr := TextureRect.new()
		spr.texture = G.spr_tex(pid_s, 0)
		spr.custom_minimum_size = Vector2(80, 74)
		spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		spr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		spr.modulate = Color.WHITE if afford else Color(0.62, 0.60, 0.56, 0.78)
		spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(spr)

		var nl := UI.label(A.name_of(pid_s), 17, Color(0.28, 0.17, 0.06) if afford else Color(0.45, 0.40, 0.34), true)
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(nl)

		var pr := HBoxContainer.new()
		pr.alignment = BoxContainer.ALIGNMENT_CENTER
		pr.add_theme_constant_override("separation", 4)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if coin_tex != null:
			var ci := TextureRect.new()
			ci.texture = coin_tex
			ci.custom_minimum_size = Vector2(18, 18)
			ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pr.add_child(ci)
		var cl := UI.label("%d 花种" % cost if afford else "%d (不足)" % cost, 15, Color(0.18, 0.52, 0.14) if afford else Color(0.72, 0.28, 0.22), true)
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pr.add_child(cl)
		vb.add_child(pr)

		card.pressed.connect(func():
			if UI.alive(p):
				UI.close(p)
			_plant(i, pid_s, cost))
		gr.add_child(card)
	add_child(p)

func _plant(i: int, pid: String, cost: int) -> void:
	if G.seeds < cost:
		_toast("花种不够，再去浇水或收获花种吧")
		return
	G.seeds -= cost
	var style := str(G.garden["plots"][i].get("pot_style", G.garden.get("default_pot", "")))
	G.garden["plots"][i] = {
		"plant": pid,
		"planted": Time.get_date_string_from_system(),
		"level": 0,
		"watered": "",
		"growth": 0,
		"pot_style": style,
	}
	plot_bounce[i] = 1.0
	plot_moist[i] = 0.0
	G.save_game()
	G.play("plant")
	_spawn_gold_leaves(FX.plot_base(i) + Vector2(0.0, -56.0), 8)
	_toast("种下了可爱的 %s！" % A.name_of(pid))
	_refresh_top_bar()

# ---------------- 稀有盆栽图鉴与换盆弹窗 ----------------
class PotPreview extends Control:
	var pot_style := ""
	var unlocked := true
	func _draw() -> void:
		if unlocked:
			FX.draw_pot(self, Vector2(size.x * 0.5, size.y - 8.0), pot_style, 0.35, false, 0.0, 0, 0.0, 0.68)
		else:
			FX.draw_pot(self, Vector2(size.x * 0.5, size.y - 8.0), "", 0.0, false, 0.0, 0, 0.0, 0.68)
			draw_rect(Rect2(Vector2.ZERO, size), Color(0.15, 0.14, 0.12, 0.52))
			UI.draw_padlock(self, size * 0.5, 0.72)

func _show_rare_pots() -> void:
	var owned_pots: Array = G.garden.get("rare_pots", [])
	var cur_def := str(G.garden.get("default_pot", ""))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(680, 296)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UI.touch_scroll(sc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(vb)

	var p := UI.panel(
		"稀有盆栽图鉴与换盆（%d / %d）" % [owned_pots.size(), G.RARE_POTS.size()],
		"浇水或收获时有几率发现稀有盆栽，已解锁的款式可直接装点温室花盆！",
		[["关闭", Callable(), "back"]],
		sc,
		true
	)

	var entries: Array = [{"id": "", "name": "经典陶土盆", "desc": "温润质朴的手工红陶花盆，温室默认款式"}]
	for rp in G.RARE_POTS:
		entries.append(rp)

	for item in entries:
		var sid := str(item["id"])
		var got := sid == "" or owned_pots.has(sid)
		var row_panel := PanelContainer.new()
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.96, 0.92, 0.82) if got else Color(0.84, 0.81, 0.75, 0.85)
		rsb.border_color = Color(0.88, 0.66, 0.18) if (got and cur_def == sid) else Color(0.62, 0.48, 0.30, 0.7)
		rsb.set_border_width_all(3 if cur_def == sid else 2)
		rsb.set_corner_radius_all(12)
		rsb.content_margin_left = 12; rsb.content_margin_right = 12; rsb.content_margin_top = 8; rsb.content_margin_bottom = 8
		row_panel.add_theme_stylebox_override("panel", rsb)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		row_panel.add_child(hb)

		var prev := PotPreview.new()
		prev.pot_style = sid
		prev.unlocked = got
		prev.custom_minimum_size = Vector2(88, 62)
		hb.add_child(prev)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		var nm := UI.label(str(item["name"]), 20, Color(0.32, 0.18, 0.06) if got else Color(0.46, 0.42, 0.36), true)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(nm)
		var ds := UI.label(str(item["desc"]) if got else "（浇水或收获时有几率发现）", 15, Color(0.44, 0.34, 0.22))
		ds.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(ds)
		hb.add_child(info)

		if got:
			var active := cur_def == sid
			var use_btn := UI.button_variant("使用中" if active else "全部换上", Vector2(118, 42), 16, "ghost" if active else "primary")
			use_btn.disabled = active
			use_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			use_btn.pressed.connect(func():
				_apply_pot_style(sid)
				if UI.alive(p):
					UI.close(p))
			hb.add_child(use_btn)
		vb.add_child(row_panel)

	add_child(p)

func _apply_pot_style(sid: String) -> void:
	G.garden["default_pot"] = sid
	for pl in G.garden["plots"]:
		pl["pot_style"] = sid
	G.save_game()
	G.play("unlock")
	_toast("已为温室换上新花盆外观！")

# ---------------- 掉落花种 & 小蜗牛拾取 ----------------
func _spawn_dropped_seed(i: int) -> void:
	var base := FX.plot_base(i)
	var start := base + Vector2(0.0, -78.0)
	var side := -1.0 if (i % 4 >= 2) else 1.0
	var target := Vector2(clampf(base.x + side * randf_range(58.0, 96.0), 148.0, 1132.0), base.y - 6.0)
	dropped_seeds.append({
		"pos": start,
		"start": start,
		"target": target,
		"hop_t": 0.0,
		"ph": randf_range(0.0, TAU),
		"plot_idx": i,
	})
	plot_bounce[i] = maxf(float(plot_bounce[i]), 0.55)

func _collect_dropped_seed(k: int, by_snail: bool) -> void:
	if k < 0 or k >= dropped_seeds.size():
		return
	var ds: Dictionary = dropped_seeds[k]
	var p: Vector2 = ds["pos"]
	dropped_seeds.remove_at(k)
	if _drop_left_today() <= 0:
		return
	G.seeds += 1
	G.garden["drop_count"] = int(G.garden.get("drop_count", 0)) + 1
	G.save_game()
	G.play("collect")
	_launch_flying_seed(p)
	_spawn_float_text(p + Vector2(0.0, -14.0), "+1" if not by_snail else "蜗牛 +1", Color(1.0, 0.94, 0.40))
	_refresh_top_bar()

func _launch_flying_seed(from_pos: Vector2) -> void:
	var mid := (from_pos + SEED_BAG_POS) * 0.5 + Vector2(randf_range(-50.0, 50.0), -90.0)
	flying_seeds.append({"start": from_pos, "ctrl": mid, "end": SEED_BAG_POS, "t": 0.0, "dur": 0.58})

# ---------------- 粒子生成 ----------------
func _spawn_water_splash(origin: Vector2) -> void:
	for k in 16:
		particles.append({
			"pos": origin + Vector2(randf_range(-24.0, 24.0), randf_range(-8.0, 4.0)),
			"vel": Vector2(randf_range(-56.0, 56.0), randf_range(-115.0, -35.0)),
			"life": 0.65, "max_life": 0.65, "kind": "drop",
			"col": Color(0.42, 0.86, 1.0), "r": randf_range(3.2, 5.2),
		})

func _spawn_hearts(origin: Vector2, count: int) -> void:
	for k in count:
		particles.append({
			"pos": origin + Vector2(randf_range(-22.0, 22.0), randf_range(-10.0, 10.0)),
			"vel": Vector2(randf_range(-18.0, 18.0), randf_range(-58.0, -34.0)),
			"life": 0.95, "max_life": 0.95, "kind": "heart",
			"col": Color(1.0, 0.45, 0.58), "r": 5.2,
		})

func _spawn_gold_leaves(origin: Vector2, count: int) -> void:
	for k in count:
		var a := randf_range(0.0, TAU)
		var spd := randf_range(36.0, 105.0)
		particles.append({
			"pos": origin + Vector2(randf_range(-20.0, 20.0), randf_range(-12.0, 12.0)),
			"vel": Vector2(cos(a) * spd, sin(a) * spd - 30.0),
			"life": 0.90, "max_life": 0.90, "kind": "star",
			"col": Color(1.0, 0.88, 0.28) if k % 2 == 0 else Color(0.54, 0.94, 0.42),
			"r": randf_range(4.5, 7.2),
		})

func _spawn_music_notes(origin: Vector2, count: int) -> void:
	var cols := [Color(0.96, 0.40, 0.66), Color(0.98, 0.78, 0.26), Color(0.46, 0.84, 1.0)]
	for k in count:
		particles.append({
			"pos": origin + Vector2(randf_range(-26.0, 26.0), randf_range(-14.0, 14.0)),
			"vel": Vector2(randf_range(-22.0, 22.0), randf_range(-62.0, -36.0)),
			"life": 1.15, "max_life": 1.15, "kind": "note",
			"col": cols[k % cols.size()], "r": 1.0,
		})

func _spawn_float_text(pos: Vector2, text: String, col: Color) -> void:
	float_texts.append({"pos": pos, "text": text, "col": col, "life": 1.15, "max_life": 1.15})

func _toast(m: String) -> void:
	msg = m
	msg_t = 2.8

# ---------------- 主循环更新 ----------------
func _process(delta: float) -> void:
	t += delta
	msg_t = maxf(0.0, msg_t - delta)
	snail_boost = maxf(0.0, snail_boost - delta)

	# 植物回弹 & 湿润度过渡
	var td := Time.get_date_string_from_system()
	var plots: Array = G.garden["plots"]
	for i in plots.size():
		if plot_bounce[i] > 0.0:
			plot_bounce[i] = maxf(0.0, float(plot_bounce[i]) - delta * 1.45)
		var target_m := 0.90 if str(plots[i].get("watered", "")) == td else 0.0
		plot_moist[i] = lerpf(float(plot_moist[i]), target_m, clampf(delta * 4.5, 0.0, 1.0))

	# 浇水壶动画推进
	if not water_anim.is_empty():
		water_anim["t"] = float(water_anim["t"]) + delta
		var prog := float(water_anim["t"]) / float(water_anim["dur"])
		if prog >= 0.20 and prog <= 0.72 and randf() < delta * 24.0:
			var wb := FX.plot_base(int(water_anim["idx"]))
			particles.append({
				"pos": wb + Vector2(randf_range(-16.0, 16.0), -FX.POT_H + 2.0),
				"vel": Vector2(randf_range(-34.0, 34.0), randf_range(-62.0, -24.0)),
				"life": 0.45, "max_life": 0.45, "kind": "drop",
				"col": Color(0.50, 0.90, 1.0), "r": 3.4,
			})
		if prog >= 1.0:
			water_anim.clear()

	# 光尘与蝴蝶漂移
	for m in motes:
		m["pos"] += m["vel"] * delta
		if m["pos"].y < 60.0:
			m["pos"].y = 560.0
			m["pos"].x = randf_range(-80.0, 1360.0)
	for bf in butterflies:
		var prev_x: float = bf["pos"].x
		var ph: float = t * float(bf["spd"]) + float(bf["ph"])
		var base: Vector2 = bf["base"]
		bf["pos"] = base + Vector2(sin(ph) * float(bf["rx"]), sin(ph * 2.0) * float(bf["ry"]))
		bf["dir"] = 1.0 if (bf["pos"].x - prev_x) >= 0.0 else -1.0

	# 盛放 / 愉悦植物自动弹出亮晶晶花种
	if _drop_left_today() > 0 and dropped_seeds.size() < 5:
		var cands: Array = []
		var any_happy := false
		for i in plots.size():
			var pl: Dictionary = plots[i]
			if str(pl.get("plant", "")) == "":
				continue
			var is_happy := str(pl.get("happy_day", "")) == td
			if is_happy:
				any_happy = true
			if int(pl.get("growth", 0)) >= 2 or is_happy:
				cands.append(i)
		if not cands.is_empty():
			drop_timer -= delta * (1.75 if any_happy else 1.0)
			if drop_timer <= 0.0:
				drop_timer = randf_range(5.0, 7.2)
				_spawn_dropped_seed(int(cands[randi() % cands.size()]))

	# 掉落花种弹跳落地
	for ds in dropped_seeds:
		if float(ds["hop_t"]) < 1.0:
			ds["hop_t"] = minf(1.0, float(ds["hop_t"]) + delta * 1.9)
			var f := float(ds["hop_t"])
			var p: Vector2 = (ds["start"] as Vector2).lerp(ds["target"] as Vector2, f)
			p.y -= sin(f * PI) * 44.0
			ds["pos"] = p

	# 飞往顶栏花种袋的动画
	for k in range(flying_seeds.size() - 1, -1, -1):
		var fs: Dictionary = flying_seeds[k]
		fs["t"] = float(fs["t"]) + delta
		if float(fs["t"]) >= float(fs["dur"]):
			flying_seeds.remove_at(k)

	# 小蜗牛巡逻与自动帮捡花种
	var spd := 98.0 if snail_boost > 0.0 else 30.0
	if not dropped_seeds.is_empty():
		var best_k := 0
		var best_d := 99999.0
		for k in dropped_seeds.size():
			var d := absf(float((dropped_seeds[k]["pos"] as Vector2).x) - snail_x)
			if d < best_d:
				best_d = d
				best_k = k
		var tx: float = (dropped_seeds[best_k]["pos"] as Vector2).x
		var dx := tx - snail_x
		if absf(dx) > 10.0:
			snail_dir = 1.0 if dx > 0.0 else -1.0
			snail_x += snail_dir * spd * delta
		elif float(dropped_seeds[best_k]["hop_t"]) >= 0.95:
			_collect_dropped_seed(best_k, true)
	else:
		snail_x += snail_dir * spd * 0.72 * delta
		if snail_x < 160.0:
			snail_x = 160.0
			snail_dir = 1.0
		elif snail_x > 1120.0:
			snail_x = 1120.0
			snail_dir = -1.0

	# 粒子 & 飘字更新
	for k in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[k]
		pt["pos"] += pt["vel"] * delta
		if str(pt["kind"]) == "drop":
			pt["vel"].y += 260.0 * delta
		elif str(pt["kind"]) == "star":
			pt["vel"].y += 75.0 * delta
		pt["life"] = float(pt["life"]) - delta
		if float(pt["life"]) <= 0.0:
			particles.remove_at(k)

	for k in range(float_texts.size() - 1, -1, -1):
		var ft: Dictionary = float_texts[k]
		ft["pos"].y -= 34.0 * delta
		ft["life"] = float(ft["life"]) - delta
		if float(ft["life"]) <= 0.0:
			float_texts.remove_at(k)

	queue_redraw()

# ---------------- 主绘制 ----------------
func _draw() -> void:
	var off := G.off()
	FX.draw_greenhouse_bg(self, t, off.x, off.x, motes, butterflies)
	FX.draw_shelves(self)

	# 12 个立体花盆、活植物与图形需求气泡
	var plots: Array = G.garden["plots"]
	var td := Time.get_date_string_from_system()
	var def_pot := str(G.garden.get("default_pot", ""))
	for i in plots.size():
		var pl: Dictionary = plots[i]
		var pid := str(pl.get("plant", ""))
		var gr := int(pl.get("growth", 0))
		var lv := int(pl.get("level", 0))
		var pstyle := str(pl.get("pot_style", def_pot))
		var base := FX.plot_base(i)
		var is_hov := (hover_plot == i)
		var empty_glow := (1.0 if tool == "plant" else 0.0) if pid == "" else 0.0

		FX.draw_pot(self, base, pstyle, float(plot_moist[i]), is_hov, empty_glow, lv, t)

		if pid != "":
			var happy := str(pl.get("happy_day", "")) == td
			FX.draw_plant(self, base, pid, gr, float(plot_bounce[i]), happy, t, i)
			# 图形需求气泡（正在浇水动画中的花盆暂隐气泡，给水壶留出清晰舞台）
			var being_watered := (not water_anim.is_empty() and int(water_anim["idx"]) == i)
			if being_watered:
				pass
			elif gr >= 2:
				FX.draw_need_bubble(self, base, "harvest", t, i)
			elif str(pl.get("watered", "")) != td:
				FX.draw_need_bubble(self, base, "water", t, i)
			elif str(pl.get("fert_day", "")) != td and _fert_free_left() > 0:
				FX.draw_need_bubble(self, base, "fertilize", t, i)
			elif not happy:
				FX.draw_need_bubble(self, base, "music", t, i)

	# 掉落发光花种
	for ds in dropped_seeds:
		FX.draw_dropped_seed(self, ds["pos"], t, float(ds["ph"]))

	# 花园小蜗牛
	FX.draw_snail(self, Vector2(snail_x, SNAIL_Y), snail_dir, snail_boost, t)

	# 飞往顶栏花种袋的发光花种
	for fs in flying_seeds:
		var u := clampf(float(fs["t"]) / float(fs["dur"]), 0.0, 1.0)
		var a: Vector2 = (fs["start"] as Vector2).lerp(fs["ctrl"] as Vector2, u)
		var b: Vector2 = (fs["ctrl"] as Vector2).lerp(fs["end"] as Vector2, u)
		FX.draw_dropped_seed(self, a.lerp(b, u), t, u * 4.0)

	# 浇水壶倒水动画
	if not water_anim.is_empty():
		var widx := int(water_anim["idx"])
		var wprog := clampf(float(water_anim["t"]) / float(water_anim["dur"]), 0.0, 1.0)
		FX.draw_watering_can(self, FX.plot_base(widx), wprog)

	# 粒子
	for pt in particles:
		var a := clampf(float(pt["life"]) / maxf(0.01, float(pt["max_life"])), 0.0, 1.0)
		var col: Color = pt["col"]
		col.a = a
		var p: Vector2 = pt["pos"]
		var r: float = float(pt["r"])
		match str(pt["kind"]):
			"drop":
				draw_circle(p, r, col)
			"star":
				DU.star(self, p, r, r * 0.42, 4, col, t * 4.0)
			"heart":
				draw_circle(p + Vector2(-r * 0.55, 0.0), r * 0.65, col)
				draw_circle(p + Vector2(r * 0.55, 0.0), r * 0.65, col)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 1.15, r * 0.2), p + Vector2(r * 1.15, r * 0.2), p + Vector2(0.0, r * 1.55)]), col)
			"note":
				FX._draw_note_icon(self, p, 0.92, col)

	# 飘字
	for ft in float_texts:
		var a := clampf(float(ft["life"]) / maxf(0.01, float(ft["max_life"])), 0.0, 1.0)
		var c: Color = ft["col"]
		c.a = a
		var p: Vector2 = ft["pos"]
		draw_string(G.font_bold, p + Vector2(1.5, 1.5), str(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, 160, 20, Color(0.08, 0.06, 0.02, a * 0.85))
		draw_string(G.font_bold, p, str(ft["text"]), HORIZONTAL_ALIGNMENT_CENTER, 160, 20, c)

	# 底部温室工作台工具栏
	_draw_toolbar()

	# 轻量悬停详情 / 操作提示条（置于工具栏上方居中，不遮挡花盆）
	var hint_txt := ""
	if msg_t > 0.0:
		hint_txt = msg
	elif hover_plot >= 0:
		var pl: Dictionary = plots[hover_plot]
		var pid := str(pl.get("plant", ""))
		if pid == "":
			hint_txt = "空花盆 · 点击打开植物立绘卡片种下新植物"
		else:
			var gr := int(pl.get("growth", 0))
			var st := "已盛放（可收获）" if gr >= 2 else ("今日已浇水" if str(pl.get("watered", "")) == td else "需要浇水")
			hint_txt = "%s Lv.%d · 成长 %d/2 · %s" % [A.name_of(pid), int(pl.get("level", 0)), gr, st]
	if hint_txt != "":
		var ha := clampf(msg_t, 0.0, 1.0) if msg_t > 0.0 else 0.92
		var hw := minf(680.0, maxf(300.0, float(hint_txt.length()) * 17.0 + 48.0))
		var hr := Rect2((1280.0 - hw) * 0.5, 584.0, hw, 28.0)
		FX.draw_round_rect(self, hr, 14.0, Color(0.12, 0.19, 0.11, 0.84 * ha), Color(0.84, 0.94, 0.68, 0.58 * ha), 2.0)
		draw_string(G.font_bold, Vector2(hr.position.x, hr.position.y + 20.0), hint_txt, HORIZONTAL_ALIGNMENT_CENTER, hr.size.x, 15, Color(1.0, 0.98, 0.86, ha))

func _draw_toolbar() -> void:
	var tb := _toolbar_rect()
	# 木质工作台托盘底板
	FX.draw_round_rect(self, Rect2(tb.position + Vector2(0, 4), tb.size), 18.0, Color(0.06, 0.03, 0.01, 0.34))
	FX.draw_round_rect(self, tb, 18.0, Color(0.42, 0.27, 0.14, 0.95), Color(0.84, 0.68, 0.44, 0.78), 3.0)

	var fert_free := _fert_free_left()
	var mature_n := _mature_count()

	for k in TOOLS.size():
		var td_item: Dictionary = TOOLS[k]
		var tid := str(td_item["id"])
		var r := _tool_slot_rect(k)
		var sel_on := (tool == tid)
		var hov_on := (hover_tool == k)
		var lift := -6.0 if sel_on else (-2.5 if hov_on else 0.0)
		var dr := Rect2(r.position + Vector2(0.0, lift), r.size)

		var bg := Color(0.99, 0.95, 0.80) if sel_on else (Color(0.94, 0.88, 0.74) if hov_on else Color(0.87, 0.79, 0.64))
		var bd := Color(0.96, 0.72, 0.16) if sel_on else Color(0.54, 0.38, 0.20)
		FX.draw_round_rect(self, Rect2(dr.position + Vector2(0, 3), dr.size), 12.0, Color(0.10, 0.05, 0.02, 0.26))
		FX.draw_round_rect(self, dr, 12.0, bg, bd, 3.0 if sel_on else 2.0)

		var icon_s := 1.08 if sel_on else 0.96
		FX.draw_tool_icon(self, tid, Vector2(dr.position.x + dr.size.x * 0.5, dr.position.y + 30.0), icon_s)
		draw_string(G.font_bold, Vector2(dr.position.x, dr.position.y + 66.0), str(td_item["name"]), HORIZONTAL_ALIGNMENT_CENTER, dr.size.x, 16, Color(0.28, 0.16, 0.05))

		# 右上角小角标（花肥免费次数 / 成熟可收获数量）
		if tid == "fertilize":
			var btxt := "免×%d" % fert_free if fert_free > 0 else "%d种" % FERT_COST
			var bc := Color(0.24, 0.66, 0.24) if fert_free > 0 else Color(0.76, 0.52, 0.16)
			var br := Rect2(dr.position.x + dr.size.x - 42.0, dr.position.y + 3.0, 39.0, 18.0)
			FX.draw_round_rect(self, br, 6.0, bc)
			draw_string(G.font_bold, Vector2(br.position.x, br.position.y + 13.5), btxt, HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 11, Color(1, 0.99, 0.90))
		elif tid == "harvest" and mature_n > 0:
			var hc := Vector2(dr.position.x + dr.size.x - 14.0, dr.position.y + 13.0)
			draw_circle(hc, 10.5, Color(0.94, 0.42, 0.16))
			draw_string(G.font_bold, Vector2(hc.x - 10.0, hc.y + 5.0), str(mature_n), HORIZONTAL_ALIGNMENT_CENTER, 20.0, 13, Color.WHITE)
