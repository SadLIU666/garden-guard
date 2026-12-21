extends Control
# 标题画面

const UI = preload("res://scripts/ui.gd")
const D = preload("res://scripts/data.gd")
const PlantS = preload("res://scripts/plant.gd")
const EnemyS = preload("res://scripts/enemy.gd")

var main = null
var t := 0.0
var walkers: Array = []
var title_lbl: Label
var set_btn: Button = null
var play_intro := false   # v2.5.7 由 main.show_title 设置：冷启动首次进入主界面时播放原生开场动效
var sub_lbl: Label = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# v2.5.7 背景独立成层：开场「晨光推镜」只缩放背景，不影响任何 UI 节点
	bg_layer = Control.new()
	bg_layer.name = "TitleBg"
	bg_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.position = Vector2.ZERO
	bg_layer.size = Vector2(1280, 720)
	bg_layer.pivot_offset = Vector2(640, 360)
	bg_layer.draw.connect(func(): UI.draw_bg(bg_layer, Vector2(1280, 720), t))
	add_child(bg_layer)
	var web_or_mobile := OS.has_feature("web") or OS.has_feature("mobile")

	# 左上角紧凑次级工具栏（制作人员 / 反馈 / 退出）
	var util := HBoxContainer.new()
	util.add_theme_constant_override("separation", 8)
	util.position = Vector2(18, 16)
	add_child(util)
	var util_defs: Array = [
		["制作人员", 98.0, func(): main.show_credits()],
		["反馈", 76.0, G.open_feedback],
	]
	if not web_or_mobile:
		util_defs.append(["退出", 76.0, func():
			if t >= 0.35:
				get_tree().quit()])
	for ud in util_defs:
		var uk := "back" if ud[0] == "退出" else "ghost"
		var ub := UI.button_variant(ud[0], Vector2(ud[1], 38.0 if not G.is_touch() else 42.0), 17, uk)
		ub.pressed.connect(ud[2])
		util.add_child(ub)

	# 右上角独立「设置」按钮：位于 FPS 帧率显示左侧，大尺寸易点，16:9 与 20:9 均不重叠不贴边
	var sw := 134.0 if not G.is_touch() else 144.0
	var sh := 48.0 if not G.is_touch() else 52.0
	set_btn = UI.button_variant("设置", Vector2(sw, sh), 22, "secondary")
	UI.attach_btn_icon(set_btn, "settings", 26)
	set_btn.pressed.connect(func(): main.show_settings())
	add_child(set_btn)
	_pos_set_btn()
	G.resized.connect(_pos_set_btn)

	title_lbl = UI.label("花园守卫战", 98, Color(1.0, 0.92, 0.35), true, 16)
	title_lbl.position = Vector2(0, 54)
	title_lbl.size = Vector2(1280, 128)
	title_lbl.pivot_offset = Vector2(640, 64)
	add_child(title_lbl)
	var sub := UI.label("害虫军团来袭！种下奇妙植物，守护你的花园", 26, Color(1, 1, 1), true, 7)
	sub.position = Vector2(0, 184)
	sub.size = Vector2(1280, 40)
	add_child(sub)
	sub_lbl = sub

	# 中央主入口区：对称 3 列 × 4 行（左 4 · 中 4 · 右 4），底部留出充足空间显示进度与花种
	var cols := [[
		["开始游戏", func(): main.start_level(G.next_level())],
		["关卡选择", func(): main.show_select()],
		["每日挑战", _daily],
		["每周特别关", _weekly],
	], [
		["趣味模式", func(): main.show_fun()],
		["花园养成", func(): main.show_garden()],
		["关卡编辑器", func(): main.show_editor()],
		["沙盒演武", func(): main.start_sandbox()],
	], [
		["图鉴", func(): main.show_almanac("title")],
		["植物升级", func(): main.show_upgrades()],
		["植物皮肤", func(): main.show_skins()],
		["成就", func(): main.show_achievements()],
	]]
	var bw := 262.0 if not G.is_touch() else 274.0
	var bh := 56.0 if not G.is_touch() else 60.0
	var gap := 32.0
	var sep := 14 if not G.is_touch() else 12
	for ci in cols.size():
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", sep)
		var top_y := 242.0 if cols[ci].size() == 4 else 242.0 + (bh + float(sep)) * 0.5
		vb.position = Vector2(640.0 - bw * 1.5 - gap + float(ci) * (bw + gap), top_y)
		add_child(vb)
		for bd in cols[ci]:
			var nm: String = bd[0]
			var kind := "ghost"
			var fs := 24
			if nm == "开始游戏":
				kind = "primary"
				fs = 28
			elif nm in ["关卡选择", "每日挑战", "每周特别关", "趣味模式"]:
				kind = "secondary"
				fs = 25
			var b := UI.button_variant(nm, Vector2(bw, bh), fs, kind)
			b.pressed.connect(bd[1])
			if nm == "每日挑战" and not G.daily_open():
				b.text = "每日挑战（未解锁）"
				b.add_theme_font_size_override("font_size", 19)
				UI.apply_button_variant(b, "ghost", false)
				b.modulate = Color(0.84, 0.82, 0.78)
			if nm == "每周特别关" and not G.weekly_open():
				b.text = "每周特别关（未解锁）"
				b.add_theme_font_size_override("font_size", 18)
				UI.apply_button_variant(b, "ghost", false)
				b.modulate = Color(0.84, 0.82, 0.78)
			vb.add_child(b)

	var prog := UI.label("已通关：%d / %d　·　★ %d / %d　·　植物 %d / %d" % [G.cleared.size(), D.LEVELS.size(), G.total_stars(), D.LEVELS.size() * 3, G.owned.size(), D.PLANT_ORDER.size()], 22, Color(1, 1, 0.9), true, 6)
	prog.position = Vector2(0, 582)
	prog.size = Vector2(1280, 36)
	add_child(prog)
	if G.seeds > 0:
		var sd := UI.label("花种 %d" % G.seeds, 22, Color(1, 0.95, 0.6), true, 6)
		var sd_row := UI.coin_row(sd, 26, true)
		sd_row.position = Vector2(0, 622)
		sd_row.size = Vector2(1280, 34)
		add_child(sd_row)

	var BattleSave = load("res://scripts/battle_save.gd")
	var snap: Dictionary = BattleSave.load_snapshot()
	if snap.is_empty() and G.has_arg("--title-resume-demo"):
		snap = {"version": 1, "level_idx": 2, "level_id": "1-3", "level_name": "硬壳来袭", "endless": false, "wave_idx": 3, "total_waves": 6, "cards": ["dew", "burr"]}
	if not snap.is_empty():
		var rb_wrap := HBoxContainer.new()
		rb_wrap.name = "ResumeBar"
		rb_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
		rb_wrap.add_theme_constant_override("separation", 10)
		rb_wrap.position = Vector2(0, 520)
		rb_wrap.size = Vector2(1280, 48)
		var resume_b := UI.button_variant("▶ 继续上次战斗（%s）" % BattleSave.summary_text(snap), Vector2(450, 46), 19, "primary")
		resume_b.pressed.connect(func(): main.resume_battle(snap))
		var drop_b := UI.button_variant("放弃存档", Vector2(116, 46), 16, "ghost")
		drop_b.pressed.connect(func():
			BattleSave.clear_snapshot()
			rb_wrap.queue_free())
		rb_wrap.add_child(resume_b)
		rb_wrap.add_child(drop_b)
		add_child(rb_wrap)

	var strip := ColorRect.new()
	strip.color = Color(0.1, 0.2, 0.08, 0.55)
	strip.position = Vector2(-G.off().x, 684)
	strip.size = Vector2(1280 + G.off().x * 2.0, 36 + G.off().y)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	var foot := UI.label("原创游戏 · 用 Godot 引擎制作 · 点击露珠收集，游戏中按 Esc 暂停" if not G.is_touch() else "原创游戏 · 用 Godot 引擎制作 · 点击露珠收集，右上角按钮暂停", 18, Color(1, 1, 1, 0.9), false, 5)
	foot.position = Vector2(0, 686)
	foot.size = Vector2(1280, 30)
	add_child(foot)
	var ver := UI.label(G.VERSION, 18, Color(1, 1, 0.85, 0.9), true, 5)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.position = Vector2(1080, 686)
	ver.size = Vector2(186, 30)
	add_child(ver)
	G.play_music("title")
	if play_intro:
		_begin_intro()

