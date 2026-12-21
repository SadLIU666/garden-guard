extends Node
# 全局：字体、存档、音效、命令行参数

const SAVE_PATH := "user://save.cfg"
const D = preload("res://scripts/data.gd")
const SAVE_VERSION := 4
const VERSION := "v2.6.1"
const REPO_URL := "https://github.com/SadLIU666/garden-guard"
const BASE := Vector2(1280, 720)
const ACH = preload("res://scripts/achievements.gd")
const UPG_COST := [2, 4, 6]
const UPG_MAX := 3
const WIN_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const QUALITY_NAMES := ["低", "中", "高", "原画"]
const FPS_OPTIONS := [30, 60, 90, 120]

var font: Font
var font_bold: Font
var unlocked := 1            # 已开放到第几关（1 起）
var cleared := {}            # 关卡下标 -> true
var stars := {}              # 关卡下标 -> 最好星数 (1-3)
var owned: Array = []        # 已获得的植物
var slots := 6               # 卡槽数
var dew_bonus := 0           # 开局额外露珠
var seen_pests: Array = []   # 遇到过的害虫（图鉴）
var endless_best := 0
var endless_open := false
var loadout: Array = []      # 上次带的植物
var deck_presets: Array = [[], [], []]   # v2.3 自定义选卡预设（3 套）
var args := PackedStringArray()
var sounds := {}
var players: Array = []
const SFX_NAMES := ["shoot_seed", "shoot_ice", "shoot_spore", "shoot_needle", "shoot_bubble", "shoot_spine", "lob", "lash", "zap", "bees", "chili_fuse", "boom", "boom_small", "berry_arm", "stomp", "heal", "mint", "dew_make", "collect", "plant", "shovel", "mower", "wilt", "hit_thorn", "hit_ice", "hit_fire", "hit_elec", "hit_water", "hit_blunt", "hit_whip", "hit_sting", "hit_soft", "hit_pierce", "chomp", "die", "die_big", "split", "clink", "shield_break", "umbrella", "web_spit", "web_land", "trap", "bubble_pop", "pill_roll", "pill_bump", "hop", "flutter", "dragonfly", "medic", "steal", "burrow", "emerge", "boss_stomp", "boss_summon", "click", "pop", "card", "alarm", "win", "lose", "unlock", "shoot_water", "shoot_ember", "honey", "moss", "crystal", "fan_gust", "pome_burst", "prism_beam", "acorn_thunk", "puff_cloud", "caltrop", "net_shoot", "marigold", "pear_thorn", "armor_on", "burrking", "nettle", "lantern", "snare", "corona_charge", "corona_blast", "plant_water", "deny", "frost_wave", "strider", "diver", "cutworm", "hornet", "eggfly", "maggot", "clicker", "tortoise", "slug", "cricket", "shepherd", "tiger", "rhino", "cicada", "termite", "stick", "dung", "mantis", "snowmoth", "balloon_pop", "stag", "longhorn", "longhorn_bomb", "queen", "queen_eggs", "boss_phase", "banner_big", "weather_change", "thunder", "flip", "match", "mismatch", "beat_hit", "beat_good", "beat_miss", "pollinate", "golden", "fun_star", "bee_hurt", "nectar_drop", "nectar_burst", "boss_horn", "ach_claim"]
# 旧名字 → 新音效（兼容）
const SFX_ALIAS := {"shoot": "shoot_seed", "hit": "hit_thorn", "ice": "hit_ice", "fire": "hit_fire", "bubble": "shoot_bubble", "bee": "bees", "web": "web_spit"}
# 每个音效的音量微调（dB）：频繁的命中/发射声更轻，大事件更响
const SFX_VOL := {"shoot_seed": -7.0, "shoot_ice": -6.0, "shoot_spore": -7.0, "shoot_needle": -7.0, "shoot_bubble": -6.0, "shoot_spine": -7.0, "lob": -5.0, "lash": -4.0, "zap": -4.0, "bees": -6.0, "chili_fuse": -5.0, "boom": 0.0, "boom_small": -2.0, "berry_arm": -5.0, "stomp": -2.0, "heal": -5.0, "mint": -8.0, "dew_make": -6.0, "collect": -3.0, "plant": -2.0, "shovel": -3.0, "mower": -1.0, "wilt": -5.0, "hit_thorn": -9.0, "hit_ice": -8.0, "hit_fire": -7.0, "hit_elec": -8.0, "hit_water": -8.0, "hit_blunt": -6.0, "hit_whip": -7.0, "hit_sting": -9.0, "hit_soft": -9.0, "hit_pierce": -8.0, "chomp": -9.0, "die": -5.0, "die_big": -3.0, "split": -5.0, "clink": -6.0, "shield_break": -3.0, "umbrella": -5.0, "web_spit": -5.0, "web_land": -5.0, "trap": -4.0, "bubble_pop": -6.0, "pill_roll": -5.0, "pill_bump": -5.0, "hop": -6.0, "flutter": -8.0, "dragonfly": -8.0, "medic": -6.0, "steal": -4.0, "burrow": -5.0, "emerge": -4.0, "boss_stomp": 0.0, "boss_summon": -2.0, "click": -6.0, "pop": -5.0, "card": -6.0, "alarm": -2.0, "win": -1.0, "lose": -2.0, "unlock": -3.0, "shoot_water": -7.0, "shoot_ember": -7.0, "honey": -5.0, "moss": -7.0, "crystal": -1.0, "fan_gust": -2.0, "pome_burst": -4.0, "prism_beam": -5.0, "acorn_thunk": -7.0, "puff_cloud": -7.0, "caltrop": -3.0, "net_shoot": -6.0, "marigold": -7.0, "pear_thorn": -10.0, "armor_on": -3.0, "burrking": -7.0, "nettle": -11.0, "lantern": -5.0, "snare": -4.0, "corona_charge": -6.0, "corona_blast": -1.0, "plant_water": -2.0, "deny": -6.0, "frost_wave": -2.0, "strider": -9.0, "diver": -6.0, "cutworm": -7.0, "hornet": -8.0, "eggfly": -6.0, "maggot": -8.0, "clicker": -7.0, "tortoise": -7.0, "slug": -6.0, "cricket": -7.0, "shepherd": -5.0, "tiger": -5.0, "rhino": -3.0, "cicada": -5.0, "termite": -9.0, "stick": -7.0, "dung": -4.0, "mantis": -5.0, "snowmoth": -6.0, "balloon_pop": -5.0, "stag": -8.0, "longhorn": -1.0, "longhorn_bomb": -4.0, "queen": -1.0, "queen_eggs": -5.0, "boss_phase": 0.0, "banner_big": -3.0}
const SFX_MAX_VOICES := 3
var sfx_on := true
var volume := 0.8
var seen_plants: Array = []
var base_time_scale := 1.0
# v1.2.1 战斗倍速
const GAME_SPEEDS := [1.0, 1.5, 2.0, 3.0]
var game_speed := 1.0
var battle_speed_on := false   # 战斗中且不在教学时为 true
var reward_screen_open := false
var end_panel_open := false    # GB-56：战后结算面板打开时，成就提示挪到右下角，不再盖住结算内容
var _hs_until := 0.0
var _hs_last := -10.0
var _last_play := {}
var _dew_combo := 0
var _dew_combo_t := -10.0
var dev := false             # 调试版才接受命令行测试参数
# 设置
var music_vol := 0.5
var fullscreen := false
var vsync := true
var shake_on := true
var haptic_on := true
var drag_plant := false   # 操作方式：false 点击（默认） / true 拖拽
var dmg_nums := true
var auto_dew := false   # 自动收集露珠
var tips_on := true
var win_size := 0
var quality := 2          # v2.2 0低 1中 2高 3原画
var fps_cap := 60         # v2.2 目标帧率
var show_fps := false     # v2.2 显示帧率
var intro_enabled := true # v2.5.6 开场动画开关（v2.5.7 起控制主界面原生「晨光推镜」开场动效）
var title_intro_played := false # v2.5.7 本次启动是否已播过主界面开场动效（返回主界面不重播）
# 教学 / 长期内容
var tut_done := false
var intro_seen: Array = []   # 已经弹过介绍的植物/害虫
var ach: Dictionary = {}     # 成就 id -> 达成日期
var ach_claimed: Dictionary = {}  # v2.4 已领取奖励的成就 id -> true
var stats: Dictionary = {}   # 累计统计
var seeds := 0               # 花种：升级植物用
var upg: Dictionary = {}     # 植物 -> 等级 0-3
var endless_scores: Array = []  # [{"wave": n, "date": "..."}]
var daily_best: Dictionary = {} # 日期 -> 星数
# v1.2
var difficulty := 1             # 0 简单 / 1 普通 / 2 困难
var weekly_best: Dictionary = {} # "2026-W51" -> 星数
var fun_best: Dictionary = {} # v2.1 趣味模式最佳星数 / 分数
var level_fails: Dictionary = {}  # v2.2 每关失败次数
var garden: Dictionary = {}       # v2.2 花园养成 {plots:[], last_claim:""}
var season_scores: Array = []     # v2.2 无尽赛季排行
var season_week: String = ""

var skins_owned: Dictionary = {} # 植物 -> [皮肤 id]
var skin_sel: Dictionary = {}    # 植物 -> 当前皮肤 id
var custom_level: Dictionary = {} # 编辑器正在试玩的关卡
var editor_state: Dictionary = {} # 从试玩回到编辑器时恢复
const CUSTOM_PATH := "user://custom_levels.cfg"
const CUSTOM_SLOTS := 8
var music: AudioStreamPlayer
var music_name := ""
var toast_layer: CanvasLayer
var _toasts: Array = []

# ---------------- 3D 渲染素材 ----------------
const ART = preload("res://scripts/art_meta.gd")
const SPR_SCALE := 0.45   # 精灵按 2 倍分辨率渲染，绘制时缩一半
var spr := {}
var bg_tex: Array = []
var title_tex: Texture2D
const FX_SHEETS := {"boom": 12, "berry": 12, "stomp": 10, "zap": 6}
var fx_tex := {}

