extends Node
# v2.0.1 自动化按键测试（--uitest）
# 逐个界面、逐个按钮（Button / TextureButton / 自绘可点控件 / 选关节点 / 战斗卡片和格子），
# 分别用「鼠标单击」「触摸单击（含触摸→鼠标模拟）」「快速连点 + 触摸/鼠标重复事件」三种方式按一遍；
# 点出来的弹窗里的按钮再逐个按一遍。全程记录脚本错误，结束时打印 UITEST SUMMARY。
# 可选：--uitest-only=title,skins_rich  只跑这些界面；--uitest-modes=mouse,touch,double
const D = preload("res://scripts/data.gd")
const RewardS = preload("res://scripts/reward.gd")
const SettingsS = preload("res://scripts/settings.gd")
const UI = preload("res://scripts/ui.gd")

var main = null
var errs: Array = []
var mtx := Mutex.new()
var cur_step := "start"
var n_press := 0
var n_targets := 0
var n_popup := 0
var screens: Array = []
var skipped: Array = []
var slow: Array = []
var modes: Array = ["mouse", "touch", "double"]
var t0 := 0

class ErrLog extends Logger:
	var t = null
	func _log_error(function: String, file: String, line: int, code: String, rationale: String, editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		t.add_err("%s:%d %s %s %s" % [file, line, function, code, rationale])
	func _log_message(message: String, error: bool) -> void:
		if error and (message.contains("ERROR") or message.contains("error")):
			t.add_err(message.strip_edges())

var logger: ErrLog

func add_err(m: String) -> void:
	# 与游戏无关的环境噪音（无声卡、无显卡特性、打开网页失败等）不算
	for ign in ["V-Sync", "MSAA", "shell_open", "xdg-open", "AudioDriver", "ALSA", "PulseAudio", "audio", "Audio"]:
		if m.contains(ign):
			return
	mtx.lock()
	errs.append([cur_step, m])
	mtx.unlock()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	logger = ErrLog.new()
	logger.t = self
	OS.add_logger(logger)
	var md := G.arg_value("--uitest-modes", "")
	if md != "":
		modes = Array(md.split(","))
	t0 = Time.get_ticks_msec()
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _scenario_names() -> Array:
	var out: Array = ["title_fresh", "title"]
	for c in D.CHAPTERS.size():
		out.append("select_%d" % c)
	out += ["almanac", "almanac_pest", "almanac_boss", "almanac_item", "almanac_counter", "skins_poor", "skins_rich", "achievements", "upgrades_poor", "upgrades_rich", "credits",
		"settings", "editor", "choose", "battle", "battle_pause", "battle_win", "battle_lose",
		"daily", "weekly", "endless", "custom", "reward_plant", "reward_seeds", "reward_skin", "reward_slot",
		"almanac_locked", "almanac_locked_pest", "skins_locked", "upgrades_locked",
		"fun_menu", "fun_memory_intro", "fun_memory", "fun_memory_end", "fun_rhythm_intro", "fun_rhythm", "fun_rhythm_end",
		"fun_bee_intro", "fun_bee", "fun_bee_end", "fun_weather", "fun_weather_win", "fun_weather_lose", "fun_net_intro", "fun_net", "fun_acorn_intro", "fun_acorn", "fun_shadow_intro", "fun_shadow", "garden", "settings_quality", "settings_update", "almanac_drag", "v23_ch11", "v23_ch12", "v23_ch13", "v24_sandbox", "v24_nectar_boss", "v25_nectar_skills", "v24_ach_claim"]
	var only := G.arg_value("--uitest-only", "")
	if only != "":
		var keep := Array(only.split(","))
		out = out.filter(func(s): return keep.has(s))
	return out

func _reset_env() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	G.base_time_scale = 1.0

func _game(idx: int, play: bool) -> void:
	main.start_level(idx)
	await _frames(4)
	var g = main.current
	if play and g.state == "choose":
		if is_instance_valid(g.choose_panel):
			g.choose_panel.free()
		g.choose_done(g.cards)
	if play:
		g.intro_t = 0.02
		await _frames(6)

# 进度：fresh=新玩家（每日/每周未解锁）；否则=全部通关、全部植物，但皮肤都没买（能测到解锁弹窗）
func _progress(fresh: bool) -> void:
	G.skins_owned = {}
	G.skin_sel = {}
	if fresh:
		G.cleared = {}
		G.stars = {}
		G.owned = ["dew", "burr"]
		G.slots = 6
		G.endless_open = false
		return
	G.cleared = {}
	G.stars = {}
	for i in D.LEVELS.size():
		G.cleared[i] = true
		G.stars[i] = 3
	G.owned = D.PLANTS.keys()
	G.slots = D.MAX_SLOTS
	G.endless_open = true
	G.seen_pests = D.ENEMIES.keys()

func _setup(sc: String) -> void:
	_reset_env()
	G.seeds = 0
	_progress(sc in ["title_fresh", "almanac_locked", "almanac_locked_pest", "skins_locked", "upgrades_locked"])
	if sc.ends_with("_locked") or sc.ends_with("_locked_pest"):
		G.seen_pests = ["snail", "ant"]
	match sc:
		"title", "title_fresh": main.show_title()
		"almanac": main.show_almanac("title")
		"almanac_pest", "almanac_boss", "almanac_item", "almanac_counter":
			main.show_almanac("title")
			await _frames(3)
			var want: String = {"almanac_pest": "害虫", "almanac_boss": "首领", "almanac_item": "道具", "almanac_counter": "克制总览"}[sc]
			for t in _targets(sc):
				if t[0] == want and t[2] is BaseButton:
					t[2].pressed.emit()
					break
		"skins_poor": main.show_skins()
		"skins_rich":
			G.seeds = 999
			main.show_skins()
		"achievements": main.show_achievements()
		"v24_ach_claim":
			G.unlock_ach("first_win")
			G.unlock_ach("sandbox_try")
			G.ach_claimed.erase("first_win")
			G.ach_claimed.erase("sandbox_try")
			main.show_achievements()
		"v24_sandbox":
			main.start_sandbox()
			await _frames(6)
			var sg = main.current
			sg.place_plant("dew", 1, 1)
			sg.place_plant("burr", 2, 2)
			sg.spawn_enemy("boss_mantis", 2, 980.0)
		"v24_nectar_boss":
			await _game(0, true)
			var ng = main.current
			ng.nectar = 3
			ng.place_plant("dew", 0, 1)
			ng.place_plant("shell", 1, 3)
			ng.place_plant("aloe", 2, 2)
			ng.place_plant("chili", 3, 2)
			ng.place_plant("burr", 4, 1)
			ng.spawn_enemy("boss_beetle", 2, 960.0)
			await _frames(4)
			for r in 5:
				for c in 5:
					if ng.grid[r][c] != null:
						ng._trigger_nectar_burst(ng.grid[r][c])
			if ng.boss != null and is_instance_valid(ng.boss):
				ng.boss.take_damage(ng.boss.max_hp * 0.55, false, "blast")
		"v25_nectar_skills":
			# v2.5.0：抽样验证多类型专属黄金花蜜大招（经济/射手/控场/坦克/爆发）均不崩溃
			main.start_sandbox()
			await _frames(6)
			var sg = main.current
			sg.nectar = 99
			var sample := ["dew", "burr", "frost", "prism", "bell", "hive", "shell", "vine", "crystal", "popcorn", "mortar", "voltivy"]
			var i := 0
			for id in sample:
				var r := i % 5
				var c := 1 + int(i / 5)
				sg.place_plant(id, r, c)
				i += 1
			for r2 in range(5):
				sg.spawn_enemy("snail", r2, 900.0)
				sg.spawn_enemy("ant", r2, 980.0)
			await _frames(4)
			for r3 in 5:
				for c3 in 5:
					if sg.grid[r3][c3] != null:
						sg._trigger_nectar_burst(sg.grid[r3][c3])
						await _frames(2)
		"upgrades_poor": main.show_upgrades()
		"upgrades_rich":
			G.seeds = 999
			main.show_upgrades()
		"credits": main.show_credits()
		"almanac_locked": main.show_almanac("title")
		"almanac_locked_pest":
			main.show_almanac("title")
			await _frames(3)
			for t in _targets(sc):
				if t[0] == "害虫" and t[2] is BaseButton:
					t[2].pressed.emit()
					break
		"skins_locked": main.show_skins()
		"upgrades_locked": main.show_upgrades()
		"fun_menu": main.show_fun()
		"fun_memory_intro", "fun_rhythm_intro", "fun_bee_intro", "fun_net_intro", "fun_acorn_intro", "fun_shadow_intro":
			main.start_fun(sc.substr(4).replace("_intro", ""))
		"fun_memory", "fun_rhythm", "fun_bee", "fun_net", "fun_acorn", "fun_shadow", "fun_memory_end", "fun_rhythm_end", "fun_bee_end":
			var fm := sc.substr(4).replace("_end", "")
			main.start_fun(fm)
			await _frames(3)
			for n in main.current.get_children():
				if n.name == "FunIntro":
					n.free()
			main.current._begin()
			await _frames(20)
			# 在玩法区域里乱点一通（鼠标 / 触摸 / 双击）
			var pts := [Vector2(640, 400), Vector2(420, 560), Vector2(860, 560), Vector2(560, 360), Vector2(720, 470), Vector2(300, 300)]
			for k in pts.size():
				await _press(pts[k], ["mouse", "touch", "double"][k % 3])
			await _frames(10)
			if sc.ends_with("_end"):
				main.current._finish(2, 1234, "测试结算", "测试")
				await _frames(10)
		"almanac_drag":
			main.show_almanac("title")
			await _frames(6)
			if not _drag_done:
				_drag_done = true
				await _drag_check()
		"fun_weather": await _game(D.WEATHER_IDX, true)
		"fun_weather_win":
			await _game(D.WEATHER_IDX, true)
			main.current._win()
			await _frames(110)
		"fun_weather_lose":
			await _game(D.WEATHER_IDX, true)
			main.current._lose()
			await _frames(110)
		"settings":
			main.show_title()
			main.show_settings()
		"settings_quality":
			main.show_title()
			main.show_settings()
			await _frames(8)
			# 点画质/帧率相关按钮区域（设置面板中部）
			for p in [Vector2(520, 260), Vector2(620, 300), Vector2(720, 340), Vector2(560, 380)]:
				await _press(p, "mouse")
			await _frames(4)
		"settings_update":
			main.show_title()
			main.show_settings()
			await _frames(6)
			var btn := _find_named(main.current, "CheckUpdate")
			if btn != null:
				btn.pressed.emit()
				await _frames(30)
			else:
				errs.append(["settings_update", "CheckUpdate button missing"])
				print("UITEST UPDATE button missing")
		"garden":
			main.show_garden()
			await _frames(6)
			await _press(Vector2(180, 260), "mouse")
			await _frames(4)
		"editor":
			main.show_editor()
			await _frames(6)
			# 点右侧植物区（含未解锁）确认可选
			for p in [Vector2(1080, 220), Vector2(1160, 300), Vector2(1080, 380)]:
				await _press(p, "mouse")
			await _frames(4)
		"choose": await _game(5, false)
		"battle": await _game(5, true)
		"battle_pause":
			await _game(5, true)
			main.current.toggle_pause()
		"battle_win":
			await _game(5, true)
			main.current._win()
			await _frames(110)
		"battle_lose":
			await _game(5, true)
			main.current._lose()
			await _frames(110)
		"v23_ch11":
			await _game(83, true) # 11-10 boss_mantis
			var g11 = main.current
			var p11 := ["sunbell", "crossbow", "ricochet", "starflower", "gluepod", "healbell", "glowcap"]
			for i in p11.size():
				g11.place_plant(p11[i], i % 5, i / 5)
			for ek in ["armadillo", "charger", "flea", "wasp", "tunnelworm", "broodfly", "shadowmoth", "boss_mantis"]:
				g11.spawn_enemy(ek, 2)
			await _frames(20)
		"v23_ch12":
			await _game(88, true) # 12-5 boss_crab
			var g12 = main.current
			var p12 := ["lotusbank", "piercer", "voltivy", "gustreed", "charmorchid", "shieldmoss"]
			for i in p12.size():
				g12.place_plant(p12[i], 0 if i < 3 else 3, i % 3)
			g12.place_plant("coralspike", 1, 1)
			for ek in ["drummer", "aegisbug", "dewthief", "mudspitter", "crystalcrab", "leechslug", "boss_crab", "boss_moth"]:
				g12.spawn_enemy(ek, 1 if ek == "crystalcrab" else 0)
			await _frames(20)
		"v23_ch13":
			await _game(103, true) # 13-10 boss_centipede
			var g13 = main.current
			var p13 := ["mortar", "frostbell", "ironbark", "warhorn", "snaptrap", "popcorn"]
			for i in p13.size():
				g13.place_plant(p13[i], i % 5, i / 5)
			for ek in ["frostbeetle", "pyrobug", "sporesplit", "bombbeetle", "vinecutter", "mirrorbug", "goliath", "boss_beetle", "boss_centipede"]:
				g13.spawn_enemy(ek, 2)
			await _frames(20)
		"daily": await _game(D.LEVELS.size() + 1, true)
		"weekly": await _game(D.WEEKLY_IDX, true)
		"endless": await _game(D.LEVELS.size(), true)
		"custom":
			var c := D.empty_custom()
			G.custom_level = D.custom_to_level(c)
			await _game(D.CUSTOM_IDX, true)
		_:
			if sc.begins_with("select_"):
				main.show_select(int(sc.substr(7)))
			elif sc.begins_with("reward_"):
				await _game(6, true)
				var rw := {}
				match sc:
					"reward_plant": rw = {"plant": "bamboo"}
					"reward_seeds": rw = {"seeds": 5}
					"reward_skin": rw = {"skin": "autumn"}
					"reward_slot": rw = {"slot": 1}
				var rp = RewardS.new()
				rp.reward = rw
				rp.on_close = func(): UI.close(rp)
				main.current.ui.add_child(rp)
	await _frames(6)

# ---------- 收集可点目标：[名字, 屏幕坐标, 节点] ----------
func _vp_rect() -> Rect2:
	return get_viewport().get_visible_rect()

func _targets(sc: String) -> Array:
	var out: Array = []
	_walk(get_tree().root, out)
	var cur = main.current
	if cur != null and is_instance_valid(cur):
		var xf: Transform2D = cur.get_global_transform_with_canvas()
		if sc.begins_with("select_") and cur.has_method("_node_pos"):
			var lv: Array = cur._chapter_levels(cur.chapter)
			for k in lv.size():
				out.append(["关卡节点%d" % (int(lv[k]) + 1), xf * cur._node_pos(k), cur])
		if cur.has_method("card_rect") and (sc.begins_with("battle") or sc == "choose" or sc in ["daily", "weekly", "endless", "custom"]):
			for i in cur.cards.size():
				out.append(["卡片%d" % i, xf * (cur.position * 0.0 + cur.card_rect(i).get_center()), cur])
			if sc != "choose":
				out.append(["铲子", xf * cur.shovel_rect().get_center(), cur])
				for cc in [0, 3, 6, 8]:
					out.append(["格子2,%d" % cc, xf * (cur.cell_center(2, cc) - cur.position) , cur])
	var vr := _vp_rect()
	return out.filter(func(t): return t[1] == Vector2(-1, -1) or vr.has_point(t[1]) or _scroll_anc(t[2]) != null)

func _scroll_anc(n: Node) -> ScrollContainer:
	var cur := n.get_parent()
	while cur != null:
		if cur is ScrollContainer:
			return cur
		cur = cur.get_parent()
	return null

# 列表里看不到的按钮：先滚动到它，再取最新坐标；还在屏幕外就返回 null
func _reach(t: Array):
	if t[1] == Vector2(-1, -1):
		return t[1]
	var n = t[2]
	if not is_instance_valid(n):
		return null
	var sa := _scroll_anc(n)
	if sa != null and n is Control:
		sa.ensure_control_visible(n)
		await _frames(2)
		if not is_instance_valid(n):
			return null
		var p: Vector2 = (n as Control).get_global_transform_with_canvas() * ((n as Control).size * 0.5)
		var sr: Rect2 = sa.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, sa.size)
		if not _vp_rect().has_point(p) or not sr.grow(2).has_point(p):
			return null
		return p
	return t[1]

