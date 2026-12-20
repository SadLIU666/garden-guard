extends Node
# 主场景：切换标题、选关、游戏

const TitleS = preload("res://scripts/title.gd")
const IntroS = preload("res://scripts/intro.gd")
const SelectS = preload("res://scripts/level_select.gd")
const GameS = preload("res://scripts/game.gd")
const D = preload("res://scripts/data.gd")
const AlmanacS = preload("res://scripts/almanac.gd")
const GardenS = preload("res://scripts/garden.gd")
const RewardS = preload("res://scripts/reward.gd")
const AchS = preload("res://scripts/ach_screen.gd")
const UpgS = preload("res://scripts/upgrade.gd")
const CreditsS = preload("res://scripts/credits.gd")
const SettingsS = preload("res://scripts/settings.gd")
const SkinsS = preload("res://scripts/skins.gd")
const EditorS = preload("res://scripts/editor.gd")
const FunMenuS = preload("res://scripts/fun_menu.gd")
const FUN_SCRIPTS := {"memory": "res://scripts/fun_memory.gd", "rhythm": "res://scripts/fun_rhythm.gd", "bee": "res://scripts/fun_bee.gd", "net": "res://scripts/fun_net.gd", "acorn": "res://scripts/fun_acorn.gd", "shadow": "res://scripts/fun_shadow.gd"}

var current: Node = null
var fps_hud: Label = null
var fps_box: PanelContainer = null
var fps_layer: CanvasLayer = null

func _ready() -> void:
	get_window().title = "花园守卫战 " + G.VERSION
	if G.has_arg("--show-fps"):
		G.show_fps = true  # 截图/调试用：任意界面强制显示帧率
	_ensure_fps_hud()
	if G.has_arg("--speedtest"):
		show_title()
		var st = load("res://tools/dev/speedtest.gd").new()
		st.main = self
		add_child(st)
		return
	if G.has_arg("--uitest"):
		# v2.0.1 自动化按键测试
		show_title()
		var ut = load("res://scripts/uitest.gd").new()
		ut.main = self
		add_child(ut)
		return
	G.resized.connect(_refit)
	if G.has_arg("--demo"):
		start_level(clampi(int(G.arg_value("--level", "3")) - 1, 0, D.LEVELS.size()), true)
	elif G.has_arg("--demo-boss"):
		start_level(D.LEVELS.size() - 1, true)
	elif G.arg_value("--autolevel", "") != "":
		start_level(clampi(int(G.arg_value("--autolevel", "1")) - 1, 0, D.WEEKLY_IDX))
	elif G.arg_value("--screen", "") == "select":
		show_select(int(G.arg_value("--chapter", "-1")))
	elif G.arg_value("--test-reward", "") != "":
		start_level(clampi(int(G.arg_value("--level", "7")) - 1, 0, D.LEVELS.size() - 1), true)
		var rw := {}
		var tr := G.arg_value("--test-reward", "bamboo")
		if tr == "slot":
			rw = {"slot": 1}
		elif tr == "dew":
			rw = {"dew": 25}
		elif tr == "endless":
			rw = {"endless": true}
		elif tr == "seeds":
			rw = {"seeds": 5}
		elif tr.begins_with("skin:"):
			rw = {"skin": tr.substr(5)}
		else:
			rw = {"plant": tr}
		var rp = RewardS.new()
		rp.reward = rw
		rp.on_close = func(): rp.queue_free()
		current.ui.add_child(rp)
	elif G.arg_value("--screen", "") == "garden":
		show_garden()
	elif G.arg_value("--screen", "") == "almanac":
		show_almanac("title")
	elif G.arg_value("--screen", "") == "achievements":
		show_achievements()
	elif G.arg_value("--screen", "") == "upgrades":
		show_upgrades()
	elif G.arg_value("--screen", "") == "credits":
		show_credits()
	elif G.arg_value("--screen", "") == "settings":
		show_title()
		show_settings()
	elif G.arg_value("--screen", "") == "daily":
		start_daily()
	elif G.arg_value("--screen", "") == "weekly":
		start_weekly()
	elif G.arg_value("--screen", "") == "skins":
		show_skins()
	elif G.arg_value("--screen", "") == "editor":
		show_editor()
	elif G.arg_value("--screen", "") == "sandbox":
		start_sandbox()
	elif G.arg_value("--screen", "") == "fun":
		show_fun()
	elif G.arg_value("--screen", "") == "intro":
		show_intro()
	elif G.arg_value("--fun", "") != "":
		var fm := G.arg_value("--fun", "memory")
		if fm == "weather":
			start_level(D.WEATHER_IDX)
		else:
			start_fun(fm)
	elif G.has_arg("--custom-demo"):
		# 测试用：直接试玩一个示例自制关卡
		var c := D.empty_custom()
		c["fixed"] = ["dew", "burr", "shell", "frost", "chili", "mint", "bell", "reed"]
		c["wave_list"] = [["snail", "ant", "ant"], ["beetle", "snail", "ant", "aphid"], ["beetle", "beetle", "hopper", "ant", "ant"], ["weevil", "beetle", "moth", "ant", "ant", "snail", "snail", "king"]]
		G.custom_level = D.custom_to_level(c)
		start_level(D.CUSTOM_IDX)
	else:
		var skip_intro := G.has_arg("--uitest") or G.arg_value("--shot", "") != "" or G.arg_value("--shots-at", "") != "" or G.has_arg("--no-intro")
		if G.intro_enabled and not skip_intro and ResourceLoader.exists("res://assets/video/intro.ogv"):
			show_intro()
		else:
			show_title()