func _load_art() -> void:
	for k in ART.SPRITES:
		var m: Dictionary = ART.SPRITES[k]
		var texs: Array = []
		for f in m["frames"]:
			texs.append(load("res://art/sprites/" + str(f)))
		var atk: Array = []
		for f in m["atk"]:
			atk.append(load("res://art/sprites/" + str(f)))
		spr[k] = {"tex": texs, "atk": atk, "anchor": m["anchor"], "size": m["size"], "body_w": float(m["body_w"]), "bbox": m["bbox"], "pts": m.get("pts", {})}
	for n in ART.BGS:
		bg_tex.append(load("res://art/bg/%s.png" % n))
	title_tex = load("res://art/title.png")
	# v1.2：Blender 渲染的逐帧特效
	for k in FX_SHEETS:
		var arr: Array = []
		for i in int(FX_SHEETS[k]):
			var pth := "res://art/fx/%s_%d.png" % [k, i]
			if ResourceLoader.exists(pth):
				arr.append(load(pth))
		fx_tex[k] = arr

func spr_frames(key: String) -> int:
	if not spr.has(key):
		return 1
	return (spr[key]["tex"] as Array).size()

func spr_width(key: String) -> float:
	if not spr.has(key):
		return 60.0
	return float(spr[key]["body_w"]) * SPR_SCALE

# 角色动画：固定帧率逐帧播放；攻击动画 8 帧（0-2 蓄力，3 发射，4-7 后坐回正）
const ANIM_FPS := 12.0
const FIRE_FRAME := 3

func spr_atk_frames(key: String) -> int:
	if not spr.has(key):
		return 0
	return (spr[key]["atk"] as Array).size()

# 角色挂点（由 3D 模型逐帧投影得到：发射口 muzzle、身体中心 body、搬运点 carry……）
# 返回相对“脚下接地点”的偏移（已乘精灵缩放）；atk >= 0 时取攻击帧；没有数据时返回 fallback
func spr_pt(key: String, pname: String, frame: int = 0, atk: int = -1, fallback: Vector2 = Vector2.INF) -> Vector2:
	if not spr.has(key):
		return fallback
	var pts: Dictionary = spr[key]["pts"]
	var arr: Array = []
	if atk >= 0 and pts.has(pname + "_atk"):
		arr = pts[pname + "_atk"]
		frame = atk
	elif pts.has(pname):
		arr = pts[pname]
	if arr.is_empty():
		return fallback
	var p: Vector2 = arr[posmod(frame, arr.size())]
	return (p - (spr[key]["anchor"] as Vector2)) * SPR_SCALE

# 把角色精灵画在 feet（脚下接地点）位置；atk >= 0 时画攻击帧
func draw_spr(ci: CanvasItem, key: String, frame: int, feet: Vector2, s: float = 1.0, mod: Color = Color.WHITE, atk: int = -1) -> void:
	if not spr.has(key):
		return
	var m: Dictionary = spr[key]
	var texs: Array = m["tex"]
	if atk >= 0 and not (m["atk"] as Array).is_empty():
		texs = m["atk"]
		frame = mini(atk, texs.size() - 1)
	var tex: Texture2D = texs[posmod(frame, texs.size())]
	if tex == null:
		return
	var k := SPR_SCALE * s
	var anchor: Vector2 = m["anchor"]
	var size: Vector2 = m["size"]
	ci.draw_texture_rect(tex, Rect2(feet - anchor * k, size * k), false, mod)

func spr_tex(key: String, frame: int, atk: int = -1) -> Texture2D:
	var m: Dictionary = spr[key]
	var texs: Array = m["tex"]
	if atk >= 0 and not (m["atk"] as Array).is_empty():
		texs = m["atk"]
		frame = mini(atk, texs.size() - 1)
	return texs[posmod(frame, texs.size())]

# 把角色精灵缩放后居中放进 rect（图鉴/卡片用）。phase 为动画相位（小数部分做交叉淡入）。返回可见部分的屏幕范围
func draw_spr_fit(ci: CanvasItem, key: String, rect: Rect2, phase: float = 0.0, mod: Color = Color.WHITE, atk: int = -1, extra: float = 1.0) -> Rect2:
	if not spr.has(key):
		return Rect2()
	var m: Dictionary = spr[key]
	var bb: Rect2 = m["bbox"]
	var s := minf(rect.size.x / bb.size.x, rect.size.y / bb.size.y) * extra
	var origin := rect.get_center() - (bb.position + bb.size * 0.5) * s
	var size: Vector2 = m["size"]
	ci.draw_texture_rect(spr_tex(key, int(floor(phase)), atk), Rect2(origin, size * s), false, mod)
	return Rect2(origin + bb.position * s, bb.size * s)

# 循环动画：phase 为帧号（时间 × 帧率），逐帧切换
func draw_spr_loop(ci: CanvasItem, key: String, phase: float, feet: Vector2, s: float = 1.0, mod: Color = Color.WHITE) -> void:
	var n := spr_frames(key)
	if n <= 1:
		draw_spr(ci, key, 0, feet, s, mod)
		return
	# v1.1：逐帧切换，不再把相邻两帧半透明叠在一起（那样会出现重影）
	draw_spr(ci, key, int(floor(phase)), feet, s, mod)

# 柔和的接地阴影（径向渐变贴图）
var _shadow_tex: Texture2D
func draw_shadow(ci: CanvasItem, c: Vector2, rx: float, ry: float, alpha: float = 0.32) -> void:
	if _shadow_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 1))
		g.set_color(1, Color(0, 0, 0, 0))
		g.add_point(0.45, Color(0, 0, 0, 0.75))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		gt.width = 64
		gt.height = 64
		_shadow_tex = gt
	ci.draw_texture_rect(_shadow_tex, Rect2(c - Vector2(rx, ry), Vector2(rx, ry) * 2.0), false, Color(1, 1, 1, alpha))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://fonts/NotoSansCJKsc-Regular.otf")
	font_bold = load("res://fonts/NotoSansCJKsc-Bold.otf")
	dev = OS.is_debug_build()
	if dev:
		for a in OS.get_cmdline_args():
			args.append(a)
		for a in OS.get_cmdline_user_args():
			args.append(a)
	else:
		# 发布版只认自动化测试参数（--uitest 时才生效），普通玩家不受影响
		var ua := Array(OS.get_cmdline_user_args())
		for a in OS.get_cmdline_args():
			ua.append(str(a))
		if OS.has_feature("web"):
			var q = JavaScriptBridge.eval("window.location.search", true)
			if q is String and str(q).contains("uitest"):
				ua.append("--uitest")
				for kv in str(q).trim_prefix("?").split("&"):
					if kv.begins_with("uitest-"):
						ua.append("--" + kv.uri_decode())
		if ua.has("--uitest"):
			for a in ua:
				if str(a).begins_with("--uitest") or a in ["--touch", "--no-save", "--force-unlock"]:
					args.append(a)
	_setup_buses()
	load_save()
	if has_arg("--print-progress"):
		print("PROGRESS unlocked=", unlocked, " cleared=", cleared.size(), " stars=", total_stars(), " owned=", owned, " slots=", slots, " dew_bonus=", dew_bonus, " endless=", endless_open, " next=", next_level(), " seeds=", seeds, " ach=", ach.keys(), " tut_done=", tut_done)
		get_tree().quit()
	_load_art()
	_build_sounds()
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		p.bus = "SFX"
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)
	apply_volume()
	toast_layer = CanvasLayer.new()
	toast_layer.layer = 120
	add_child(toast_layer)
	if _migrate_ach:
		_backfill_ach.call_deferred()
	apply_display()
	get_tree().root.size_changed.connect(_on_resize)
	var shots_at := arg_value("--shots-at", "")
	if shots_at != "":
		_do_shots(arg_value("--shots-dir", "user://"), shots_at.split(","), has_arg("--shot-quit"))
	var shot := arg_value("--shot", "")
	if shot != "":
		_do_shot(shot, float(arg_value("--shot-delay", "3")), has_arg("--shot-quit"))

func has_arg(a: String) -> bool:
	return args.has(a)

func arg_value(key: String, def: String) -> String:
	for a in args:
		if a.begins_with(key + "="):
			return a.substr(key.length() + 1)
	return def

