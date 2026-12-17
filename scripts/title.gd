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

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	title_lbl = UI.label("花园守卫战", 112, Color(1.0, 0.92, 0.35), true, 18)
	title_lbl.position = Vector2(0, 60)
	title_lbl.size = Vector2(1280, 160)
	title_lbl.pivot_offset = Vector2(640, 80)
	add_child(title_lbl)
	var sub := UI.label("害虫军团来袭！种下奇妙植物，守护你的花园", 30, Color(1, 1, 1), true, 8)
	sub.position = Vector2(0, 205)
	sub.size = Vector2(1280, 50)
	add_child(sub)

	var web_or_mobile := OS.has_feature("web") or OS.has_feature("mobile")
	var cols := [[
		["开始游戏", func(): main.start_level(G.next_level())],
		["关卡选择", func(): main.show_select()],
		["每日挑战", _daily],
		["每周特别关", _weekly],
		["关卡编辑器", func(): main.show_editor()],
	], [
		["趣味模式", func(): main.show_fun()],
		["花园养成", func(): main.show_garden()],
		["图鉴", func(): main.show_almanac("title")],
		["植物升级", func(): main.show_upgrades()],
		["植物皮肤", func(): main.show_skins()],
		["成就", func(): main.show_achievements()],
	], [
		["设置", func(): main.show_settings()],
		["制作人员", func(): main.show_credits()],
		["反馈", G.open_feedback],
	]]
	if not web_or_mobile:
		cols[2].append(["退出", func(): get_tree().quit()])
	var bw := 250.0 if not G.is_touch() else 262.0
	var bh := 54.0 if not G.is_touch() else 58.0
	for ci in cols.size():
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10 if not G.is_touch() else 8)
		vb.position = Vector2(640.0 - bw * 1.5 - 30.0 + float(ci) * (bw + 30.0), 262)
		add_child(vb)
		for bd in cols[ci]:
			var b := UI.button(bd[0], Vector2(bw, bh), 26)
			b.pressed.connect(bd[1])
			if bd[0] == "每日挑战" and not G.daily_open():
				b.text = "每日挑战（未解锁）"
				b.add_theme_font_size_override("font_size", 20)
				b.modulate = Color(0.78, 0.78, 0.78)
			if bd[0] == "每周特别关" and not G.weekly_open():
				b.text = "每周特别关（未解锁）"
				b.add_theme_font_size_override("font_size", 19)
				b.modulate = Color(0.78, 0.78, 0.78)
			if bd[0] == "趣味模式":
				b.modulate = Color(1.0, 0.95, 0.6)
			vb.add_child(b)
	var prog := UI.label("已通关：%d / %d　·　★ %d / %d　·　植物 %d / %d" % [G.cleared.size(), D.LEVELS.size(), G.total_stars(), D.LEVELS.size() * 3, G.owned.size(), D.PLANT_ORDER.size()], 22, Color(1, 1, 0.9), true, 6)
	prog.position = Vector2(0, 600)
	prog.size = Vector2(1280, 40)
	add_child(prog)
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
	if G.seeds > 0:
		var sd := UI.label("花种 %d" % G.seeds, 22, Color(1, 0.95, 0.6), true, 6)
		sd.position = Vector2(0, 636)
		sd.size = Vector2(1280, 34)
		add_child(sd)
	G.play_music("title")

func _weekly() -> void:
	if not G.weekly_open():
		var p: Control
		p = UI.panel("每周特别关未解锁", "通关第 2-5 关后开启。
每周一换一关 12 波的特别关（本周特色 + 随机规则），每周首次通关奖励花种 +5！", [["知道了", Callable()]], null, true)
		add_child(p)
		return
	main.start_weekly()

func _daily() -> void:
	if not G.daily_open():
		var p: Control
		p = UI.panel("每日挑战未解锁", "通关第 1-5 关后开启。
每天一关随机挑战（随机害虫和特殊规则），首次通关奖励花种 +3！", [["知道了", Callable()]], null, true)
		add_child(p)
		return
	main.start_daily()

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	title_lbl.scale = Vector2.ONE * (1.0 + sin(t * 2.0) * 0.02)
	title_lbl.rotation = sin(t * 1.3) * 0.01

func _draw() -> void:
	UI.draw_bg(self, Vector2(1280, 720), t)