# 安卓返回键 / 浏览器后退：先关弹窗，再按场景返回或暂停
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if current != null:
			# 先关闭挂在当前页面或战斗 ui 上的弹窗（设置 / 图鉴 / 确认框）
			var hosts: Array = [current]
			if current.get("ui") != null:
				hosts.insert(0, current.ui)
			for h in hosts:
				for i in range(h.get_child_count() - 1, -1, -1):
					var ch: Node = h.get_child(i)
					if not ch.visible:
						continue
					if ch.get_script() == SettingsS and ch.has_method("_close"):
						ch._close()
						return
					if ch.get_script() == AlmanacS and ch.has_method("close"):
						ch.close()
						return
					if ch.has_meta("popup") and ch != current.get("pause_panel") and ch != current.get("end_panel"):
						ch.queue_free()
						return
		if current != null and current.has_method("toggle_pause"):
			if current.state == "choose":
				current._back()
			elif current.state == "play" or current.state == "intro":
				current.toggle_pause()
			elif current.state == "won" or current.state == "lost":
				current._back()
		elif current != null and current.get_script() == IntroS and current.has_method("skip"):
			current.skip()
		elif current != null and current.get_script() != TitleS:
			show_title()
		else:
			get_tree().quit()


func _ensure_fps_hud() -> void:
	if fps_layer != null:
		return
	fps_layer = CanvasLayer.new()
	fps_layer.layer = 100
	fps_layer.name = "FpsLayer"
	add_child(fps_layer)
	fps_box = PanelContainer.new()
	fps_box.name = "FpsBox"
	fps_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.11, 0.08, 0.78)
	sb.border_color = Color(0.75, 0.96, 0.68, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	fps_box.add_theme_stylebox_override("panel", sb)
	fps_hud = Label.new()
	fps_hud.name = "FpsHud"
	fps_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fps_hud.custom_minimum_size = Vector2(68, 22)
	fps_hud.add_theme_font_size_override("font_size", 16)
	fps_hud.add_theme_color_override("font_color", Color(0.96, 1.0, 0.78, 1.0))
	fps_hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	fps_hud.add_theme_constant_override("outline_size", 3)
	fps_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_box.add_child(fps_hud)
	fps_layer.add_child(fps_box)
	fps_box.visible = G.show_fps
	_pos_fps_hud()

func _pos_fps_hud() -> void:
	if fps_box == null:
		return
	var vs := G.view_size()
	var off := G.off()
	var bw := 90.0
	if off.x >= 100.0:
		# 20:9 等宽屏：位于右上角「暂停」按钮右侧的留白区，远离圆角边缘
		fps_box.position = Vector2(minf(off.x + 1280.0 + 12.0, vs.x - bw - 14.0), 20.0)
	else:
		# 16:9 桌面/标准屏：紧贴右上角「暂停」按钮右侧（暂停按钮已左移留位）
		fps_box.position = Vector2(vs.x - bw - 8.0, 20.0)

func refresh_fps_hud() -> void:
	_ensure_fps_hud()
	_pos_fps_hud()
	if fps_box != null:
		fps_box.visible = G.show_fps

func _process(_delta: float) -> void:
	if fps_hud != null and G.show_fps:
		fps_hud.text = "%d FPS" % int(Engine.get_frames_per_second())

func _swap(n: Node) -> void:
	get_tree().paused = false
	if current != null:
		current.queue_free()
	current = n
	add_child(n)
	_refit()
	# v2.1.1：离开战斗进入其它画面时复位倍速（菜单/界面动画始终 ×1）；
	# 进入战斗时由 game._ready 按玩家选择设置倍速。
	if n.get_script() != GameS:
		G.battle_speed_on = false
		G.set_base_time_scale(1.0)
	# 切换画面：淡入
	if n is CanvasItem:
		var ci: CanvasItem = n
		ci.modulate.a = 0.0
		var tw := ci.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(ci, "modulate:a", 1.0, 0.25)

func _refit() -> void:
	if current is Control:
		G.fit(current)
	_pos_fps_hud()

func show_achievements() -> void:
	var s = AchS.new()
	s.main = self
	s.on_close = func(): show_title()
	_swap(s)

func show_upgrades() -> void:
	var s = UpgS.new()
	s.main = self
	s.on_close = func(): show_title()
	_swap(s)

func show_credits() -> void:
	var s = CreditsS.new()
	s.main = self
	s.on_close = func(): show_title()
	_swap(s)

func show_settings() -> void:
	var s = SettingsS.new()
	s.on_close = func(): show_title()
	current.add_child(s)

func start_weekly() -> void:
	start_level(D.WEEKLY_IDX)

func show_skins(back: String = "title") -> void:
	var s = SkinsS.new()
	s.main = self
	s.on_close = (func(): show_almanac("title")) if back == "almanac" else (func(): show_title())
	_swap(s)

func show_editor() -> void:
	var s = EditorS.new()
	s.main = self
	s.on_close = func(): show_title()
	_swap(s)

func play_custom(c: Dictionary) -> void:
	G.unlock_ach("editor_play")
	G.custom_level = D.custom_to_level(c)
	start_level(D.CUSTOM_IDX)

func start_sandbox() -> void:
	G.unlock_ach("sandbox_try")
	var g = GameS.new()
	g.main = self
	g.level_idx = 0
	g.sandbox = true
	_swap(g)

# v2.1 趣味模式
func show_garden() -> void:
	var s = GardenS.new()
	s.main = self
	s.on_close = func(): show_title()
	_swap(s)

func show_fun() -> void:
	var s = FunMenuS.new()
	s.main = self
	s.on_close = func(): show_title()
	_swap(s)

func start_fun(mode: String) -> void:
	if not FUN_SCRIPTS.has(mode):
		show_fun()
		return
	var s = load(FUN_SCRIPTS[mode]).new()
	s.main = self
	_swap(s)

func start_daily() -> void:
	start_level(D.LEVELS.size() + 1)

func show_intro() -> void:
	var s = IntroS.new()
	s.main = self
	s.on_finish = func(): _crossfade_intro_to_title(s)
	get_tree().paused = false
	if current != null:
		current.queue_free()
	current = s
	add_child(s)
	_refit()
	G.battle_speed_on = false
	G.set_base_time_scale(1.0)

func _crossfade_intro_to_title(intro_node: Node) -> void:
	# 无缝交叉淡出：先在底层铺好主标题页，再将开场 CG 在 0.4s 内平滑淡出，零黑屏硬切
	var s = TitleS.new()
	s.main = self
	get_tree().paused = false
	current = s
	add_child(s)
	_refit()
	G.battle_speed_on = false
	G.set_base_time_scale(1.0)
	if is_instance_valid(intro_node):
		move_child(intro_node, get_child_count() - 1)
		var tw := intro_node.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(intro_node, "modulate:a", 0.0, 0.40)
		tw.tween_callback(func():
			if is_instance_valid(intro_node):
				intro_node.queue_free())

func show_title() -> void:
	var s = TitleS.new()
	s.main = self
	_swap(s)

func show_select(ch: int = -1) -> void:
	var s = SelectS.new()
	s.main = self
	s.chapter = ch
	_swap(s)

func show_almanac(back: String = "title") -> void:
	var s = AlmanacS.new()
	if back == "select":
		s.on_close = func(): show_select()
	else:
		s.on_close = func(): show_title()
	_swap(s)

func start_level(idx: int, demo: bool = false) -> void:
	var g = GameS.new()
	g.main = self
	g.level_idx = idx
	g.demo = demo
	_swap(g)