func _do_shot(path: String, delay: float, quit: bool) -> void:
	await get_tree().create_timer(delay, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("截图已保存: ", path)
	if quit:
		get_tree().quit()

func _do_shots(dir: String, times: PackedStringArray, quit: bool) -> void:
	var start := Time.get_ticks_msec() / 1000.0
	for i in times.size():
		var target := float(times[i])
		while Time.get_ticks_msec() / 1000.0 - start < target:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/shot_%02d_%s.png" % [dir, i, times[i]])
		print("shot ", times[i], " fps=", Engine.get_frames_per_second(), " nodes=", get_tree().get_node_count())
	print("连拍完成: ", times.size())
	if quit:
		get_tree().quit()

# ---------------- 存档 ----------------
func _reset_progress() -> void:
	unlocked = 1
	cleared = {}
	stars = {}
	owned = D.START_PLANTS.duplicate()
	slots = D.BASE_SLOTS
	dew_bonus = 0
	seen_pests = []
	endless_best = 0
	endless_open = false
	loadout = []

func load_save() -> void:
	_reset_progress()
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	sfx_on = bool(cf.get_value("settings", "sfx", true))
	volume = clampf(float(cf.get_value("settings", "volume", 0.8)), 0.0, 1.0)
	music_vol = clampf(float(cf.get_value("settings", "music", 0.5)), 0.0, 1.0)
	fullscreen = bool(cf.get_value("settings", "fullscreen", false))
	vsync = bool(cf.get_value("settings", "vsync", true))
	shake_on = bool(cf.get_value("settings", "shake", true))
	haptic_on = bool(cf.get_value("settings", "haptic_on", true))
	drag_plant = bool(cf.get_value("settings", "drag_plant", false))
	dmg_nums = bool(cf.get_value("settings", "dmg_nums", true))
	auto_dew = bool(cf.get_value("settings", "auto_dew", false))
	tips_on = bool(cf.get_value("settings", "tips", true))
	win_size = int(cf.get_value("settings", "win_size", 0))
	var qdef := 2 if not OS.has_feature("mobile") else 1
	quality = clampi(int(cf.get_value("settings", "quality", qdef)), 0, 3)
	fps_cap = int(cf.get_value("settings", "fps_cap", 60))
	if not FPS_OPTIONS.has(fps_cap):
		fps_cap = 60
	show_fps = bool(cf.get_value("settings", "show_fps", false))
	intro_enabled = bool(cf.get_value("settings", "intro_enabled", true))
	tut_done = bool(cf.get_value("extra", "tut_done", false))
	intro_seen = Array(cf.get_value("extra", "intro_seen", []))
	var a0 = cf.get_value("extra", "ach", {})
	ach = a0 if a0 is Dictionary else {}
	var ac0 = cf.get_value("extra", "ach_claimed", {})
	ach_claimed = ac0 if ac0 is Dictionary else {}
	var s0 = cf.get_value("extra", "stats", {})
	stats = s0 if s0 is Dictionary else {}
	seeds = int(cf.get_value("extra", "seeds", 0))
	var u0 = cf.get_value("extra", "upg", {})
	upg = u0 if u0 is Dictionary else {}
	var e0 = cf.get_value("extra", "endless_scores", [])
	endless_scores = e0 if e0 is Array else []
	var dp0 = cf.get_value("extra", "deck_presets", [[], [], []])
	if dp0 is Array and dp0.size() == 3:
		deck_presets = dp0
	var d0 = cf.get_value("extra", "daily_best", {})
	daily_best = d0 if d0 is Dictionary else {}
	# v1.2 新字段：旧存档没有这些键，读到默认值就行（自然迁移）
	difficulty = clampi(int(cf.get_value("settings", "difficulty", 1)), 0, 2)
	game_speed = _norm_speed(float(cf.get_value("settings", "game_speed", 1.0)))
	var w0 = cf.get_value("extra", "weekly_best", {})
	weekly_best = w0 if w0 is Dictionary else {}
	var fb0 = cf.get_value("extra", "fun_best", {})
	fun_best = fb0 if fb0 is Dictionary else {}
	var lf0 = cf.get_value("extra", "level_fails", {})
	level_fails = lf0 if lf0 is Dictionary else {}
	var gd0 = cf.get_value("extra", "garden", {})
	garden = gd0 if gd0 is Dictionary else {}
	var ss0 = cf.get_value("extra", "season_scores", [])
	season_scores = ss0 if ss0 is Array else []
	season_week = str(cf.get_value("extra", "season_week", ""))

	var so = cf.get_value("extra", "skins_owned", {})
	skins_owned = so if so is Dictionary else {}
	var ss = cf.get_value("extra", "skin_sel", {})
	skin_sel = ss if ss is Dictionary else {}
	seen_plants = Array(cf.get_value("progress", "seen_plants", []))
	var ver := int(cf.get_value("meta", "version", 1))
	if ver < 2:
		_migrate_v1(cf)
		seeds = total_stars()
		return
	unlocked = clampi(int(cf.get_value("progress2", "unlocked", 1)), 1, D.LEVELS.size())
	var st = cf.get_value("progress2", "stars", {})
	if st is Dictionary:
		for k in st:
			var idx := int(k)
			if idx >= 0 and idx < D.LEVELS.size():
				stars[idx] = clampi(int(st[k]), 1, 3)
				cleared[idx] = true
	var ow = cf.get_value("progress2", "owned", [])
	if ow is Array:
		for pid in ow:
			if D.PLANTS.has(str(pid)) and not owned.has(str(pid)):
				owned.append(str(pid))
	slots = clampi(int(cf.get_value("progress2", "slots", D.BASE_SLOTS)), D.BASE_SLOTS, D.MAX_SLOTS)
	dew_bonus = clampi(int(cf.get_value("progress2", "dew_bonus", 0)), 0, 200)
	seen_pests = Array(cf.get_value("progress2", "seen_pests", []))
	endless_best = int(cf.get_value("progress2", "endless_best", 0))
	endless_open = bool(cf.get_value("progress2", "endless_open", false))
	loadout = Array(cf.get_value("progress2", "loadout", []))
	_sync_rewards()
	if ver < 3:
		# v6 存档：按已有星星补发花种；老玩家不用再看新手教学，已有进度补发成就
		seeds = maxi(seeds, total_stars())
		if not cleared.is_empty():
			tut_done = true
			_migrate_ach = true

# 旧版存档（5 关）：第 N 关开放 -> 新版第 N 章开头开放，前面的关卡记为已通过（1 星）并发放奖励
func _migrate_v1(cf: ConfigFile) -> void:
	var old_unlocked := clampi(int(cf.get_value("progress", "unlocked", 1)), 1, 5)
	var target := 0
	for i in D.LEVELS.size():
		if int(D.LEVELS[i]["ch"]) == old_unlocked - 1:
			target = i
			break
	for i in target:
		cleared[i] = true
		stars[i] = 1
	unlocked = target + 1
	var old_cleared = cf.get_value("progress", "cleared", {})
	if old_cleared is Dictionary and old_cleared.has(4):
		# 旧版打通过最终关：整张地图开放
		for i in D.LEVELS.size():
			cleared[i] = true
			stars[i] = maxi(int(stars.get(i, 0)), 1)
		unlocked = D.LEVELS.size()
	_sync_rewards()
	print("旧存档已迁移：开放到第 ", unlocked, " 关")

# 根据已通关的关卡补齐奖励（迁移和防止存档不一致）
func _sync_rewards() -> void:
	var s := D.BASE_SLOTS
	var bonus := 0
	for i in D.LEVELS.size():
		if not cleared.has(i):
			continue
		var rw: Dictionary = D.LEVELS[i]["reward"]
		if rw.has("plant") and not owned.has(rw["plant"]):
			owned.append(rw["plant"])
		if rw.has("slot"):
			s += int(rw["slot"])
		if rw.has("dew"):
			bonus += int(rw["dew"])
		if rw.has("endless"):
			endless_open = true
		if rw.has("skin"):
			_own_free_skin(str(rw["skin"]))
		if D.LEVELS[i].has("grant") and not owned.has(D.LEVELS[i]["grant"]):
			owned.append(D.LEVELS[i]["grant"])
		var bk := D.boss_key(D.LEVELS[i])
		if bk != "" and not seen_pests.has(bk):
			seen_pests.append(bk)
		# 打过的关卡里的害虫都算见过（图鉴）
		for pe in D.LEVELS[i]["pool"]:
			if not seen_pests.has(pe[0]):
				seen_pests.append(pe[0])
		if D.LEVELS[i].get("boss", false) and not seen_pests.has("king"):
			seen_pests.append("king")
	slots = clampi(maxi(slots, s), D.BASE_SLOTS, D.MAX_SLOTS)
	dew_bonus = maxi(dew_bonus, bonus)
	for i in cleared:
		unlocked = maxi(unlocked, mini(int(i) + 2, D.LEVELS.size()))
	# 按图鉴顺序排列
	var sorted := []
	for pid in D.PLANT_ORDER:
		if owned.has(pid):
			sorted.append(pid)
	owned = sorted

func save_game() -> void:
	var cf := ConfigFile.new()
	cf.load(SAVE_PATH)   # 保留旧字段
	cf.set_value("meta", "version", SAVE_VERSION)
	# 旧版字段：按章节写回，旧版程序也能读
	var ch := 0
	for i in D.LEVELS.size():
		if i < unlocked:
			ch = int(D.LEVELS[i]["ch"])
	cf.set_value("progress", "unlocked", ch + 1)
	cf.set_value("progress", "seen_plants", seen_plants)
	cf.set_value("progress2", "unlocked", unlocked)
	cf.set_value("progress2", "stars", stars)
	cf.set_value("progress2", "owned", owned)
	cf.set_value("progress2", "slots", slots)
	cf.set_value("progress2", "dew_bonus", dew_bonus)
	cf.set_value("progress2", "seen_pests", seen_pests)
	cf.set_value("progress2", "endless_best", endless_best)
	cf.set_value("progress2", "endless_open", endless_open)
	cf.set_value("progress2", "loadout", loadout)
	cf.set_value("settings", "sfx", sfx_on)
	cf.set_value("settings", "volume", volume)
	cf.set_value("settings", "music", music_vol)
	cf.set_value("settings", "fullscreen", fullscreen)
	cf.set_value("settings", "vsync", vsync)
	cf.set_value("settings", "shake", shake_on)
	cf.set_value("settings", "haptic_on", haptic_on)
	cf.set_value("settings", "drag_plant", drag_plant)
	cf.set_value("settings", "dmg_nums", dmg_nums)
	cf.set_value("settings", "auto_dew", auto_dew)
	cf.set_value("settings", "tips", tips_on)
	cf.set_value("settings", "win_size", win_size)
	cf.set_value("settings", "quality", quality)
	cf.set_value("settings", "fps_cap", fps_cap)
	cf.set_value("settings", "show_fps", show_fps)
	cf.set_value("settings", "intro_enabled", intro_enabled)
	cf.set_value("extra", "tut_done", tut_done)
	cf.set_value("extra", "intro_seen", intro_seen)
	cf.set_value("extra", "ach", ach)
	cf.set_value("extra", "ach_claimed", ach_claimed)
	cf.set_value("extra", "stats", stats)
	cf.set_value("extra", "seeds", seeds)
	cf.set_value("extra", "upg", upg)
	cf.set_value("extra", "endless_scores", endless_scores)
	cf.set_value("extra", "deck_presets", deck_presets)
	cf.set_value("extra", "daily_best", daily_best)
	cf.set_value("settings", "difficulty", difficulty)
	cf.set_value("settings", "game_speed", game_speed)
	cf.set_value("extra", "weekly_best", weekly_best)
	cf.set_value("extra", "fun_best", fun_best)
	cf.set_value("extra", "level_fails", level_fails)
	cf.set_value("extra", "garden", garden)
	cf.set_value("extra", "season_scores", season_scores)
	cf.set_value("extra", "season_week", season_week)

	cf.set_value("extra", "skins_owned", skins_owned)
	cf.set_value("extra", "skin_sel", skin_sel)
	if has_arg("--no-save"):
		return
	cf.save(SAVE_PATH)

func total_stars() -> int:
	var n := 0
	for k in stars:
		n += int(stars[k])
	return n

# 通关：记录星数，第一次通关时发放奖励。返回新获得的奖励（没有则为空）
func level_won(idx: int, got_stars: int) -> Dictionary:
	if idx >= D.LEVELS.size():
		return {}
	var first := not cleared.has(idx)
	cleared[idx] = true
	var old_st := int(stars.get(idx, 0))
	stars[idx] = maxi(old_st, clampi(got_stars, 1, 3))
	last_seeds = maxi(0, int(stars[idx]) - old_st)
	seeds += last_seeds
	_check_progress_ach(idx, got_stars)
	if idx + 2 > unlocked:
		unlocked = mini(idx + 2, D.LEVELS.size())
	var rw: Dictionary = {}
	if first:
		rw = D.LEVELS[idx]["reward"]
		if rw.has("plant") and not owned.has(rw["plant"]):
			owned.append(rw["plant"])
		elif rw.has("plant"):
			rw = {}
		if rw.has("slot"):
			slots = mini(slots + int(rw["slot"]), D.MAX_SLOTS)
		if rw.has("dew"):
			dew_bonus += int(rw["dew"])
		if rw.has("endless"):
			endless_open = true
		if rw.has("seeds"):
			seeds += int(rw["seeds"])
		if rw.has("skin"):
			_own_free_skin(str(rw["skin"]))
		_sync_rewards()
	save_game()
	return rw

var last_seeds := 0

var _migrate_ach := false
var _quiet_ach := 0
func _backfill_ach() -> void:
	_quiet_ach = 1
	for i in D.LEVELS.size():
		if cleared.has(i):
			_check_progress_ach(i, int(stars.get(i, 1)))
	var n := _quiet_ach - 1
	_quiet_ach = 0
	if n > 0:
		_show_toast({"title": "欢迎回来！补发 %d 个成就" % n, "desc": "根据你以前的进度补发", "seeds": n * ACH.SEEDS})
		play("unlock", 0.0)

func _check_progress_ach(idx: int, got_stars: int) -> void:
	unlock_ach("first_win")
	if got_stars >= 3:
		unlock_ach("perfect")
	var lv: Dictionary = D.LEVELS[idx]
	if lv.get("finale", false):
		unlock_ach("ch%d" % (int(lv["ch"]) + 1))
	if owned.size() + (1 if Dictionary(lv["reward"]).has("plant") and not owned.has(lv["reward"].get("plant", "")) else 0) >= D.PLANT_ORDER.size():
		unlock_ach("all_plants")
	var ts := total_stars()
	if ts >= 30:
		unlock_ach("stars_30")
	if ts >= D.LEVELS.size() * 3:
		unlock_ach("stars_all")

func see_pest(kind: String) -> void:
	if kind == "caterpillar_small":
		kind = "caterpillar"
	if not seen_pests.has(kind):
		seen_pests.append(kind)
		save_game()

# v2.0：关卡开局赠送的植物（水葫芦、萤光苔、炭火菊），打开这一关就拥有
func grant_plant(id: String) -> void:
	if owned.has(id):
		return
	owned.append(id)
	_sync_rewards()
	save_game()

# v2.0：关卡奖励的皮肤，所有植物都能用
func _own_free_skin(sid: String) -> void:
	var arr: Array = (skins_owned.get("*", []) as Array).duplicate()
	if not arr.has(sid):
		arr.append(sid)
		skins_owned["*"] = arr

func has_plant(id: String) -> bool:
	return owned.has(id) or has_arg("--force-unlock")

func owned_plants() -> Array:
	if has_arg("--force-unlock"):
		return D.PLANT_ORDER.duplicate()
	return owned.duplicate()

# 「开始游戏」：第一个还没通关的已开放关卡
func next_level() -> int:
	for i in mini(unlocked, D.LEVELS.size()):
		if not cleared.has(i):
			return i
	return mini(unlocked, D.LEVELS.size()) - 1

func level_open(idx: int) -> bool:
	if has_arg("--force-unlock"):
		return true
	if idx >= D.LEVELS.size():
		return endless_open
	return idx < unlocked

# ---------------- 音效（代码生成的原创音效） ----------------
const RATE := 22050

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w

func _tone(f0: float, f1: float, dur: float, vol: float, noise: float = 0.0, square: bool = false) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in n:
		var k := float(i) / float(n)
		var fr := lerpf(f0, f1, k)
		ph += TAU * fr / RATE
		var s := sin(ph)
		if square:
			s = 1.0 if s > 0.0 else -1.0
			s *= 0.5
		s = s * (1.0 - noise) + randf_range(-1.0, 1.0) * noise
		var env := minf(1.0, k * 40.0) * pow(1.0 - k, 1.6)
		out[i] = s * env * vol
	return out

# v2.5.7 主界面开场动效：轻柔的晨风 + 上行暖和弦风铃（程序化合成，约 2.1 秒）
func _intro_chime() -> PackedFloat32Array:
	var dur := 2.1
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	# 晨风：滤波噪声，缓慢起伏
	var lp := 0.0
	for i in n:
		var tt := float(i) / RATE
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.06)
		var env := sin(PI * clampf(tt / 1.6, 0.0, 1.0)) if tt < 1.6 else 0.0
		out[i] = lp * env * 0.55
	# 风铃：F5 A5 C6 E6 G6 依次轻响，带泛音与长衰减
	var notes := [698.46, 880.0, 1046.5, 1318.5, 1568.0]
	for k in notes.size():
		var f: float = notes[k]
		var st := 0.12 + 0.15 * float(k)
		var i0 := int(st * RATE)
		for i in range(i0, n):
			var tt := float(i - i0) / RATE
			var env := minf(1.0, tt / 0.012) * exp(-tt * 2.6)
			var snd := sin(TAU * f * tt) + 0.28 * sin(TAU * f * 2.0 * tt) * exp(-tt * 3.0) + 0.08 * sin(TAU * f * 3.01 * tt) * exp(-tt * 6.0)
			out[i] += snd * env * 0.16
	# 底下铺一层柔和的 F 大调和弦垫底
	for f in [174.61, 261.63, 349.23, 440.0]:
		for i in n:
			var tt := float(i) / RATE
			var env := minf(1.0, tt / 0.35) * pow(clampf(1.0 - tt / dur, 0.0, 1.0), 1.4)
			out[i] += sin(TAU * float(f) * tt) * env * 0.045
	return out