func _walk(n: Node, out: Array) -> void:
	if n == self:
		return
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is Control:
		var c: Control = n
		var tappable := false
		var nm := ""
		if n is BaseButton:
			if not (n as BaseButton).disabled:
				tappable = true
				nm = (n as Button).text if n is Button else n.get_class()
				if nm == "":
					nm = n.tooltip_text if n.tooltip_text != "" else _first_label(n)
		elif c.get_script() != null and c.has_method("_gui_input") and c.mouse_filter == Control.MOUSE_FILTER_STOP and c.size.x < 420 and c.size.y < 420 and c.size.x > 4:
			tappable = true
			nm = "自绘控件" + str(c.get("id") if c.get("id") != null else "")
		elif n is LineEdit:
			out.append(["输入框", Vector2(-1, -1), n])
		if tappable and c.is_visible_in_tree():
			var p: Vector2 = c.get_global_transform_with_canvas() * (c.size * 0.5)
			out.append([nm.replace("\n", " "), p, n])
	for ch in n.get_children():
		_walk(ch, out)

func _first_label(n: Node) -> String:
	for ch in n.get_children():
		if ch is Label and (ch as Label).text != "":
			return (ch as Label).text
		var r := _first_label(ch)
		if r != "":
			return r
	return ""

func _in_popup(n: Node) -> bool:
	var cur := n
	while cur != null:
		if cur.has_meta("popup"):
			return true
		cur = cur.get_parent()
	return false