func _input(e: InputEvent) -> void:
	_intro_input(e)

func _weekly() -> void:
	if not G.weekly_open():
		var p: Control
		p = UI.panel("每周特别关未解锁", "通关第 2-5 关后开启。\n每周一换一关 12 波的特别关（本周特色 + 随机规则），每周首次通关奖励花种 +5！", [["知道了", Callable()]], null, true)
		add_child(p)
		return
	main.start_weekly()

func _pos_set_btn() -> void:
	if set_btn == null:
		return
	var off := G.off()
	var sw := set_btn.size.x if set_btn.size.x > 10.0 else set_btn.custom_minimum_size.x
	if off.x >= 100.0:
		# 20:9 等宽屏：FPS 在局部 x = 1280 + 12 处，设置按钮放在其左侧留出舒适间距
		set_btn.position = Vector2(1280.0 - sw - 12.0, 14.0)
	else:
		# 16:9 标准屏：FPS 在局部 x = 1182 处，设置按钮放在其左侧留出 14px 间距
		set_btn.position = Vector2(1182.0 - sw - 14.0, 14.0)

func _daily() -> void:
	if not G.daily_open():
		var p: Control
		p = UI.panel("每日挑战未解锁", "通关第 1-5 关后开启。\n每天一关随机挑战（随机害虫和特殊规则），首次通关奖励花种 +3！", [["知道了", Callable()]], null, true)
		add_child(p)
		return
	var td := G.today()
	var lv := G.daily_level()
	var rules: Array = []
	if float(lv.get("speed", 1.0)) > 1.01: rules.append("害虫加速")
	if int(lv.get("fog", 0)) > 0: rules.append("迷雾笼罩")
	if lv.has("rows"): rules.append("三行窄道")
	if lv.get("no_sky", false): rules.append("无天降露珠")
	if lv.has("slots"): rules.append("精简卡槽")
	if lv.get("no_carts", false): rules.append("无割草车")
	if lv.get("conveyor", false): rules.append("传送带阵容")
	var rstr := "、".join(PackedStringArray(rules)) if not rules.is_empty() else "标准规则"
	var st := "今日已通关（★ %d）" % int(G.daily_best[td]) if G.daily_best.has(td) else "今日未挑战（首通奖励花种 +3）"
	var info := "日期：%s\n主题：%s（共 %d 波）\n特殊规则：%s\n状态：%s\n累计通关天数：%d 天" % [td, str(lv.get("name", "每日挑战")), int(lv.get("waves", 9)), rstr, st, G.daily_best.size()]
	var p := UI.panel("每日挑战", info, [["开始挑战", func(): main.start_daily()], ["返回", Callable()]], null, true)
	add_child(p)

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if bg_layer != null:
		bg_layer.queue_redraw()
	_intro_process(delta)
	if not intro_active:
		title_lbl.scale = Vector2.ONE * (1.0 + sin(t * 2.0) * 0.02)
	title_lbl.rotation = sin(t * 1.3) * 0.01

