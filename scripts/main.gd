extends Node
# 主场景：切换标题、选关、游戏

const TitleS = preload("res://scripts/title.gd")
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
var cold_title := false   # v2.5.7 本次启动是否为「冷启动直接进入主界面」
var portrait_layer: CanvasLayer = null
var portrait_bar: PanelContainer = null
var _portrait_dismissed := false

func _ready() -> void:
	get_window().title = "花园守卫战 " + G.VERSION
	# 安卓 / 手机返回键：关闭引擎默认的「按返回键直接退出」，改由 _notification 统一处理（主界面需连按两下才退出）
	get_tree().quit_on_go_back = false
	if G.has_arg("--show-fps"):
		G.show_fps = true  # 截图/调试用：任意界面强制显示帧率
	_ensure_fps_hud()
	_ensure_portrait_hint()
	get_viewport().size_changed.connect(_update_portrait_hint)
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
		# v2.5.7：直接进入主界面；原生「晨光推镜」开场动效由主界面自己播放（见 show_title）
		cold_title = true
		show_title()

# 安卓返回键 / 浏览器后退：先关弹窗，再按场景返回或暂停；主界面连按两下才退出
const BACK_EXIT_WINDOW_MS := 2000   # 主界面两次返回键之间允许的最大间隔
var _back_exit_at := -100000        # 主界面上一次「按返回键准备退出」的时间（毫秒），负数表示没有待确认的退出
var _back_hint: Control = null
var _back_hint_layer: CanvasLayer = null

# 任何非「主界面准备退出」的返回操作都会清零双击计时
func _reset_back_exit() -> void:
	_back_exit_at = -100000

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_request()

func handle_back_request() -> void:
	if current != null:
		# 先关闭挂在当前页面或战斗 ui 上的弹窗（设置 / 图鉴 / 确认框）
		var hosts: Array = [current]
		if current.get("ui") != null:
			hosts.insert(0, current.ui)
		for h in hosts:
			for i in range(h.get_child_count() - 1, -1, -1):
				var ch: Node = h.get_child(i)
				if not ch.visible or ch.is_queued_for_deletion():
					continue
				if ch.get_script() == SettingsS and ch.has_method("_close"):
					_reset_back_exit()
					ch._close()
					return
				if ch.get_script() == AlmanacS and ch.has_method("close"):
					_reset_back_exit()
					ch.close()
					return
				if ch.has_meta("popup") and ch != current.get("pause_panel") and ch != current.get("end_panel"):
					_reset_back_exit()
					ch.queue_free()
					return
	if current != null and current.has_method("toggle_pause"):
		_reset_back_exit()
		if current.state == "choose":
			current._back()
		elif current.state == "play" or current.state == "intro":
			current.toggle_pause()
		elif current.state == "won" or current.state == "lost":
			current._back()
	elif current != null and current.get_script() == TitleS and current.has_method("intro_playing") and current.intro_playing():
		_reset_back_exit()
		current.skip_intro()  # v2.5.7 主界面开场动效播放中：返回键只结束动效，不退出、不计入双击
	elif current != null and current.get_script() != TitleS:
		_reset_back_exit()
		show_title()
	else:
		# 主界面（无弹窗、开场动效已结束）：第一次只提示，2 秒内再按一次才退出
		var now := Time.get_ticks_msec()
		if _back_exit_at >= 0 and now - _back_exit_at <= BACK_EXIT_WINDOW_MS:
			_reset_back_exit()
			_hide_back_hint()
			G.save_game()
			get_tree().quit()
			return
		_back_exit_at = now
		_show_back_hint()