func _concat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out

func _build_sounds() -> void:
	sounds["shoot"] = _wav(_tone(520, 300, 0.07, 0.35))
	sounds["hit"] = _wav(_tone(220, 120, 0.06, 0.35, 0.6))
	sounds["collect"] = _wav(_concat([_tone(880, 990, 0.06, 0.3), _tone(1320, 1480, 0.1, 0.3)]))
	sounds["plant"] = _wav(_tone(180, 90, 0.12, 0.5, 0.25))
	sounds["shovel"] = _wav(_tone(300, 140, 0.15, 0.4, 0.5))
	sounds["boom"] = _wav(_tone(120, 30, 0.6, 0.8, 0.75))
	sounds["chomp"] = _wav(_tone(160, 110, 0.08, 0.3, 0.4, true))
	sounds["ice"] = _wav(_tone(1500, 2200, 0.09, 0.2))
	sounds["mower"] = _wav(_tone(200, 600, 0.5, 0.4, 0.3, true))
	sounds["alarm"] = _wav(_concat([_tone(440, 440, 0.18, 0.35, 0.0, true), _tone(330, 330, 0.25, 0.35, 0.0, true)]))
	sounds["click"] = _wav(_tone(700, 600, 0.04, 0.3))
	sounds["win"] = _wav(_concat([_tone(523, 523, 0.14, 0.4), _tone(659, 659, 0.14, 0.4), _tone(784, 784, 0.14, 0.4), _tone(1046, 1046, 0.4, 0.4)]))
	sounds["lose"] = _wav(_concat([_tone(392, 380, 0.25, 0.4, 0.0, true), _tone(330, 320, 0.25, 0.4, 0.0, true), _tone(262, 200, 0.6, 0.4, 0.0, true)]))
	sounds["pop"] = _wav(_tone(400, 900, 0.08, 0.3))
	sounds["title_intro"] = _wav(_intro_chime())
	# tools/make_sfx2.py 生成的柔和音效（FluidR3_GM 乐器单音 + 原创拟音合成），覆盖同名简易音效
	for n in SFX_NAMES:
		var path := "res://sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			sounds[n] = load(path)
	for k in SFX_ALIAS:
		if sounds.has(SFX_ALIAS[k]):
			sounds[k] = sounds[SFX_ALIAS[k]]

func _setup_buses() -> void:
	for bn in ["SFX", "Music"]:
		if AudioServer.get_bus_index(bn) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bn)
			AudioServer.set_bus_send(i, "Master")

func apply_volume() -> void:
	var si := AudioServer.get_bus_index("SFX")
	var mi := AudioServer.get_bus_index("Music")
	AudioServer.set_bus_volume_db(si, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(si, not sfx_on or volume <= 0.001)
	AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(music_vol, 0.0001)) - 4.0)
	AudioServer.set_bus_mute(mi, music_vol <= 0.001)

# 背景音乐：title / ch1-ch5 / boss / endless，带淡入淡出
func play_music(n: String) -> void:
	if n == music_name or music == null:
		return
	music_name = n
	var path := "res://music/%s.ogg" % n
	if not ResourceLoader.exists(path):
		return
	var st: AudioStreamOggVorbis = load(path)
	st.loop = true
	var tw := create_tween()
	if music.playing:
		tw.tween_property(music, "volume_db", -40.0, 0.5)
	tw.tween_callback(func():
		music.stream = st
		music.volume_db = -40.0
		music.play())
	tw.tween_property(music, "volume_db", 0.0, 0.8)

