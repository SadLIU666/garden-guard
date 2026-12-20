extends Control
# v2.5.6 开场 3D CG 动画：全屏播放 intro.ogv，支持点击/按键/按钮平滑跳过，网页端自动播放兜底

const UI = preload("res://scripts/ui.gd")
const VIDEO_PATH := "res://assets/video/intro.ogv"
const BG_COLOR := Color(0.105882, 0.164706, 0.070588, 1.0)  # #1b2a12 深花园绿

var main = null
var on_finish: Callable

var player: VideoStreamPlayer = null
var skip_btn: Button = null
var hint_lbl: Label = null
var fade_in_rect: ColorRect = null

var _finishing := false
var _elapsed := 0.0
var _stalled_time := 0.0
var _last_pos := -1.0
var _started_playing := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2.ZERO
	size = G.BASE
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS

	# 深花园绿宽屏兜底背景（20:9 等宽屏两侧无缝延伸）
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.position = Vector2(-480, -240)
	bg.size = G.BASE + Vector2(960, 480)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# 加载 Theora (.ogv) 视频流
	var stream: VideoStream = null
	if ResourceLoader.exists(VIDEO_PATH):
		stream = load(VIDEO_PATH) as VideoStream
	if stream == null:
		call_deferred("_finish_now")
		return

	player = VideoStreamPlayer.new()
	player.name = "IntroVideo"
	player.stream = stream
	player.expand = true
	player.position = Vector2.ZERO
	player.size = G.BASE
	player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 音频音量与网页端自动播放策略兜底
	if OS.has_feature("web"):
		# 浏览器在用户交互前可能拦截有声自动播放：默认静音起播，确保不卡死
		player.volume_db = -80.0
	else:
		var v := maxf(G.music_vol, G.volume if G.sfx_on else 0.0)
		player.volume_db = -80.0 if v <= 0.001 else clampf(linear_to_db(v), -40.0, 0.0)
	player.finished.connect(_on_video_finished)
	add_child(player)

	# 右上角风格统一的「跳过」按钮（沿用 UI.button_variant 体系）
	var bw := 112.0 if not G.is_touch() else 124.0
	var bh := 42.0 if not G.is_touch() else 46.0
	skip_btn = UI.button_variant("跳过", Vector2(bw, bh), 20, "ghost")
	skip_btn.name = "SkipIntroBtn"
	skip_btn.position = Vector2(G.BASE.x - bw - 22.0, 20.0)
	skip_btn.modulate.a = 0.0
	skip_btn.pressed.connect(skip)
	add_child(skip_btn)

	# 右下角轻提示
	hint_lbl = UI.label("点击屏幕或按空格跳过", 16, Color(1.0, 0.96, 0.84, 0.82), true, 4)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_lbl.position = Vector2(G.BASE.x - 320.0, G.BASE.y - 38.0)
	hint_lbl.size = Vector2(298.0, 26.0)
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_lbl.modulate.a = 0.0
	add_child(hint_lbl)

	# 开场 0.25s 从 #1b2a12 柔和淡入，消除冷启动生硬切换
	fade_in_rect = ColorRect.new()
	fade_in_rect.color = BG_COLOR
	fade_in_rect.position = Vector2(-480, -240)
	fade_in_rect.size = G.BASE + Vector2(960, 480)
	fade_in_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_in_rect)

	player.play()

	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade_in_rect, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func():
		if is_instance_valid(fade_in_rect):
			fade_in_rect.queue_free())

	var tw_ui := create_tween()
	tw_ui.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_ui.tween_interval(0.30)
	tw_ui.tween_property(skip_btn, "modulate:a", 0.92, 0.25)
	tw_ui.parallel().tween_property(hint_lbl, "modulate:a", 0.80, 0.25)

func _process(delta: float) -> void:
	if _finishing or player == null:
		return
	_elapsed += delta
	# 最长超时兜底（防止极端平台/浏览器视频卡死在开场界面）
	if _elapsed >= 6.5:
		_finish_now()
		return
	if player.is_playing():
		_started_playing = true
		var p := player.stream_position
		if absf(p - _last_pos) < 0.0005:
			_stalled_time += delta
		else:
			_last_pos = p
			_stalled_time = 0.0
		# 网页端或无解码器环境播放进度停滞超过 1.2s 自动平滑进入主界面
		if OS.has_feature("web") and _stalled_time >= 1.2:
			_finish_now()
	else:
		# 起播后 1.0s 仍未开始播放（如浏览器拒绝自动播放）直接平滑放行
		if _elapsed >= 1.0 and not _started_playing:
			_finish_now()

func _gui_input(event: InputEvent) -> void:
	if _finishing or _elapsed < 0.18:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		skip()
	elif event is InputEventScreenTouch and event.pressed:
		accept_event()
		skip()

func _unhandled_input(event: InputEvent) -> void:
	if _finishing or _elapsed < 0.15:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			skip()

func skip() -> void:
	if _finishing:
		return
	_finish_now()

func _on_video_finished() -> void:
	_finish_now()

func _finish_now() -> void:
	if _finishing:
		return
	_finishing = true
	if skip_btn != null:
		skip_btn.disabled = true
	if player != null and player.is_playing():
		# 音量同步柔和淡出，避免截断爆音
		var tw_a := create_tween()
		tw_a.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw_a.tween_property(player, "volume_db", -50.0, 0.25)
	if on_finish.is_valid():
		on_finish.call()
	elif main != null and main.has_method("show_title"):
		main.show_title()