# ======================= v2.5.7 原生开场动效：晨光推镜 + 元素错峰入场 =======================
# 由 main.show_title 在冷启动首次进入主界面时设置 play_intro = true。
# 时间轴（约 1.8s，一镜到底，结束时所有节点严格复位为原主界面状态）：
#   0.00–0.95  背景 1.11 → 1.0 推镜；暖金晨光遮罩淡出；两道斜向光束扫过；花瓣 / 光斑飘落
#   0.22–0.85  标题 + 副标题 -26px / 0.86 → 原位弹性落位，落位后金色斜向高光扫过标题
#   0.50–1.50  12 个主按钮按行错峰 +22px 上浮淡入（同一行同一时刻，保持容器排版）
#   1.10–1.70  左上工具栏、设置、进度、底部信息淡入
# 播放中点击 / Space / Enter / Esc / 返回键：0.25s 内平滑收束到最终静止态。

const INTRO_DUR := 3.80        # 慢速果冻版：12 颗主按钮 0.18s 间隔逐个弹出 + 角落按钮 + 底部文字后收尾
const LEAD := 0.15            # 起始缓冲（秒）
const JELLY_FIRST := 0.55     # 第一颗主按钮开始弹出的时刻
const JELLY_STEP := 0.18      # 相邻两颗主按钮的间隔（放慢，一颗一颗显现）
const CORNER_GAP := 0.11      # 最后一颗主按钮与第一颗角落按钮、以及相邻角落按钮的间隔
const INTRO_BG_SCALE := 1.11

