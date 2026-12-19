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

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	var sw := 118.0 if not G.is_touch() else 128.0
	var sh := 48.0 if not G.is_touch() else 52.0
	set_btn = UI.button_variant("设置", Vector2(sw, sh), 22, "secondary")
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
		sd.position = Vector2(0, 622)
		sd.size = Vector2(1280, 34)
		add_child(sd)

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
	title_lbl.scale = Vector2.ONE * (1.0 + sin(t * 2.0) * 0.02)
	title_lbl.rotation = sin(t * 1.3) * 0.01

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