# ---------- 输入模拟 ----------
func _mouse_click(p: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = p
	mm.global_position = p
	Input.parse_input_event(mm)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = p
	e.global_position = p
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(1)
	var u := e.duplicate()
	u.pressed = false
	Input.parse_input_event(u)

func _touch(p: Vector2, pressed: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = p
	t.pressed = pressed
	Input.parse_input_event(t)

func _press(p: Vector2, mode: String) -> void:
	match mode:
		"mouse":
			await _mouse_click(p)
		"touch":
			_touch(p, true)
			await _frames(2)
			_touch(p, false)
		"double":
			# 快速连点两次，另外再补一次“系统重复发出的鼠标点击”（部分安卓机触摸+模拟鼠标会重复）
			_touch(p, true)
			await _frames(1)
			_touch(p, false)
			await _frames(1)
			_touch(p, true)
			_touch(p, false)
			await _mouse_click(p)
	await _frames(8)

# v2.1：模拟手指在图鉴列表上拖动，检查列表确实滚动了、且没有误触卡片；再检查惯性和鼠标拖动
var _drag_done := false
func _drag_check() -> void:
	var al = main.current
	var sc: ScrollContainer = al.grid_scroll
	var sel0 = al.sel
	sc.scroll_vertical = 0
	await _frames(3)
	var xf := sc.get_global_transform_with_canvas()
	var p0: Vector2 = xf * Vector2(sc.size.x * 0.4, sc.size.y * 0.85)
	_touch(p0, true)
	await _frames(2)
	for k in 12:
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = p0 - Vector2(0, 30.0 * float(k + 1))
		d.relative = Vector2(0, -30)
		Input.parse_input_event(d)
		await _frames(1)
	var during := sc.scroll_vertical
	_touch(p0 - Vector2(0, 360), false)
	await _frames(40)
	var after := sc.scroll_vertical
	print("UITEST DRAG touch scroll_during=", during, " after_fling=", after, " sel=", al.sel)
	if during < 250:
		add_err("触摸拖动图鉴列表没有跟手滚动：scroll=%d（应≥250）" % during)
	if after <= during:
		add_err("松手后没有惯性滚动：%d → %d" % [during, after])
	if al.sel != sel0:
		add_err("拖动列表时误触了卡片：%s → %s" % [str(sel0), str(al.sel)])
	# 鼠标按住拖动（往回拖）
	var b0 := sc.scroll_vertical
	var p1: Vector2 = xf * Vector2(sc.size.x * 0.5, sc.size.y * 0.2)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = p1
	ev.global_position = p1
	Input.parse_input_event(ev)
	await _frames(2)
	for k in 8:
		var m := InputEventMouseMotion.new()
		m.position = p1 + Vector2(0, 25.0 * float(k + 1))
		m.global_position = m.position
		m.relative = Vector2(0, 25)
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(m)
		await _frames(1)
	var ev2 := InputEventMouseButton.new()
	ev2.button_index = MOUSE_BUTTON_LEFT
	ev2.pressed = false
	ev2.position = p1 + Vector2(0, 200)
	ev2.global_position = ev2.position
	await _frames(20)
	Input.parse_input_event(ev2)
	await _frames(4)
	print("UITEST DRAG mouse ", b0, " -> ", sc.scroll_vertical, " sel=", al.sel)
	if sc.scroll_vertical > b0 - 150:
		add_err("鼠标拖动图鉴列表没有滚动：%d → %d" % [b0, sc.scroll_vertical])
	if al.sel != sel0:
		add_err("鼠标拖动时误触了卡片")
	# 轻点（不拖动）仍然能选中卡片
	var p2: Vector2 = xf * Vector2(sc.size.x * 0.2, 60)
	await _press(p2, "touch")
	print("UITEST DRAG tap sel=", al.sel)

func _type_into(le: LineEdit) -> void:
	for s in ["露", "zzz不存在", "", "蚜虫"]:
		if not is_instance_valid(le):
			return
		le.text = s
		le.text_changed.emit(s)
		await _frames(2)
		if is_instance_valid(le):
			le.text_submitted.emit(s)
		await _frames(2)

func _ids(ts: Array) -> Dictionary:
	var d := {}
	for t in ts:
		d[str(t[2].get_instance_id()) + t[0]] = true
	return d

func _skip(t: Array) -> bool:
	return t[0] == "退出"

func _step(s: String) -> void:
	cur_step = s
	print("UITEST STEP ", s)

func _run() -> void:
	await _frames(10)
	for sc in _scenario_names():
		var ws := Time.get_ticks_msec()
		_step(sc + " setup")
		await _setup(sc)
		if sc == "v24_sandbox":
			await _sandbox_flow()
			await _setup(sc)
		var base := _targets(sc)
		screens.append([sc, base.size()])
		var ec0 := errs.size()
		for i in base.size():
			var t0n: String = base[i][0]
			if _skip(base[i]):
				skipped.append(sc + ":" + t0n)
				continue
			if base[i][1] == Vector2(-1, -1):
				_step("%s #%d 输入框" % [sc, i])
				if not is_instance_valid(base[i][2]):
					await _setup(sc)
					var tsi := _targets(sc)
					if i < tsi.size() and tsi[i][2] is LineEdit:
						await _type_into(tsi[i][2])
				else:
					await _type_into(base[i][2])
				n_targets += 1
				n_press += 1
				continue
			n_targets += 1
			for mode in modes:
				await _setup(sc)
				var ts := _targets(sc)
				if i >= ts.size():
					break
				var t: Array = ts[i]
				var rp = await _reach(t)
				if rp == null:
					if mode == modes[0]:
						skipped.append("%s:%s(滚动后仍不可见)" % [sc, t[0]])
					break
				t[1] = rp
				var before := _ids(ts)
				var scene_before = main.current
				var st := Time.get_ticks_msec()
				_step("%s #%d「%s」%s" % [sc, i, t[0], mode])
				await _press(t[1], mode)
				n_press += 1
				if Time.get_ticks_msec() - st > 3000:
					slow.append([cur_step, Time.get_ticks_msec() - st])
				# 弹窗：同一界面里新冒出来的按钮，逐个再按
				if mode == "mouse" and main.current == scene_before:
					var nb := _targets(sc).filter(func(x): return not before.has(str(x[2].get_instance_id()) + x[0]) and x[1] != Vector2(-1, -1) and _in_popup(x[2]))
					for j in mini(nb.size(), 14):
						if _skip(nb[j]):
							continue
						for m2 in ["touch", "double"]:
							await _setup(sc)
							var ts2 := _targets(sc)
							if i >= ts2.size():
								break
							var b2 := _ids(ts2)
							var rp2 = await _reach(ts2[i])
							if rp2 == null:
								break
							await _press(rp2, "mouse")
							var nb2 := _targets(sc).filter(func(x): return not b2.has(str(x[2].get_instance_id()) + x[0]) and x[1] != Vector2(-1, -1) and _in_popup(x[2]))
							if j >= nb2.size():
								break
							_step("%s #%d「%s」→ 弹窗「%s」%s" % [sc, i, t[0], nb2[j][0], m2])
							await _press(nb2[j][1], m2)
							n_press += 1
							n_popup += 1
		print("UITEST SCREEN %s targets=%d errors=%d time=%.1fs" % [sc, base.size(), errs.size() - ec0, (Time.get_ticks_msec() - ws) / 1000.0])
	_finish()

func _ut_find_btn(n: Node, txt: String) -> BaseButton:
	if n is BaseButton and (n as BaseButton).text == txt and (n as CanvasItem).is_visible_in_tree():
		return n
	for c in n.get_children():
		var r := _ut_find_btn(c, txt)
		if r != null:
			return r
	return null

func _ut_btn_center(b: BaseButton) -> Vector2:
	return b.get_global_transform_with_canvas() * (b.size * 0.5)

func _ut_click_btn(txt: String, where: Node) -> bool:
	var b := _ut_find_btn(where, txt)
	if b == null:
		add_err("v24_sandbox: 找不到按钮「%s」" % txt)
		return false
	await _mouse_click(get_viewport().get_final_transform() * _ut_btn_center(b))
	await _frames(3)
	return true

func _ut_has_popup(n: Node) -> bool:
	if n is CanvasItem and n.has_meta("popup") and (n as CanvasItem).visible:
		return true
	for c in n.get_children():
		if _ut_has_popup(c):
			return true
	return false

func _ut_labels(n: Node, out: Array) -> void:
	if n is Label and (n as CanvasItem).is_visible_in_tree():
		out.append((n as Label).text)
	for c in n.get_children():
		_ut_labels(c, out)

func _sb_check(tag: String, prog_before: Array) -> void:
	var g = main.current
	if g == null or not is_instance_valid(g) or g.get_script() != load("res://scripts/game.gd"):
		add_err("v24_sandbox[%s]: 已离开战斗画面" % tag)
		return
	if not g.sandbox:
		add_err("v24_sandbox[%s]: 已不在沙盒模式" % tag)
	if g.state != "play":
		add_err("v24_sandbox[%s]: state=%s（不应进入结算）" % [tag, g.state])
	if g.end_panel != null and is_instance_valid(g.end_panel):
		add_err("v24_sandbox[%s]: 出现了结算面板" % tag)
	if _ut_has_popup(g):
		# 暂停弹窗单独在暂停阶段检查
		if not (g.pause_panel != null and g.pause_panel.visible):
			add_err("v24_sandbox[%s]: 出现了弹窗" % tag)
	var ls: Array = []
	_ut_labels(g, ls)
	for t in ls:
		if str(t).contains("胜利") or str(t).contains("守住了") or str(t).contains("失败了") or str(t).contains("闯进了花园"):
			add_err("v24_sandbox[%s]: 出现结算文字「%s」" % [tag, t])
	if [G.cleared.duplicate(true), G.stars.duplicate(true), G.seeds] != prog_before:
		add_err("v24_sandbox[%s]: 沙盒写入了关卡进度/星星/花种" % tag)
	print("UITEST SANDBOX %s sandbox=%s state=%s enemies=%d" % [tag, str(g.sandbox), str(g.state), g.enemies.size()])

func _sandbox_flow() -> void:
	cur_step = "v24_sandbox flow"
	_reset_env()
	G.cleared = {}
	G.stars = {}
	G.seeds = 0
	var prog := [G.cleared.duplicate(true), G.stars.duplicate(true), G.seeds]
	main.show_title()
	await get_tree().create_timer(0.8, true).timeout
	if not await _ut_click_btn("沙盒演武", main.current):
		return
	await get_tree().create_timer(0.8, true).timeout
	var g = main.current
	if g == null or g.get_script() != load("res://scripts/game.gd") or not g.sandbox:
		add_err("v24_sandbox: 点击「沙盒演武」后没有进入沙盒")
		return
	# 空置 3.5 秒：旧版会在第一帧按“波次清空”判胜
	await get_tree().create_timer(3.5, true).timeout
	_sb_check("进入后空置3.5秒", prog)
	g = main.current
	if g.sandbox:
		# 无冷却：翻页后检查卡片冷却
		g._sb_apply_page(0)
		for pid in g.cards:
			if float(g.cd.get(pid, 0.0)) > 0.0:
				add_err("v24_sandbox: 卡片 %s 有冷却 %.1f" % [pid, float(g.cd[pid])])
		g.selected = "dew"
		g._click_cell(Vector2i(1, 1))
		g.selected = "burr"
		g._click_cell(Vector2i(2, 2))
		g.selected = "shell"
		g._click_cell(Vector2i(3, 2))
		var np := 0
		for rr in g.ROWS:
			for cc in g.COLS:
				if g.grid[rr][cc] != null:
					np += 1
		if np < 3:
			add_err("v24_sandbox: 种植失败，只种下 %d 株" % np)
		if g.dew < 99999:
			add_err("v24_sandbox: 露珠不是无限（%d）" % g.dew)
		await _ut_click_btn("刷虫", g)
		await _ut_click_btn("刷BOSS", g)
		if g.enemies.size() < 2:
			add_err("v24_sandbox: 刷虫/刷BOSS 后害虫数=%d" % g.enemies.size())
		# 场景切换到水路章节再切回
		for i in 5:
			await _ut_click_btn(g.sb_scene_btn.text, g)
		if g.water_rows.is_empty():
			add_err("v24_sandbox: 切到水路场景后 water_rows 为空")
		for i in 8:
			await _ut_click_btn(g.sb_scene_btn.text, g)
		await _ut_click_btn("清害虫", g)
		await get_tree().create_timer(2.2, true).timeout
		_sb_check("刷虫刷BOSS清害虫后等待2秒", prog)
		# 害虫走到最左端不判负
		g = main.current
		for rr in g.ROWS:
			var m = g.mowers[rr]
			if m != null and is_instance_valid(m):
				m.queue_free()
			g.mowers[rr] = null
		g.spawn_enemy("ant", 2, g.LAWN_X - 80.0)
		await get_tree().create_timer(1.5, true).timeout
		_sb_check("害虫越过最左端", prog)
		await _ut_click_btn("重置", g)
		await get_tree().create_timer(2.0, true).timeout
		_sb_check("重置后等待2秒", prog)
	# 暂停弹窗层级
	g = main.current
	await _ut_click_btn("暂停", g)
	await _frames(4)
	if not get_tree().paused or not g.pause_panel.visible:
		add_err("v24_sandbox: 暂停弹窗没有打开")
	var sbl: CanvasLayer = _find_named(g, "SandboxLayer") as CanvasLayer
	if sbl == null:
		add_err("v24_sandbox: 找不到 SandboxLayer")
	elif sbl.layer >= g.ui_layer.layer:
		add_err("v24_sandbox: 沙盒工具栏层级 %d 不低于弹窗层 %d，会盖住弹窗" % [sbl.layer, g.ui_layer.layer])
	else:
		print("UITEST SANDBOX layer sandbox=%d ui=%d OK" % [sbl.layer, g.ui_layer.layer])
	# 暂停时点沙盒工具栏「重置」位置，不应穿透弹窗
	var before_p := 0
	for rr in g.ROWS:
		for cc in g.COLS:
			if g.grid[rr][cc] != null:
				before_p += 1
	await _ut_click_btn("继续", g.pause_panel)
	await _frames(4)
	if get_tree().paused or g.pause_panel.visible:
		add_err("v24_sandbox: 点「继续」后仍处于暂停")
	_sb_check("暂停→继续", prog)
	# 重新开始
	await _ut_click_btn("暂停", main.current)
	await _frames(4)
	await _ut_click_btn("重新开始", main.current.pause_panel)
	await get_tree().create_timer(3.2, true).timeout
	g = main.current
	if g.get_script() != load("res://scripts/game.gd") or not g.sandbox:
		add_err("v24_sandbox: 暂停菜单「重新开始」后离开了沙盒")
	if get_tree().paused:
		add_err("v24_sandbox: 重新开始后仍暂停")
	_sb_check("暂停→重新开始后等待3秒", prog)
	# 返回标题
	await _ut_click_btn("暂停", main.current)
	await _frames(4)
	if _ut_find_btn(main.current.pause_panel, "返回标题") == null:
		add_err("v24_sandbox: 沙盒暂停菜单没有「返回标题」")
	else:
		await _ut_click_btn("返回标题", main.current.pause_panel)
		await _frames(6)
		if main.current.get_script() == load("res://scripts/game.gd"):
			add_err("v24_sandbox: 「返回标题」没有回到标题")
	print("UITEST SANDBOX FLOW DONE")

func _finish() -> void:
	_reset_env()
	var lines: Array = []
	lines.append("UITEST SUMMARY screens=%d targets=%d presses=%d popup_presses=%d errors=%d slow=%d time=%.0fs" % [screens.size(), n_targets, n_press, n_popup, errs.size(), slow.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	var seen := {}
	for e in errs:
		var k: String = e[1]
		if seen.has(k):
			continue
		seen[k] = true
		lines.append("UITEST ERROR [%s] %s" % [e[0], e[1]])
	for s in slow:
		lines.append("UITEST SLOW %s %dms" % [s[0], s[1]])
	if skipped.size() > 0:
		lines.append("UITEST SKIPPED " + ", ".join(PackedStringArray(skipped)))
	lines.append("UITEST RESULT " + ("PASS" if errs.is_empty() else "FAIL"))
	for l in lines:
		print(l)
	var f := FileAccess.open("user://uitest_result.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(PackedStringArray(lines)))
		f.close()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("document.title = %s; window.__uitest = %s;" % [JSON.stringify("UITEST DONE " + ("PASS" if errs.is_empty() else "FAIL")), JSON.stringify("\n".join(PackedStringArray(lines)))])
	else:
		get_tree().quit(0 if errs.is_empty() else 3)

func _find_named(n: Node, nm: String) -> Node:
	if n.name == nm:
		return n
	for c in n.get_children():
		var r := _find_named(c, nm)
		if r != null:
			return r
	return null