var intro_active := false
var intro_skipping := false
var intro_t := 0.0
var intro_tweens: Array = []
var intro_fx: Array = []          # 动效专用叠加节点，结束时全部释放
var bg_layer: Control = null
var bg_scale := 1.0
var morning: ColorRect = null
var beams: Control = null
var beam_t := 0.0
var petals: Array = []
var petal_layer: Control = null
var petal_alpha := 0.0
var shine: Control = null
var shine_x := -1.0
var _intro_items: Array = []      # [{node, base_pos, base_mod, use_pos}]
var intro_started := false        # 起始缓冲结束、时间轴已启动
var intro_warm := 0               # 已渲染帧计数（等待首帧稳定）
var intro_lead_t := 0.0
var _jelly_btns: Array = []       # [{btn, base_mod, corner}]

func _intro_track(n: CanvasItem, use_pos: bool) -> void:
	_intro_items.append({"node": n, "base_pos": (n as Control).position if n is Control else Vector2.ZERO, "base_mod": n.modulate, "use_pos": use_pos})

func _intro_tw() -> Tween:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	intro_tweens.append(tw)
	return tw

func _begin_intro() -> void:
	intro_active = true
	var o := G.off()
	# 叠加层：光束（背景之上、UI 之下）
	beams = Control.new()
	beams.name = "IntroBeams"
	beams.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beams.set_anchors_preset(Control.PRESET_TOP_LEFT)
	beams.draw.connect(_draw_beams)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beams.material = add_mat
	add_child(beams)
	move_child(beams, 1)
	intro_fx.append(beams)
	# 花瓣 / 光斑
	petal_layer = Control.new()
	petal_layer.name = "IntroPetals"
	petal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	petal_layer.draw.connect(_draw_petals)
	add_child(petal_layer)
	intro_fx.append(petal_layer)
	_make_petals()
	# 标题扫光（裁剪在标题区域内）
	shine = Control.new()
	shine.name = "IntroShine"
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.clip_contents = true
	shine.position = Vector2(330, 50)
	shine.size = Vector2(620, 136)
	var sh_mat := CanvasItemMaterial.new()
	sh_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	shine.material = sh_mat
	shine.draw.connect(_draw_shine)
	add_child(shine)
	intro_fx.append(shine)
	# 顶层暖金晨光遮罩
	morning = ColorRect.new()
	morning.name = "IntroMorning"
	morning.color = Color(1.0, 0.94, 0.78, 0.46)
	morning.position = Vector2(-o.x - 40.0, -o.y - 40.0)
	morning.size = Vector2(1280, 720) + o * 2.0 + Vector2(80, 80)
	morning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(morning)
	intro_fx.append(morning)

	# 初始状态
	bg_scale = INTRO_BG_SCALE
	bg_layer.scale = Vector2.ONE * bg_scale
	var ui_nodes: Array = []
	for c in get_children():
		if c == bg_layer or intro_fx.has(c):
			continue
		ui_nodes.append(c)
	for c in ui_nodes:
		if c is Label and (c == title_lbl or (c as Control).position.y == 184.0 and (c as Control).size.x == 1280.0):
			_intro_track(c, true)
			(c as Control).position.y -= 26.0
			c.modulate.a = 0.0
		elif c is VBoxContainer:
			# 主按钮列：容器本身与内部排版完全不动；每颗按钮单独隐藏，稍后一颗颗果冻弹出
			for b in c.get_children():
				if b is Button:
					_jelly_hide(b as Button, false)
		elif c is HBoxContainer:
			# 左上工具栏（制作人员 / 反馈 / 退出）：每颗逐个小果冻弹入
			for b in c.get_children():
				if b is Button:
					_jelly_hide(b as Button, true)
		elif c is Button:
			# 右上「设置」
			_jelly_hide(c as Button, true)
		else:
			_intro_track(c, false)
			c.modulate.a = 0.0
	title_lbl.scale = Vector2.ONE * 0.86
	# 起始缓冲：先保持初始状态，等首帧渲染稳定（llvmpipe 首帧较慢）再开始计时，
	# 玩家与录屏都能从第一帧完整看到推镜。
	intro_started = false
	intro_warm = 0