# ---------------- 画面 ----------------
func apply_display() -> void:
	var cw := arg_value("--win", "")
	if cw.contains("x"):
		var ps := cw.split("x")
		if ps.size() == 2:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_size(Vector2i(int(ps[0]), int(ps[1])))
			return
	apply_fps()
	apply_quality()
	if OS.has_feature("web") or OS.has_feature("mobile") or has_arg("--keep-res"):
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var sz: Vector2i = WIN_SIZES[clampi(win_size, 0, WIN_SIZES.size() - 1)]
		var scr := DisplayServer.screen_get_usable_rect()
		if scr.size.x > 0 and (sz.x > scr.size.x or sz.y > scr.size.y):
			sz = WIN_SIZES[0]
		if DisplayServer.window_get_size() != sz:
			DisplayServer.window_set_size(sz)
			if scr.size.x > 0:
				DisplayServer.window_set_position(scr.position + (scr.size - sz) / 2)

func apply_fps() -> void:
	var cap := fps_cap
	if not FPS_OPTIONS.has(cap):
		cap = 60
	# 垂直同步开启时仍设置 max_fps，作为上限；关闭同步时严格按选项
	Engine.max_fps = cap
	# 物理步与渲染解耦：固定 60Hz 逻辑，保证倍速与游戏时间不随帧率漂移
	Engine.physics_ticks_per_second = 60

func quality_ambient_mul() -> float:
	return [0.0, 0.45, 1.0, 1.35][clampi(quality, 0, 3)]

func quality_fx_mul() -> float:
	return [0.35, 0.7, 1.0, 1.25][clampi(quality, 0, 3)]

func quality_shadows() -> bool:
	return quality >= 2

func apply_quality() -> void:
	# 渲染缩放：低=0.75 中=0.9 高/原画=1.0（不压缩源素材，只改运行时分辨率）
	var scale: float = [0.75, 0.9, 1.0, 1.0][clampi(quality, 0, 3)]
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = scale
		# 2D：用 canvas item 默认；过滤
		match clampi(quality, 0, 3):
			0, 1:
				vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
			_:
				vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	# 低画质关掉震屏也可由调用方尊重 quality

# 宽屏手机：画面按 1280×720 居中，多出来的部分由各界面自己铺背景
func off() -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	return ((vs - BASE) * 0.5).floor().max(Vector2.ZERO)

func view_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func fit(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = off()
	c.size = BASE

# 画背景图：原生宽画幅背景（如 2592×1080 -> 逻辑 1728×720）居中无接缝绘制，中心 1280×720 与草坪格子精确对齐
func draw_mirror(ci: CanvasItem, tex: Texture2D, ex: float, shade: float = 0.25) -> void:
	var th := maxf(1.0, float(tex.get_height()))
	var tw := float(tex.get_width()) * (720.0 / th)
	if tw > 1284.0:
		var x0 := (1280.0 - tw) * 0.5
		ci.draw_texture_rect(tex, Rect2(x0, 0.0, tw, 720.0), false)
		var covered := (tw - 1280.0) * 0.5
		if ex > covered:
			var rem := minf(ex - covered + 4.0, 640.0)
			var sy := 720.0 / th
			var sx := tw / float(tex.get_width())
			ci.draw_set_transform(Vector2(x0 * 2.0, 0.0), 0.0, Vector2(-1, 1))
			ci.draw_texture_rect_region(tex, Rect2(x0, 0, rem, 720), Rect2(0, 0, rem / sx, 720 / sy))
			ci.draw_set_transform(Vector2((x0 + tw) * 2.0, 0.0), 0.0, Vector2(-1, 1))
			ci.draw_texture_rect_region(tex, Rect2(x0 + tw - rem, 0, rem, 720), Rect2((tw - rem) / sx, 0, rem / sx, 720 / sy))
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if shade > 0.0:
				ci.draw_rect(Rect2(x0 - rem, 0, rem, 720), Color(0, 0, 0, shade))
				ci.draw_rect(Rect2(x0 + tw, 0, rem, 720), Color(0, 0, 0, shade))
		return
	ci.draw_texture_rect(tex, Rect2(0, 0, 1280, 720), false)
	if ex <= 0.0:
		return
	ex = minf(ex + 4.0, 1280.0)
	var sy := 720.0 / th
	var sx := 1280.0 / float(tex.get_width())
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1, 1))
	ci.draw_texture_rect_region(tex, Rect2(0, 0, ex, 720), Rect2(0, 0, ex / sx, 720 / sy))
	ci.draw_set_transform(Vector2(2560, 0), 0.0, Vector2(-1, 1))
	ci.draw_texture_rect_region(tex, Rect2(1280.0 - ex, 0, ex, 720), Rect2((1280.0 - ex) / sx, 0, ex / sx, 720 / sy))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if shade > 0.0:
		ci.draw_rect(Rect2(-ex, 0, ex, 720), Color(0, 0, 0, shade))
		ci.draw_rect(Rect2(1280, 0, ex, 720), Color(0, 0, 0, shade))

signal resized
func _on_resize() -> void:
	resized.emit()

func is_touch() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or has_arg("--touch")

const FeedbackS = preload("res://scripts/feedback.gd")

# v2.5.7：反馈改为游戏内 QQ 联系弹窗（不再跳转 GitHub）
func open_feedback() -> void:
	var main := get_tree().root.get_node_or_null("Main")
	var host: Node = null
	if main != null:
		var cur = main.get("current")
		if cur != null and is_instance_valid(cur):
			var ui = cur.get("ui")
			host = ui if ui is Node and is_instance_valid(ui) else cur
	if host == null:
		host = get_tree().current_scene
	if host == null:
		return
	# 已打开则不重复弹出
	for ch in host.get_children():
		if ch.get_script() == FeedbackS and not ch.is_queued_for_deletion():
			return
	host.add_child(FeedbackS.new())

# ---------------- 成就 / 统计 ----------------
func stat_add(k: String, n: int = 1) -> void:
	stats[k] = int(stats.get(k, 0)) + n
	for a in ACH.LIST:
		if a.has("stat") and a["stat"] == k and int(stats[k]) >= int(a["need"]):
			unlock_ach(a["id"])

func pending_ach_count() -> int:
	var n := 0
	for a in ACH.LIST:
		var id := str(a["id"])
		if ach.has(id) and not ach_claimed.has(id):
			n += 1
	return n

func claim_all_ach() -> Dictionary:
	var cnt := 0
	var got_seeds := 0
	var bonuses: Array = []
	for a in ACH.LIST:
		var id := str(a["id"])
		if ach.has(id) and not ach_claimed.has(id):
			ach_claimed[id] = true
			cnt += 1
			got_seeds += ACH.reward_seeds(a)
			if a.has("bonus"):
				bonuses.append(str(a["bonus"]))
	if cnt > 0:
		seeds += got_seeds
		save_game()
		play("ach_claim")
	return {"count": cnt, "seeds": got_seeds, "bonuses": bonuses}

func unlock_ach(id: String) -> void:
	if ach.has(id) or not ACH.by_id(id).size():
		return
	ach[id] = Time.get_date_string_from_system()
	save_game()
	if _quiet_ach > 0:
		_quiet_ach += 1
		return
	_show_toast(ACH.by_id(id))
	play("unlock", 0.0)

# 奖励画面打开时，把已经弹出的成就提示挪到右下角
func set_end_panel_open(v: bool) -> void:
	end_panel_open = v
	if v:
		move_toasts_for_reward()

func move_toasts_for_reward() -> void:
	var vs := view_size()
	var i := 0
	for pc in _toasts:
		if is_instance_valid(pc):
			pc.position = Vector2(vs.x - pc.size.x - 16.0 - off().x, vs.y - pc.size.y - 16.0 - 80.0 * float(i))
			i += 1

func _reward_open() -> bool:
	if toast_layer == null:
		return false
	for n in get_tree().root.find_children("*", "", true, false):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and n.get_script() != null and str(n.get_script().resource_path).ends_with("reward.gd"):
			return true
	return false