# 主界面底部居中的「再按一次返回键退出游戏」提示，约 2 秒后淡出
func _show_back_hint() -> void:
	_hide_back_hint()
	if _back_hint_layer == null or not is_instance_valid(_back_hint_layer):
		_back_hint_layer = CanvasLayer.new()
		_back_hint_layer.layer = 121
		_back_hint_layer.name = "BackHintLayer"
		add_child(_back_hint_layer)
	var pc := PanelContainer.new()
	pc.name = "BackExitHint"
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.2, 0.1, 0.9)
	sb.border_color = Color(0.78, 0.95, 0.6, 0.9)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	pc.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = "再按一次返回键退出游戏"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 24)
	if G.font_bold != null:
		lbl.add_theme_font_override("font", G.font_bold)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.86))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.1, 0.04, 0.9))
	lbl.add_theme_constant_override("outline_size", 4)
	pc.add_child(lbl)
	_back_hint_layer.add_child(pc)
	pc.reset_size()
	var vs: Vector2 = G.view_size()
	var y_end := vs.y - pc.size.y - 8.0
	pc.position = Vector2((vs.x - pc.size.x) * 0.5, y_end + 18.0)
	pc.modulate.a = 0.0
	_back_hint = pc
	var tw := pc.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(pc, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(pc, "position:y", y_end, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.6)
	tw.tween_property(pc, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func():
		if _back_hint == pc:
			_back_hint = null
		pc.queue_free())

func _hide_back_hint() -> void:
	if _back_hint != null and is_instance_valid(_back_hint):
		_back_hint.queue_free()
	_back_hint = null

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

func _swap(n: Node, fade: bool = true) -> void:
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
	if fade and n is CanvasItem:
		var ci: CanvasItem = n
		ci.modulate.a = 0.0
		var tw := ci.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(ci, "modulate:a", 1.0, 0.25)

func _refit() -> void:
	if current is Control:
		G.fit(current)
	_pos_fps_hud()
	_update_portrait_hint()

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

func show_title() -> void:
	var s = TitleS.new()
	s.main = self
	# v2.5.7 原生开场动效：仅冷启动首次进入主界面、设置「开场动画」开启、非 UITEST / 截图 / --no-intro 时播放；
	# 之后从选关、图鉴、设置、战斗等返回主界面都直接显示最终静止态。
	var want_intro: bool = cold_title and not G.title_intro_played and G.intro_enabled \
		and not G.has_arg("--uitest") and not G.has_arg("--no-intro") \
		and G.arg_value("--shot", "") == "" and G.arg_value("--shots-at", "") == ""
	cold_title = false
	if want_intro:
		G.title_intro_played = true
		s.play_intro = true
		_swap(s, false)  # 开场动效自己负责显现，不再叠加 0.25s 整体淡入
	else:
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

func resume_battle(snap: Dictionary = {}) -> void:
	var BattleSave = load("res://scripts/battle_save.gd")
	var data: Dictionary = snap if not snap.is_empty() else BattleSave.load_snapshot()
	if data.is_empty():
		show_title()
		return
	var g = GameS.new()
	g.main = self
	g.level_idx = int(data.get("level_idx", 0))
	g.resume_snap = data
	_swap(g)

# 竖屏 / 手机网页版轻量横屏提示条（横屏自动隐藏，可点「×」关闭）
func _ensure_portrait_hint() -> void:
	if portrait_layer != null:
		return
	portrait_layer = CanvasLayer.new()
	portrait_layer.layer = 120
	portrait_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(portrait_layer)
	portrait_bar = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.11, 0.06, 0.86)
	sb.border_color = Color(0.95, 0.82, 0.45, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(20)
	sb.content_margin_left = 16
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	portrait_bar.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	portrait_bar.add_child(hb)
	var lbl := Label.new()
	lbl.text = "📱 横屏游玩体验更佳"
	lbl.add_theme_font_override("font", G.font_bold)
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	hb.add_child(lbl)
	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.custom_minimum_size = Vector2(28, 28)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.add_theme_font_override("font", G.font_bold)
	close_btn.add_theme_font_size_override("font_size", 18)
	close_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.35, 0.22, 0.10, 0.8)
	csb.set_corner_radius_all(14)
	close_btn.add_theme_stylebox_override("normal", csb)
	var chsb := csb.duplicate()
	chsb.bg_color = Color(0.55, 0.30, 0.14, 0.95)
	close_btn.add_theme_stylebox_override("hover", chsb)
	close_btn.add_theme_stylebox_override("pressed", chsb)
	close_btn.pressed.connect(func():
		_portrait_dismissed = true
		if portrait_bar != null:
			portrait_bar.visible = false)
	hb.add_child(close_btn)
	portrait_layer.add_child(portrait_bar)
	_update_portrait_hint()

func _update_portrait_hint() -> void:
	if portrait_bar == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var is_portrait := vp.x > 0.0 and vp.y > vp.x * 1.15
	var show_it := is_portrait and not _portrait_dismissed and not G.has_arg("--uitest")
	portrait_bar.visible = show_it
	if show_it:
		portrait_bar.reset_size()
		var bw := maxf(240.0, portrait_bar.size.x)
		portrait_bar.position = Vector2((vp.x - bw) * 0.5, 14.0)