func _intro_schedule() -> void:
	# 背景推镜
	var tb := _intro_tw()
	tb.tween_method(func(v: float):
		bg_scale = v
		if bg_layer != null:
			bg_layer.scale = Vector2.ONE * v, INTRO_BG_SCALE, 1.0, 0.95).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# 晨光遮罩
	var tm := _intro_tw()
	tm.tween_property(morning, "color:a", 0.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 花瓣淡入
	var tp := _intro_tw()
	tp.tween_method(func(v: float): petal_alpha = v, 0.0, 1.0, 0.35)
	# 标题 + 副标题
	for it in _intro_items:
		var n: CanvasItem = it["node"]
		if it["use_pos"] and n is Label:
			var base: Vector2 = it["base_pos"]
			var tt := _intro_tw()
			tt.tween_interval(0.22)
			tt.set_parallel(true)
			tt.tween_property(n, "position:y", base.y, 0.63).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tt.tween_property(n, "modulate:a", (it["base_mod"] as Color).a, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var ts := _intro_tw()
	ts.tween_interval(0.22)
	ts.tween_property(title_lbl, "scale", Vector2(1.07, 0.93), 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ts.tween_property(title_lbl, "scale", Vector2(0.965, 1.04), 0.13).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ts.tween_property(title_lbl, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# 标题扫光
	var th := _intro_tw()
	th.tween_interval(0.72)
	th.tween_method(func(v: float):
		shine_x = v
		if shine != null:
			shine.queue_redraw(), -0.25, 1.25, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# 主按钮：按阅读顺序（逐行、每行从左到右）一颗一颗果冻弹出，间隔 JELLY_STEP
	var ordered := _main_buttons_reading_order()
	for k in ordered.size():
		_jelly_pop(ordered[k], JELLY_FIRST + JELLY_STEP * float(k), false)
	var last_main := JELLY_FIRST + JELLY_STEP * float(maxi(0, ordered.size() - 1))
	# 角落按钮：主按钮弹出尾声时逐个轻快小果冻弹入
	var corners := _corner_buttons()
	for k in corners.size():
		_jelly_pop(corners[k], last_main + CORNER_GAP + CORNER_GAP * float(k), true)
	# 辅助元素最后淡入
	for it in _intro_items:
		if it.get("child", false):
			continue
		var n: CanvasItem = it["node"]
		if it["use_pos"]:
			continue
		var ta := _intro_tw()
		var last_corner := last_main + CORNER_GAP * float(corners.size())
		ta.tween_interval(last_corner + 0.24)
		ta.tween_property(n, "modulate:a", (it["base_mod"] as Color).a, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# 收尾
	var te := _intro_tw()
	te.tween_interval(INTRO_DUR)
	te.tween_callback(_finish_intro)

# ---- 果冻按钮 ----
func _jelly_hide(b: Button, corner: bool) -> void:
	_jelly_btns.append({"btn": b, "base_mod": b.modulate, "corner": corner})
	b.pivot_offset = b.size * 0.5
	b.scale = Vector2(0.35, 0.35) if not corner else Vector2(0.4, 0.4)
	b.modulate.a = 0.0

func _main_buttons_reading_order() -> Array:
	var cols: Array = []
	for c in get_children():
		if c is VBoxContainer:
			cols.append(c)
	cols.sort_custom(func(a, b): return (a as Control).position.x < (b as Control).position.x)
	var out: Array = []
	var rows := 0
	for c in cols:
		rows = maxi(rows, (c as VBoxContainer).get_child_count())
	for r in rows:
		for c in cols:
			var vb := c as VBoxContainer
			if r < vb.get_child_count() and vb.get_child(r) is Button:
				out.append(vb.get_child(r))
	return out

func _corner_buttons() -> Array:
	var out: Array = []
	for it in _jelly_btns:
		if it["corner"] and is_instance_valid(it["btn"]):
			out.append(it["btn"])
	return out

func _jelly_pop(b: Button, delay: float, corner: bool) -> void:
	if b == null or not is_instance_valid(b):
		return
	var base_a := 1.0
	for it in _jelly_btns:
		if it["btn"] == b:
			base_a = (it["base_mod"] as Color).a
	var tw := _intro_tw()
	tw.tween_interval(delay)
	tw.tween_callback(func():
		if is_instance_valid(b):
			b.pivot_offset = b.size * 0.5)
	if corner:
		# 轻快小果冻：约 0.30s
		tw.tween_property(b, "scale", Vector2(1.10, 0.92), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "modulate:a", base_a, 0.07)
		tw.tween_property(b, "scale", Vector2(0.96, 1.05), 0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	else:
		# 果冻挤压回弹：约 0.34s
		tw.tween_property(b, "scale", Vector2(1.16, 0.86), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(b, "modulate:a", base_a, 0.07)
		tw.tween_property(b, "scale", Vector2(0.93, 1.09), 0.09).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(b, "scale", Vector2(1.04, 0.97), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, 0.07).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _col_index_of(vb: VBoxContainer) -> int:
	var cols: Array = []
	for c in get_children():
		if c is VBoxContainer:
			cols.append(c)
	cols.sort_custom(func(a, b): return (a as Control).position.x < (b as Control).position.x)
	return maxi(0, cols.find(vb))

func intro_playing() -> bool:
	return intro_active

func skip_intro() -> void:
	if not intro_active or intro_skipping:
		return
	intro_skipping = true
	for tw in intro_tweens:
		if tw != null and (tw as Tween).is_valid():
			(tw as Tween).kill()
	intro_tweens.clear()
	var d := 0.25
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_method(func(v: float):
		bg_scale = v
		if bg_layer != null:
			bg_layer.scale = Vector2.ONE * v, bg_scale, 1.0, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if morning != null:
		tw.tween_property(morning, "color:a", 0.0, d)
	tw.tween_property(title_lbl, "scale", Vector2.ONE, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for jb in _jelly_btns:
		var b = jb["btn"]
		if b == null or not is_instance_valid(b):
			continue
		tw.tween_property(b, "scale", Vector2.ONE, d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "modulate:a", (jb["base_mod"] as Color).a, d)
	for it in _intro_items:
		var n = it["node"]
		if n == null or not is_instance_valid(n):
			continue
		if it["use_pos"]:
			tw.tween_property(n, "position", it["base_pos"], d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(n, "modulate:a", (it["base_mod"] as Color).a, d)
	tw.chain().tween_callback(_finish_intro)

func _finish_intro() -> void:
	if not intro_active:
		return
	intro_active = false
	intro_skipping = false
	for tw in intro_tweens:
		if tw != null and (tw as Tween).is_valid():
			(tw as Tween).kill()
	intro_tweens.clear()
	# 严格复位：位置 / 缩放 / 颜色全部回到原主界面状态
	for it in _intro_items:
		var n = it["node"]
		if n == null or not is_instance_valid(n):
			continue
		if it["use_pos"]:
			(n as Control).position = it["base_pos"]
		(n as CanvasItem).modulate = it["base_mod"]
	_intro_items.clear()
	for jb in _jelly_btns:
		var b = jb["btn"]
		if b == null or not is_instance_valid(b):
			continue
		(b as Control).scale = Vector2.ONE
		(b as Control).pivot_offset = (b as Control).size * 0.5
		(b as CanvasItem).modulate = jb["base_mod"]
	_jelly_btns.clear()
	bg_scale = 1.0
	if bg_layer != null:
		bg_layer.scale = Vector2.ONE
	title_lbl.scale = Vector2.ONE
	for f in intro_fx:
		if f != null and is_instance_valid(f):
			(f as Node).queue_free()
	intro_fx.clear()
	morning = null
	beams = null
	petal_layer = null
	shine = null

func _intro_input(e: InputEvent) -> void:
	if not intro_active:
		return
	var hit := false
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		hit = true
	elif e is InputEventScreenTouch and (e as InputEventScreenTouch).pressed:
		hit = true
	elif e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo:
		var k := (e as InputEventKey).keycode
		hit = k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_BACK]
	if hit:
		skip_intro()
		get_viewport().set_input_as_handled()

func _intro_process(delta: float) -> void:
	if not intro_active:
		return
	if not intro_started:
		# 起始缓冲：前 2 帧只渲染初始状态（首帧 delta 可能异常偏大），再保持 LEAD 秒后启动时间轴
		intro_warm += 1
		if intro_warm > 2:
			intro_lead_t += minf(delta, 0.05)
		if intro_warm > 2 and intro_lead_t >= LEAD:
			intro_started = true
			_intro_schedule()
			G.play("title_intro", 0.5)
		return
	intro_t += delta
	beam_t += delta
	if beams != null:
		beams.queue_redraw()
	if petal_layer != null:
		_step_petals(delta)
		petal_layer.queue_redraw()
	if bg_layer != null:
		bg_layer.queue_redraw()

func _make_petals() -> void:
	petals.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20257
	var o := G.off()
	for i in 34:
		var kind := 0 if i % 3 != 0 else 1   # 0 花瓣 1 暖金光斑
		petals.append({
			"p": Vector2(rng.randf_range(-o.x - 20.0, 1280.0 + o.x + 20.0), rng.randf_range(-o.y - 40.0, 720.0 + o.y)),
			"vy": rng.randf_range(26.0, 58.0) if kind == 0 else rng.randf_range(-22.0, -8.0),
			"sw": rng.randf_range(0.6, 1.4),
			"ph": rng.randf_range(0.0, TAU),
			"amp": rng.randf_range(14.0, 34.0),
			"r": rng.randf_range(7.0, 12.0) if kind == 0 else rng.randf_range(2.5, 5.0),
			"rot": rng.randf_range(0.0, TAU),
			"vr": rng.randf_range(-1.6, 1.6),
			"kind": kind,
			"col": [Color(1.0, 0.78, 0.86), Color(1.0, 0.9, 0.94), Color(1.0, 0.72, 0.8)][i % 3],
		})

func _step_petals(delta: float) -> void:
	var o := G.off()
	for pt in petals:
		var p: Vector2 = pt["p"]
		p.y += float(pt["vy"]) * delta
		p.x += (sin(intro_t * float(pt["sw"]) + float(pt["ph"])) * float(pt["amp"]) + 10.0) * delta
		pt["rot"] = float(pt["rot"]) + float(pt["vr"]) * delta
		if p.y > 740.0 + o.y:
			p.y = -30.0 - o.y
		elif p.y < -40.0 - o.y:
			p.y = 740.0 + o.y
		pt["p"] = p

func _draw_petals() -> void:
	if petal_alpha <= 0.001:
		return
	for pt in petals:
		var p: Vector2 = pt["p"]
		if int(pt["kind"]) == 0:
			var r: float = pt["r"]
			var rot: float = pt["rot"]
			var pts := PackedVector2Array()
			for k in 10:
				var a := TAU * float(k) / 10.0
				pts.append(p + Vector2(cos(a) * r, sin(a) * r * 0.55).rotated(rot))
			petal_layer.draw_colored_polygon(pts, Color(pt["col"], 0.88 * petal_alpha))
		else:
			var r2: float = pt["r"]
			petal_layer.draw_circle(p, r2 * 2.2, Color(1.0, 0.9, 0.55, 0.12 * petal_alpha))
			petal_layer.draw_circle(p, r2, Color(1.0, 0.95, 0.7, 0.55 * petal_alpha))

func _draw_beams() -> void:
	# 两道柔和斜向暖金光束：从画面上方斜射下来，缓慢横移，强度先升后落，最后完全散去
	var o := G.off()
	var k := clampf(beam_t / 1.7, 0.0, 1.0)
	var inten := sin(PI * k)
	if inten <= 0.001:
		return
	var top_y := -o.y - 20.0
	var bot_y := 740.0 + o.y
	for b in 2:
		var w := 150.0 if b == 0 else 90.0
		var x0 := lerpf(-260.0, 1180.0, k) + float(b) * 330.0
		var slant := 260.0
		var a := (0.20 if b == 0 else 0.14) * inten
		# 用多层递减宽度的四边形叠加出柔边
		for s in 5:
			var ww := w * (1.0 - 0.16 * float(s))
			var aa := a * 0.28
			var pts := PackedVector2Array([
				Vector2(x0 - ww * 0.5, top_y), Vector2(x0 + ww * 0.5, top_y),
				Vector2(x0 + ww * 0.5 - slant, bot_y), Vector2(x0 - ww * 0.5 - slant, bot_y)])
			beams.draw_colored_polygon(pts, Color(1.0, 0.9, 0.6, aa))

func _draw_shine() -> void:
	if shine_x < -0.2 or shine_x > 1.2:
		return
	var w := shine.size.x
	var h := shine.size.y
	var cx := shine_x * w
	var band := 70.0
	var slant := 50.0
	for s in 6:
		var ww := band * (1.0 - 0.14 * float(s))
		var pts := PackedVector2Array([
			Vector2(cx - ww * 0.5 + slant, 0), Vector2(cx + ww * 0.5 + slant, 0),
			Vector2(cx + ww * 0.5 - slant, h), Vector2(cx - ww * 0.5 - slant, h)])
		shine.draw_colored_polygon(pts, Color(1.0, 0.95, 0.7, 0.10))