func _show_toast(a: Dictionary) -> void:
	if toast_layer == null:
		return
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.16, 0.08, 0.92)
	sb.border_color = Color(1.0, 0.8, 0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 16
	sb.content_margin_right = 20
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pc.add_child(hb)
	var ic := Label.new()
	ic.text = "★"
	ic.add_theme_font_size_override("font_size", 38)
	ic.add_theme_color_override("font_color", Color(1, 0.82, 0.25))
	ic.add_theme_font_override("font", font_bold)
	hb.add_child(ic)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	hb.add_child(vb)
	var t1 := Label.new()
	t1.text = str(a["title"]) if a.has("title") else "成就达成：" + str(a["name"])
	t1.add_theme_font_override("font", font_bold)
	t1.add_theme_font_size_override("font_size", 22)
	t1.add_theme_color_override("font_color", Color(1, 0.92, 0.6))
	vb.add_child(t1)
	var t2 := Label.new()
	t2.text = str(a["desc"]) + "　花种 +%d" % int(a.get("seeds", ACH.SEEDS))
	t2.add_theme_font_override("font", font)
	t2.add_theme_font_size_override("font_size", 16)
	t2.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	vb.add_child(t2)
	toast_layer.add_child(pc)
	pc.reset_size()
	var x := off().x + (BASE.x - pc.size.x) * 0.5
	var y0 := -pc.size.y - 10.0
	var in_game := false
	if get_tree().root.has_node("Main"):
		var m = get_tree().root.get_node("Main")
		if m.get("current") != null and m.current.has_method("toggle_pause"):
			in_game = true
	var y1 := (136.0 if in_game else 14.0) + 74.0 * float(_toasts.size())
	if reward_screen_open or end_panel_open:
		# 奖励画面顶部是“获得新植物！”标题，成就提示改到右下角，不再挡住标题
		# 战后结算面板同理（成就提示会盖住星星 / 本局最佳植物卡片）
		y1 = view_size().y - pc.size.y - 16.0 - 80.0 * float(_toasts.size())
	pc.position = Vector2(x, y0)
	_toasts.append(pc)
	var tw := pc.create_tween()
	tw.tween_property(pc, "position:y", y1, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_property(pc, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		_toasts.erase(pc)
		pc.queue_free())

# ---------------- 升级 ----------------
func upg_tier(id: String) -> int:
	return int(upg.get(id, 0))

func upg_rate(id: String) -> float:
	return 1.0 + 0.12 * float(upg_tier(id))

func upg_hp(id: String) -> float:
	return 1.0 + 0.15 * float(upg_tier(id))

func upg_cost(id: String) -> int:
	var t := upg_tier(id)
	return UPG_COST[t] if t < UPG_MAX else -1

func try_upgrade(id: String) -> bool:
	var c := upg_cost(id)
	if c < 0 or seeds < c or not has_plant(id):
		return false
	seeds -= c
	upg[id] = upg_tier(id) + 1
	stat_add("upgrades")
	if upg_tier(id) >= UPG_MAX:
		unlock_ach("upgrade_max")
	save_game()
	return true

# ---------------- 每日挑战 / 排行榜 ----------------
func today() -> String:
	return Time.get_date_string_from_system()

func daily_level() -> Dictionary:
	return D.make_daily(today())

func daily_open() -> bool:
	return has_arg("--force-unlock") or cleared.has(4)

func daily_won(got_stars: int) -> int:
	var d := today()
	var first := not daily_best.has(d)
	daily_best[d] = maxi(int(daily_best.get(d, 0)), got_stars)
	var gain := 0
	if first:
		gain = 3
		seeds += gain
		stat_add("daily_wins")
	save_game()
	return gain

# ---------------- v1.2：难度 ----------------
func diff_idx() -> int:
	if has_arg("--difficulty"):
		return clampi(int(arg_value("--difficulty", "1")), 0, 2)
	return difficulty

func diff() -> Dictionary:
	return D.DIFFS[diff_idx()]

# ---------------- v1.2：每周特别关 ----------------
func week_key() -> String:
	return D.iso_week_key()

func weekly_open() -> bool:
	return has_arg("--force-unlock") or cleared.has(9)

# ---------------- v2.1：趣味模式 ----------------
func fun_stars(mode: String) -> int:
	return int(fun_best.get(mode, 0))

func fun_score(mode: String) -> int:
	return int(fun_best.get(mode + "_score", 0))

# 每多拿一颗新星奖励 2 颗花种（每个模式最多 6 颗）
func fun_won(mode: String, got_stars: int, score: int = 0) -> int:
	var old := fun_stars(mode)
	var gain := 0
	if got_stars > old:
		gain = (got_stars - old) * 2
		seeds += gain
		fun_best[mode] = got_stars
	if score > fun_score(mode):
		fun_best[mode + "_score"] = score
	if got_stars > 0:
		stat_add("fun_wins")
	var all3 := true
	for m in ["memory", "rhythm", "bee", "weather"]:
		if fun_stars(m) < 3:
			all3 = false
	if got_stars > 0:
		unlock_ach("fun_" + mode)
		if all3:
			unlock_ach("fun_all")
	save_game()
	return gain

var _wicons := {}
func weather_icon(k: String) -> Texture2D:
	if not _wicons.has(k):
		var path := "res://art/ui/weather_%s.png" % k
		_wicons[k] = load(path) if ResourceLoader.exists(path) else null
	return _wicons[k]

func weekly_won(got_stars: int) -> int:
	var k := week_key()
	var first := not weekly_best.has(k)
	weekly_best[k] = maxi(int(weekly_best.get(k, 0)), got_stars)
	var gain := 0
	if first:
		gain = 5
		seeds += gain
		stat_add("weekly_wins")
	save_game()
	return gain

# ---------------- v1.2：植物皮肤 ----------------
var _skin_shader: Shader = null
var _skin_mats := {}
func skin_of(pid: String) -> String:
	var s := str(skin_sel.get(pid, "base"))
	if arg_value("--skin", "") != "":
		s = arg_value("--skin", "base")
	return s

func owns_skin(pid: String, sid: String) -> bool:
	return sid == "base" or has_arg("--force-unlock") or (skins_owned.get(pid, []) as Array).has(sid) or (skins_owned.get("*", []) as Array).has(sid)

func buy_skin(pid: String, sid: String) -> bool:
	var d: Dictionary = D.skin_def(sid)
	if owns_skin(pid, sid) or seeds < int(d["cost"]):
		return false
	seeds -= int(d["cost"])
	var arr: Array = (skins_owned.get(pid, []) as Array).duplicate()
	arr.append(sid)
	skins_owned[pid] = arr
	skin_sel[pid] = sid
	stat_add("skins_bought")
	save_game()
	return true

func skin_mat(sid: String) -> Material:
	if sid == "base" or sid == "":
		return null
	if _skin_mats.has(sid):
		return _skin_mats[sid]
	if _skin_shader == null:
		_skin_shader = load("res://scripts/skin.gdshader")
	var d: Dictionary = D.skin_def(sid)
	var m := ShaderMaterial.new()
	m.shader = _skin_shader
	m.set_shader_parameter("mode", int(d.get("mode", 0)))
	m.set_shader_parameter("shift", float(d.get("shift", 0.0)))
	m.set_shader_parameter("set_hue", float(d.get("set_hue", -1.0)))
	m.set_shader_parameter("sat", float(d.get("sat", 1.0)))
	m.set_shader_parameter("val", float(d.get("val", 1.0)))
	var tn: Array = d.get("tint", [1.0, 1.0, 1.0])
	m.set_shader_parameter("tint", Vector3(tn[0], tn[1], tn[2]))
	_skin_mats[sid] = m
	return m

func plant_skin_mat(pid: String) -> Material:
	return skin_mat(skin_of(pid))

# ---------------- v1.2：自制关卡（本地保存） ----------------
func custom_load_all() -> Array:
	var cf := ConfigFile.new()
	var res := []
	var ok := cf.load(CUSTOM_PATH) == OK
	for i in CUSTOM_SLOTS:
		var v = cf.get_value("levels", "slot%d" % i, {}) if cf.has_section_key("levels", "slot%d" % i) else null if ok else null
		res.append(v if v is Dictionary else null)
	return res

func custom_delete(slot: int) -> void:
	var cf := ConfigFile.new()
	cf.load(CUSTOM_PATH)
	if cf.has_section_key("levels", "slot%d" % slot):
		cf.erase_section_key("levels", "slot%d" % slot)
	if not has_arg("--no-save"):
		cf.save(CUSTOM_PATH)

func custom_save(slot: int, data: Dictionary) -> void:
	var cf := ConfigFile.new()
	cf.load(CUSTOM_PATH)
	cf.set_value("levels", "slot%d" % slot, data)
	if has_arg("--no-save"):
		return
	cf.save(CUSTOM_PATH)

func add_endless_score(wave: int) -> int:
	endless_scores.append({"wave": wave, "date": today()})
	endless_scores.sort_custom(func(a, b): return int(a["wave"]) > int(b["wave"]))
	if endless_scores.size() > 10:
		endless_scores.resize(10)
	var rank := -1
	for i in endless_scores.size():
		if int(endless_scores[i]["wave"]) == wave:
			rank = i
			break
	if wave >= 10:
		unlock_ach("endless_10")
	if wave >= 30:
		unlock_ach("endless_30")
	save_game()
	return rank

func reset_progress() -> void:
	_reset_progress()
	tut_done = false
	intro_seen = []
	ach = {}
	stats = {}
	seeds = 0
	upg = {}
	endless_scores = []
	daily_best = {}
	fun_best = {}
	level_fails = {}
	garden = {}
	season_scores = []
	season_week = ""
	save_game()

# 打击停顿：重击时让时间短暂变慢
func hitstop(dur: float = 0.06) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _hs_until or now - _hs_last < 0.25 or get_tree().paused:
		return
	_hs_last = now
	_hs_until = now + dur
	Engine.time_scale = base_time_scale * 0.06
	await get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = base_time_scale

func set_base_time_scale(s: float) -> void:
	base_time_scale = s
	Engine.time_scale = s

# v1.2.1：战斗倍速。只接受 1 / 1.5 / 2 / 3，其他值归到最近的一档（旧存档没有这个键，默认 ×1）
func _norm_speed(v: float) -> float:
	var best := 1.0
	for s in GAME_SPEEDS:
		if absf(s - v) < absf(best - v):
			best = s
	return best

func speed_text(v: float = -1.0) -> String:
	if v < 0.0:
		v = game_speed
	return "×1.5" if is_equal_approx(v, 1.5) else "×%d" % int(round(v))

# 安卓 / 移动端微震动反馈（桌面与 Web 安全跳过不报错）
func haptic(ms: int = 18) -> void:
	if not haptic_on or ms <= 0:
		return
	if OS.has_feature("mobile") or OS.has_feature("android"):
		Input.vibrate_handheld(ms)

func cycle_game_speed() -> void:
	var i := GAME_SPEEDS.find(game_speed)
	game_speed = GAME_SPEEDS[(i + 1) % GAME_SPEEDS.size()]
	save_game()
	apply_game_speed()

# 战斗里按玩家选的倍速；教学期间固定 ×1
func apply_game_speed() -> void:
	if battle_speed_on:
		set_base_time_scale(game_speed)

func play_dew_collect() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _dew_combo_t <= 1.6:
		_dew_combo = mini(_dew_combo + 1, 9)
	else:
		_dew_combo = 0
	_dew_combo_t = now
	var pitch := 1.0 + float(_dew_combo) * 0.05
	play("collect", 0.05, pitch)

func play(snd: String, min_gap: float = 0.03, pitch: float = 1.0) -> void:
	if not sfx_on or not sounds.has(snd):
		return
	var key: String = SFX_ALIAS.get(snd, snd)
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(key, -10.0)) < min_gap:
		return
	# 同一个音效最多同时 3 个声部，避免大量命中叠成噪音
	var same := 0
	var free: AudioStreamPlayer = null
	for p in players:
		var pl: AudioStreamPlayer = p
		if pl.playing:
			if pl.get_meta("snd", "") == key:
				same += 1
		elif free == null:
			free = pl
	if same >= SFX_MAX_VOICES or free == null:
		return
	_last_play[key] = now
	free.stream = sounds[snd]
	free.set_meta("snd", key)
	var jitter := randf_range(0.96, 1.04) if key in ["click", "card", "plant", "shovel", "alarm", "banner_big", "collect"] else randf_range(0.95, 1.05)
	free.pitch_scale = clampf(pitch * jitter, 0.5, 2.0)
	free.volume_db = -6.0 + float(SFX_VOL.get(key, -4.0)) + randf_range(-1.0, 0.5)
	free.play()

# ---------------- v2.6：跨设备存档导出 / 导入（带版本号、校验和与桌面 JSON 备份） ----------------
const SAVE_CODE_PREFIX := "GG1:"
const BACKUP_JSON_PATH := "user://garden_guard_backup.json"

func _build_save_dict() -> Dictionary:
	return {
		"unlocked": unlocked,
		"stars": stars.duplicate(true),
		"owned": owned.duplicate(true),
		"slots": slots,
		"dew_bonus": dew_bonus,
		"seen_plants": seen_plants.duplicate(true),
		"seen_pests": seen_pests.duplicate(true),
		"endless_best": endless_best,
		"endless_open": endless_open,
		"loadout": loadout.duplicate(true),
		"sfx_on": sfx_on,
		"volume": volume,
		"music_vol": music_vol,
		"fullscreen": fullscreen,
		"vsync": vsync,
		"shake_on": shake_on,
		"haptic_on": haptic_on,
		"drag_plant": drag_plant,
		"dmg_nums": dmg_nums,
		"auto_dew": auto_dew,
		"tips_on": tips_on,
		"win_size": win_size,
		"quality": quality,
		"fps_cap": fps_cap,
		"show_fps": show_fps,
		"intro_enabled": intro_enabled,
		"difficulty": difficulty,
		"game_speed": game_speed,
		"tut_done": tut_done,
		"intro_seen": intro_seen.duplicate(true),
		"ach": ach.duplicate(true),
		"ach_claimed": ach_claimed.duplicate(true),
		"stats": stats.duplicate(true),
		"seeds": seeds,
		"upg": upg.duplicate(true),
		"endless_scores": endless_scores.duplicate(true),
		"deck_presets": deck_presets.duplicate(true),
		"daily_best": daily_best.duplicate(true),
		"weekly_best": weekly_best.duplicate(true),
		"fun_best": fun_best.duplicate(true),
		"level_fails": level_fails.duplicate(true),
		"garden": garden.duplicate(true),
		"season_scores": season_scores.duplicate(true),
		"season_week": season_week,
		"skins_owned": skins_owned.duplicate(true),
		"skin_sel": skin_sel.duplicate(true),
	}

func _save_checksum(payload_json: String) -> String:
	return (payload_json + "|GG_SAVE_V1").sha256_text().substr(0, 12)

func export_save_code(write_backup: bool = true) -> String:
	save_game()
	var data := _build_save_dict()
	var data_json := JSON.stringify(data, "", true)
	var canonical := JSON.stringify(JSON.parse_string(data_json), "", true)
	var envelope := {
		"format": "garden_guard_save",
		"version": SAVE_VERSION,
		"checksum": _save_checksum(canonical),
		"data": data,
	}
	var full_json := JSON.stringify(envelope, "", true)
	if write_backup and not OS.has_feature("web") and not OS.has_feature("mobile") and not has_arg("--no-save"):
		var bf := FileAccess.open(BACKUP_JSON_PATH, FileAccess.WRITE)
		if bf != null:
			bf.store_string(JSON.stringify(envelope, "  ", true))
			bf.close()
	return SAVE_CODE_PREFIX + Marshalls.raw_to_base64(full_json.to_utf8_buffer())

func _apply_save_dict(d: Dictionary) -> String:
	if d.is_empty():
		return "存档数据为空"
	if not d.has("unlocked") and not d.has("owned") and not d.has("seeds"):
		return "缺少核心进度字段，不是有效的花园守卫战存档"
	if d.has("owned") and not (d["owned"] is Array):
		return "植物列表格式异常，已取消导入"
	if d.has("stars") and not (d["stars"] is Dictionary):
		return "关卡星级格式异常，已取消导入"
	var new_unlocked := clampi(int(d.get("unlocked", unlocked)), 1, D.LEVELS.size())
	unlocked = new_unlocked
	if d.has("stars") and d["stars"] is Dictionary:
		stars = {}
		cleared = {}
		for k in (d["stars"] as Dictionary).keys():
			var idx := int(k)
			var st := clampi(int(d["stars"][k]), 1, 3)
			stars[idx] = st
			cleared[idx] = true
	if d.has("owned") and d["owned"] is Array:
		var ow: Array = []
		for pid in d["owned"]:
			var s := str(pid)
			if D.PLANTS.has(s) and not ow.has(s):
				ow.append(s)
		for sp in D.START_PLANTS:
			if not ow.has(sp):
				ow.append(sp)
		owned = ow
	slots = clampi(int(d.get("slots", slots)), D.BASE_SLOTS, D.MAX_SLOTS)
	dew_bonus = maxi(0, int(d.get("dew_bonus", dew_bonus)))
	if d.has("seen_plants") and d["seen_plants"] is Array:
		seen_plants = Array(d["seen_plants"]).duplicate()
	if d.has("seen_pests") and d["seen_pests"] is Array:
		seen_pests = Array(d["seen_pests"]).duplicate()
	endless_best = maxi(0, int(d.get("endless_best", endless_best)))
	endless_open = bool(d.get("endless_open", endless_open))
	if d.has("loadout") and d["loadout"] is Array:
		loadout = Array(d["loadout"]).duplicate()
	sfx_on = bool(d.get("sfx_on", sfx_on))
	volume = clampf(float(d.get("volume", volume)), 0.0, 1.0)
	music_vol = clampf(float(d.get("music_vol", music_vol)), 0.0, 1.0)
	fullscreen = bool(d.get("fullscreen", fullscreen))
	vsync = bool(d.get("vsync", vsync))
	shake_on = bool(d.get("shake_on", shake_on))
	haptic_on = bool(d.get("haptic_on", haptic_on))
	drag_plant = bool(d.get("drag_plant", drag_plant))
	dmg_nums = bool(d.get("dmg_nums", dmg_nums))
	auto_dew = bool(d.get("auto_dew", auto_dew))
	tips_on = bool(d.get("tips_on", tips_on))
	win_size = clampi(int(d.get("win_size", win_size)), 0, WIN_SIZES.size() - 1)
	quality = clampi(int(d.get("quality", quality)), 0, 3)
	fps_cap = int(d.get("fps_cap", fps_cap))
	show_fps = bool(d.get("show_fps", show_fps))
	intro_enabled = bool(d.get("intro_enabled", intro_enabled))
	difficulty = clampi(int(d.get("difficulty", difficulty)), 0, 2)
	game_speed = _norm_speed(float(d.get("game_speed", game_speed)))
	tut_done = bool(d.get("tut_done", tut_done))
	if d.has("intro_seen") and d["intro_seen"] is Array:
		intro_seen = Array(d["intro_seen"]).duplicate()
	if d.has("ach") and d["ach"] is Dictionary:
		ach = (d["ach"] as Dictionary).duplicate(true)
	if d.has("ach_claimed") and d["ach_claimed"] is Dictionary:
		ach_claimed = (d["ach_claimed"] as Dictionary).duplicate(true)
	if d.has("stats") and d["stats"] is Dictionary:
		stats = (d["stats"] as Dictionary).duplicate(true)
	seeds = maxi(0, int(d.get("seeds", seeds)))
	if d.has("upg") and d["upg"] is Dictionary:
		upg = (d["upg"] as Dictionary).duplicate(true)
	if d.has("endless_scores") and d["endless_scores"] is Array:
		endless_scores = (d["endless_scores"] as Array).duplicate(true)
	if d.has("deck_presets") and d["deck_presets"] is Array:
		var dp: Array = (d["deck_presets"] as Array).duplicate(true)
		while dp.size() < 3:
			dp.append([])
		deck_presets = dp.slice(0, 3)
	if d.has("daily_best") and d["daily_best"] is Dictionary:
		daily_best = (d["daily_best"] as Dictionary).duplicate(true)
	if d.has("weekly_best") and d["weekly_best"] is Dictionary:
		weekly_best = (d["weekly_best"] as Dictionary).duplicate(true)
	if d.has("fun_best") and d["fun_best"] is Dictionary:
		fun_best = (d["fun_best"] as Dictionary).duplicate(true)
	if d.has("level_fails") and d["level_fails"] is Dictionary:
		level_fails = (d["level_fails"] as Dictionary).duplicate(true)
	if d.has("garden") and d["garden"] is Dictionary:
		garden = (d["garden"] as Dictionary).duplicate(true)
		garden_ensure_v23()
	if d.has("season_scores") and d["season_scores"] is Array:
		season_scores = (d["season_scores"] as Array).duplicate(true)
	season_week = str(d.get("season_week", season_week))
	if d.has("skins_owned") and d["skins_owned"] is Dictionary:
		skins_owned = (d["skins_owned"] as Dictionary).duplicate(true)
	if d.has("skin_sel") and d["skin_sel"] is Dictionary:
		skin_sel = (d["skin_sel"] as Dictionary).duplicate(true)
	_sync_rewards()
	apply_volume()
	apply_quality()
	apply_fps()
	save_game()
	return ""

func import_save_code(code: String) -> String:
	var c := code.strip_edges()
	if c.is_empty():
		return "存档内容为空，请粘贴 GG1: 存档码或 JSON 备份。"
	# 1) 新版 GG1: Base64 + 校验和
	if c.begins_with(SAVE_CODE_PREFIX):
		var b64 := c.substr(SAVE_CODE_PREFIX.length()).strip_edges()
		var bytes := Marshalls.base64_to_raw(b64)
		if bytes.is_empty():
			return "存档码解码失败，请确认完整复制了整段 GG1: 内容。"
		var txt := bytes.get_string_from_utf8()
		var parsed = JSON.parse_string(txt)
		if not (parsed is Dictionary):
			return "存档内容已损坏，无法解析。"
		var env: Dictionary = parsed
		if str(env.get("format", "")) != "garden_guard_save":
			return "不是花园守卫战的存档码。"
		var ver := int(env.get("version", 0))
		if ver <= 0 or ver > SAVE_VERSION:
			return "存档版本（v%d）不兼容，请先更新游戏。" % ver
		if not (env.get("data") is Dictionary):
			return "存档缺少有效数据区。"
		var data: Dictionary = env["data"]
		var expected := _save_checksum(JSON.stringify(data, "", true))
		if str(env.get("checksum", "")) != expected:
			return "存档校验失败（内容可能被截断或篡改），已拒绝覆盖当前存档。"
		return _apply_save_dict(data)
	# 2) 原始 JSON 字符串
	if c.begins_with("{"):
		var parsed = JSON.parse_string(c)
		if not (parsed is Dictionary):
			return "JSON 格式错误，请检查括号与引号是否完整。"
		var obj: Dictionary = parsed
		if str(obj.get("format", "")) == "garden_guard_save":
			var ver := int(obj.get("version", 0))
			if ver <= 0 or ver > SAVE_VERSION:
				return "存档版本（v%d）不兼容，请先更新游戏。" % ver
			if not (obj.get("data") is Dictionary):
				return "JSON 存档缺少 data 字段。"
			var data: Dictionary = obj["data"]
			if obj.has("checksum") and str(obj["checksum"]) != "":
				var expected := _save_checksum(JSON.stringify(data, "", true))
				if str(obj["checksum"]) != expected:
					return "JSON 存档校验失败，已拒绝覆盖当前存档。"
			return _apply_save_dict(data)
		return _apply_save_dict(obj)
	# 3) 兼容旧版 GGSAVE: ConfigFile 格式
	var legacy := c
	if legacy.begins_with("GGSAVE:"):
		legacy = legacy.substr(7).strip_edges()
	var lbytes := Marshalls.base64_to_raw(legacy)
	if lbytes.is_empty():
		return "无法识别的存档码格式，请粘贴 GG1: 存档码或 JSON 备份。"
	var test_cf := ConfigFile.new()
	if test_cf.parse(lbytes.get_string_from_utf8()) != OK or not test_cf.has_section("meta"):
		return "存档格式校验未通过，请重新复制完整的存档码。"
	if has_arg("--no-save"):
		return "测试模式（--no-save）下仅支持 GG1/JSON 存档码导入。"
	var bak := SAVE_PATH + ".bak"
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(SAVE_PATH, bak)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return "无法写入存档文件。"
	f.store_buffer(lbytes)
	f.close()
	load_save()
	return ""

func note_level_fail(idx: int) -> void:
	var n := int(level_fails.get(idx, 0)) + 1
	level_fails[idx] = n
	save_game()

func fails_of(idx: int) -> int:
	return int(level_fails.get(idx, 0))

func recommend_lineup(idx: int) -> Array:
	# 免费推荐阵容：关卡奖励植物 + 已有强力单位，最多 slots 个
	var out: Array = []
	var prefer := ["dew", "burr", "shell", "frost", "chili", "bell", "bamboo", "mint", "vine", "berry", "reed", "glow", "twin"]
	if idx >= 0 and idx < D.LEVELS.size():
		var rw: Dictionary = D.LEVELS[idx].get("reward", {})
		if rw.has("plant") and owned.has(rw["plant"]):
			out.append(rw["plant"])
		# 雾夜优先加月光菇/灯笼
		if D.theme_of(D.LEVELS[idx]) in D.NIGHT_THEMES:
			for p in ["glow", "lantern", "moss"]:
				if owned.has(p) and not out.has(p):
					out.append(p)
		if D.LEVELS[idx].get("water", false) or D.theme_of(D.LEVELS[idx]) == 5:
			for p in ["reed", "bubble", "hyacinth"]:
				if owned.has(p) and not out.has(p):
					out.append(p)
	for p in prefer:
		if owned.has(p) and not out.has(p):
			out.append(p)
		if out.size() >= slots:
			break
	# 不足时用任意已拥有的
	for p in owned:
		if out.size() >= slots:
			break
		if not out.has(p):
			out.append(p)
	return out.slice(0, slots)

func season_key() -> String:
	return D.iso_week_key()

func ensure_season() -> void:
	var k := season_key()
	if season_week != k:
		season_week = k
		season_scores = []
		save_game()

func add_season_score(wave: int) -> int:
	ensure_season()
	season_scores.append({"wave": wave, "date": Time.get_date_string_from_system()})
	season_scores.sort_custom(func(a, b): return int(a["wave"]) > int(b["wave"]))
	if season_scores.size() > 10:
		season_scores = season_scores.slice(0, 10)
	save_game()
	for i in season_scores.size():
		if int(season_scores[i]["wave"]) == wave:
			return i
	return -1

func season_modifier() -> Dictionary:
	# 每周固定两条修饰，由周键决定
	ensure_season()
	var mods := [
		{"id": "fast", "name": "害虫加速", "desc": "害虫移动速度 +25%"},
		{"id": "halfdew", "name": "露珠减半", "desc": "开局露珠和天空掉落减半"},
		{"id": "tough", "name": "硬壳周", "desc": "害虫生命 +30%"},
		{"id": "swarm", "name": "虫潮", "desc": "每波多刷 2 只小虫"},
		{"id": "night", "name": "长夜", "desc": "整关都是月夜"},
		{"id": "windy", "name": "大风", "desc": "弹道轻微被吹偏"},
	]
	var h := 0
	for ch in season_week:
		h = (h * 31 + int(ch)) % 997
	var a: Dictionary = mods[h % mods.size()]
	var b: Dictionary = mods[(h / 7) % mods.size()]
	if a["id"] == b["id"]:
		b = mods[(h + 3) % mods.size()]
	return {"a": a, "b": b}

func garden_init() -> void:
	if garden.is_empty() or not garden.has("plots"):
		var plots := []
		for i in 12:
			plots.append({"plant": "", "planted": "", "level": 0})
		garden = {"plots": plots, "last_claim": "", "decor": []}
		save_game()

func garden_daily_ready() -> bool:
	garden_init()
	return str(garden.get("last_claim", "")) != Time.get_date_string_from_system()

func garden_claim() -> int:
	garden_init()
	if not garden_daily_ready():
		return 0
	var got := 0
	for pl in garden["plots"]:
		if str(pl.get("plant", "")) != "":
			got += 1 + int(pl.get("level", 0))
	got = maxi(got, 1) if got > 0 else 0
	if got > 0:
		seeds += got
		garden["last_claim"] = Time.get_date_string_from_system()
		save_game()
	return got

func garden_plant_cost(id: String) -> int:
	return 3 if id in ["dew", "burr", "shell"] else (5 if id in ["mint", "frost", "vine"] else 8)



const RARE_POTS := [
	{"id": "star_pot", "name": "金星水晶盆", "desc": "夜晚会散发柔和星辉的稀有盆栽"},
	{"id": "coral_pot", "name": "珊瑚贝壳钵", "desc": "带着海风气息的粉红珊瑚小盆栽"},
	{"id": "moss_jar", "name": "月光青苔瓶", "desc": "玻璃瓶中常年微光闪烁的微型苔藓园"},
	{"id": "cloud_bell", "name": "云端铃兰钵", "desc": "轻飘飘仿佛浮在云朵上的雪白铃兰"},
	{"id": "jade_bamboo", "name": "翡翠竹影盆", "desc": "枝叶如玉雕般温润的迷你翠竹"},
	{"id": "amber_sprout", "name": "琥珀星芽碗", "desc": "包裹着金色露珠的古老琥珀嫩芽"},
]

func garden_ensure_v23() -> void:
	garden_init()
	if not garden.has("harvests"):
		garden["harvests"] = 0
	if not garden.has("rare_pots"):
		garden["rare_pots"] = []
	for pl in garden["plots"]:
		if not pl.has("watered"):
			pl["watered"] = ""
		if not pl.has("growth"):
			pl["growth"] = 0

func garden_water(i: int) -> Dictionary:
	garden_ensure_v23()
	var pl: Dictionary = garden["plots"][i]
	if str(pl.get("plant", "")) == "":
		return {"ok": false, "msg": "空花圃无法浇水"}
	var td := Time.get_date_string_from_system()
	if str(pl.get("watered", "")) == td:
		return {"ok": false, "msg": "今天已经浇过水啦"}
	pl["watered"] = td
	pl["growth"] = mini(3, int(pl.get("growth", 0)) + 1)
	var found := _try_discover_pot(0.35)
	save_game()
	return {"ok": true, "growth": int(pl["growth"]), "pot": found}

func garden_harvest(i: int) -> Dictionary:
	garden_ensure_v23()
	var pl: Dictionary = garden["plots"][i]
	if str(pl.get("plant", "")) == "" or int(pl.get("growth", 0)) < 2:
		return {"ok": false, "msg": "还没成熟，先多浇浇水吧"}
	var reward_seeds := 3 + int(pl.get("level", 0)) * 2
	seeds += reward_seeds
	pl["growth"] = 0
	garden["harvests"] = int(garden.get("harvests", 0)) + 1
	var hv: int = int(garden["harvests"])
	var skin_unlocked := ""
	if hv >= 3 and not owns_skin("dew", "starlight"):
		_own_free_skin("starlight")
		skin_unlocked = "星辉"
	elif hv >= 6 and not owns_skin("dew", "coral"):
		_own_free_skin("coral")
		skin_unlocked = "珊瑚"
	var found := _try_discover_pot(0.55)
	save_game()
	return {"ok": true, "seeds": reward_seeds, "skin": skin_unlocked, "pot": found}

func _try_discover_pot(chance: float) -> String:
	var owned_pots: Array = garden.get("rare_pots", [])
	if owned_pots.size() >= RARE_POTS.size():
		return ""
	if randf() > chance:
		return ""
	var cands := []
	for rp in RARE_POTS:
		if not owned_pots.has(rp["id"]):
			cands.append(rp)
	if cands.is_empty():
		return ""
	var pick: Dictionary = cands[randi() % cands.size()]
	owned_pots.append(pick["id"])
	garden["rare_pots"] = owned_pots
	return str(pick["name"])
