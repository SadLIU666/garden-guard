extends Node2D
# 游戏主体：草坪、种植、波次、胜负

const D = preload("res://scripts/data.gd")
const DU = preload("res://scripts/draw_util.gd")
const UI = preload("res://scripts/ui.gd")
const PlantS = preload("res://scripts/plant.gd")
const EnemyS = preload("res://scripts/enemy.gd")
const ProjS = preload("res://scripts/projectile.gd")
const DewS = preload("res://scripts/dew.gd")
const MowerS = preload("res://scripts/mower.gd")
const FxS = preload("res://scripts/fx.gd")
const DrawerS = preload("res://scripts/drawer.gd")
const AlmanacS = preload("res://scripts/almanac.gd")
const ChooseS = preload("res://scripts/choose.gd")
const RewardS = preload("res://scripts/reward.gd")

const LAWN_X := 250.0
const LAWN_Y := 215.0   # 与 3D 背景渲染的相机对齐（gg_game_assets.py）
const CW := D.CELL_W
const CH := 80.0
const ROWS := 5
const COLS := D.COLS
const CARD_X := 128.0
const CARD_Y := 10.0
const CARD_W := 82.0
const CARD_H := 112.0
const CARD_GAP := 8.0
const DEW_POS := Vector2(60, 46)
const NECTAR_MAX := 3
const BOSS_INFO := {
	"king": ["荒野统帅", "震地跳跃并召唤蚁群突击，半血进入狂暴！"],
	"longhorn": ["铁甲飞将", "半血破甲升空，注意使用抛射与对空植物！"],
	"termqueen": ["地底虫母", "潜地换道并不断产卵增援，半血高速狂暴！"],
	"boss_mantis": ["刀锋影刃", "高速挥斩并召唤影蛾突袭，半血斩击加速！"],
	"boss_crab": ["潮汐铁钳", "重甲护体横扫防线，半血潮汐狂暴冲锋！"],
	"boss_moth": ["夜空织梦", "振翅洒粉召唤蜂群，半血全屏蜂群增援！"],
	"boss_beetle": ["烈焰冲锋", "烈火护身强力冲撞，半血烈焰加速猛攻！"],
	"boss_centipede": ["远古巨兽", "多段重甲率军总攻，半血终极狂暴碾压！"],
}

# 角色精灵按关卡光线微调色调（背景已经是 3D 渲染的光照）
const ENT_TINT := [Color(1, 1, 1), Color(1.0, 0.97, 0.9), Color(1.0, 0.86, 0.74), Color(0.74, 0.84, 1.0), Color(0.96, 0.82, 0.84),
	Color(0.97, 1.0, 1.0), Color(0.78, 0.86, 0.98), Color(1.0, 0.97, 0.92), Color(0.93, 0.97, 1.05), Color(0.92, 0.8, 0.86),
	Color(0.84, 0.9, 1.04), Color(0.98, 1.0, 0.98), Color(1.02, 0.99, 0.94)]

const THEMES := [
	{"a": Color(0.42, 0.72, 0.3), "b": Color(0.36, 0.64, 0.26), "bg": Color(0.55, 0.78, 0.45), "tint": Color(1, 1, 1, 0)},
	{"a": Color(0.48, 0.72, 0.28), "b": Color(0.41, 0.64, 0.24), "bg": Color(0.65, 0.75, 0.4), "tint": Color(1.0, 0.85, 0.5, 0.06)},
	{"a": Color(0.5, 0.66, 0.28), "b": Color(0.43, 0.58, 0.24), "bg": Color(0.7, 0.6, 0.38), "tint": Color(1.0, 0.5, 0.2, 0.12)},
	{"a": Color(0.25, 0.45, 0.35), "b": Color(0.21, 0.4, 0.31), "bg": Color(0.2, 0.3, 0.35), "tint": Color(0.2, 0.3, 0.7, 0.18)},
	{"a": Color(0.42, 0.55, 0.28), "b": Color(0.36, 0.48, 0.24), "bg": Color(0.45, 0.3, 0.3), "tint": Color(0.6, 0.1, 0.3, 0.12)},
	{"a": Color(0.42, 0.7, 0.32), "b": Color(0.36, 0.62, 0.28), "bg": Color(0.45, 0.68, 0.7), "tint": Color(0.3, 0.7, 0.9, 0.05)},
	{"a": Color(0.25, 0.42, 0.32), "b": Color(0.21, 0.37, 0.28), "bg": Color(0.18, 0.25, 0.28), "tint": Color(0.3, 0.4, 0.6, 0.16)},
	{"a": Color(0.62, 0.42, 0.32), "b": Color(0.55, 0.36, 0.28), "bg": Color(0.6, 0.72, 0.78), "tint": Color(1.0, 0.9, 0.7, 0.05)},
	{"a": Color(0.86, 0.9, 0.95), "b": Color(0.8, 0.85, 0.92), "bg": Color(0.75, 0.82, 0.9), "tint": Color(0.7, 0.85, 1.0, 0.08)},
	{"a": Color(0.4, 0.3, 0.28), "b": Color(0.35, 0.26, 0.24), "bg": Color(0.25, 0.15, 0.18), "tint": Color(0.6, 0.15, 0.3, 0.14)},
	{"a": Color(0.24, 0.34, 0.56), "b": Color(0.2, 0.28, 0.48), "bg": Color(0.1, 0.14, 0.28), "tint": Color(0.25, 0.35, 0.8, 0.14)},
	{"a": Color(0.45, 0.74, 0.52), "b": Color(0.38, 0.66, 0.46), "bg": Color(0.26, 0.64, 0.74), "tint": Color(0.3, 0.8, 0.9, 0.05)},
	{"a": Color(0.86, 0.82, 0.74), "b": Color(0.78, 0.74, 0.66), "bg": Color(0.58, 0.78, 0.96), "tint": Color(1.0, 0.96, 0.88, 0.04)},
]

var main = null
var level_idx := 0
var demo := false
var level: Dictionary
var theme: Dictionary
var dew := 50
var nectar := 1              # v2.4 黄金花蜜份数（最多 3 份，沙盒无限）
var nectar_drops: Array = [] # v2.4 场内掉落的黄金花蜜滴
var nectar_spawn_cnt := 0    # 计数：每 8 只害虫出 1 只发光花蜜虫
var nectar_burst_flash := 0.0
var boss_intro_t := 0.0
var boss_intro_kind := ""
var boss_rage_flash := 0.0
var sandbox := false         # v2.4 自由沙盒演武模式
var sb_page := 0
var sb_enemy_idx := 0
var sb_boss_idx := 0
var sb_row := -1             # -1=随机行, 0..4=指定行
var sb_bar: HBoxContainer = null
var sb_scene_btn: Button = null
var sb_enemy_btn: Button = null
var sb_row_btn: Button = null
var sb_page_lbl: Label = null
var grid: Array = []
var enemies: Array = []
var dews: Array = []
var mowers: Array = []
var cards: Array = []
var cd := {}
var selected := ""
var hover := Vector2i(-1, -1)
var warn_t := 0.0   # 大波来袭：草坪右侧红色警示
var state := "intro"
var intro_t := 0.0
var sky_t := 7.0
var waves: Array = []
var wave_idx := 0
var wave_timer := 22.0
var wave_hp := 1.0
var spawn_queue: Array = []
var spawn_t := 0.0
var boss = null
var shake := 0.0
var msg := ""
var msg_t := 0.0
var end_t := -1.0
var rng := RandomNumberGenerator.new()
var decor: Array = []
var autoplay := false
var auto_t := 0.0
var shake_amp := 6.0
var dew_bump := 0.0
var card_w := CARD_W
var card_gap := CARD_GAP
var unlock_panel: Control = null
var demo_spawn_t := 0.0
# 关卡规则
var theme_idx := 0
var conveyor := false
var belt_t := 3.0
var belt_scroll := 0.0
var sel_idx := -1
var active_rows: Array = [0, 1, 2, 3, 4]
var fog_col := 99
var speed_mul := 1.0
var no_sky := false
var endless := false
# 星级统计
var carts_used := 0
var plants_lost := 0
var card_icons: Array = []
var choose_panel = null
var won_reward: Dictionary = {}
var won_stars := 0
var fog_t := 0.0

var world: Node2D
var ghost
var hud
var ui: Control
var ui_layer: CanvasLayer
var base_off := Vector2.ZERO
var tut = null
var tut_freeze := false
var daily := false
# v2.1 趣味模式「天气大乱斗」
var fun_mode := ""
var weather := ""
var weather_t := 0.0
var weather_fx_t := 0.0
var weather_bag: Array = []
var weather_flash := 0.0
var weather_bolts: Array = []
const WEATHERS := {
	"sun": {"name": "晴天", "sub": "阳光灿烂：天上掉下的露珠变多了！", "col": Color(1.0, 0.85, 0.3)},
	"wind": {"name": "大风", "sub": "一阵阵大风把害虫往回吹！", "col": Color(0.7, 0.9, 1.0)},
	"storm": {"name": "雷雨", "sub": "雷电会随机劈中害虫（植物不怕）", "col": Color(0.6, 0.65, 0.95)},
	"cold": {"name": "寒潮", "sub": "害虫冻得走不动，但会冻住一行植物", "col": Color(0.75, 0.95, 1.0)},
	"pollen": {"name": "花粉季", "sub": "花粉飞舞：植物卡片冷却加倍快！", "col": Color(1.0, 0.95, 0.55)},
}
var touch := false
var press_cell := Vector2i(-1, -1)
var press_pos := Vector2.ZERO
var shovel_arm := Vector2i(-1, -1)
var weekly := false
var custom := false
var won_seeds := 0
var endless_rank := -1
var speed_btn: Button = null
var ambient_pts: Array = []  # v2.2 章节氛围粒子
var ambient_init := false
var season_mod: Dictionary = {}  # v2.2 无尽赛季修饰
const TutS = preload("res://scripts/tutorial.gd")
const SettingsS = preload("res://scripts/settings.gd")
var pause_btn: Button
var pause_panel: Control
var banner: Label
var end_panel: Control = null

func _ready() -> void:
	if level_idx == D.CUSTOM_IDX and not G.custom_level.is_empty():
		level = G.custom_level
	else:
		level = D.level_at(level_idx)
	theme_idx = D.theme_of(level)
	theme = THEMES[theme_idx]
	endless = level.get("endless", false)
	daily = level.get("daily", false)
	fun_mode = str(level.get("fun", ""))
	touch = G.is_touch()
	weekly = level.get("weekly", false)
	custom = level.get("custom", false)
	conveyor = level.has("belt") and not demo
	if level.has("rows") and not demo:
		active_rows = Array(level["rows"]).duplicate()
	fog_col = int(level.get("fog", 99)) if not demo else 99
	_v2_setup()
	speed_mul = float(level.get("speed", 1.0))
	if endless and not demo and not autoplay:
		G.ensure_season()
		season_mod = G.season_modifier()
		var ids := []
		for k in ["a", "b"]:
			var m: Dictionary = season_mod.get(k, {})
			ids.append(str(m.get("id", "")))
			if m.get("id","") == "fast":
				speed_mul *= 1.25
			elif m.get("id","") == "night":
				fog_col = 0

	no_sky = level.get("no_sky", false) or conveyor
	rng.seed = 1000 + level_idx * 7919 + int(G.arg_value("--seed", "0")) * 104729
	for r in ROWS:
		var line := []
		for c in COLS:
			line.append(null)
		grid.append(line)
	dew = int(level["start"]) + (0 if conveyor else G.dew_bonus)
	if not conveyor and not demo:
		dew = maxi(50, dew + int(G.diff()["dew"]))
	if endless and not demo and (str(season_mod.get("a", {}).get("id", "")) == "halfdew" or str(season_mod.get("b", {}).get("id", "")) == "halfdew"):
		dew = maxi(25, int(dew / 2))
	if endless and not demo:
		for k in ["a", "b"]:
			if str(season_mod.get(k, {}).get("id", "")) == "tough":
				level = level.duplicate(true)
				level["hp_mul"] = float(level.get("hp_mul", 1.0)) * 1.3

	for i in 60:
		decor.append([Vector2(randf_range(LAWN_X, LAWN_X + CW * COLS), randf_range(LAWN_Y, LAWN_Y + CH * ROWS)), randi() % 3])

	if not autoplay_flag():
		G.play_music("endless" if endless else "ch%d" % (theme_idx + 1))
	world = Node2D.new()
	world.modulate = ENT_TINT[theme_idx]
	add_child(world)
	for r in ROWS:
		if (level.get("no_carts", false) and not demo) or not active_rows.has(r):
			mowers.append(null)
			continue
		var m = MowerS.new()
		m.game = self
		m.row = r
		m.position = Vector2(LAWN_X - 60, row_y(r))
		m.z_index = r * 10 + 2
		world.add_child(m)
		mowers.append(m)
	ghost = PlantS.new()
	ghost.icon = true
	ghost.ghost = true
	ghost.visible = false
	ghost.z_index = 450
	add_child(ghost)
	hud = DrawerS.new()
	hud.z_index = 500
	hud.draw_cb = _draw_hud
	add_child(hud)
	var fog = DrawerS.new()
	fog.z_index = 420
	fog.draw_cb = _draw_fog
	add_child(fog)
	_build_ui()
	waves = _gen_waves()

	if sandbox:
		dew = 99999
		nectar = NECTAR_MAX
		no_sky = true
		waves = []
		state = "play"
		_sb_apply_page(0)
		_build_sandbox_ui()
		_show_banner("自由沙盒演武场", Color(1.0, 0.92, 0.4), 1.4, "无限露珠 · 无限花蜜 · 自由试阵")
		if G.has_arg("--sandbox-demo"):
			place_plant("dew", 0, 0); place_plant("twin", 4, 0)
			place_plant("frost", 1, 1); place_plant("burr", 2, 1); place_plant("starflower", 3, 1)
			place_plant("shell", 1, 3); place_plant("shell", 2, 3); place_plant("shell", 3, 3)
			spawn_enemy("boss_mantis", 2, 980.0)
			spawn_enemy("beetle", 1, 880.0)
			spawn_enemy("ant", 3, 910.0)
		return
	if G.arg_value("--test-win", "") != "":
		# 测试用：几秒后直接判定胜利，检查奖励和结算流程
		get_tree().create_timer(float(G.arg_value("--test-win", "5")), false).timeout.connect(func():
			state = "play"
			_win())
	autoplay = G.has_arg("--autoplay")
	if G.arg_value("--game-speed", "") != "":
		G.game_speed = G._norm_speed(float(G.arg_value("--game-speed", "1")))
	if autoplay:
		G.set_base_time_scale(float(G.arg_value("--speed", "8")))
	else:
		# v1.2.1：战斗倍速（玩家选择，存在设置里）；--game-speed=N 测试用
		G.battle_speed_on = not demo
		G.set_base_time_scale(G.game_speed if not demo else 1.0)
	_refresh_speed_btn()
	if demo:
		cards = D.PLANT_ORDER.slice(0, 10) if G.arg_value("--demo3", "") == "" else ["dew", "bamboo", "thistle", "mint", "reed", "cone", "thump", "aloe", "twin", "berry"]
		_setup_cards()
		_setup_demo()
		return
	intro_t = 3.2
	if conveyor:
		cards = []
		for i in 3:
			belt_t = 0.0
			_belt(0.0)
		belt_t = 2.0
		_begin_intro()
		return
	var pool := G.owned_plants()
	if G.has_arg("--sim-progress"):
		# 测试用：模拟按顺序通关到这一关时拥有的植物和卡槽
		pool = D.START_PLANTS.duplicate()
		sim_slots = D.BASE_SLOTS
		for i in mini(level_idx, D.LEVELS.size()):
			var rw: Dictionary = D.LEVELS[i]["reward"]
			if rw.has("plant"):
				pool.append(rw["plant"])
			if rw.has("slot"):
				sim_slots += int(rw["slot"])
			if rw.has("dew"):
				dew += int(rw["dew"])
			if D.LEVELS[i].has("grant"):
				pool.append(D.LEVELS[i]["grant"])
		if level.has("grant") and not pool.has(level["grant"]):
			pool.append(level["grant"])
	if level.has("fixed"):
		cards = Array(level["fixed"]).duplicate()
		_setup_cards()
		_begin_intro()
		return
	var n := slot_count()
	if pool.size() <= n:
		cards = pool
		_setup_cards()
		_begin_intro()
		return
	# 植物比卡槽多：先选植物
	var pre := []
	for pid in G.loadout:
		if pool.has(pid) and pre.size() < n:
			pre.append(pid)
	var prio := AUTO_PRIORITY.duplicate()
	if autoplay:
		# 测试用自动玩家：根据本关害虫挑克制植物
		var kinds := []
		for pe in level["pool"]:
			kinds.append(pe[0])
		var want := []
		if kinds.has("dragonfly") or kinds.has("moth"):
			want.append("thistle")
		if kinds.has("ladybug"):
			want.append_array(["reed", "bell"])
		if kinds.has("mole"):
			want.append_array(["berry", "thump"])
		if kinds.has("thief"):
			want.append("bamboo")
		if kinds.has("medic"):
			want.append("reed")
		if not water_rows.is_empty():
			want.append_array(["hyacinth", "caltrop"])
		if roof:
			want.append_array(["acorn", "pome", "cone", "puff"])
		if snow:
			want.append("ember")
		if kinds.has("mantis"):
			want.append("lantern")
		for ak in ["hornet", "balloon", "eggfly", "snowmoth", "dragonfly"]:
			if kinds.has(ak):
				want.append("netfern")
				break
		if kinds.has("tortoise") or kinds.has("dung") or kinds.has("rhino"):
			want.append_array(["ember", "pome"])
		if level.has("boss") or kinds.size() >= 6:
			want.append_array(["armor", "burrking", "marigold"])
		# 辣椒炮是应急的保命牌，一定要带；月光菇太脆，不再优先带
		var head := ["dew", "twin", "burr", "chili", "shell"]
		for w in want:
			if not head.has(w):
				head.append(w)
		for w in prio:
			if not head.has(w):
				head.append(w)
		prio = head
	for pid in prio:
		if pre.size() >= n:
			break
		if pool.has(pid) and not pre.has(pid) and (autoplay or pre.size() < 2):
			pre.append(pid)
	if autoplay:
		cards = pre
		_setup_cards()
		_begin_intro()
		return
	state = "choose"
	cards = pre
	_setup_cards()
	if pause_btn != null:
		pause_btn.visible = false
	if speed_btn != null:
		speed_btn.visible = false
	choose_panel = ChooseS.new()
	choose_panel.game = self
	choose_panel.pool = pool
	choose_panel.slots = n
	ui.add_child(choose_panel)

var sim_slots := 0
const AUTO_PRIORITY := ["dew", "burr", "shell", "frost", "chili", "twin", "bell", "reed", "puff", "thistle", "mint", "vine", "bamboo", "cone", "hive", "glow", "berry", "thump", "aloe", "bubble",
	"pome", "prism", "ember", "acorn", "honey", "marigold", "netfern", "armor", "pear", "burrking", "corona", "snare", "nettle", "lantern", "crystal", "fan", "caltrop", "hyacinth", "moss", "puffball"]

func autoplay_flag() -> bool:
	return G.has_arg("--autoplay")

func slot_count() -> int:
	var n: int = D.MAX_SLOTS if G.has_arg("--force-unlock") else (sim_slots if sim_slots > 0 else G.slots)
	if level.has("slots"):
		n = mini(n, int(level["slots"]))
	return n

# 选植物界面点了“开始”
func choose_done(sel: Array) -> void:
	cards = sel.duplicate()
	G.loadout = sel.duplicate()
	G.save_game()
	state = "intro"
	if pause_btn != null:
		pause_btn.visible = true
	if speed_btn != null:
		speed_btn.visible = true
	_setup_cards()
	choose_panel = null
	_begin_intro()

func _begin_intro() -> void:
	state = "intro"
	intro_t = 3.2
	if not autoplay:
		_intro_banner()

# 根据 cards 重建卡片栏上的植物图标
func _setup_cards() -> void:
	for ic in card_icons:
		if is_instance_valid(ic):
			ic.queue_free()
	card_icons.clear()
	var n := 8 if conveyor else cards.size()
	card_w = CARD_W if n <= 7 else 68.0
	card_gap = CARD_GAP if n <= 7 else 4.0
	for id in cards:
		if not cd.has(id):
			cd[id] = 0.0
	if not conveyor and state != "choose":
		if cards.has("chili"):
			cd["chili"] = 15.0
		if cards.has("shell"):
			cd["shell"] = 8.0
		if cards.has("bamboo"):
			cd["bamboo"] = 10.0
		if cards.has("berry"):
			cd["berry"] = 6.0
	for i in cards.size():
		var p = PlantS.new()
		p.setup(cards[i])
		p.icon = true
		var big: bool = card_w >= CARD_W
		var sc := 0.62 if big else 0.52
		if cards[i] == "bamboo":
			sc *= 0.72
		p.scale = Vector2(sc, sc)
		p.position = card_rect(i).position + Vector2(card_w / 2.0, 44 if cards[i] != "bamboo" else 52)
		p.z_index = 499
		add_child(p)
		card_icons.append(p)

func _intro_banner() -> void:
	var title := "第 %s 关  %s" % [level["id"], level["name"]]
	if endless:
		title = "无尽模式  " + str(level["name"])
	_show_banner(title, Color(1, 0.95, 0.5), 2.0, str(level["sub"]))

func is_night() -> bool:
	return D.NIGHT_THEMES.has(theme_idx)

func row_y(r: int) -> float:
	# 节点原点在身体中部，脚下接地点 = 原点 + 40，落在格子中心略靠前
	return LAWN_Y + CH * (float(r) + 0.5) - 34.0

func cell_center(r: int, c: int) -> Vector2:
	return Vector2(LAWN_X + CW * (float(c) + 0.5), row_y(r))

func cell_at(p: Vector2) -> Vector2i:
	if p.x < LAWN_X or p.y < LAWN_Y:
		return Vector2i(-1, -1)
	var c := int((p.x - LAWN_X) / CW)
	var r := int((p.y - LAWN_Y) / CH)
	if c >= COLS or r >= ROWS:
		return Vector2i(-1, -1)
	return Vector2i(c, r)

func card_rect(i: int) -> Rect2:
	return Rect2(CARD_X + float(i) * (card_w + card_gap), CARD_Y, card_w, CARD_H)

func shovel_rect() -> Rect2:
	if conveyor:
		# 传送带关卡：铲子画在第 8 格卡片右侧，点击判定与教学高亮保持一致
		return Rect2(card_rect(8).position + Vector2(10, 14), Vector2(70, 70))
	var s := 84.0 if card_w >= CARD_W else 70.0
	return Rect2(CARD_X + float(cards.size()) * (card_w + card_gap) + 10.0, CARD_Y + 14.0 + (84.0 - s) * 0.5, s, s)

# ---------------- 波次生成 ----------------
func _gen_waves() -> Array:
	var res := []
	var n := 3 if endless else int(level["waves"])
	if level.has("wave_list"):
		# 自制关卡：每一波就是编辑器里摆好的害虫
		var wl: Array = level["wave_list"]
		for i in wl.size():
			var lst: Array = (wl[i] as Array).duplicate()
			res.append({"list": lst, "big": i == wl.size() - 1 or lst.size() >= 10})
		return res
	for i in n:
		res.append(_make_wave(i))
	return res

func _make_wave(i: int) -> Dictionary:
	var n := int(level["waves"])
	var budget: float = float(level["base"]) + float(level["growth"]) * float(i)
	var last := i == n - 1 and not endless
	var big := last or (n >= 8 and i == int(n / 2.0) - 1 and not endless) or (endless and i % 5 == 4)
	if big:
		budget *= 2.2
	if not demo:
		budget *= float(G.diff()["budget"])
	var avail := []
	var total_w := 0
	for pe in level["pool"]:
		if int(pe[1]) <= i:
			avail.append(pe)
			total_w += int(pe[2])
	var list := []
	while budget > 0.0:
		var pick := rng.randi_range(1, total_w)
		for pe in avail:
			pick -= int(pe[2])
			if pick <= 0:
				list.append(pe[0])
				budget -= float(D.ENEMIES[pe[0]]["cost"])
				break
	if last and D.boss_key(level) != "":
		list.append(D.boss_key(level))
	if endless and i > 0 and i % 10 == 9:
		# v2.0：第 10、30、50… 波蝗虫大王，第 20、40… 波天牛将军
		list.append("longhorn" if i % 20 == 19 else "king")
	return {"list": list, "big": big}

func _start_wave() -> void:
	if endless and wave_idx >= waves.size() - 2:
		waves.append(_make_wave(waves.size()))
	var w: Dictionary = waves[wave_idx]
	var last := wave_idx == waves.size() - 1 and not endless
	wave_idx += 1
	if endless and wave_idx > G.endless_best and not autoplay:
		G.endless_best = wave_idx
		G.save_game()
	spawn_queue.append_array(w["list"])
	wave_hp = 0.0
	for k in w["list"]:
		wave_hp += float(D.ENEMIES[k]["hp"]) * (D.APHID_GROUP if k == "aphid" else 1) * float(level.get("hp_mul", 1.0))
	wave_timer = 32.0
	spawn_t = 0.0
	if w["big"]:
		spawn_t = 2.5
		warn_t = 3.0
		G.play("alarm")
		G.play("banner_big", 0.1)
		if last:
			_show_banner("最后一波！", Color(1, 0.35, 0.25), 2.0)
		else:
			_show_banner("一大波害虫正在接近！", Color(1, 0.6, 0.3), 2.0)

func random_row() -> int:
	return active_rows[rng.randi_range(0, active_rows.size() - 1)]

func spawn_enemy(kind: String, r: int, x: float = -1.0) -> void:
	if x < 0.0:
		x = LAWN_X + CW * COLS + randf_range(40, 90)
	if kind == "aphid" and x > LAWN_X + CW * COLS:
		# 蚜虫成群出现
		for i in D.APHID_GROUP:
			_spawn_one("aphid", r, x + float(i) * 34.0 + randf_range(-6, 6))
		return
	_spawn_one(kind, r, x)

func _spawn_one(kind: String, r: int, x: float) -> void:
	if D.BOSSES.has(kind) and not demo and not autoplay:
		G.play_music("boss")
	if not demo and not autoplay and not sandbox and G.tips_on and not G.intro_seen.has(kind) and kind != "caterpillar_small" and tut == null:
		_intro_popup(kind)
	var e = EnemyS.new()
	e.setup(kind)
	e.game = self
	e.row = r
	e.speed *= speed_mul
	if not demo:
		var df: Dictionary = G.diff()
		e.max_hp *= float(df["hp"])
		e.hp = e.max_hp
		e.speed *= float(df["speed"])
	if D.BOSSES.has(kind) and level.get("mini", false) and not demo:
		e.max_hp = D.MINI_BOSS_HP * (1.3 if kind != "king" else 1.0) * float(G.diff()["hp"])
		e.hp = e.max_hp
	if not demo and level.has("hp_mul") and not D.BOSSES.has(kind):
		e.max_hp *= float(level["hp_mul"])
		e.hp = e.max_hp
	if not demo and level.get("giant", false) and not D.BOSSES.has(kind):
		e.giant = true
		e.size_mul *= 1.3
	if not demo and not autoplay:
		G.see_pest(kind)
	e.position = Vector2(x, row_y(r))
	e.z_index = r * 10 + 4
	world.add_child(e)
	enemies.append(e)
	if SPAWN_SND.has(kind) and not demo:
		G.play(SPAWN_SND[kind], 0.6)
	if not D.BOSSES.has(kind) and not demo:
		nectar_spawn_cnt += 1
		if nectar_spawn_cnt % 8 == 4:
			e.nectar_carrier = true
	if D.BOSSES.has(kind):
		boss = e
		boss_intro_kind = kind
		boss_intro_t = 2.4
		G.play("boss_horn", 0.1)
		add_shake(0.6, 11.0)
		_boss_intro_slowmo()
		if kind in ["boss_mantis", "boss_crab", "boss_moth", "boss_beetle", "boss_centipede"]:
			G.play_music("boss2")

const SPAWN_SND := {"strider": "strider", "diver": "diver", "hornet": "hornet", "rhino": "rhino", "tiger": "tiger", "balloon": "flutter", "longhorn": "longhorn", "termqueen": "queen", "dung": "dung", "slug": "slug"}
const BOSS_MINIONS := {
	"king": ["ant"],
	"longhorn": ["beetle", "ant", "ant", "snail"],
	"termqueen": ["termite", "termite", "ant", "maggot"],
	"boss_mantis": ["shadowmoth", "flea", "armadillo"],
	"boss_crab": ["crystalcrab", "diver", "strider"],
	"boss_moth": ["wasp", "shadowmoth", "broodfly"],
	"boss_beetle": ["pyrobug", "bombbeetle", "charger"],
	"boss_centipede": ["tunnelworm", "drummer", "aegisbug", "armadillo"],
}
func boss_summon(b) -> void:
	G.play("boss_summon", 1.0)
	var pool: Array = BOSS_MINIONS.get(b.kind, ["ant"])
	var n := 3 if b.phase < 3 else 4
	if b.kind == "longhorn":
		n -= 1
	for i in n:
		var k: String = pool[rng.randi_range(0, pool.size() - 1)]
		var r := pick_row(k)
		_spawn_one(k, r, minf(b.position.x + 60.0, LAWN_X + CW * COLS + 40.0))
		var m = enemies[enemies.size() - 1]
		m.spawn_in = 0.5


# ======================= v2.0 第四批植物 / 害虫 / 场景机制 =======================
var water_rows: Array = []
var roof := false
var snow := false
var frost_t := 18.0
var frost_row := -1
var frost_flash := 0.0
var aura_t := 0.0
var lit_cells := {}
var fog_clear_t := 0.0
var freeze_flash := 0.0
var wind_t := 0.0
var card_flash := {}
var hover_card := -1
# v2.3 战后统计
var stat_dmg := {}
var stat_kills := {}
var stat_total_kills := 0
var stat_dew_got := 0
var stat_dew_spent := 0
var stat_planted := 0
var inspect_cell := Vector2i(-1, -1)

func is_water(r: int) -> bool:
	return water_rows.has(r)

func ridge_x() -> float:
	return LAWN_X + CW * float(D.ROOF_RIDGE_COL)

# 直线攻击会不会撞上屋脊（发射者在屋脊左边）
func ridge_blocks(from_x: float) -> bool:
	return roof and from_x < ridge_x() - 10.0

# 能否在这里种：返回 "" 表示可以，否则是提示文字
func can_place(id: String, r: int, c: int) -> String:
	if not active_rows.has(r):
		return "这一行被水淹了，种不了"
	var p = grid[r][c]
	if D.ON_TOP.has(id):
		var need: String = D.ON_TOP[id]
		if need != "":
			if p == null or p.kind != need:
				return "%s只能种在%s上" % [D.PLANTS[id]["name"], D.PLANTS[need]["name"]]
			return ""
		if p == null:
			return "藤编甲要套在已有的植物外面"
		if D.INSTANT.has(p.kind) or D.FLAT_PLANTS.has(p.kind) or p.armor_hp > 0.0:
			return "这株植物套不了藤编甲"
		return ""
	if p != null:
		return "这里已经有植物了"
	if is_water(r):
		if not D.WATER_OK.has(id):
			return "水面上只能种水葫芦、菱刺"
	elif D.AQUATIC.has(id):
		return "%s只能种在水面上" % D.PLANTS[id]["name"]
	return ""

# 敌人出生行：水面害虫只走水路，其他地面害虫只走陆地，飞虫哪里都行
func pick_row(kind: String) -> int:
	if D.BOSSES.has(kind):
		var land := active_rows.filter(func(r): return not is_water(r))
		return 2 if land.has(2) else (land[0] if not land.is_empty() else 2)
	var pool: Array = []
	var swimmer: bool = D.SWIMMERS.has(kind)
	var air: bool = D.AIR_HIGH.has(kind) or kind == "moth"
	for r in active_rows:
		# 飞虫只走陆地行（水面上只能种水生植物，打不到天上）
		if (air and not is_water(r)) or (not air and swimmer == is_water(r)):
			pool.append(r)
	if pool.is_empty():
		pool = active_rows
	return pool[rng.randi_range(0, pool.size() - 1)]

func _v2_setup() -> void:
	water_rows = Array(D.THEME_WATER.get(theme_idx, [])).filter(func(r): return active_rows.has(r))
	roof = D.ROOF_THEMES.has(theme_idx) and not demo
	snow = D.SNOW_THEMES.has(theme_idx) and not demo
	frost_t = randf_range(D.FROST_GAP[0], D.FROST_GAP[1]) + 8.0
	if level.has("grant") and not demo:
		var gid: String = level["grant"]
		if not autoplay:
			G.grant_plant(gid)

# 每 0.5 秒刷新一次光环：鼓舞金盏加速、炭火菊暖意、灯笼果照明
func _update_auras() -> void:
	lit_cells.clear()
	for r in ROWS:
		for c in COLS:
			var p = grid[r][c]
			if p != null:
				p.buff = 1.0
				p.warm = false
	for r in ROWS:
		for c in COLS:
			var p = grid[r][c]
			if p == null:
				continue
			if p.kind == "marigold" or p.kind == "ember" or p.kind == "lantern":
				for dr in range(-1, 2):
					for dc in range(-1, 2):
						var rr := r + dr
						var cc := c + dc
						if rr < 0 or rr >= ROWS or cc < 0 or cc >= COLS:
							continue
						if p.kind in ["lantern", "glowcap"]:
							lit_cells[Vector2i(cc, rr)] = true
							continue
						var q = grid[rr][cc]
						if q == null:
							continue
						if p.kind == "marigold" and q != p:
							q.buff = D.MARIGOLD_BOOST
						elif p.kind == "ember":
							q.warm = true

func is_lit(r: int, x: float) -> bool:
	if fog_clear_t > 0.0:
		return true
	var c := int((x - LAWN_X) / CW)
	return lit_cells.has(Vector2i(c, r))

# 寒潮：随机冻住一行植物（炭火菊身边的不会）
func _frost_wave(delta: float) -> void:
	frost_flash = maxf(0.0, frost_flash - delta)
	frost_t -= delta
	if frost_t > 2.0 and frost_t - delta <= 2.0:
		pass
	if frost_t <= 0.0:
		frost_t = randf_range(D.FROST_GAP[0], D.FROST_GAP[1])
		var rows := active_rows.filter(func(r): return grid[r].any(func(p): return p != null))
		if rows.is_empty():
			return
		frost_row = rows[rng.randi_range(0, rows.size() - 1)]
		frost_flash = 1.2
		var n := 0
		for p in grid[frost_row]:
			if p != null and p.freeze(D.FROST_TIME):
				n += 1
				spawn_fx("ice", p.body_pos(), Color(0.8, 0.95, 1.0))
		G.play("frost_wave", 0.05)
		_say("寒潮来袭！第 %d 行的植物被冻住了%s" % [frost_row + 1, "" if n > 0 else "（炭火菊护住了它们）"])

func freeze_all(p) -> void:
	freeze_flash = 1.0
	var nf := 0
	for e in enemies.duplicate():
		if e.dead or e.position.x > LAWN_X + CW * COLS + 40.0:
			continue
		e.take_damage(D.CRYSTAL_DMG, true, "freeze")
		e.hold(D.CRYSTAL_FREEZE, "ice")
		nf += 1
		spawn_fx("ice", e.hit_point(), Color(0.8, 0.95, 1.0))
	if nf >= 8 and not demo and not autoplay:
		G.unlock_ach("freeze_8")
	spawn_fx("ring", p.position + Vector2(0, 30), Color(0.75, 0.95, 1.0))
	G.play("crystal", 0.02)
	add_shake(0.25, 5.0)
	G.hitstop(0.06)
	remove_plant(p)

func blow(p) -> void:
	wind_t = 1.2
	fog_clear_t = 15.0
	var n := 0
	for e in enemies.duplicate():
		if e.dead:
			continue
		if e.is_air() and not e.is_boss():
			n += 1
			e.leaving = false
			var tw: Tween = e.create_tween()
			tw.tween_property(e, "position", e.position + Vector2(700, -260), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(e, "rotation", 6.0, 0.9)
			e.dead = true
			enemies.erase(e)
			tw.tween_callback(e.queue_free)
		elif not e.under and not e.submerged:
			e.kb_left += D.FAN_PUSH * (0.25 if e.is_boss() else 1.0)
	if n >= 3 and not demo and not autoplay:
		G.unlock_ach("fan_3")
	for i in 8:
		spawn_fx("leaves", Vector2(LAWN_X + randf_range(0, CW * COLS), LAWN_Y + randf_range(0, CH * ROWS)), Color(0.6, 0.85, 0.4))
	G.play("fan_gust", 0.02)
	remove_plant(p)

# 棱镜花：光束穿透整行（屋脊会挡住）
func prism_beam(p) -> void:
	var x0: float = p.muzzle().x
	var x1 := LAWN_X + CW * COLS + 30.0
	if ridge_blocks(p.position.x):
		x1 = ridge_x()
	for e in enemies.duplicate():
		if e.row == p.row and e.ground_ok() and e.position.x > p.position.x - 10.0 and e.position.x < x1:
			var k: bool = e.take_damage(D.PRISM_DMG, false, "beam")
			hit_fx("beam", e.hit_point(), D.PRISM_DMG, k)
	var b = spawn_fx("beam", p.muzzle())
	b.amount = x1 - x0
	G.play("prism_beam", 0.05)

func puff_cloud_check(p) -> bool:
	for e in enemies:
		if e.row == p.row and not e.dead and not e.under and not e.high and not e.submerged and e.position.x > p.position.x - 10.0 and e.position.x < p.position.x + CW * D.PUFFBALL_RANGE:
			return true
	return false

func puff_cloud(p) -> void:
	for e in enemies.duplicate():
		if e.row == p.row and not e.dead and not e.under and not e.high and not e.submerged and e.position.x > p.position.x - 10.0 and e.position.x < p.position.x + CW * D.PUFFBALL_RANGE:
			var k: bool = e.take_damage(D.PUFFBALL_DMG, false, "gas")
			hit_fx("gas", e.hit_point(), D.PUFFBALL_DMG, k)
	var c = spawn_fx("cloud", p.muzzle())
	c.amount = CW * D.PUFFBALL_RANGE
	G.play("puff_cloud", 0.05)

func caltrop_check(p) -> bool:
	for e in enemies:
		if e.row == p.row and not e.dead and not e.is_air() and absf(e.position.x - p.position.x) < 36.0:
			return true
	return false

func caltrop_drag(p) -> void:
	for e in enemies.duplicate():
		if e.row == p.row and not e.dead and not e.is_air() and absf(e.position.x - p.position.x) < 36.0:
			if e.hp > 400.0 and not demo and not autoplay:
				G.unlock_ach("caltrop_boss")
			if e.is_boss():
				e.take_damage(D.CALTROP_BOSS_DMG, false, "blast")
			else:
				e.take_damage(99999.0, false, "blast")
			break
	spawn_fx("splash", p.position + Vector2(0, 26), Color(0.6, 0.85, 1.0))
	spawn_fx("splash", p.position + Vector2(10, 20), Color(0.8, 0.95, 1.0))
	G.play("caltrop", 0.05)
	remove_plant(p)

func shoot_net(p, tgt) -> void:
	var b = ProjS.new()
	b.kind = "net"
	b.game = self
	b.row = p.row
	b.dmg = D.NETFERN_DMG
	b.target = tgt
	b.position = p.muzzle()
	b.vel = Vector2(140, -380)
	b.life = 3.0
	b.z_index = 295
	world.add_child(b)
	G.play("net_shoot", 0.06)

func net_hit(b, e) -> void:
	var k: bool = e.take_damage(b.dmg, false, "spine")
	if not k:
		e.ground_it()
	spawn_fx("web", b.position)
	G.play("web_land", 0.05, 1.2)

# 荨麻毯：扎伤站在上面的害虫（地下的也能扎到）
func nettle_tick(p) -> bool:
	var any := false
	for e in enemies.duplicate():
		if e.row == p.row and not e.dead and not e.high and not e.submerged and absf(e.position.x - p.position.x) < 52.0:
			var k: bool = e.take_damage(D.NETTLE_DMG, false, "thorn")
			hit_fx("thorn", e.pt("body") + Vector2(0, 16), D.NETTLE_DMG, k)
			any = true
	if any:
		G.play("nettle", 0.3)
	return any

# 犀牛甲、推雪球甲虫碾过地上的荨麻毯 / 爆浆莓
func crush_flat(e) -> void:
	var c := int((e.position.x - 30.0 - LAWN_X) / CW)
	if c < 0 or c >= COLS:
		return
	var p = grid[e.row][c]
	if p != null and (p.kind == "nettle" or (p.kind == "berry" and not p.armed)) and absf(p.position.x - e.position.x) < 40.0:
		spawn_fx("dust", p.position + Vector2(0, 20))
		G.play("hit_blunt", 0.05, 0.7)
		remove_plant(p, true)

func snare_target(p):
	var best = null
	for e in enemies:
		if e.row == p.row and e.ground_ok() and e.hold_t <= 0.0 and e.position.x > p.position.x - 10.0 and e.position.x < p.position.x + CW * D.SNARE_RANGE:
			if best == null or e.position.x < best.position.x:
				best = e
	return best

func snare(p, e) -> void:
	e.hold(D.SNARE_TIME, "root")
	var k: bool = e.take_damage(D.SNARE_DMG, false, "lash")
	hit_fx("lash", e.pt("body") + Vector2(0, 16), D.SNARE_DMG, k)
	var w = spawn_fx("whip", p.muzzle())
	w.amount = maxf(0.5, (e.position.x - p.position.x) / 90.0)
	G.play("snare", 0.05)

func burrking_has_target(p) -> bool:
	for dr in [-1, 0, 1]:
		var r: int = p.row + dr
		if active_rows.has(r) and enemy_ahead(r, p.position.x):
			return true
	return false

func burrking_fire(p) -> void:
	for dr in [-1, 0, 1]:
		var r: int = p.row + dr
		if not active_rows.has(r):
			continue
		var b = ProjS.new()
		b.kind = "seed"
		b.game = self
		b.row = r
		b.dmg = D.SEED_DMG
		b.origin_x = p.position.x
		b.position = p.muzzle() + Vector2(0, float(dr) * 6.0)
		b.aim_y = row_aim_y(r, b.position.x)
		b.y_speed = 520.0 if dr != 0 else 260.0
		b.z_index = r * 10 + 6
		world.add_child(b)
	spawn_fx("muzzle", p.muzzle(), Color(0.85, 0.55, 0.95))
	G.play("burrking", 0.06)

func lob_land_target(b):
	var e = null
	for c in enemies:
		if c.row == b.row and not c.dead and (c.ground_ok() or (c.is_boss() and c.high)) and absf(c.position.x - b.position.x) < 28.0 * maxf(c.size_mul, 0.8):
			if e == null or c.position.x < e.position.x:
				e = c
	if e == null:
		for c in enemies:
			if c.row == b.row and not c.dead and (c.ground_ok() or (c.is_boss() and c.high)) and absf(c.position.x - b.position.x) < 60.0:
				e = c
				break
	return e

# 石榴炮 / 橡果 / 日球落地
func lob2_land(b) -> void:
	var e = lob_land_target(b)
	var cx: float = b.position.x if e == null else e.position.x
	match b.kind:
		"acorn":
			if e != null and e.kind == "leafbug":
				_umbrella_block(e, b.position)
			elif e != null:
				var k: bool = e.take_damage(b.dmg, false, "cone", 6.0)
				hit_fx("cone", e.hit_point(), b.dmg, k)
				G.play("acorn_thunk", 0.05)
			else:
				spawn_fx("dust", b.position + Vector2(0, 10), Color(0.7, 0.5, 0.3))
		"pome":
			spawn_fx("boom", Vector2(cx, b.position.y), Color(0.95, 0.25, 0.3))
			G.play("pome_burst", 0.05)
			for c in enemies.duplicate():
				if c.dead or absi(c.row - b.row) > 1 or not (c.ground_ok() or (c.is_boss() and c.high)) or c.kind == "leafbug":
					continue
				if absf(c.position.x - cx) < CW * 1.0:
					var dmg: float = b.dmg if c == e else D.POME_SPLASH
					var k2: bool = c.take_damage(dmg, false, "cone", 6.0)
					hit_fx("pome", c.hit_point(), dmg, k2)
			if e != null and e.kind == "leafbug":
				_umbrella_block(e, b.position)
		"sun":
			spawn_fx("boom", Vector2(cx, b.position.y), Color(1.0, 0.75, 0.25))
			spawn_fx("fire", Vector2(cx, b.position.y + 10))
			add_shake(0.35, 8.0)
			G.play("corona_blast")
			for c in enemies.duplicate():
				if c.dead or absi(c.row - b.row) > 1 or c.under or c.submerged:
					continue
				if absf(c.position.x - cx) < CW * D.CORONA_R:
					var k3: bool = c.take_damage(D.CORONA_DMG, false, "sun", 10.0)
					record_dmg(b.src_plant, D.CORONA_DMG, k3)
					hit_fx("fire", c.hit_point(), D.CORONA_DMG, k3)
		"mortar":
			spawn_fx("boom", Vector2(cx, b.position.y), Color(1.0, 0.55, 0.18))
			G.play("pome_burst", 0.05)
			for c in enemies.duplicate():
				if c.dead or absi(c.row - b.row) > 1 or c.under or c.submerged:
					continue
				if absf(c.position.x - cx) < CW * 1.3:
					var dm: float = b.dmg if c == e else 50.0
					var km: bool = c.take_damage(dm, false, "cone", 10.0)
					record_dmg(b.src_plant, dm, km)
					hit_fx("pome", c.hit_point(), dm, km)
		"frostbell":
			spawn_fx("boom", Vector2(cx, b.position.y), Color(0.65, 0.92, 1.0))
			G.play("shoot_ice", 0.05)
			for c in enemies.duplicate():
				if c.dead or absi(c.row - b.row) > 1 or c.under or c.submerged:
					continue
				if absf(c.position.x - cx) < CW * 1.35:
					var kf: bool = c.take_damage(b.dmg, true, "ice", 4.0)
					record_dmg(b.src_plant, b.dmg, kf)
					hit_fx("ice", c.hit_point(), b.dmg, kf)

func cricket_chirp(e) -> void:
	for o in enemies:
		if not o.dead and o != e and o.position.distance_to(e.position) < D.CRICKET_RANGE:
			o.boost_t = 4.0
	G.play("cricket", 0.2)

func shepherd_herd(e) -> void:
	for i in 2:
		var r: int = e.row
		var x: float = e.position.x + 40.0 + float(i) * 30.0
		_spawn_one("aphid", r, x)
	spawn_fx("dust", e.position + Vector2(40, 30))
	G.play("shepherd", 0.3)

func cicada_screech(e) -> void:
	var c := int((e.position.x - LAWN_X) / CW)
	var n := 0
	for dr in range(-1, 2):
		for dc in range(-2, 1):
			var rr: int = e.row + dr
			var cc := c + dc
			if rr < 0 or rr >= ROWS or cc < 0 or cc >= COLS:
				continue
			var p = grid[rr][cc]
			if p != null:
				p.daze(D.CICADA_STUN)
				n += 1
	G.play("cicada", 0.3)

func eggfly_drop(e) -> void:
	_spawn_one("maggot", e.row, e.position.x)
	var m = enemies[enemies.size() - 1]
	m.hop_y = -70.0
	spawn_fx("pop", e.position + Vector2(0, -30), Color(1, 0.95, 0.85))
	G.play("eggfly", 0.2)

func snowmoth_pass(e) -> void:
	var c := int((e.position.x - LAWN_X) / CW)
	if c < 0 or c >= COLS:
		return
	var p = grid[e.row][c]
	if p != null and not e.frozen_plants.has(p) and absf(p.position.x - e.position.x) < 30.0:
		e.frozen_plants.append(p)
		if p.freeze(D.FROST_TIME):
			spawn_fx("ice", p.body_pos(), Color(0.8, 0.95, 1.0))
			G.play("snowmoth", 0.1)

func dung_crush(e, p) -> void:
	if D.HEAVY_PLANTS.has(p.kind):
		p.take_damage(D.SNOWBALL_CRUSH)
	else:
		p.take_damage(99999.0)
	e.shield = 0.0
	spawn_fx("shards", e.position + Vector2(-50, 10), Color(0.95, 0.97, 1.0))
	spawn_fx("dust", e.position + Vector2(-50, 30), Color(0.95, 0.97, 1.0))
	G.play("dung", 0.05)
	add_shake(0.2, 5.0)

func rhino_ram(e, p) -> void:
	p.take_damage(D.RHINO_RAM)
	spawn_fx("ring", p.position + Vector2(20, 30), Color(0.85, 0.7, 0.45))
	G.play("rhino", 0.05)
	add_shake(0.2, 5.0)

# 首领血量到阈值：进入下一阶段
func boss_hp_check(e) -> void:
	var r: float = e.hp / maxf(1.0, e.max_hp)
	if not e.boss_enraged and r <= 0.5:
		e.boss_enraged = true
		e.speed *= 1.28
		boss_rage_flash = 1.0
		var bnm := str(D.ENEMIES[e.kind]["name"])
		_show_banner("%s 进入狂暴阶段！" % bnm, Color(1.0, 0.35, 0.2), 1.9, "移速与技能全面强化 · 掉落黄金花蜜！")
		G.play("boss_phase", 0.05)
		G.play("boss_stomp", 0.1)
		add_shake(0.55, 11.0)
		spawn_nectar(e.position + Vector2(-20, 0))
	if e.kind == "longhorn":
		if e.phase == 1 and r < 0.6:
			e.set_phase(2)
			spawn_fx("shards", e.hit_point(), Color(0.8, 0.8, 0.85))
			_show_banner("天牛将军的盔甲碎了！它飞起来了", Color(1, 0.8, 0.3), 1.8, "地面子弹打不到它，用抛射和对空攻击！")
			G.play("boss_phase")
			add_shake(0.4, 9.0)
		elif e.phase == 2 and r < 0.25:
			e.set_phase(3)
			_show_banner("天牛将军落地狂暴了！", Color(1, 0.4, 0.3), 1.6)
			G.play("boss_phase")
			add_shake(0.5, 10.0)
			G.play("boss_stomp")
	elif e.kind == "termqueen":
		if e.phase == 1 and r < 0.66:
			e.set_phase(2)
			_show_banner("白蚁女王钻进了地下！", Color(1, 0.8, 0.3), 1.6, "她会从别的行钻出来")
			G.play("boss_phase")
		elif e.phase == 2 and r < 0.33:
			e.set_phase(3)
			_show_banner("白蚁女王狂暴了！", Color(1, 0.4, 0.3), 1.6, "她开始不停地产卵")
			G.play("boss_phase")
			add_shake(0.5, 10.0)
			G.play("boss_stomp")
	elif e.kind in ["boss_mantis", "boss_crab", "boss_moth", "boss_beetle", "boss_centipede"]:
		var nm := str(D.ENEMIES[e.kind]["name"])
		if e.phase == 1 and r < 0.65:
			e.set_phase(2)
			_show_banner("%s进入二阶段！" % nm, Color(1, 0.78, 0.25), 1.8, "小心它的阶段技能！")
			G.play("boss_phase")
			add_shake(0.45, 9.0)
		elif e.phase == 2 and r < 0.30:
			e.set_phase(3)
			_show_banner("%s狂暴了！" % nm, Color(1, 0.35, 0.28), 1.8, "全力集火击败它！")
			G.play("boss_phase")
			add_shake(0.55, 11.0)
			G.play("boss_stomp")

func longhorn_bomb(e) -> void:
	var cands := []
	for r in active_rows:
		for p in grid[r]:
			if p != null and not D.INSTANT.has(p.kind):
				cands.append(p)
	if cands.is_empty():
		return
	var p = cands[rng.randi_range(0, cands.size() - 1)]
	var b = ProjS.new()
	b.kind = "bomb"
	b.game = self
	b.row = p.row
	b.start = e.hit_point()
	b.position = b.start
	b.target = p
	b.target_pos = p.body_pos()
	b.flight = 0.9
	b.z_index = 296
	world.add_child(b)
	G.play("longhorn_bomb", 0.05)

func bomb_land(b) -> void:
	spawn_fx("boom", b.target_pos, Color(0.6, 0.4, 0.3))
	G.play("boom_small", 0.05, 0.8)
	add_shake(0.15, 4.0)
	if b.target != null and is_instance_valid(b.target) and grid[b.target.row][b.target.col] == b.target:
		b.target.take_damage(150.0)

func queen_resurface(e) -> void:
	var rows := active_rows.filter(func(r): return r != e.row and not is_water(r))
	if rows.is_empty():
		return
	e.row = rows[rng.randi_range(0, rows.size() - 1)]
	e.position = Vector2(minf(e.position.x + CW * 1.5, LAWN_X + CW * COLS - 20.0), row_y(e.row))
	e.z_index = e.row * 10 + 4
	spawn_fx("dust", e.position + Vector2(0, 30))
	G.play("emerge", 0.05, 0.7)
	add_shake(0.25, 6.0)

func queen_eggs(e) -> void:
	for i in 2:
		var r := random_row()
		if is_water(r):
			continue
		_spawn_one("maggot", r, e.position.x + randf_range(-40, 60))
	G.play("queen_eggs", 0.1)

func _v2_tick(delta: float) -> void:
	aura_t -= delta
	if aura_t <= 0.0:
		aura_t = 0.5
		_update_auras()
	fog_clear_t = maxf(0.0, fog_clear_t - delta)
	freeze_flash = maxf(0.0, freeze_flash - delta)
	wind_t = maxf(0.0, wind_t - delta)
	for k in card_flash.keys():
		card_flash[k] = maxf(0.0, float(card_flash[k]) - delta)
	if snow:
		_frost_wave(delta)

# ---------------- 主循环 ----------------
var fx_demo_t := 0.0
func _fx_demo(delta: float) -> void:
	fx_demo_t -= delta
	if fx_demo_t > 0.0:
		return
	fx_demo_t = 1.2
	spawn_fx("boom", cell_center(1, 6))
	var b = spawn_fx("bolt", Vector2.ZERO)
	b.pts = PackedVector2Array([cell_center(3, 1) + Vector2(0, -30), cell_center(3, 4), cell_center(2, 6), cell_center(4, 7)])
	b._jag()
	var w = spawn_fx("whip", cell_center(0, 1) + Vector2(6, -34))
	w.amount = 2.2
	spawn_fx("fire", cell_center(4, 3))
	spawn_fx("spark", cell_center(2, 3))
	# v1.2：逐帧特效演示（爆浆、跺地）
	spawn_fx("boom", cell_center(3, 7) + Vector2(0, 16), Color(0.9, 0.25, 0.5))
	if not (G.fx_tex.get("stomp", []) as Array).is_empty():
		var st = spawn_fx("sheet", cell_center(4, 1) + Vector2(60, 30))
		st.sheet = "stomp"
		st.sheet_scale = 0.75
		st.dur = 10.0 / 15.0

func _ensure_ambient() -> void:
	if ambient_init:
		return
	ambient_init = true
	var n := int(round(18.0 * maxf(0.25, G.quality_ambient_mul())))
	for i in n:
		ambient_pts.append({"p": Vector2(randf_range(80, 1200), randf_range(120, 680)), "v": Vector2(randf_range(-12, 12), randf_range(-8, 8)), "a": randf() * TAU, "r": randf_range(1.5, 3.5), "ph": randf() * TAU})

func _tick_ambient(delta: float) -> void:
	if G.quality_ambient_mul() <= 0.001:
		return
	_ensure_ambient()
	var th := theme_idx
	for p in ambient_pts:
		match th:
			5:  # 荷塘：水波光点缓慢上下
				p["ph"] = float(p["ph"]) + delta * 1.6
				p["p"].y += sin(float(p["ph"])) * 8.0 * delta
				p["p"].x += 6.0 * delta
			6:  # 竹林雾：横向慢漂
				p["p"].x += (18.0 + float(p["r"])) * delta
				p["p"].y += sin(float(p["a"])) * 4.0 * delta
			8:  # 冬雪：下落
				p["p"].y += (28.0 + float(p["r"]) * 6.0) * delta
				p["p"].x += sin(float(p["ph"])) * 12.0 * delta
				p["ph"] = float(p["ph"]) + delta
			7:  # 屋顶：尘埃上浮
				p["p"].y -= (10.0 + float(p["r"])) * delta
				p["p"].x += sin(float(p["ph"])) * 8.0 * delta
			_:  # 默认风吹草屑
				p["p"].x += (22.0 + theme_idx * 2.0) * delta * (1.0 if th < 3 else 0.6)
				p["p"].y += sin(float(p["ph"])) * 6.0 * delta
				p["ph"] = float(p["ph"]) + delta * 2.0
		if p["p"].x > 1280: p["p"].x = -10
		if p["p"].x < -20: p["p"].x = 1270
		if p["p"].y > 720: p["p"].y = 100
		if p["p"].y < 80: p["p"].y = 700

func _draw_ambient() -> void:
	var mul := G.quality_ambient_mul()
	if mul <= 0.001:
		return
	_ensure_ambient()
	var th := theme_idx
	for p in ambient_pts:
		var col := Color(1, 1, 1, 0.22)
		match th:
			5: col = Color(0.7, 0.9, 1.0, 0.28)
			6: col = Color(0.75, 0.85, 0.8, 0.16)
			8: col = Color(0.95, 0.97, 1.0, 0.55)
			7: col = Color(0.9, 0.85, 0.7, 0.18)
			3, 4, 9: col = Color(0.85, 0.9, 1.0, 0.12)
			_: col = Color(0.55, 0.75, 0.35, 0.2)
		draw_circle(p["p"], float(p["r"]) * (0.85 + 0.15 * mul), Color(col.r, col.g, col.b, col.a * mul))

func _process(delta: float) -> void:
	_tick_ambient(delta)
	if G.dev and G.has_arg("--fx-demo"):
		_fx_demo(delta)
	queue_redraw()
	dews = dews.filter(func(d): return is_instance_valid(d))
	_tick_nectar(delta)
	nectar_burst_flash = maxf(0.0, nectar_burst_flash - delta * 1.4)
	boss_intro_t = maxf(0.0, boss_intro_t - delta)
	boss_rage_flash = maxf(0.0, boss_rage_flash - delta * 1.2)
	if G.auto_dew and tut == null:
		for d in dews:
			if d.can_auto():
				d.collect(DEW_POS)
				G.play("collect", 0.08)
	base_off = G.off()
	if ui != null:
		ui.position = base_off
	if shake > 0.0 and G.shake_on:
		shake = maxf(0.0, shake - delta)
		position = base_off + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake_amp * minf(1.0, shake / 0.3)
	else:
		shake = maxf(0.0, shake - delta)
		position = base_off
	dew_bump = maxf(0.0, dew_bump - delta * 4.0)
	if demo and G.has_arg("--demo-new") and state == "play":
		demo_spawn_t -= delta
		if demo_spawn_t <= 0.0:
			demo_spawn_t = 3.0
			var pool := ["caterpillar", "moth", "ladybug", "spider", "ant", "beetle"]
			spawn_enemy(pool[randi() % pool.size()], randi() % ROWS)
	msg_t = maxf(0.0, msg_t - delta)
	_update_ghost()
	if end_t > 0.0:
		end_t -= delta
		if end_t <= 0.0:
			_show_end_panel()
	if state == "intro":
		intro_t -= delta
		if intro_t <= 1.0 and intro_t + delta > 1.0:
			_show_banner("准备——开始种植！", Color(0.7, 1, 0.5), 0.9)
		if intro_t <= 0.0:
			state = "play"
			if level_idx == 0 and not G.tut_done and not demo and not autoplay and not G.has_arg("--no-tut"):
				_start_tutorial()
		return
	if state != "play":
		return
	if autoplay:
		_autoplay(delta)
	for id in cd.keys():
		cd[id] = maxf(0.0, float(cd[id]) - delta * (2.0 if weather == "pollen" else 1.0))
	if conveyor:
		_belt(delta)
	sky_t -= delta
	if sky_t <= 0.0 and not no_sky:
		var night: bool = is_night()
		var gap: Array = D.SKY_DEW_GAP_NIGHT if night else D.SKY_DEW_GAP
		sky_t = randf_range(gap[0], gap[1]) / float(level.get("sky_mul", 1.0)) / (2.6 if weather == "sun" else 1.0)
		spawn_dew(Vector2(randf_range(LAWN_X + 40, LAWN_X + CW * COLS - 40), 110), D.DEW_VALUE, true)
	_v2_tick(delta)
	if fun_mode == "weather":
		_weather_tick(delta)
	if tut_freeze:
		return
	if wave_idx < waves.size():
		wave_timer -= delta
		var alive_hp := 0.0
		for e in enemies:
			alive_hp += maxf(0.0, e.hp)
		var cleared_early: bool = wave_idx > 0 and spawn_queue.is_empty() and alive_hp < wave_hp * 0.3 and wave_timer < 26.0
		if wave_timer <= 0.0 or cleared_early:
			_start_wave()
	if not spawn_queue.is_empty():
		spawn_t -= delta
		if spawn_t <= 0.0:
			var k: String = spawn_queue.pop_front()
			spawn_enemy(k, pick_row(k))
			spawn_t = randf_range(0.3, 0.9) if waves[wave_idx - 1]["big"] else randf_range(0.8, 2.2)
	# v2.4.1：沙盒演武没有波次，绝不按“波次清空”判定通关
	if not sandbox and wave_idx >= waves.size() and spawn_queue.is_empty() and enemies.is_empty():
		_win()

# 传送带：定时送来植物
func _belt(delta: float) -> void:
	belt_scroll += delta * 40.0
	belt_t -= delta
	if belt_t > 0.0:
		return
	belt_t = float(level.get("belt_gap", 5.0)) * randf_range(0.85, 1.15)
	if cards.size() >= 8:
		return
	var total := 0
	for be in level["belt"]:
		total += int(be[1])
	var pick := rng.randi_range(1, total)
	for be in level["belt"]:
		pick -= int(be[1])
		if pick <= 0:
			cards.append(be[0])
			break
	_setup_cards()
	G.play("pop", 0.1, 1.3)

func _update_ghost() -> void:
	if state == "play" and selected != "" and selected != "shovel" and hover.x >= 0 and can_place(selected, hover.y, hover.x) == "":
		if ghost.kind != selected:
			ghost.setup(selected)
			ghost.fuse = -1.0
		ghost.visible = true
		ghost.position = cell_center(hover.y, hover.x)
	else:
		ghost.visible = false

# ---------------- 战斗查询 ----------------
func plant_in_front(r: int, x: float, include_flat: bool = false):
	for p in grid[r]:
		if p == null or D.INSTANT.has(p.kind):
			continue
		if D.FLAT_PLANTS.has(p.kind) and not include_flat:
			continue
		if p != null and not (p.kind == "berry" and p.armed) and x - 34.0 < p.position.x + 30.0 and x > p.position.x - 10.0:
			return p
	return null

# 抛射植物的目标：不受屋脊阻挡，还能打到低飞的首领
func lob_target(r: int, x: float):
	var best = null
	for e in enemies:
		if e.row == r and (e.ground_ok() or (e.is_boss() and e.high and not e.dead)) and e.position.x > x - 10.0 and e.position.x < LAWN_X + CW * COLS + 10.0:
			if best == null or e.position.x < best.position.x:
				best = e
	return best

func enemy_ahead(r: int, x: float) -> bool:
	return first_enemy_ahead(r, x) != null

func first_enemy_ahead(r: int, x: float, skip_trapped: bool = false, include_sub: bool = false):
	var best = null
	var xmax := LAWN_X + CW * COLS + 10.0
	if ridge_blocks(x):
		xmax = ridge_x() + 20.0
	for e in enemies:
		if skip_trapped and (e.trap_t > 0.0 or e.is_boss()):
			continue
		if e.row == r and (e.ground_ok() or (include_sub and e.submerged and not e.dead)) and e.position.x < xmax and e.position.x > x - 10.0 and e.position.x < LAWN_X + CW * COLS + 10.0:
			if best == null or e.position.x < best.position.x:
				best = e
	return best

const SHOOT_SND := {"water": "shoot_water", "ember": "shoot_ember", "seed": "shoot_seed", "ice": "shoot_ice", "spore": "shoot_spore", "needle": "shoot_needle", "bubble": "shoot_bubble"}

# 直线子弹的瞄准高度：这一行前方最近害虫的身体中心；没有害虫就用这一行害虫身体的平均高度
func row_aim_y(r: int, x: float, skip_trapped: bool = false) -> float:
	var best = null
	for e in enemies:
		if e.row == r and e.ground_ok() and e.position.x > x - 10.0 and (not skip_trapped or e.trap_t <= 0.0):
			if best == null or e.position.x < best.position.x:
				best = e
	if best != null:
		return best.hit_point().y
	return LAWN_Y + CH * (float(r) + 0.5) - 20.0

func enemy_hit_at(r: int, x: float, skip_trapped: bool = false, include_sub: bool = false):
	var best = null
	for e in enemies:
		if skip_trapped and e.trap_t > 0.0:
			continue
		if e.row == r and (e.ground_ok() or (include_sub and e.submerged and not e.dead)) and absf(e.position.x - x) < 28.0 * maxf(e.size_mul, 0.8):
			if best == null or e.position.x < best.position.x:
				best = e
	return best

func enemy_in_reach(r: int, x: float, reach: float) -> bool:
	for e in enemies:
		if e.row == r and e.ground_ok() and e.position.x > x - 20.0 and e.position.x < x + reach and e.position.x < LAWN_X + CW * COLS + 20.0:
			return true
	return false

func bee_target(from: Vector2):
	var best = null
	var bd := INF
	for e in enemies:
		if e.dead or e.under or e.submerged or e.cloaked or e.burrow_t >= 0.0 or e.position.x > LAWN_X + CW * COLS + 20.0:
			continue
		var d: float = from.distance_squared_to(e.position) + (40000.0 if e.trap_t > 0.0 else 0.0)
		if d < bd:
			bd = d
			best = e
	return best

func plant_for_web(r: int, x: float):
	var best = null
	for p in grid[r]:
		if p != null and not D.INSTANT.has(p.kind) and not D.FLAT_PLANTS.has(p.kind) and p.webbed <= 0.0 and p.position.x < x - 20.0 and x - p.position.x < CW * D.WEB_RANGE_COLS:
			if best == null or p.position.x > best.position.x:
				best = p
	return best

const DEATH_COL := {"strider": Color(0.6, 0.65, 0.75), "diver": Color(0.45, 0.6, 0.4), "cutworm": Color(0.7, 0.62, 0.55), "hornet": Color(1.0, 0.8, 0.2), "eggfly": Color(0.3, 0.75, 0.6), "maggot": Color(0.95, 0.93, 0.85), "clicker": Color(0.7, 0.45, 0.35), "tortoise": Color(0.9, 0.75, 0.3), "slug": Color(0.9, 0.75, 0.45), "slug_m": Color(0.9, 0.75, 0.45), "slug_s": Color(0.9, 0.75, 0.45), "cricket": Color(0.55, 0.4, 0.3), "shepherd": Color(0.75, 0.55, 0.5), "tiger": Color(0.3, 0.75, 0.6), "rhino": Color(0.5, 0.4, 0.35), "cicada": Color(0.55, 0.75, 0.45), "termite": Color(0.95, 0.9, 0.8), "stick": Color(0.65, 0.7, 0.45), "dung": Color(0.45, 0.4, 0.6), "mantis": Color(0.5, 0.85, 0.5), "snowmoth": Color(0.95, 0.97, 1.0), "balloon": Color(0.9, 0.9, 0.95), "stag": Color(0.6, 0.4, 0.3), "longhorn": Color(0.5, 0.55, 0.7), "termqueen": Color(0.95, 0.85, 0.7), "snail": Color(0.95, 0.6, 0.25), "ant": Color(0.8, 0.3, 0.2), "beetle": Color(0.3, 0.6, 0.4), "hopper": Color(0.5, 0.8, 0.3), "weevil": Color(0.75, 0.55, 0.35), "king": Color(1.0, 0.8, 0.2), "caterpillar": Color(0.45, 0.8, 0.3), "caterpillar_small": Color(0.65, 0.9, 0.4), "moth": Color(0.7, 0.6, 0.85), "ladybug": Color(0.95, 0.25, 0.2), "spider": Color(0.55, 0.4, 0.3)}

func on_enemy_dead(e) -> void:
	enemies.erase(e)
	if not demo and (e.nectar_carrier or e.is_boss()):
		spawn_nectar(e.position)
	if not demo and not autoplay:
		G.stat_add("kills")
		if e.kind == "thief" and e.carry != "":
			G.unlock_ach("thief_stop")
		if e.kind == "mole" and berry_popping:
			G.unlock_ach("berry_mole")
	var big: bool = ["beetle", "weevil", "ladybug", "spider", "king", "rhino", "stag", "tortoise", "dung", "slug", "longhorn", "termqueen"].has(e.kind)
	var fx = spawn_fx("death", e.position + Vector2(0, 10.0 + e.hop_y), DEATH_COL.get(e.kind, Color.WHITE))
	fx.amount = e.size_mul * (1.3 if big else 1.0)
	G.play("die_big" if big else "die", 0.05)
	if big:
		G.hitstop(0.05)
	if e.kind == "caterpillar":
		G.play("split", 0.05)
		for s in [-1.0, 1.0]:
			spawn_enemy("caterpillar_small", e.row, e.position.x + s * 22.0)
		spawn_fx("splash", e.position + Vector2(0, 20))
	if e.kind == "slug" or e.kind == "slug_m":
		G.play("slug", 0.05)
		var child := "slug_m" if e.kind == "slug" else "slug_s"
		for sg in [-1.0, 1.0]:
			_spawn_one(child, e.row, e.position.x + sg * 24.0)
		spawn_fx("splash", e.position + Vector2(0, 20), Color(0.85, 0.75, 0.5))
	if e.kind == "balloon":
		# 气球被打爆：吊着的蚜虫掉下来
		_spawn_one("aphid", e.row, e.position.x)
		var a = enemies[enemies.size() - 1]
		a.hop_y = -60.0
	if e.kind == "termqueen" and not demo and not autoplay:
		G.unlock_ach("ch10")
	if e == boss:
		boss = null
		add_shake(0.6, 12.0)
		G.hitstop(0.12)
		G.play("boom")
		var bn: String = D.ENEMIES[e.kind]["name"]
		if level.get("mini", false):
			_show_banner("%s受伤逃跑了！" % bn, Color(1, 0.85, 0.3), 1.6, "它还会回来的……")
		else:
			_show_banner("击败了%s！" % bn, Color(1, 0.9, 0.4), 2.0)

func enemy_reached_end(e) -> void:
	if autoplay:
		var rowp := []
		for c in D.COLS:
			var pp = grid[e.row][c]
			rowp.append(pp.kind if pp != null else "-")
		print("BREACH wave=", wave_idx, " kind=", e.kind, " row=", e.row, " water=", is_water(e.row), " row_plants=", ",".join(rowp))
	var m = mowers[e.row]
	if m != null and is_instance_valid(m):
		if not m.running:
			carts_used += 1
		m.trigger()
	elif e.position.x < LAWN_X - 40.0:
		if sandbox:
			enemies.erase(e)
			if boss == e:
				boss = null
			e.queue_free()
		else:
			_lose()

func mower_sweep(m) -> void:
	for e in enemies.duplicate():
		if e.row == m.row and not e.dead and absf(e.position.x - m.position.x) < 50.0:
			if e.take_damage(D.MOWER_KING_DMG if e.kind == "king" else D.MOWER_DMG, false, "mower", 30.0):
				spawn_fx("splash", e.position + Vector2(0, 10))

# ---------------- 植物动作 ----------------
func shoot(p, kind: String, dmg_override: float = -1.0) -> void:
	var b = ProjS.new()
	b.kind = kind
	b.game = self
	b.row = p.row
	b.src_plant = p.kind
	if kind == "ricochet":
		b.bounces = 3
	b.dmg = D.SEED_DMG if kind == "seed" else (D.ICE_DMG if kind == "ice" else D.BUBBLE_DMG)
	if dmg_override >= 0.0:
		b.dmg = dmg_override
	b.origin_x = p.position.x
	if kind == "spore":
		b.range_left = CW * D.GLOW_RANGE + 20.0
	b.position = p.muzzle()
	b.aim_y = row_aim_y(p.row, b.position.x, kind == "bubble")
	b.z_index = p.row * 10 + 6
	world.add_child(b)
	var mc := Color(0.85, 0.55, 0.95)
	if kind == "ice":
		mc = Color(0.75, 0.95, 1.0)
	elif kind == "bubble" or kind == "spore":
		mc = Color(0.7, 0.88, 1.0)
	elif kind == "needle":
		mc = Color(1, 1, 0.85)
	elif kind == "water":
		mc = Color(0.6, 0.85, 1.0)
	elif kind == "ember":
		mc = Color(1.0, 0.6, 0.25)
	spawn_fx("muzzle", b.position, mc)
	G.play(SHOOT_SND.get(kind, "shoot_seed"), 0.06, 1.15 if p.kind == "thistle" else 1.0)

func lob(p, tgt, kind: String = "puff") -> void:
	var b = ProjS.new()
	b.kind = kind
	b.game = self
	b.row = p.row
	b.dmg = D.PUFF_DMG if kind == "puff" else D.CONE_DMG
	if kind == "acorn":
		b.dmg = D.ACORN_DMG
	elif kind == "pome":
		b.dmg = D.POME_DMG
	elif kind == "sun":
		b.dmg = D.CORONA_DMG
		b.flight = 1.3
	elif kind == "mortar":
		b.dmg = 95.0
		b.flight = 1.25
	elif kind == "frostbell":
		b.dmg = 42.0
		b.flight = 1.05
	b.src_plant = p.kind
	b.start = p.muzzle()
	b.position = b.start
	b.target = tgt
	b.target_x = tgt.position.x
	if kind != "sun":
		b.flight = 1.0
	b.z_index = p.row * 10 + 8
	world.add_child(b)
	if kind == "sun":
		G.play("corona_charge", 0.06)
	else:
		G.play("lob", 0.06, {"puff": 1.15, "acorn": 1.0, "pome": 0.8}.get(kind, 0.9))

func puff_land(b) -> void:
	var e = enemy_hit_at(b.row, b.position.x)
	if e == null:
		for c in enemies:
			if c.row == b.row and c.ground_ok() and absf(c.position.x - b.position.x) < 60.0:
				e = c
				break
	if e != null and e.kind == "leafbug":
		_umbrella_block(e, b.position)
	elif e != null:
		var k: bool = e.take_damage(b.dmg, false, "puff", 6.0)
		hit_fx("puff", b.position, b.dmg, k)
	else:
		spawn_fx("pop", b.position, Color(1, 1, 0.95))

func explode(p) -> void:
	var kills := 0
	for e in enemies.duplicate():
		if not e.under and absi(e.row - p.row) <= D.CHILI_ROWS and absf(e.position.x - p.position.x) < CW * D.CHILI_COLS:
			if e.take_damage(D.CHILI_DMG, false, "fire", 40.0):
				kills += 1
			spawn_fx("fire", e.position + Vector2(randf_range(-10, 10), 0))
	if kills >= 5 and not demo and not autoplay:
		G.unlock_ach("chili_5")
	spawn_fx("boom", p.position)
	G.play("boom")
	G.play("hit_fire", 0.05)
	add_shake(0.45, 10.0)
	G.hitstop(0.08)
	remove_plant(p)

func remove_plant(p, killed: bool = false) -> void:
	if grid[p.row][p.col] == p:
		grid[p.row][p.col] = null
	if killed:
		plants_lost += 1
		spawn_fx("leaves", p.position)
		G.play("wilt", 0.1)
	p.queue_free()

func add_shake(dur: float, amp: float) -> void:
	if shake <= 0.0 or amp >= shake_amp:
		shake_amp = amp
	shake = maxf(shake, dur)

# ---------------- 打击特效 ----------------
const HIT_STYLE := {
	"seed": ["pop", Color(0.85, 0.55, 0.95), "hit_thorn"],
	"ice": ["ice", Color(0.7, 0.95, 1.0), "hit_ice"],
	"bee": ["pop", Color(1.0, 0.85, 0.3), "hit_sting"],
	"puff": ["pop", Color(1, 1, 0.95), "hit_soft"],
	"lightning": ["spark", Color(0.7, 0.9, 1.0), "hit_elec"],
	"lash": ["lash", Color(0.75, 1.0, 0.5), ""],
	"fire": ["fire", Color(1.0, 0.6, 0.2), "hit_fire"],
	"splash": ["splash", Color(0.7, 0.9, 1.0), "hit_water"],
	"needle": ["spark", Color(1.0, 0.95, 0.7), "hit_pierce"],
	"spine": ["pop", Color(0.9, 0.6, 1.0), "hit_thorn"],
	"spore": ["pop", Color(0.6, 0.85, 1.0), "hit_soft"],
	"cone": ["dust", Color(0.75, 0.55, 0.3), "hit_blunt"],
	"quake": ["dust", Color(0.8, 0.65, 0.45), "hit_blunt"],
	"beam": ["sparkle", Color(1.0, 0.95, 1.0), "hit_elec"],
	"gas": ["pop", Color(0.75, 0.6, 0.9), ""],
	"pome": ["pop", Color(0.95, 0.3, 0.35), "hit_soft"],
	"thorn": ["pop", Color(0.6, 0.8, 0.35), ""],
	"water": ["splash", Color(0.6, 0.85, 1.0), "hit_water"],
	"ember": ["fire", Color(1.0, 0.55, 0.2), "hit_fire"],
}

func hit_fx(dtype: String, pos: Vector2, dmg: float, killed: bool = false) -> void:
	var st: Array = HIT_STYLE.get(dtype, HIT_STYLE["seed"])
	spawn_fx(st[0], pos, st[1])
	if st[2] != "":
		G.play(st[2], 0.04)
	if dmg >= 1.0 and G.dmg_nums:
		var n = spawn_fx("num", pos + Vector2(randf_range(-10, 10), -24), Color(1, 1, 1) if dtype == "seed" or dtype == "puff" else Color(st[1]).lightened(0.3))
		n.text = str(int(round(dmg)))
		n.amount = 2.0 if killed or dmg >= 60.0 else 1.0

func shield_hit(e) -> void:
	spawn_fx("shield", e.position + Vector2(-52 * e.size_mul, 14 + e.hop_y))
	G.play("tortoise" if e.kind == "tortoise" or e.kind == "dung" else "clink", 0.05)

func shield_break(e) -> void:
	spawn_fx("shards", e.position + Vector2(-52 * e.size_mul, 14 + e.hop_y))
	G.play("shield_break")
	G.hitstop(0.06)
	add_shake(0.15, 4.0)

# 藤鞭草：鞭打前方两格内所有害虫并击退
func vine_lash(p) -> void:
	G.play("lash", 0.05)
	var reach := CW * D.VINE_RANGE + 30.0
	var wf = spawn_fx("whip", p.muzzle())
	wf.amount = reach / 90.0
	var hit_any := false
	for e in enemies.duplicate():
		if e.row == p.row and e.ground_ok() and e.position.x > p.position.x - 20.0 and e.position.x < p.position.x + reach:
			var k: bool = e.take_damage(D.VINE_DMG, false, "lash", D.VINE_KB)
			hit_fx("lash", e.hit_point() + Vector2(-8, 0), D.VINE_DMG, k)
			hit_any = true
	if hit_any:
		G.play("hit_whip", 0.03)

# 雷铃花：连锁闪电，最多跳 3 只
func chain_lightning(p, first) -> void:
	var chain := [first]
	var cur = first
	while chain.size() < D.BELL_DMG.size():
		var nxt = null
		var bd := D.BELL_JUMP * D.BELL_JUMP
		for e in enemies:
			if e.dead or e.under or chain.has(e):
				continue
			var d: float = cur.position.distance_squared_to(e.position)
			if d < bd:
				bd = d
				nxt = e
		if nxt == null:
			break
		chain.append(nxt)
		cur = nxt
	var pts := PackedVector2Array([p.muzzle()])
	for e in chain:
		pts.append(e.hit_point())
	var bolt = spawn_fx("bolt", Vector2.ZERO)
	bolt.pts = pts
	bolt._jag()
	G.play("zap", 0.05)
	for i in chain.size():
		var e = chain[i]
		var dmg: float = D.BELL_DMG[i]
		var k: bool = e.take_damage(dmg, false, "lightning", 4.0)
		hit_fx("lightning", pts[i + 1], dmg, k)

# 泡泡莲：泡泡困住害虫
func bubble_hit(b, e) -> void:
	if e.blocks("bubble"):
		e.hit_shield(b.dmg)
		spawn_fx("splash", Vector2(b.position.x, e.hit_point().y))
		G.play("bubble_pop", 0.04)
		return
	var k: bool = e.take_damage(b.dmg, false, "bubble")
	if not k and e.kind != "king":
		e.trap(D.BUBBLE_TRAP)
		G.play("trap", 0.05)
	hit_fx("splash", Vector2(b.position.x, e.hit_point().y), b.dmg, k)

func trap_end(e) -> void:
	spawn_fx("splash", e.hit_point())
	G.play("bubble_pop", 0.04, 0.8)

# 蜂巢树：放出追踪蜜蜂
func release_bees(p) -> void:
	G.play("bees", 0.1)
	for i in D.HIVE_BEES:
		var b = ProjS.new()
		b.kind = "bee"
		b.game = self
		b.row = p.row
		b.dmg = D.BEE_DMG
		b.position = p.muzzle() + Vector2(randf_range(-4, 4), randf_range(-3, 3))
		b.vel = Vector2(randf_range(40, 160), randf_range(-220, -120)).rotated(float(i) * 0.6 - 0.3)
		b.z_index = 290
		world.add_child(b)

# ---------------- 第三批植物 / 害虫 ----------------
func _umbrella_block(e, pos: Vector2) -> void:
	spawn_fx("leaves", pos + Vector2(0, -10), Color(0.45, 0.8, 0.35))
	G.play("umbrella", 0.05)
	e.sq = 0.6

# 天蓟：同一行前方的空中目标（蜻蜓、飞行中的夜蛾）
func air_target(r: int, x: float):
	var best = null
	for e in enemies:
		if e.row == r and not e.dead and e.is_air() and e.position.x > x - 20.0 and e.position.x < LAWN_X + CW * COLS + 10.0:
			if best == null or e.position.x < best.position.x:
				best = e
	return best

func shoot_spine(p, tgt) -> void:
	var b = ProjS.new()
	b.kind = "spine"
	b.game = self
	b.row = p.row
	b.dmg = D.THISTLE_AIR_DMG
	b.target = tgt
	b.position = p.muzzle()
	b.vel = Vector2(160, -420)
	b.life = 3.0
	b.z_index = 295
	world.add_child(b)
	spawn_fx("muzzle", b.position, Color(0.9, 0.6, 1.0))
	G.play("shoot_spine", 0.06)

# 爆浆莓：有害虫踩上来了吗（地下的也算，空中的不算）
func berry_check(p) -> bool:
	for e in enemies:
		if e.row == p.row and not e.dead and not e.high and absf(e.position.x - p.position.x) < D.BERRY_TRIGGER:
			return true
	return false

var berry_popping := false
func berry_pop(p) -> void:
	berry_popping = true
	for e in enemies.duplicate():
		if e.row == p.row and not e.dead and not e.high and absf(e.position.x - p.position.x) < CW * D.BERRY_RANGE:
			e.surface()
			e.take_damage(D.BERRY_DMG, false, "fire", 20.0)
	spawn_fx("boom", p.position + Vector2(0, 16), Color(0.9, 0.25, 0.5))
	spawn_fx("splash", p.position + Vector2(0, 20), Color(0.95, 0.35, 0.6))
	G.play("boom_small", 0.05)
	add_shake(0.3, 7.0)
	berry_popping = false
	remove_plant(p)

# 薄荷草：周围 3×3 格减速。返回是否影响到了害虫
func mint_aura(p) -> bool:
	var any := false
	for e in enemies:
		if not e.dead and not e.under and absi(e.row - p.row) <= D.MINT_ROWS and absf(e.position.x - p.position.x) < CW * D.MINT_COLS:
			e.slow_t = maxf(e.slow_t, 0.8)
			any = true
	return any

# 芦荟医生：给周围 3×3 格的植物回血
func aloe_heal(p) -> bool:
	var any := false
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			var r: int = p.row + dr
			var c: int = p.col + dc
			if r < 0 or r >= ROWS or c < 0 or c >= COLS:
				continue
			var q = grid[r][c]
			if q != null and q.kind != "chili" and q.hp < q.max_hp:
				var healed: float = minf(q.max_hp, q.hp + D.ALOE_HEAL) - q.hp
				q.hp += healed
				spawn_fx("sparkle", q.body_pos(), Color(0.5, 1.0, 0.55))
				if G.dmg_nums and healed >= 1.0:
					var hn = spawn_fx("num", q.body_pos() + Vector2(0, -20), Color(0.55, 1.0, 0.5))
					hn.text = "+%d" % int(round(healed))
				any = true
	if any:
		spawn_fx("sparkle", p.muzzle(), Color(0.6, 1.0, 0.6))
		G.play("heal", 0.2)
	return any

func _thump_hits(p, e) -> bool:
	return e.row == p.row and not e.dead and not e.high and e.position.x > p.position.x - 40.0 and e.position.x < p.position.x + CW * D.THUMP_RANGE

func thump_check(p) -> bool:
	for e in enemies:
		if _thump_hits(p, e):
			return true
	return false

# 跺跺菇：震伤前方 1.5 格内的害虫，把地下的震出来
func thump(p) -> void:
	for e in enemies.duplicate():
		if _thump_hits(p, e):
			e.surface()
			var k: bool = e.take_damage(D.THUMP_DMG, false, "quake", 10.0)
			hit_fx("quake", e.pt("body") + Vector2(0, 10), D.THUMP_DMG, k)
	spawn_fx("ring", p.position + Vector2(40, 36), Color(0.85, 0.7, 0.45))
	if not (G.fx_tex.get("stomp", []) as Array).is_empty():
		var st = spawn_fx("sheet", p.position + Vector2(60, 30))
		st.sheet = "stomp"
		st.sheet_scale = 0.75
		st.dur = 10.0 / 15.0
	G.play("stomp", 0.1)
	add_shake(0.12, 3.0)

# 松果炮：砸中目标，再溅射同一行附近的害虫（叶伞椿象全部挡住）
func cone_land(b) -> void:
	var e = enemy_hit_at(b.row, b.position.x)
	if e == null:
		for c in enemies:
			if c.row == b.row and c.ground_ok() and absf(c.position.x - b.position.x) < 60.0:
				e = c
				break
	spawn_fx("dust", b.position + Vector2(0, 10), Color(0.7, 0.5, 0.3))
	if e != null and e.kind == "leafbug":
		_umbrella_block(e, b.position)
	elif e != null:
		var k: bool = e.take_damage(b.dmg, false, "cone", 8.0)
		hit_fx("cone", e.hit_point(), b.dmg, k)
	else:
		G.play("hit_blunt", 0.05)
	var cx: float = b.position.x if e == null else e.position.x
	for c in enemies.duplicate():
		if c != e and c.row == b.row and c.ground_ok() and c.kind != "leafbug" and absf(c.position.x - cx) < D.CONE_SPLASH_R:
			var k2: bool = c.take_damage(D.CONE_SPLASH, false, "cone")
			hit_fx("cone", c.hit_point(), D.CONE_SPLASH, k2)

# 急救甲虫：给附近的害虫回血
func medic_heal(m) -> void:
	for e in enemies:
		if not e.dead and e.hp < e.max_hp and e.position.distance_to(m.position) < D.MEDIC_RANGE:
			e.hp = minf(e.max_hp, e.hp + D.MEDIC_HEAL)
			spawn_fx("sparkle", e.hit_point(), Color(0.5, 1.0, 0.6))
	G.play("medic", 0.3)

# 切叶蚁偷走植物
func steal_plant(e, p) -> void:
	spawn_fx("leaves", p.position)
	G.play("steal", 0.1)
	_say("切叶蚁偷走了" + str(D.PLANTS[p.kind]["name"]) + "！")
	plants_lost += 1
	remove_plant(p)

# 害虫离开了草坪（切叶蚁带着植物跑了）
func enemy_escaped(e) -> void:
	enemies.erase(e)
	e.queue_free()

# 织网蜘蛛：吐网
func spit_web(s, p) -> void:
	var b = ProjS.new()
	b.kind = "web"
	b.game = self
	b.row = s.row
	b.start = s.pt("mouth", Vector2(-26, -18))
	b.position = b.start
	b.target = p
	b.target_pos = p.body_pos()
	b.flight = 0.55
	b.z_index = 295
	world.add_child(b)
	G.play("web_spit", 0.05)

func web_land(b) -> void:
	spawn_fx("web", b.target_pos)
	if b.target != null and is_instance_valid(b.target) and grid[b.target.row][b.target.col] == b.target:
		b.target.web(D.WEB_TIME)
		G.play("web_land", 0.05)

# 蝗虫大王踩地
func boss_stomp(b) -> void:
	spawn_fx("ring", b.position + Vector2(0, 40))
	G.play("boss_stomp")
	add_shake(0.35, 9.0)
	G.hitstop(0.05)

func place_plant(id: String, r: int, c: int) -> void:
	if id == "armor":
		var host = grid[r][c]
		if host != null:
			host.armor_max = float(D.PLANTS["armor"]["hp"]) * (G.upg_hp("armor") if not demo else 1.0)
			host.armor_hp = host.armor_max
			host.flash = 0.1
			spawn_fx("leaves", host.position + Vector2(0, 10), Color(0.8, 0.6, 0.35))
			spawn_fx("dust", host.position)
			G.play("armor_on", 0.03)
			return
	if id == "burrking" and grid[r][c] != null:
		var old = grid[r][c]
		grid[r][c] = null
		old.queue_free()
	var p = PlantS.new()
	p.setup(id)
	p.game = self
	p.row = r
	p.col = c
	p.position = cell_center(r, c)
	p.z_index = r * 10 + 2
	world.add_child(p)
	grid[r][c] = p
	if tut != null:
		tut.on_event("plant_" + id)
	if not demo and not autoplay and G.tips_on and not G.intro_seen.has(id) and tut == null and G.tut_done:
		_intro_popup(id)
	# 种下时的弹性动画：先压扁，再拉长，最后回弹
	p.scale = Vector2(1.35, 0.55)
	p.position.y -= 18.0
	var tw := p.create_tween()
	tw.tween_property(p, "position:y", cell_center(r, c).y, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(p, "scale", Vector2(0.85, 1.2), 0.12)
	tw.tween_property(p, "scale", Vector2(1.12, 0.9), 0.1)
	tw.tween_property(p, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if id == "lantern" or id == "marigold":
		G.play(id, 0.1)
	if is_water(r):
		spawn_fx("splash", p.position + Vector2(0, 30), Color(0.7, 0.9, 1.0))
		G.play("hit_water", 0.05, 1.3)
	else:
		spawn_fx("dust", p.position)
	spawn_fx("leaves", p.position + Vector2(0, 10))

var lingering_fx: Array = []

func spawn_fx(kind: String, pos: Vector2, c: Color = Color.WHITE):
	var fx = FxS.new()
	fx.kind = kind
	fx.col = c
	fx.position = pos
	fx.z_index = 300
	world.add_child(fx)
	return fx

func spawn_lingering_fx(kind: String, pos: Vector2, c: Color = Color.WHITE, amt: float = 1.0):
	# Phase 3 轻量地面余韵（上限 14 个，画在草坪层 z=25，不影响帧率）
	var alive: Array = []
	for old in lingering_fx:
		if is_instance_valid(old):
			alive.append(old)
	lingering_fx = alive
	if lingering_fx.size() >= 14:
		var drop = lingering_fx.pop_front()
		if is_instance_valid(drop):
			drop.queue_free()
	var fx = FxS.new()
	fx.kind = kind
	fx.col = c
	fx.amount = amt
	fx.position = pos
	fx.z_index = 25
	world.add_child(fx)
	lingering_fx.append(fx)
	return fx

func spawn_dew(pos: Vector2, value: int, from_sky: bool) -> void:
	var d = DewS.new()
	d.value = value
	d.game = self
	d.z_index = 600
	if from_sky:
		d.position = Vector2(pos.x, 100)
		d.falling = true
		d.fall_to = randf_range(LAWN_Y + 60, LAWN_Y + CH * ROWS - 40)
	else:
		# 从花里弹出来，落在花前的地上
		d.pop_out(pos, pos + Vector2(randf_range(-34, 34), randf_range(40, 54)))
		spawn_fx("sparkle", pos, Color(0.7, 0.95, 1.0))
	world.add_child(d)
	dews.append(d)

func add_dew(v: int) -> void:
	dew += v
	stat_dew_got += v
	dew_bump = 1.0
	if not demo and not autoplay:
		G.stat_add("dew", v)

# ---------------- 输入 ----------------
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if state == "choose":
				_back()
			else:
				toggle_pause()
			return
		if event.keycode == KEY_SPACE:
			toggle_pause()
			return
		if event.keycode in [KEY_F, KEY_TAB, KEY_X] or event.physical_keycode in [KEY_F, KEY_TAB, KEY_X]:
			if state == "play" or state == "intro":
				_cycle_speed()
			return
		if state == "play":
			if event.keycode == KEY_Q or event.physical_keycode == KEY_Q:
				selected = "" if selected == "shovel" else "shovel"
				sel_idx = -1
				G.play("click", 0.05)
				return
			if event.keycode == KEY_E or event.physical_keycode == KEY_E:
				_toggle_nectar()
				return
			var num_keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
			var ki := num_keys.find(event.keycode)
			if ki >= 0 and ki < cards.size():
				var cid: String = str(cards[ki])
				if float(cd.get(cid, 0.0)) <= 0.0 and dew >= int(D.PLANTS[cid]["cost"]):
					selected = "" if (selected == cid and sel_idx == ki) else cid
					sel_idx = -1 if selected == "" else ki
					G.play("card", 0.05)
				else:
					G.play("deny", 0.08)
				return
	if event is InputEventMouseMotion:
		hover = cell_at(get_global_mouse_position() - position)
		return
	# v1.2 手机防误触：格子上的操作在“抬起手指”时才生效，手指滑动过远或换了格子就取消
	if touch and event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if state == "play" and press_cell.x >= 0:
			var rp := get_global_mouse_position() - position
			if rp.distance_to(press_pos) < 34.0 and _cell_touch(rp) == press_cell:
				_click_cell(press_cell)
		press_cell = Vector2i(-1, -1)
		return
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	if state != "play":
		return
	var pos := get_global_mouse_position() - position
	if event.button_index == MOUSE_BUTTON_RIGHT:
		selected = ""
		sel_idx = -1
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in range(dews.size() - 1, -1, -1):
		var d = dews[i]
		if not d.collected and pos.distance_to(d.position + Vector2(0, -6)) < (56.0 if G.is_touch() else 40.0):
			d.collect(DEW_POS)
			spawn_fx("sparkle", d.position, Color(0.7, 0.95, 1.0))
			G.play("collect")
			if tut != null:
				tut.on_event("dew")
			return
	for i in cards.size():
		if _hit_rect(card_rect(i), true).has_point(pos):
			if conveyor:
				if sel_idx == i:
					selected = ""
					sel_idx = -1
				else:
					selected = cards[i]
					sel_idx = i
					G.play("click")
			else:
				_click_card(cards[i])
			return
	if _hit_rect(shovel_rect(), false).has_point(pos):
		selected = "" if selected == "shovel" else "shovel"
		G.play("click")
		return
	for i in range(nectar_drops.size() - 1, -1, -1):
		var nd: Dictionary = nectar_drops[i]
		if pos.distance_to(nd["pos"]) < (56.0 if touch else 42.0):
			_collect_nectar_drop(i)
			return
	if _hit_rect(nectar_rect(), false).has_point(pos):
		_toggle_nectar()
		return
	var cell := _cell_touch(pos) if touch else cell_at(pos)
	if cell.x >= 0:
		if touch:
			press_cell = cell
			press_pos = pos
		else:
			_click_cell(cell)

# 手机上把卡片/铲子的可点范围放大一些（卡片之间不重叠）
func _hit_rect(r: Rect2, card: bool) -> Rect2:
	if not touch:
		return r
	if card:
		return r.grow_individual(card_gap * 0.5, 10.0, card_gap * 0.5, 18.0)
	return r.grow(12.0)

# 手机上点在格子缝隙/草坪边缘附近也算点中最近的格子
func _cell_touch(p: Vector2) -> Vector2i:
	var c := cell_at(p)
	if c.x >= 0 or not touch:
		return c
	var q := p.clamp(Vector2(LAWN_X + 1, LAWN_Y + 1), Vector2(LAWN_X + CW * COLS - 1, LAWN_Y + CH * ROWS - 1))
	if q.distance_to(p) < 22.0:
		return cell_at(q)
	return Vector2i(-1, -1)

func _click_card(id: String) -> void:
	if selected == id:
		selected = ""
		return
	var cost := int(D.PLANTS[id]["cost"])
	if float(cd[id]) > 0.0:
		_say("还在冷却中……")
	elif dew < cost:
		_say("露珠不够！")
	else:
		selected = id
		G.play("card")
		if tut != null:
			tut.on_event("card_" + id)

func _click_cell(cell: Vector2i) -> void:
	var p = grid[cell.y][cell.x]
	if selected == "nectar":
		if p != null and is_instance_valid(p):
			if sandbox or nectar > 0:
				if not sandbox:
					nectar -= 1
				_trigger_nectar_burst(p)
				selected = ""
			else:
				_say("黄金花蜜不足！")
				selected = ""
		else:
			_say("请点选一棵已种下的植物释放花蜜爆发！")
			G.play("deny", 0.08)
		return
	if selected == "shovel":
		if p != null and touch and shovel_arm != cell:
			shovel_arm = cell
			_say("再点一次确认铲除")
			return
		shovel_arm = Vector2i(-1, -1)
		if p != null:
			remove_plant(p)
			spawn_fx("dust", cell_center(cell.y, cell.x))
			G.play("shovel")
		selected = ""
	elif selected != "":
		var why := can_place(selected, cell.y, cell.x)
		if why != "":
			_say(why)
			G.play("deny", 0.1)
		else:
			if conveyor:
				place_plant(selected, cell.y, cell.x)
				cards.remove_at(sel_idx)
				sel_idx = -1
				_setup_cards()
			else:
				var cost := int(D.PLANTS[selected]["cost"])
				if sandbox:
					dew = 99999
					cd[selected] = 0.0
				else:
					dew -= cost
					stat_dew_spent += cost
					cd[selected] = float(D.PLANTS[selected]["cd"])
				stat_planted += 1
				place_plant(selected, cell.y, cell.x)
			G.play("plant_water" if is_water(cell.y) else "plant")
			selected = ""

func _say(text: String) -> void:
	msg = text
	msg_t = 1.4
	G.play("click")

# ---------------- 胜负 ----------------
func _win() -> void:
	if sandbox or state != "play":
		return
	state = "won"
	won_stars = 1 + (1 if carts_used == 0 else 0) + (1 if plants_lost == 0 else 0)
	won_seeds = 0
	if not demo and not autoplay and daily:
		won_seeds = G.daily_won(won_stars)
	elif not demo and not autoplay and weekly:
		won_seeds = G.weekly_won(won_stars)
	elif custom:
		pass
	elif fun_mode != "":
		if not demo and not autoplay:
			won_seeds = G.fun_won(fun_mode, won_stars)
	elif not demo and not autoplay and not endless:
		won_reward = G.level_won(level_idx, won_stars)
		won_seeds = G.last_seeds
		if level.get("boss", false) and not level.get("mini", false) and carts_used == 0:
			G.unlock_ach("boss_nocart")
	if not demo and not autoplay:
		G.save_game()
	G.play("win")
	_show_banner("胜利！", Color(1, 0.95, 0.4), 1.4)
	end_t = 1.6
	_report_end("won")

# 测试用：自动试玩结束时打印结果，可选自动退出
func _report_end(res: String) -> void:
	if autoplay:
		print("RESULT ", res, " level=", level["id"], " wave=", wave_idx, "/", waves.size(), " stars=", won_stars, " carts=", carts_used, " lost=", plants_lost)
		if G.has_arg("--quit-on-end"):
			await get_tree().create_timer(2.5, true, false, true).timeout
			get_tree().quit()

func _lose() -> void:
	if sandbox or state != "play":
		return
	state = "lost"
	if not demo and not autoplay and not endless and not daily and not weekly and not custom:
		G.note_level_fail(level_idx)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	if endless and not demo and not autoplay:
		endless_rank = G.add_endless_score(wave_idx)
		G.add_season_score(wave_idx)
		if wave_idx >= 10:
			G.seeds += int(wave_idx / 10)
			won_seeds = int(wave_idx / 10)
	if not demo and not autoplay:
		G.save_game()
	G.play("lose")
	_show_banner("害虫闯进了花园小屋！", Color(1, 0.4, 0.3), 1.4)
	end_t = 1.6
	_report_end("lost")

func _autoplay(delta: float) -> void:
	auto_t -= delta
	if auto_t > 0.0:
		return
	auto_t = 0.5
	for d in dews:
		if not d.collected and not d.falling:
			d.collect(DEW_POS)
	if conveyor:
		_auto_conveyor()
		return
	if _auto_chili(true):
		return
	if _auto_smart():
		return
	_auto_chili(false)

# 辣椒炮：紧急时（靠近小屋的大群）优先用，平时在没别的事做时才用
func _auto_chili(emergency: bool) -> bool:
	if not cards.has("chili") or float(cd["chili"]) > 0.0 or dew < 125:
		return false
	var e = null
	var best := 0.0
	for c in enemies:
		if c.dead or c.under or c.high or c.position.x > LAWN_X + CW * 6:
			continue
		var near := 0.0
		for o in enemies:
			if not o.dead and absi(o.row - c.row) <= 1 and absf(o.position.x - c.position.x) < CW * 1.6:
				near += o.hp
		var urgency := near * (1.0 + 2.0 * clampf(1.0 - (c.position.x - LAWN_X) / (CW * 6.0), 0.0, 1.0))
		if urgency > best:
			best = urgency
			e = c
	if e == null:
		return false
	if emergency and not (best > 1500.0 or (e.position.x < LAWN_X + CW * 2.0 and best > 500.0)):
		return false
	var col := clampi(int((e.position.x - LAWN_X) / CW), 0, COLS - 1)
	if grid[e.row][col] != null:
		return false
	dew -= 125
	cd["chili"] = 35.0
	place_plant("chili", e.row, col)
	return true

const AUTO_ATTACK := ["hyacinth", "pome", "prism", "ember", "corona", "reed", "acorn", "cone", "frost", "burr", "puff", "bell", "glow", "netfern", "thistle", "vine", "snare", "puffball"]
const AUTO_ECO := ["twin", "dew", "honey", "moss"]
const AUTO_GROUND := ["reed", "cone", "frost", "burr", "puff", "bell", "glow", "vine", "hive", "hyacinth", "pome", "prism", "ember", "corona", "acorn", "netfern", "snare", "puffball", "burrking"]

func _auto_can(id: String) -> bool:
	return cards.has(id) and float(cd[id]) <= 0.0 and dew >= int(D.PLANTS[id]["cost"]) and ((id != "glow" and id != "moss" and id != "puffball") or is_night())

func _auto_put(id: String, r: int, cols: Array) -> bool:
	if roof and not D.LOBBERS.has(id) and AUTO_GROUND.has(id):
		cols = [4, 5, 6]
	if is_water(r) and not D.WATER_OK.has(id):
		return false
	for c in cols:
		if can_place(id, r, c) == "":
			dew -= int(D.PLANTS[id]["cost"])
			cd[id] = float(D.PLANTS[id]["cd"])
			place_plant(id, r, c)
			return true
	return false

func _pool_has(kind: String) -> bool:
	for pe in level.get("pool", []):
		if str(pe[0]) == kind:
			return true
	return false

func _count_flat(r: int, ec: int) -> int:
	var n := 0
	for c in range(0, mini(ec + 1, COLS)):
		var p = grid[r][c]
		if p != null and p.kind == "nettle":
			n += 1
	return n

func _auto_count(r: int, ids: Array) -> int:
	var n := 0
	for c in COLS:
		var p = grid[r][c]
		if p != null and ids.has(p.kind):
			n += 1
	return n

# 测试用的自动玩家：先保证每行有火力，再发展经济，然后补强
func _auto_smart() -> bool:
	var threat := {}
	var air := {}
	for r in active_rows:
		threat[r] = 0.0
		air[r] = false
	for e in enemies:
		if e.dead or not threat.has(e.row) or e.position.x > LAWN_X + CW * COLS + 20.0:
			continue
		threat[e.row] += e.hp
		if e.is_air():
			air[e.row] = true
	var eco := 0
	for r in active_rows:
		eco += _auto_count(r, AUTO_ECO)
	var rows_by := active_rows.duplicate()
	rows_by.sort_custom(func(x, y): return threat[x] > threat[y])
	# 0) 地下的蝼蛄：在它前面埋爆浆莓
	for e in enemies:
		if not e.dead and e.under and threat.has(e.row) and e.position.x < LAWN_X + CW * COLS:
			var ec := clampi(int((e.position.x - LAWN_X) / CW), 0, COLS - 1)
			var has := false
			for c in range(0, ec + 1):
				var q = grid[e.row][c]
				if q != null and (q.kind == "berry" or q.kind == "thump"):
					has = true
			if not has:
				if _auto_can("berry") and _auto_put("berry", e.row, range(maxi(0, ec - 4), ec).filter(func(c): return c >= 2) + [2, 3]):
					return true
				if _auto_can("thump") and _auto_put("thump", e.row, [1, 2, 0]):
					return true
				if _auto_can("nettle") and _count_flat(e.row, ec) == 0 and _auto_put("nettle", e.row, range(ec - 1, maxi(-1, ec - 5), -1)):
					return true
	# 0b) 空中目标：每行配一株天蓟
	for r in rows_by:
		if air[r] and _auto_count(r, ["thistle"]) == 0 and _auto_can("thistle") and _auto_put("thistle", r, [3, 2, 4, 1, 5, 0]):
			return true
	# 0c) 重压行：火力已有 2 个以上时，在前面放一堵墙拖住
	for r in rows_by:
		if threat[r] > 700.0 and _auto_count(r, AUTO_GROUND) >= 2 and _auto_count(r, ["shell", "bamboo"]) == 0:
			for id in ["bamboo", "shell"]:
				if _auto_can(id) and _auto_put(id, r, [6, 7, 5]):
					return true
	# 1) 有威胁的行火力不够
	for r in rows_by:
		var atk := _auto_count(r, AUTO_GROUND)
		var need := 1 + int(threat[r] / 500.0)
		if threat[r] <= 0.0 or atk >= mini(need, 4):
			continue
		if air[r] and _auto_can("thistle") and _auto_count(r, ["thistle"]) == 0 and _auto_put("thistle", r, [3, 2, 4, 1, 5]):
			return true
		for id in AUTO_ATTACK:
			if id == "thistle" and not air[r]:
				continue
			if _auto_can(id) and _auto_put(id, r, [1, 2, 3, 4, 5]):
				return true
		if _auto_can("hive") and _auto_put("hive", r, [2, 3, 4]):
			return true
		# 有威胁却一株输出都没有：先攒露珠救这一行，不去种经济植物
		if eco >= 4 or atk == 0:
			return false
	# 1b) 经济起步后，每行先放一株输出（防止害虫走空行）
	if eco >= 4:
		for r in active_rows:
			if _auto_count(r, AUTO_GROUND) == 0:
				for id in AUTO_ATTACK:
					if id != "thistle" and _auto_can(id) and _auto_put(id, r, [1, 2, 3]):
						return true
	if _auto_v2(rows_by, threat, air):
		return true
	# 2) 经济
	var eco_target := 2 * active_rows.size() if not conveyor else 0
	if eco < eco_target:
		for id in AUTO_ECO:
			if _auto_can(id):
				for r in [2, 1, 3, 0, 4]:
					if active_rows.has(r) and _auto_put(id, r, [0, 1]):
						return true
		return false
	# 3) 每行至少两个输出，再加墙和辅助
	for r in rows_by:
		if _auto_count(r, AUTO_GROUND) < 2:
			for id in AUTO_ATTACK:
				if id != "thistle" and _auto_can(id) and _auto_put(id, r, [1, 2, 3, 4, 5]):
					return true
	for r in rows_by:
		if threat[r] > 300.0 and _auto_count(r, ["shell", "bamboo"]) == 0:
			for id in ["bamboo", "shell"]:
				if _auto_can(id) and _auto_put(id, r, [6, 7, 5]):
					return true
	for id in ["mint", "aloe", "thump", "hive", "thistle", "vine", "berry", "bubble", "marigold", "nettle", "pear"]:
		if _auto_can(id) and dew > int(D.PLANTS[id]["cost"]) + 50:
			for r in rows_by:
				var cols := [4, 3, 5] if id != "berry" else [7, 8]
				if id == "thump":
					cols = [5, 6]
				if _auto_count(r, [id]) == 0 and _auto_put(id, r, cols):
					return true
	for r in rows_by:
		if _auto_count(r, AUTO_ATTACK) < 4:
			for id in AUTO_ATTACK:
				if id != "thistle" and _auto_can(id) and dew > 200 and _auto_put(id, r, [1, 2, 3, 4, 5]):
					return true
	return false

# v2 自动玩家：水路、雾、寒潮、首领的额外规则
func _auto_v2(rows_by: Array, threat: Dictionary, air: Dictionary) -> bool:
	# 灯笼果：本关会来隐身螳螂时，每行提前放一株（便宜，照亮 3×3）
	if cards.has("lantern") and _pool_has("mantis") and _auto_can("lantern"):
		for r in rows_by:
			if not is_water(r) and _auto_count(r, ["lantern"]) == 0 and _auto_count(r, AUTO_GROUND) >= 1 and _auto_put("lantern", r, [4, 3, 5]):
				return true
	# 灯笼果：雾里有隐身螳螂
	if cards.has("lantern"):
		for e in enemies:
			if e.kind == "mantis" and not e.dead and _auto_count(e.row, ["lantern"]) == 0 and _auto_can("lantern"):
				var rr: int = e.row
				if is_water(rr):
					continue
				if _auto_put("lantern", rr, [5, 4, 6]):
					return true
	# 雪天：炭火菊放在中间
	if snow and _auto_can("ember"):
		for r in [1, 3, 2]:
			if active_rows.has(r) and _auto_count(r, ["ember"]) == 0 and _auto_put("ember", r, [2, 3, 1]):
				return true
	# 空中：粘网蕨
	for r in rows_by:
		if air[r] and _auto_count(r, ["netfern", "thistle"]) == 0 and _auto_can("netfern") and _auto_put("netfern", r, [3, 2, 4, 1]):
			return true
	# 刺球王：升级已有的刺藤
	if _auto_can("burrking"):
		for r in rows_by:
			for c in COLS:
				var p = grid[r][c]
				if p != null and p.kind == "burr":
					dew -= int(D.PLANTS["burrking"]["cost"])
					cd["burrking"] = float(D.PLANTS["burrking"]["cd"])
					place_plant("burrking", r, c)
					return true
	# 藤编甲：给最前面的墙或输出套甲
	if _auto_can("armor") and dew > 250:
		for r in rows_by:
			if threat[r] < 400.0:
				continue
			for c in range(COLS - 1, -1, -1):
				if grid[r][c] != null and can_place("armor", r, c) == "":
					dew -= int(D.PLANTS["armor"]["cost"])
					cd["armor"] = float(D.PLANTS["armor"]["cd"])
					place_plant("armor", r, c)
					return true
	# 冰晶果 / 蒲扇叶：害虫压到家门口时
	for id in ["crystal", "fan"]:
		if _auto_can(id):
			var close := 0
			for e in enemies:
				if not e.dead and e.position.x < LAWN_X + CW * 3.0:
					close += 1
			if close >= 3:
				for r in rows_by:
					if _auto_put(id, r, [8, 7, 6]):
						return true
	# 菱刺：水路上有大块头
	if _auto_can("caltrop"):
		for e in enemies:
			if not e.dead and is_water(e.row) and e.hp > 400.0 and e.position.x < LAWN_X + CW * 7:
				var ec := clampi(int((e.position.x - LAWN_X) / CW) - 1, 0, COLS - 1)
				if _auto_put("caltrop", e.row, [ec, maxi(0, ec - 1)]):
					return true
	return false

const AUTO_BELT_COL := {"hyacinth": 1, "pome": 1, "prism": 2, "ember": 2, "acorn": 1, "netfern": 2, "pear": 6, "nettle": 6, "snare": 3, "corona": 0, "crystal": -1, "fan": -1, "burr": 1, "frost": 2, "bell": 2, "reed": 1, "glow": 3, "thistle": 2, "mint": 3, "vine": 4, "shell": 6, "bamboo": 6, "cone": 0, "puff": 0, "chili": -1}

func _auto_conveyor() -> void:
	if cards.is_empty():
		return
	# 先放第一张；放不下（比如刺球王还没有刺球藤）就试后面的卡
	for i in cards.size():
		if _auto_belt_card(i):
			return

func _auto_belt_card(ci: int) -> bool:
	var id: String = cards[ci]
	var col: int = AUTO_BELT_COL.get(id, 2)
	if id == "chili":
		var e = null
		for c in enemies:
			if not c.dead and c.position.x < LAWN_X + CW * 6 and (e == null or c.position.x < e.position.x):
				e = c
		if e == null:
			if cards.size() < 7:
				return false
			col = 5
		else:
			var cc := clampi(int((e.position.x - LAWN_X) / CW), 0, COLS - 1)
			if can_place(id, e.row, cc) == "":
				place_plant(id, e.row, cc)
				cards.remove_at(ci)
				_setup_cards()
				return true
			col = 5
	for c in range(maxi(col, 0), COLS):
		for r in [2, 1, 3, 0, 4]:
			if active_rows.has(r) and can_place(id, r, c) == "":
				place_plant(id, r, c)
				cards.remove_at(ci)
				_setup_cards()
				return true
	return false

func _show_end_panel() -> void:
	if autoplay:
		var np := 0
		for line in grid:
			for p in line:
				if p != null:
					np += 1
		print("AUTOPLAY RESULT plants=", np, " enemies=", enemies.size(), " dew=", dew, " level=", level_idx + 1, " state=", state, " waves=", wave_idx, "/", waves.size(), " time=", Time.get_ticks_msec() / 1000.0)
		get_tree().quit()
		return
	UI.close(end_panel)
	end_panel = null
	if state == "won" and not won_reward.is_empty():
		var rp = RewardS.new()
		rp.reward = won_reward
		won_reward = {}
		rp.on_close = func():
			UI.close(rp)
			_show_end_panel()
		ui.add_child(rp)
		pause_btn.visible = false
		if speed_btn != null:
			speed_btn.visible = false
		return
	var btns := []
	var title := ""
	var sub := ""
	var extra: Control = null
	if state == "won" and custom:
		title = "自制关卡通关！"
		extra = _stars_box()
		sub = "「%s」守住了！回到编辑器再改改，挑战更难的版本吧。" % level["name"]
		btns.append(["再玩一次", func(): main.start_level(level_idx)])
	elif state == "won" and fun_mode != "":
		title = "%s 胜利！" % level["name"]
		extra = _stars_box()
		sub = "天气再怎么变，花园都守住了！" + (("\n新的星星奖励：花种 +%d" % won_seeds) if won_seeds > 0 else "")
		btns.append(["再玩一次", func(): main.start_level(level_idx)])
	elif state == "won" and weekly:
		title = "每周特别关完成！"
		extra = _stars_box()
		sub = "本周的挑战：%s
%s" % [level["name"], ("本周首次通关奖励：花种 +%d" % won_seeds) if won_seeds > 0 else "下周一会换一关新的特别关！"]
		btns.append(["再玩一次", func(): main.start_level(level_idx)])
	elif state == "won" and daily:
		title = "每日挑战完成！"
		extra = _stars_box()
		sub = "今天的挑战：%s
%s" % [level["name"], ("首次通关奖励：花种 +%d" % won_seeds) if won_seeds > 0 else "明天还有新的挑战，记得再来！"]
		btns.append(["再玩一次", func(): main.start_level(level_idx)])
	elif state == "won":
		title = "胜利！花园守住了！"
		extra = _stars_box()
		if level_idx < D.LEVELS.size() - 1:
			var nxt: Dictionary = D.LEVELS[level_idx + 1]
			sub = "下一关：%s「%s」" % [nxt["id"], nxt["name"]]
			btns.append(["下一关", func(): main.start_level(level_idx + 1)])
		else:
			sub = "你击败了蝗虫大王，害虫军团全军覆没！\n无尽模式已开启，去关卡选择里挑战吧！"
		if won_seeds > 0:
			sub += "
获得花种 +%d（可在「植物升级」中使用）" % won_seeds
		btns.append(["再玩一次", func(): main.start_level(level_idx)])
	elif endless:
		title = "坚持到了第 %d 波！" % wave_idx
		sub = "最佳纪录：第 %d 波" % G.endless_best
		if endless_rank >= 0:
			sub += "
本次成绩排在本地排行榜第 %d 名" % (endless_rank + 1)
		if won_seeds > 0:
			sub += "
获得花种 +%d" % won_seeds
		btns.append(["再来一次", func(): main.start_level(level_idx)])
	else:
		title = "失败了……"
		var fails := G.fails_of(level_idx)
		sub = "害虫闯进了花园小屋。\n试试换一套植物，或者先多种些露珠花！"
		if fails >= 2:
			sub += "\n已经失败 %d 次了，可以看看免费推荐阵容。" % fails
		btns.append(["再试一次", func(): main.start_level(level_idx)])
		if fails >= 2 and not conveyor:
			btns.append(["免费推荐阵容", func(): _apply_hint_and_retry()])
	if custom:
		btns.append(["返回编辑器", func(): main.show_editor()])
	elif fun_mode != "":
		btns.append(["趣味模式", func(): main.show_fun()])
	elif daily or weekly:
		btns.append(["返回标题", func(): main.show_title()])
	else:
		btns.append(["关卡选择", func(): main.show_select(int(level["ch"]))])
	# v2.3 战后统计：胜利 / 失败 / 各模式结算面板都附上本局统计
	var stats_box := _build_stats_box()
	if extra != null:
		var wrap := VBoxContainer.new()
		wrap.add_theme_constant_override("separation", 8)
		extra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		wrap.add_child(extra)
		stats_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		wrap.add_child(stats_box)
		extra = wrap
	else:
		extra = stats_box
	end_panel = UI.panel(title, sub, btns, extra, true)
	ui.add_child(end_panel)
	_fit_end_panel.call_deferred(end_panel)
	pause_btn.visible = false
	if speed_btn != null:
		speed_btn.visible = false

func _back_label() -> String:
	if sandbox:
		return "返回标题"
	if custom:
		return "返回编辑器"
	if fun_mode != "":
		return "返回趣味模式"
	return "返回标题" if daily or weekly else "返回选关"

func _back() -> void:
	if sandbox:
		main.show_title()
		return
	if custom:
		main.show_editor()
	elif fun_mode != "":
		main.show_fun()
	elif daily or weekly:
		main.show_title()
	else:
		main.show_select(int(level["ch"]))

# 结算星星：通关 / 没用小车 / 没损失植物
func _stars_box() -> Control:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for i in 3:
		var st := UI.label("★", 54, Color(1.0, 0.82, 0.15) if i < won_stars else Color(0.6, 0.55, 0.45), true, 4)
		row.add_child(st)
	vb.add_child(row)
	var lines := [["守住花园", true], ["没有用到喷水小车", carts_used == 0], ["没有损失植物", plants_lost == 0]]
	for ln in lines:
		var l := UI.label(("√ " if ln[1] else "× ") + str(ln[0]), 20, Color(0.25, 0.5, 0.12) if ln[1] else Color(0.6, 0.35, 0.25), true)
		vb.add_child(l)
	return vb

func _apply_hint_and_retry() -> void:
	var line := G.recommend_lineup(level_idx)
	if not line.is_empty():
		G.loadout = line.duplicate()
		G.save_game()
	main.start_level(level_idx)

func _boss_intro_slowmo() -> void:
	var keep := G.base_time_scale
	Engine.time_scale = maxf(0.35, keep * 0.35)
	await get_tree().create_timer(0.85, true, false, true).timeout
	if G.battle_speed_on:
		Engine.time_scale = G.base_time_scale
	else:
		Engine.time_scale = keep

func _exit_tree() -> void:
	# v2.1.1：切换关卡（下一关/重玩）时，旧战斗是 queue_free 延迟释放的，
	# 它的 _exit_tree 在新战斗 _ready 之后才执行；此时不能再把倍速重置，
	# 否则新关卡 battle_speed_on=false、time_scale=1，倍速按钮看起来“没用”。
	# 只有本战斗仍是当前画面（直接被移除）时才在这里复位；切到菜单由 main._swap 负责复位。
	if main != null and is_instance_valid(main) and main.get("current") == self:
		G.battle_speed_on = false
		G.set_base_time_scale(1.0)

func _refresh_speed_btn() -> void:
	if speed_btn == null:
		return
	var locked := tut != null
	speed_btn.text = G.speed_text(1.0 if locked else G.game_speed)
	speed_btn.disabled = locked

func _cycle_speed() -> void:
	if tut != null or demo or autoplay:
		return
	G.cycle_game_speed()
	_refresh_speed_btn()
	msg = "游戏速度 " + G.speed_text()
	msg_t = 1.2

func toggle_pause() -> void:
	if state != "play" and state != "intro":
		return
	var p := not get_tree().paused
	get_tree().paused = p
	pause_panel.visible = p
	pause_btn.text = "继续" if p else "暂停"

func open_almanac() -> void:
	var al = AlmanacS.new()
	al.on_close = func(): UI.close(al)
	ui.add_child(al)

func open_settings() -> void:
	var st = SettingsS.new()
	st.on_close = func(): UI.close(st)
	st.in_game = true
	ui.add_child(st)

# ---------------- 教学 / 新角色介绍 ----------------
func _start_tutorial() -> void:
	tut_freeze = true
	tut = TutS.new()
	tut.game = self
	ui.add_child(tut)
	G.battle_speed_on = false
	G.set_base_time_scale(1.0)
	_refresh_speed_btn()

func tutorial_done(skipped: bool) -> void:
	tut_freeze = false
	tut = null
	G.battle_speed_on = not autoplay and not demo
	G.apply_game_speed()
	_refresh_speed_btn()
	G.tut_done = true
	if not skipped:
		G.unlock_ach("tutorial")
	G.save_game()
	wave_timer = minf(wave_timer, 8.0)

func _intro_popup(id: String) -> void:
	G.intro_seen.append(id)
	G.save_game()
	var A = load("res://scripts/almanac_data.gd")
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.94, 0.78, 0.97)
	sb.border_color = Color(0.85, 0.35, 0.25) if A.kind_of(id) != "plant" else Color(0.35, 0.6, 0.2)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 10
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	pc.add_child(hb)
	var ic := IntroIcon.new()
	ic.id = id
	ic.custom_minimum_size = Vector2(76, 76)
	hb.add_child(ic)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)
	var head: String = ("新害虫：" if A.kind_of(id) != "plant" else "新植物：") + A.name_of(id)
	var l1 := UI.label(head, 22, Color(0.45, 0.22, 0.06), true)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(l1)
	var l2 := UI.label(A.desc_of(id), 16, Color(0.3, 0.22, 0.12))
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l2.custom_minimum_size = Vector2(300, 0)
	vb.add_child(l2)
	var l3 := UI.label("提示：" + A.fmt(A.tip_of(id)), 15, Color(0.2, 0.42, 0.12))
	l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l3.custom_minimum_size = Vector2(300, 0)
	vb.add_child(l3)
	pc.mouse_filter = Control.MOUSE_FILTER_STOP
	pc.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			pc.queue_free())
	ui.add_child(pc)
	pc.position = Vector2(1290, 150)
	var tw := pc.create_tween()
	tw.tween_property(pc, "position:x", 1280.0 - 420.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(6.0)
	tw.tween_property(pc, "modulate:a", 0.0, 0.5)
	tw.tween_callback(pc.queue_free)

class IntroIcon extends Control:
	var id := ""
	var t := 0.0
	func _process(d: float) -> void:
		t += d
		queue_redraw()
	func _draw() -> void:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.66, 0.84, 0.5)
		s.set_corner_radius_all(10)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var A = load("res://scripts/almanac_data.gd")
		A.draw_entry(self, id, Rect2(Vector2.ZERO, size).grow(-4), t * 1.5, false)

func restart() -> void:
	if sandbox:
		# v2.4.1：沙盒里「重新开始」留在沙盒演武场，不跳去 1-1
		main.start_sandbox()
		return
	main.start_level(level_idx, demo)

# ---------------- 界面 ----------------
func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui_layer)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.size = G.BASE
	ui.position = G.off()
	ui_layer.add_child(ui)
	var tb := G.is_touch()
	var wide := G.off().x >= 100.0
	var pb_sz := (Vector2(116, 60) if tb else Vector2(104, 48)) if wide else (Vector2(96, 56) if tb else Vector2(88, 46))
	var pb_pos := (Vector2(1154, 14) if tb else Vector2(1164, 20)) if wide else (Vector2(1076, 14) if tb else Vector2(1084, 20))
	pause_btn = UI.button("暂停", pb_sz, 22 if not wide else 24)
	pause_btn.position = pb_pos
	pause_btn.pressed.connect(toggle_pause)
	ui.add_child(pause_btn)
	# v1.2.1：倍速按钮，放在暂停按钮下面的木条里
	var sb_sz := (Vector2(116, 56) if tb else Vector2(104, 46)) if wide else (Vector2(96, 52) if tb else Vector2(88, 44))
	var sb_pos := (Vector2(1154, 78) if tb else Vector2(1164, 74)) if wide else (Vector2(1076, 76) if tb else Vector2(1084, 74))
	speed_btn = UI.button(G.speed_text(), sb_sz, 22 if not wide else 24)
	speed_btn.position = sb_pos
	for stn in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxTexture = UI.wood("wood_card_sel" if stn == "pressed" else "wood_card", 6.0).duplicate()
		if stn == "hover":
			sb.modulate_color = Color(1.12, 1.1, 1.05)
		speed_btn.add_theme_stylebox_override(stn, sb)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		speed_btn.add_theme_color_override(cn, Color(0.36, 0.2, 0.07))
	speed_btn.add_theme_constant_override("outline_size", 0)
	speed_btn.tooltip_text = "游戏速度：点击切换 ×1 / ×1.5 / ×2 / ×3（快捷键 F）"
	speed_btn.focus_mode = Control.FOCUS_NONE
	speed_btn.pressed.connect(_cycle_speed)
	ui.add_child(speed_btn)
	banner = UI.label("", 72, Color.WHITE, true, 16)
	banner.position = Vector2(0, 300)
	banner.size = Vector2(1280, 140)
	banner.pivot_offset = Vector2(640, 70)
	banner.visible = false
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(banner)
	pause_panel = UI.panel("游戏暂停", "休息一下，害虫们也停下来了。", [["继续", toggle_pause], ["图鉴", open_almanac], ["设置", open_settings], ["重新开始", restart], [_back_label(), _back]])
	pause_panel.visible = false
	ui.add_child(pause_panel)
	if G.has_arg("--test-pause"):
		get_tree().create_timer(2.5, true, false, true).timeout.connect(func():
			toggle_pause()
			if G.has_arg("--test-almanac"):
				open_almanac())

func _show_banner(text: String, col: Color, hold: float, sub: String = "") -> void:
	banner.text = text if sub == "" else text + "\n" + sub
	banner.add_theme_color_override("font_color", col)
	banner.add_theme_font_size_override("font_size", 72 if sub == "" else 52)
	banner.visible = true
	banner.modulate.a = 0.0
	banner.scale = Vector2(1.6, 1.6)
	var tw := banner.create_tween()
	tw.set_parallel(true)
	tw.tween_property(banner, "modulate:a", 1.0, 0.25)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(banner, "modulate:a", 0.0, 0.35)

# ---------------- 演示模式（截图用） ----------------
func _setup_demo() -> void:
	state = "play"
	dew = 875
	if G.has_arg("--demo-new"):
		_setup_demo_new()
		return
	if G.arg_value("--demo3", "") != "":
		_setup_demo3(G.arg_value("--demo3", "plants"))
		return
	for r in ROWS:
		place_plant("dew", r, 0)
		place_plant("burr" if r % 2 == 0 else "frost", r, 1)
	place_plant("burr", 0, 2)
	place_plant("puff", 2, 2)
	place_plant("burr", 4, 2)
	place_plant("shell", 1, 4)
	place_plant("shell", 2, 4)
	place_plant("shell", 3, 4)
	place_plant("burr", 3, 2)
	var line := [["snail", 0, 760.0], ["ant", 1, 900.0], ["beetle", 2, 660.0], ["hopper", 3, 980.0], ["weevil", 4, 870.0], ["snail", 4, 1080.0], ["ant", 0, 1010.0], ["beetle", 1, 1110.0]]
	for e in line:
		spawn_enemy(e[0], e[1], e[2])
	if G.has_arg("--demo-boss"):
		spawn_enemy("king", 2, 1010.0)
	# 截图用：--demo-boss2=longhorn|termqueen 让 v2.0 首领直接登场；--demo-banner=秒 弹出大波横幅
	var b2 := G.arg_value("--demo-boss2", "")
	if b2 != "" and D.ENEMIES.has(b2):
		spawn_enemy(b2, 2, 980.0)
	if G.has_arg("--demo-nectar"):
		call_deferred("_demo_trigger_nectar")
	var bt := float(G.arg_value("--demo-banner", "0"))
	if bt > 0.0:
		get_tree().create_timer(bt, false).timeout.connect(func():
			warn_t = 3.0
			G.play("banner_big", 0.1)
			_show_banner("一大波害虫正在接近！", Color(1, 0.6, 0.3), 2.0))
	spawn_dew(Vector2(700, 300), 25, false)
	spawn_dew(Vector2(520, 520), 25, false)
	wave_idx = 3
	wave_timer = 30.0
	selected = "chili"
	hover = Vector2i(6, 1)
	var de := G.arg_value("--demo-end", "")
	if de == "win":
		get_tree().create_timer(1.5, false).timeout.connect(func():
			for e in enemies.duplicate():
				e.die()
			wave_idx = waves.size())
	elif de == "lose":
		get_tree().create_timer(1.0, false).timeout.connect(_lose)
	elif de == "pause":
		get_tree().create_timer(1.5, false).timeout.connect(toggle_pause)

# 新植物 / 新害虫展示（截图和调试用：--demo --demo-new）
func _setup_demo_new() -> void:
	for r in ROWS:
		place_plant("dew", r, 0)
	place_plant("bell", 0, 1)
	place_plant("burr", 0, 2)
	place_plant("bubble", 1, 1)
	place_plant("vine", 1, 3)
	place_plant("hive", 2, 1)
	place_plant("burr", 2, 2)
	place_plant("shell", 2, 4)
	place_plant("frost", 3, 1)
	place_plant("burr", 3, 2)
	place_plant("vine", 4, 2)
	place_plant("bell", 4, 1)
	var line := [["caterpillar", 0, 720.0], ["moth", 1, 820.0], ["ladybug", 2, 780.0], ["spider", 3, 820.0], ["caterpillar", 4, 600.0], ["ladybug", 0, 980.0], ["spider", 1, 1050.0], ["moth", 4, 1000.0]]
	for e in line:
		spawn_enemy(e[0], e[1], e[2])
	if G.has_arg("--demo-boss"):
		spawn_enemy("king", 2, 1010.0)
	wave_idx = 3
	wave_timer = 999.0
	demo_spawn_t = 4.0
	# 定时脚本：爆炸、小车出动，方便截到特效
	var tm := get_tree().create_timer(float(G.arg_value("--demo-chili", "6.5")), false)
	tm.timeout.connect(func():
		if grid[2][5] == null:
			place_plant("chili", 2, 5))
	get_tree().create_timer(float(G.arg_value("--demo-cart", "9.0")), false).timeout.connect(func():
		spawn_enemy("ant", 0, LAWN_X + 30.0))

# 第三批植物 / 害虫展示（截图用：--demo --demo3=plants|pests）
func _setup_demo3(mode: String) -> void:
	wave_idx = 3
	wave_timer = 999.0
	if mode == "v2a" or mode == "v2b":
		_setup_demo_v2(mode)
		return
	if mode == "plants":
		for r in ROWS:
			place_plant("twin" if r % 2 == 0 else "dew", r, 0)
		place_plant("thistle", 0, 2)
		place_plant("reed", 0, 1)
		place_plant("cone", 1, 1)
		place_plant("mint", 1, 4)
		place_plant("bamboo", 1, 6)
		place_plant("glow", 2, 2)
		place_plant("aloe", 2, 3)
		place_plant("bamboo", 2, 5)
		place_plant("reed", 3, 1)
		place_plant("thump", 3, 5)
		place_plant("glow", 4, 1)
		place_plant("berry", 4, 6)
		place_plant("berry", 3, 7)
		for b in [grid[4][6], grid[3][7]]:
			b.arm_t = 0.0
			b.armed = true
		grid[2][5].hp = 1500.0
		var line := [["dragonfly", 0, 760.0], ["moth", 0, 1000.0], ["ladybug", 0, 880.0], ["aphid", 1, 980.0], ["hopper", 1, 900.0], ["beetle", 2, 700.0], ["leafbug", 2, 960.0], ["mole", 3, 1000.0], ["snail", 3, 760.0], ["pillbug", 4, 980.0], ["ant", 4, 1100.0]]
		for e in line:
			spawn_enemy(e[0], e[1], e[2])
	else:
		for r in ROWS:
			place_plant("dew", r, 0)
		place_plant("burr", 0, 2)
		place_plant("burr", 1, 2)
		place_plant("shell", 1, 5)
		place_plant("frost", 2, 1)
		place_plant("twin", 2, 3)
		place_plant("cone", 3, 1)
		place_plant("burr", 4, 1)
		place_plant("vine", 4, 4)
		var line := [["aphid", 0, 900.0], ["medic", 0, 1040.0], ["beetle", 0, 1110.0], ["pillbug", 1, 860.0], ["dragonfly", 1, 760.0], ["thief", 2, 700.0], ["leafbug", 3, 720.0], ["mole", 4, 930.0]]
		for e in line:
			spawn_enemy(e[0], e[1], e[2])
		for e in enemies:
			if e.kind == "beetle":
				e.hp = e.max_hp * 0.4

# v2.0 新植物 / 新害虫展示（截图用：--demo --level=26 --demo3=v2a；--level=37 --demo3=v2b 夜晚）
func _setup_demo_v2(mode: String) -> void:
	var pl: Array
	var line: Array
	if mode == "v2a":
		pl = [["honey", 0, 0], ["marigold", 0, 1], ["netfern", 0, 2], ["pome", 0, 3], ["pear", 0, 6],
			["hyacinth", 1, 1], ["hyacinth", 1, 3], ["caltrop", 1, 6],
			["acorn", 2, 0], ["prism", 2, 1], ["burr", 2, 2], ["ember", 2, 3], ["shell", 2, 6],
			["hyacinth", 3, 2], ["caltrop", 3, 5],
			["corona", 4, 0], ["snare", 4, 2], ["nettle", 4, 5], ["pear", 4, 6]]
		line = [["hornet", 0, 830.0], ["balloon", 0, 1040.0], ["tortoise", 0, 960.0], ["strider", 1, 900.0], ["diver", 1, 1080.0],
			["tiger", 2, 760.0], ["rhino", 2, 1000.0], ["cicada", 2, 1130.0], ["strider", 3, 1020.0], ["slug", 4, 800.0], ["clicker", 4, 960.0], ["cricket", 4, 1100.0]]
	else:
		pl = [["moss", 0, 0], ["lantern", 0, 4], ["puffball", 0, 2], ["moss", 1, 0], ["armor", 1, 0], ["burr", 1, 1], ["burrking", 1, 1], ["bamboo", 1, 6],
			["moss", 2, 0], ["puffball", 2, 1], ["crystal", 2, 8], ["moss", 3, 0], ["snare", 3, 2], ["lantern", 3, 5], ["moss", 4, 0], ["netfern", 4, 2], ["nettle", 4, 6]]
		line = [["mantis", 0, 780.0], ["eggfly", 0, 1000.0], ["stick", 1, 860.0], ["shepherd", 1, 1060.0], ["dung", 2, 820.0], ["stag", 2, 1040.0],
			["snowmoth", 3, 880.0], ["termite", 3, 760.0], ["maggot", 3, 1060.0], ["cricket", 4, 960.0], ["mantis", 3, 1110.0]]
	for q in pl:
		if can_place(q[0], q[1], q[2]) == "":
			place_plant(q[0], q[1], q[2])
	for e in line:
		spawn_enemy(e[0], e[1], e[2])
	cards = ["hyacinth", "honey", "netfern", "pome", "prism", "ember", "corona", "snare", "marigold", "pear"] if mode == "v2a" else ["moss", "lantern", "puffball", "burrking", "armor", "crystal", "fan", "nettle", "snare", "netfern"]
	_setup_cards()


# ======================= v2.3 新植物、新害虫、新首领与战后统计 =======================
func record_dmg(pid: String, dmg: float, killed: bool) -> void:
	if pid != "":
		stat_dmg[pid] = float(stat_dmg.get(pid, 0.0)) + dmg
		if killed:
			stat_kills[pid] = int(stat_kills.get(pid, 0)) + 1
	if killed:
		stat_total_kills += 1

func crossbow_has_target(p) -> bool:
	for dr in [-1, 0, 1]:
		var rr: int = p.row + dr
		if rr >= 0 and rr < ROWS and enemy_ahead(rr, p.position.x):
			return true
	return false

func crossbow_fire(p) -> void:
	for dr in [-1, 0, 1]:
		var rr: int = p.row + dr
		if rr >= 0 and rr < ROWS and active_rows.has(rr):
			var b = ProjS.new()
			b.kind = "seed"
			b.game = self
			b.row = rr
			b.src_plant = p.kind
			b.dmg = 22.0
			b.origin_x = p.position.x
			b.position = p.muzzle()
			b.aim_y = LAWN_Y + CH * (float(rr) + 0.5) - 10.0
			b.z_index = rr * 10 + 6
			world.add_child(b)
	G.play("shoot_seed", 0.06)

func farthest_enemy(r: int, x: float):
	var best = null
	var bx := x
	for e in enemies:
		if not e.dead and not e.under and not e.submerged and e.position.x > bx and absf(e.row - r) <= 2:
			bx = e.position.x
			best = e
	return best

func shoot_star(p) -> void:
	var b = ProjS.new()
	b.kind = "star"
	b.game = self
	b.row = p.row
	b.src_plant = p.kind
	b.dmg = 42.0
	b.position = p.muzzle()
	b.target = bee_target(p.position)
	b.vel = Vector2(220, -100)
	b.z_index = 65
	world.add_child(b)
	G.play("bees", 0.06, 1.2)

func volt_chain(p, first) -> void:
	var hit := [first]
	var cur = first
	var dmgs := [36.0, 28.0, 22.0, 18.0]
	for i in dmgs.size():
		if cur == null or cur.dead:
			break
		var k: bool = cur.take_damage(dmgs[i], false, "elec")
		if not cur.dead and not cur.is_boss():
			cur.stun_t = maxf(cur.stun_t, 0.35)
		record_dmg(p.kind, dmgs[i], k)
		hit_fx("elec", cur.hit_point(), dmgs[i], k)
		var nxt = null
		var bd := 220.0
		for e in enemies:
			if not e.dead and not hit.has(e) and e.position.distance_to(cur.position) < bd:
				bd = e.position.distance_to(cur.position)
				nxt = e
		if nxt != null:
			hit.append(nxt)
		cur = nxt
	G.play("zap", 0.08)

func ricochet_next(pos: Vector2, exclude: Array):
	var best = null
	var bd := 200.0
	for e in enemies:
		if not e.dead and not e.under and not exclude.has(e):
			var d := pos.distance_to(e.position)
			if d < bd:
				bd = d
				best = e
	return best

func gust_check(p) -> bool:
	for e in enemies:
		if not e.dead and e.row == p.row and e.position.x > p.position.x - 10.0 and e.position.x < p.position.x + CW * 3.2:
			return true
	return false

func gust_blast(p) -> void:
	G.play("fan_gust", 0.08)
	spawn_fx("dust", p.position + Vector2(60, 0), Color(0.8, 0.96, 1.0))
	for e in enemies.duplicate():
		if e.dead or e.row != p.row or e.position.x < p.position.x - 10.0 or e.position.x > p.position.x + CW * 3.2:
			continue
		var dmg := 45.0 if e.is_air() else 18.0
		var k: bool = e.take_damage(dmg, false, "wind", 75.0)
		record_dmg(p.kind, dmg, k)

func charm_mist(p) -> void:
	G.play("puff_cloud", 0.08)
	spawn_fx("sparkle", p.position + Vector2(80, -10), Color(0.96, 0.55, 0.96))
	for e in enemies.duplicate():
		if e.dead or e.row != p.row or e.position.x < p.position.x or e.position.x > p.position.x + CW * 3.8:
			continue
		if not e.is_boss():
			e.confuse_t = maxf(e.confuse_t, 2.2)
		var k: bool = e.take_damage(24.0, false, "spore")
		record_dmg(p.kind, 24.0, k)

func shieldmoss_cast(p) -> void:
	G.play("armor_on", 0.1)
	for dc in [-1, 0, 1]:
		var cc: int = p.col + dc
		if cc >= 0 and cc < COLS and grid[p.row][cc] != null:
			var tp = grid[p.row][cc]
			tp.armor_max = maxf(tp.armor_max, 220.0)
			tp.armor_hp = maxf(tp.armor_hp, 220.0)
			spawn_fx("sparkle", tp.body_pos(), Color(0.45, 0.98, 0.72))

func healbell_pulse(p) -> bool:
	var any := false
	for dr in [-1, 0, 1]:
		for dc in [-1, 0, 1]:
			var rr: int = p.row + dr
			var cc: int = p.col + dc
			if rr >= 0 and rr < ROWS and cc >= 0 and cc < COLS and grid[rr][cc] != null:
				var tp = grid[rr][cc]
				if tp.hp < tp.max_hp or tp.iced > 0.0 or tp.webbed > 0.0 or tp.mud_t > 0.0:
					tp.hp = minf(tp.max_hp, tp.hp + 120.0)
					tp.iced = 0.0
					tp.webbed = 0.0
					tp.mud_t = 0.0
					spawn_fx("sparkle", tp.body_pos(), Color(0.55, 1.0, 0.65))
					any = true
	if any:
		G.play("heal", 0.1)
	return any

func snaptrap_bite(p) -> bool:
	for e in enemies.duplicate():
		if not e.dead and e.row == p.row and e.ground_ok() and e.position.x >= p.position.x - 10.0 and e.position.x <= p.position.x + CW * 1.35:
			var dmg := 1200.0 if not e.is_boss() else 450.0
			var k: bool = e.take_damage(dmg, false, "bite")
			record_dmg(p.kind, dmg, k)
			hit_fx("cone", e.hit_point(), dmg, k)
			G.play("chomp", 0.05)
			return true
	return false

func popcorn_burst(p) -> void:
	G.play("boom")
	add_shake(0.35, 7.0)
	spawn_fx("boom", p.position, Color(1.0, 0.72, 0.2))
	for e in enemies.duplicate():
		if e.dead or absi(e.row - p.row) > 1 or absf(e.position.x - p.position.x) > CW * 1.7:
			continue
		var dmg := 1100.0
		var k: bool = e.take_damage(dmg, false, "fire", 15.0)
		record_dmg(p.kind, dmg, k)
	remove_plant(p, false)

func v3_enemy_skill(e, sk: String) -> void:
	match sk:
		"wasp":
			for c in range(COLS - 1, -1, -1):
				var tp = grid[e.row][c]
				if tp != null and tp.position.x < e.position.x and e.position.x - tp.position.x < CW * 4.5:
					tp.take_damage(35.0)
					spawn_fx("sparkle", tp.body_pos(), Color(1.0, 0.85, 0.2))
					break
		"broodfly":
			for i in 2:
				_spawn_one("aphid", e.row, clampf(e.position.x + randf_range(-20, 20), LAWN_X + 60.0, LAWN_X + CW * COLS))
		"dewthief":
			for d in dews:
				if is_instance_valid(d) and not d.collected and d.position.distance_to(e.position) < 160.0:
					d.collected = true
					d.queue_free()
					e.speed *= 1.3
					G.play("steal", 0.1)
					break
		"drummer":
			for o in enemies:
				if not o.dead and o.position.distance_to(e.position) < CW * 1.8:
					o.haste_t = maxf(o.haste_t, 3.0)
		"aegisbug":
			for o in enemies:
				if not o.dead and o != e and o.position.distance_to(e.position) < CW * 1.8 and o.shield < 150.0:
					o.max_shield = maxf(o.max_shield, 150.0)
					o.shield = 150.0
					spawn_fx("sparkle", o.hit_point(), Color(0.45, 0.9, 1.0))
					break
		"mudspitter":
			for c in range(COLS - 1, -1, -1):
				var tp = grid[e.row][c]
				if tp != null and tp.position.x < e.position.x and e.position.x - tp.position.x < CW * 4.5:
					tp.mud_t = maxf(tp.mud_t, 4.0)
					spawn_fx("dust", tp.body_pos(), Color(0.45, 0.32, 0.2))
					break

func boss3_skill(b) -> void:
	match b.kind:
		"boss_mantis":
			# 跨行换路 + 镰风斩
			var nr: int = active_rows[rng.randi_range(0, active_rows.size() - 1)]
			b.row = nr
			b.position.y = LAWN_Y + CH * (float(nr) + 0.5)
			b.z_index = nr * 10 + 5
			for c in COLS:
				if grid[nr][c] != null:
					grid[nr][c].take_damage(75.0)
			add_shake(0.3, 6.0)
			G.play("lash", 0.1)
		"boss_crab":
			# 潮汐巨浪减速整行植物
			for c in COLS:
				if grid[b.row][c] != null:
					grid[b.row][c].mud_t = maxf(grid[b.row][c].mud_t, 4.0)
					grid[b.row][c].take_damage(60.0)
			spawn_fx("splash", b.position, Color(0.4, 0.85, 1.0))
			G.play("hit_water", 0.1)
		"boss_moth":
			# 幻影鳞粉加速全场害虫 + 光羽伤害随机植物
			for o in enemies:
				if not o.dead:
					o.haste_t = maxf(o.haste_t, 3.5)
			longhorn_bomb(b)
		"boss_beetle":
			# 熔岩陨石轰炸 2 株植物
			longhorn_bomb(b)
			longhorn_bomb(b)
		"boss_centipede":
			# 掘地换路 + 毒雾伤害前方植物
			var nr2: int = active_rows[rng.randi_range(0, active_rows.size() - 1)]
			b.row = nr2
			b.position.y = LAWN_Y + CH * (float(nr2) + 0.5)
			b.z_index = nr2 * 10 + 5
			for c in COLS:
				if grid[nr2][c] != null:
					grid[nr2][c].mud_t = maxf(grid[nr2][c].mud_t, 4.5)
					grid[nr2][c].take_damage(90.0)
			add_shake(0.35, 8.0)
			G.play("boss_stomp", 0.1)

# 结算面板加上战后统计后可能高于屏幕：整体等比缩小到屏幕高度以内
func _fit_end_panel(ep: Control) -> void:
	await get_tree().process_frame
	if not is_instance_valid(ep) or ep.get_child_count() == 0:
		return
	var cc := ep.get_child(0)
	if not (cc is CenterContainer) or cc.get_child_count() == 0:
		return
	var pc: Control = cc.get_child(0)
	var avail := get_viewport_rect().size.y - 12.0
	if pc.size.y > avail:
		var k := avail / pc.size.y
		pc.pivot_offset = pc.size * 0.5
		pc.scale = Vector2(k, k)

func _build_stats_box() -> Control:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.wood("wood_card"))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	var hdr := UI.label("战后统计", 20, Color(0.35, 0.22, 0.08), true)
	vb.add_child(hdr)
	var line1 := UI.label("击杀 %d 只  ·  种植 %d 株  ·  露珠 +%d / -%d" % [stat_total_kills, stat_planted, stat_dew_got, stat_dew_spent], 16, Color(0.45, 0.3, 0.14), true)
	vb.add_child(line1)
	var arr: Array = []
	for pid in stat_dmg.keys():
		arr.append([pid, float(stat_dmg[pid]), int(stat_kills.get(pid, 0))])
	arr.sort_custom(func(a, b): return a[1] > b[1])
	if not arr.is_empty():
		var parts: Array = []
		for i in mini(3, arr.size()):
			var pid: String = str(arr[i][0])
			var nm: String = str(D.PLANTS[pid]["name"]) if D.PLANTS.has(pid) else pid
			parts.append("%d.%s %d伤" % [i + 1, nm, int(round(arr[i][1]))])
		var line2 := UI.label("输出榜：" + "  |  ".join(parts), 15, Color(0.55, 0.32, 0.1))
		vb.add_child(line2)
	return panel

func _unhandled_key_input(event: InputEvent) -> void:
	# 调试作弊键（仅在 --debug 启动参数下可用）：F1-F5 生成新害虫，F6 加露珠
	if not G.has_arg("--debug") or not (event is InputEventKey) or not event.pressed:
		return
	var m := {KEY_F1: "caterpillar", KEY_F2: "moth", KEY_F3: "ladybug", KEY_F4: "spider", KEY_F5: "king"}
	if m.has(event.keycode):
		spawn_enemy(m[event.keycode], randi() % ROWS)
	elif event.keycode == KEY_F6:
		add_dew(500)

# ---------------- 绘制 ----------------
func _draw() -> void:
	draw_rect(Rect2(-20 - base_off.x, -20 - base_off.y, 1320 + base_off.x * 2.0, 760 + base_off.y * 2.0), theme["bg"])
	# 3D 渲染的关卡背景（棋盘格、小屋、小路都在图里，和格子坐标一一对应）
	var bgi := clampi(theme_idx, 0, G.bg_tex.size() - 1)
	if not G.bg_tex.is_empty():
		var bt: Texture2D = G.bg_tex[bgi]
		# 宽屏：两边镜像铺满
		G.draw_mirror(self, bt, base_off.x)
	# 被水淹的行
	for r in ROWS:
		if not active_rows.has(r):
			var rr := Rect2(LAWN_X - 6, LAWN_Y + CH * float(r) + 2, CW * COLS + 12, CH - 4)
			draw_rect(rr, Color(0.25, 0.5, 0.75, 0.72))
			for i in 9:
				var wx := LAWN_X + 40.0 + float(i) * 100.0 + sin(fog_t * 1.5 + float(i + r)) * 10.0
				var wy := rr.position.y + 30.0 + float(i % 2) * 18.0
				draw_arc(Vector2(wx, wy), 14, PI * 1.15, PI * 1.85, 8, Color(0.8, 0.92, 1.0, 0.7), 2.5)
				draw_arc(Vector2(wx + 26, wy), 14, PI * 1.15, PI * 1.85, 8, Color(0.8, 0.92, 1.0, 0.7), 2.5)
	# v2.0：水面行的波光
	for r in water_rows:
		var y0 := LAWN_Y + CH * float(r)
		for i in 12:
			var wx := LAWN_X + 30.0 + float(i) * 76.0 + sin(fog_t * 0.8 + float(i * 3 + r)) * 14.0
			var wy := y0 + 22.0 + float((i * 7) % 3) * 16.0
			var wa := 0.25 + 0.2 * sin(fog_t * 2.0 + float(i))
			draw_arc(Vector2(wx, wy), 12, PI * 1.15, PI * 1.85, 8, Color(0.9, 0.97, 1.0, wa), 2.0)
	_draw_ambient()
	# 屋脊：直线子弹过不去的提示（选中直线射手时高亮）
	if roof and selected != "" and not D.LOBBERS.has(selected) and state == "play":
		var rx := ridge_x()
		draw_rect(Rect2(LAWN_X, LAWN_Y, rx - LAWN_X, CH * ROWS), Color(1.0, 0.5, 0.3, 0.08 + 0.04 * sin(fog_t * 4.0)))
		draw_line(Vector2(rx, LAWN_Y), Vector2(rx, LAWN_Y + CH * ROWS), Color(1, 0.6, 0.4, 0.7), 3.0)
	# 寒潮：被冻的那一行泛蓝
	if frost_flash > 0.0 and frost_row >= 0:
		var fa := clampf(frost_flash, 0.0, 1.0)
		draw_rect(Rect2(LAWN_X, LAWN_Y + CH * float(frost_row), CW * COLS, CH), Color(0.75, 0.9, 1.0, 0.35 * fa))
	if snow and frost_t < 3.0 and state == "play":
		# 寒潮预警：顶部飘雪变密
		var wa2 := (3.0 - frost_t) / 3.0
		for i in 14:
			var sx := LAWN_X + fmod(float(i * 131) + fog_t * 40.0, CW * COLS)
			var sy := LAWN_Y + fmod(float(i * 71) + fog_t * 90.0, CH * ROWS)
			draw_circle(Vector2(sx, sy), 3.0, Color(1, 1, 1, 0.7 * wa2))
	# 大波来袭：右侧红色渐变 + 每行闪烁的箭头
	if warn_t > 0.0:
		warn_t -= get_process_delta_time()
		var wa := clampf(warn_t, 0.0, 1.0) * (0.55 + 0.45 * sin(fog_t * 10.0))
		var xr := LAWN_X + CW * COLS
		var rz := Color(1, 0.2, 0.1, 0.0)
		var rc := Color(1, 0.2, 0.1, 0.35 * wa)
		draw_polygon(PackedVector2Array([Vector2(xr - 160, LAWN_Y), Vector2(xr + 40, LAWN_Y), Vector2(xr + 40, LAWN_Y + CH * ROWS), Vector2(xr - 160, LAWN_Y + CH * ROWS)]), PackedColorArray([rz, rc, rc, rz]))
		for r in active_rows:
			var cy := LAWN_Y + CH * (float(r) + 0.5)
			for j in 2:
				var ax := xr - 20.0 - float(j) * 22.0 - fmod(fog_t * 60.0, 22.0)
				draw_polyline(PackedVector2Array([Vector2(ax + 10, cy - 12), Vector2(ax - 4, cy), Vector2(ax + 10, cy + 12)]), Color(1, 0.35, 0.25, 0.9 * wa), 4.0)
	# 悬停高亮 + v2.3 种植范围预览（柔和半透明高亮射程/作用格）
	if selected != "" and hover.x >= 0 and state == "play":
		if selected != "shovel":
			var rng_col := Color(0.45, 0.92, 1.0, 0.18)
			if selected in ["chili", "mint", "aloe", "popcorn", "warhorn", "healbell", "sunbell", "frostbell", "pome"]:
				for dr in [-1, 0, 1]:
					for dc in [-1, 0, 1]:
						var rr: int = hover.y + dr
						var cc: int = hover.x + dc
						if rr >= 0 and rr < ROWS and cc >= 0 and cc < COLS:
							draw_rect(Rect2(LAWN_X + CW * float(cc) + 4, LAWN_Y + CH * float(rr) + 4, CW - 8, CH - 8), Color(1.0, 0.78, 0.35, 0.22))
			elif selected in ["vine", "thump", "gustreed", "snaptrap", "puffball", "charmorchid"]:
				var span := 1 if selected == "snaptrap" else (2 if selected in ["vine", "thump"] else 3)
				for dc in range(0, span + 1):
					var cc: int = hover.x + dc
					if cc < COLS:
						draw_rect(Rect2(LAWN_X + CW * float(cc) + 4, LAWN_Y + CH * float(hover.y) + 4, CW - 8, CH - 8), Color(0.5, 1.0, 0.65, 0.22))
			elif selected == "crossbow":
				for dr in [-1, 0, 1]:
					var rr: int = hover.y + dr
					if rr >= 0 and rr < ROWS:
						draw_rect(Rect2(LAWN_X + CW * float(hover.x) + 4, LAWN_Y + CH * float(rr) + 4, CW * float(COLS - hover.x) - 8, CH - 8), rng_col)
			elif selected == "shieldmoss":
				for dc in [-1, 0, 1]:
					var cc: int = hover.x + dc
					if cc >= 0 and cc < COLS:
						draw_rect(Rect2(LAWN_X + CW * float(cc) + 4, LAWN_Y + CH * float(hover.y) + 4, CW - 8, CH - 8), Color(0.45, 1.0, 0.72, 0.25))
			elif selected in ["starflower", "hive", "crystal", "fan"]:
				draw_rect(Rect2(LAWN_X + 4, LAWN_Y + 4, CW * COLS - 8, CH * ROWS - 8), Color(0.85, 0.9, 1.0, 0.1))
			elif not selected in ["dew", "twin", "honey", "moss", "lotusbank", "shell", "bamboo", "ironbark", "pear", "armor", "berry", "nettle", "caltrop"]:
				draw_rect(Rect2(LAWN_X + CW * float(hover.x) + 4, LAWN_Y + CH * float(hover.y) + 4, CW * float(COLS - hover.x) - 8, CH - 8), rng_col)
		draw_rect(Rect2(LAWN_X + 4, LAWN_Y + CH * float(hover.y) + 3, CW * COLS - 8, CH - 6), Color(1, 1, 1, 0.1))
		var hr := Rect2(LAWN_X + CW * float(hover.x) + 6, LAWN_Y + CH * float(hover.y) + 5, CW - 12, CH - 10)
		var ok_cell: bool = (selected == "shovel" and grid[hover.y][hover.x] != null) or (selected != "shovel" and can_place(selected, hover.y, hover.x) == "")
		var pulse_a := 0.75 + 0.25 * sin(fog_t * 6.0)
		if selected == "shovel":
			_draw_shovel_cell(self, hr, ok_cell, pulse_a)
		else:
			draw_rect(hr, Color(1, 1, 0.6, 0.3) if ok_cell else Color(1, 0.3, 0.25, 0.3))
			draw_rect(hr, (Color(1, 1, 0.7, pulse_a) if ok_cell else Color(1, 0.4, 0.3, pulse_a)), false, 4.0)
	# 顶部木板栏
	# 宽屏时顶栏一直铺到屏幕两边
	var ox := G.off().x + 20.0
	draw_rect(Rect2(-ox, -20, 1280 + ox * 2.0, 152), Color(0.5, 0.33, 0.18))
	for i in 4:
		draw_line(Vector2(-ox, float(i) * 38.0), Vector2(1280 + ox, float(i) * 38.0), Color(0.42, 0.27, 0.14), 3.0)
	draw_rect(Rect2(-ox, 128, 1280 + ox * 2.0, 6), Color(0.35, 0.22, 0.1))
	# 露珠计数框
	draw_rect(Rect2(10, 10, 104, 112), Color(0.3, 0.2, 0.1))
	draw_rect(Rect2(14, 14, 96, 104), Color(0.93, 0.86, 0.68))
	G.draw_spr(self, "proj_dew", 0, DEW_POS + Vector2(0, 0), 1.9)
	# 卡片底
	if conveyor:
		var br := Rect2(CARD_X - 8, CARD_Y - 4, card_rect(8).position.x - CARD_X + 4, CARD_H + 8)
		draw_rect(br, Color(0.22, 0.2, 0.2))
		var off := fmod(belt_scroll, 30.0)
		for i in 40:
			var x := br.end.x - float(i) * 30.0 + off - 30.0
			if x < br.position.x or x > br.end.x - 10:
				continue
			draw_polyline(PackedVector2Array([Vector2(x + 10, br.end.y - 14), Vector2(x, br.end.y - 8), Vector2(x + 10, br.end.y - 2)]), Color(0.5, 0.48, 0.45), 3.0)
		for i in range(cards.size(), 8):
			draw_rect(card_rect(i), Color(1, 1, 1, 0.08), false, 2.0)
	for i in cards.size():
		var rc := card_rect(i)
		draw_rect(rc.grow(3), Color(0.3, 0.2, 0.1))
		draw_rect(rc, Color(0.95, 0.9, 0.75))
		draw_rect(Rect2(rc.position + Vector2(5, 5), Vector2(rc.size.x - 10, 72)), Color(0.72, 0.86, 0.6))
	_draw_shovel_slot(self, shovel_slot_rect())

# ---------------- v2.5.7 铲子：3D 软胶图标 + 木质园艺工具槽 ----------------
static var _shovel_tex: Texture2D = null

static func shovel_tex() -> Texture2D:
	if _shovel_tex == null and ResourceLoader.exists("res://art/ui/shovel_icon.png"):
		_shovel_tex = load("res://art/ui/shovel_icon.png")
	return _shovel_tex

# 铲子槽的位置：传送带关卡固定在第 8 格卡片右侧
func shovel_slot_rect() -> Rect2:
	if conveyor:
		return Rect2(card_rect(8).position + Vector2(10, 14), Vector2(70, 70))
	return shovel_rect()

# 画 3D 软胶小铲子；rot 为弧度，scale_xy 用于 Q 弹挤压
static func draw_shovel_icon(ci: CanvasItem, c: Vector2, size: float, rot: float = 0.0, scale_xy: Vector2 = Vector2.ONE, mod: Color = Color.WHITE) -> void:
	var tex := shovel_tex()
	if tex == null:
		return
	ci.draw_set_transform(c, rot, scale_xy)
	ci.draw_texture_rect(tex, Rect2(-size * 0.5, -size * 0.5, size, size), false, mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _shovel_box(ci: CanvasItem, r: Rect2, bg: Color, border: Color, bw: int, radius: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(int(round(radius)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, r)

func _draw_shovel_slot(ci: CanvasItem, sr: Rect2) -> void:
	var active := selected == "shovel"
	var mp := get_global_mouse_position() - position
	var hov := (not touch) and state == "play" and sr.has_point(mp)
	var k := sr.size.x / 84.0
	var c := sr.get_center()
	var sc := 1.0
	if hov:
		sc += 0.05
	if active:
		sc += 0.02 + 0.015 * sin(fog_t * 5.0)
	var r := Rect2(c - sr.size * sc * 0.5, sr.size * sc)
	var rad := 14.0 * k
	# 柔和底阴影
	_shovel_box(ci, Rect2(r.position + Vector2(0, 4.0 * k), r.size), Color(0.16, 0.09, 0.03, 0.32), Color(0, 0, 0, 0), 0, rad)
	if active:
		# 激活：暖珊瑚红 / 琥珀金发光外圈
		var glow := 0.55 + 0.35 * sin(fog_t * 6.0)
		for i in 3:
			var g := float(3 - i) * 3.0 * k
			_shovel_box(ci, r.grow(g), Color(1.0, 0.55, 0.3, 0.0), Color(1.0, 0.62, 0.32, 0.16 * glow + 0.06 * float(i)), 3, rad + g)
	# 木质外框
	var frame := Color(0.56, 0.36, 0.18) if not hov else Color(0.64, 0.42, 0.21)
	if active:
		frame = Color(0.93, 0.45, 0.30)
	_shovel_box(ci, r, frame, Color(0.30, 0.19, 0.09), 3, rad)
	# 内衬：暖米白（激活时偏暖珊瑚奶油色）
	var inner := r.grow(-5.0 * k)
	var cream := Color(0.97, 0.92, 0.78) if not hov else Color(1.0, 0.96, 0.84)
	if active:
		cream = Color(1.0, 0.89, 0.76)
	_shovel_box(ci, inner, cream, Color(0.40, 0.25, 0.11, 0.55), 2, rad - 4.0 * k)
	# 顶部柔和高光
	var hi := StyleBoxFlat.new()
	hi.bg_color = Color(1, 1, 1, 0.28 if not active else 0.34)
	hi.set_corner_radius_all(int(round(rad - 5.0 * k)))
	hi.corner_radius_bottom_left = 2
	hi.corner_radius_bottom_right = 2
	ci.draw_style_box(hi, Rect2(inner.position + Vector2(3, 3) * k, Vector2(inner.size.x - 6.0 * k, inner.size.y * 0.30)))
	# 底部标签条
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
	# 图标
	var icon_area := Rect2(inner.position, Vector2(inner.size.x, inner.size.y - lab_h))
	var ic := icon_area.get_center() + Vector2(0, 1.0 * k)
	var isize := minf(icon_area.size.x, icon_area.size.y) * 1.12
	var rot := 0.0
	var sq := Vector2.ONE
	if hov:
		rot = -0.10 + 0.03 * sin(fog_t * 9.0)
		var q := sin(fog_t * 9.0) * 0.025
		sq = Vector2(1.0 + q, 1.0 - q)
	if active:
		rot = 0.12 * sin(fog_t * 7.0)
	# 图标下的柔和投影
	draw_shovel_icon(ci, ic + Vector2(1.5, 2.5) * k, isize, rot, sq, Color(0.25, 0.14, 0.05, 0.22))
	draw_shovel_icon(ci, ic, isize, rot, sq)
	# 快捷键小角标 [Q]（电脑）
	if not touch:
		var bs := maxf(16.0, 18.0 * k)
		var br := Rect2(r.position + Vector2(-4.0, -5.0) * k, Vector2(bs, bs))
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.36, 0.22, 0.09) if not active else Color(0.80, 0.32, 0.20)
		bsb.border_color = Color(1.0, 0.93, 0.72)
		bsb.set_border_width_all(2)
		bsb.set_corner_radius_all(int(round(bs * 0.5)))
		ci.draw_style_box(bsb, br)
		ci.draw_string(G.font_bold, Vector2(br.position.x, br.position.y + bs * 0.5 + 5.0 * k), "Q", HORIZONTAL_ALIGNMENT_CENTER, bs, int(round(maxf(11.0, 12.0 * k))), Color(1.0, 0.95, 0.8))

# 铲子悬停格子：可铲的植物格用暖珊瑚色圆角虚线框 + 淡淡底色；空格子只给很淡的提示
func _draw_shovel_cell(ci: CanvasItem, hr: Rect2, ok: bool, pulse: float) -> void:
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
		_dashed_round_rect(ci, hr.grow(1.5), 12.0, edge, 6.0, 12.0, 6.0)
		_dashed_round_rect(ci, hr, 12.0, col, 4.0, 12.0, 6.0)
	else:
		sb.bg_color = Color(0.35, 0.22, 0.12, 0.10)
		sb.border_color = Color(0.45, 0.30, 0.16, 0.35)
		sb.set_border_width_all(2)
		ci.draw_style_box(sb, hr)

func _dashed_round_rect(ci: CanvasItem, r: Rect2, rad: float, col: Color, w: float, dash: float, gap: float) -> void:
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
	var phase := fmod(fog_t * 18.0, period)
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

# 拿着铲子时跟随鼠标的 3D 小铲子：悬停在可铲植物上时轻轻晃动
func _draw_shovel_cursor(ci: CanvasItem) -> void:
	if touch:
		return
	var m := get_global_mouse_position() - position
	var on_plant := false
	if hover.x >= 0 and hover.y >= 0 and hover.y < ROWS and hover.x < COLS:
		on_plant = grid[hover.y][hover.x] != null
	var wig := (0.16 * sin(fog_t * 16.0)) if on_plant else (0.03 * sin(fog_t * 3.0))
	var rot := -0.35 + wig
	var size := 78.0
	var c := m + Vector2(20, -22)
	draw_shovel_icon(ci, c + Vector2(2, 3), size, rot, Vector2.ONE, Color(0.15, 0.08, 0.02, 0.28))
	draw_shovel_icon(ci, c, size, rot)

var _fog_puff: Texture2D = null
var _fog_edge: Texture2D = null

# 柔和的雾团贴图（径向渐变）和雾边缘（横向渐变），第一次用时生成
func _fog_textures() -> void:
	if _fog_puff != null:
		return
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.6))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	_fog_puff = gt
	var g2 := Gradient.new()
	g2.set_color(0, Color(1, 1, 1, 0))
	g2.set_color(1, Color(1, 1, 1, 1))
	var et := GradientTexture2D.new()
	et.gradient = g2
	et.width = 64
	et.height = 4
	_fog_edge = et

func _draw_fog(ci: CanvasItem) -> void:
	if fun_mode == "weather":
		_draw_weather_fx(ci)
	fog_t += get_process_delta_time()
	if fog_col >= COLS:
		return
	_fog_textures()
	# v2.0：雾按格子画（灯笼果照亮的格子、蒲扇叶吹过后会散开），用柔和的雾团叠出云雾感
	var clear_k := clampf(fog_clear_t / 2.0, 0.0, 1.0)
	var base_a := 0.62 * (1.0 - clear_k)
	if base_a <= 0.01:
		return
	var fc := Color(0.84, 0.87, 0.92)
	var x0 := LAWN_X + CW * float(fog_col)
	var x1 := LAWN_X + CW * COLS
	var xr := 1280.0 + G.off().x + 40.0
	# 底层：没被照亮的格子铺一层薄雾
	for r in ROWS:
		for c in range(fog_col, COLS):
			if lit_cells.has(Vector2i(c, r)):
				continue
			ci.draw_rect(Rect2(LAWN_X + CW * float(c), LAWN_Y + CH * float(r), CW, CH), Color(fc, base_a * 0.85))
	ci.draw_rect(Rect2(x1, LAWN_Y, xr - x1, CH * ROWS), Color(fc, base_a * 0.85))
	# 雾的左边缘：横向渐变，不是硬边
	ci.draw_texture_rect(_fog_edge, Rect2(x0 - 70.0, LAWN_Y, 70.0, CH * ROWS), false, Color(fc, base_a * 0.5))
	# 上层：缓慢飘动的大雾团
	for r in ROWS + 1:
		for c in range(fog_col, COLS + 3):
			var ph := float(r * 7 + c * 3)
			var lit := lit_cells.has(Vector2i(c, r)) or lit_cells.has(Vector2i(c, r - 1))
			var a := base_a * (0.2 if lit else 0.6)
			var cx := LAWN_X + CW * (float(c) + 0.5) + sin(fog_t * 0.35 + ph) * 22.0
			var cy := LAWN_Y + CH * float(r) + cos(fog_t * 0.27 + ph * 1.3) * 12.0
			var sz := CW * (1.9 + 0.35 * sin(ph))
			ci.draw_texture_rect(_fog_puff, Rect2(cx - sz * 0.5, cy - sz * 0.42, sz, sz * 0.84), false, Color(0.95, 0.96, 0.99, a))
	# 灯笼果的暖光
	for k in lit_cells.keys():
		var cc: Vector2i = k
		if cc.x >= fog_col:
			var cp := Vector2(LAWN_X + CW * (float(cc.x) + 0.5), LAWN_Y + CH * (float(cc.y) + 0.5))
			ci.draw_texture_rect(_fog_puff, Rect2(cp - Vector2(CW, CW) * 0.7, Vector2(CW, CW) * 1.4), false, Color(1.0, 0.85, 0.5, 0.12))

func _draw_hud(ci: CanvasItem) -> void:
	var f: Font = G.font_bold
	if conveyor:
		ci.draw_string(f, Vector2(14, 100), "传送带", HORIZONTAL_ALIGNMENT_CENTER, 96, 20, Color(0.3, 0.2, 0.08))
	else:
		ci.draw_string(f, Vector2(14, 104 + dew_bump * 2.0), str(dew), HORIZONTAL_ALIGNMENT_CENTER, 96, int(30 + dew_bump * 8.0), Color(0.3, 0.2, 0.08).lerp(Color(0.1, 0.45, 0.85), dew_bump))
	for i in cards.size():
		var id: String = cards[i]
		var rc := card_rect(i)
		var pd: Dictionary = D.PLANTS[id]
		var nfs := 15 if str(pd["name"]).length() <= 3 else 13
		if card_w < CARD_W:
			nfs = 14 if str(pd["name"]).length() <= 3 else 11
		ci.draw_string(G.font, rc.position + Vector2(0, 94), str(pd["name"]), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, nfs, Color(0.3, 0.2, 0.1))
		if conveyor:
			if sel_idx == i:
				ci.draw_rect(rc.grow(2), Color(1, 0.95, 0.3), false, 4.0)
			continue
		ci.draw_string(f, rc.position + Vector2(0, 110), str(pd["cost"]), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, 17, Color(0.15, 0.35, 0.6))
		var left := float(cd[id])
		var poor := dew < int(pd["cost"])
		if poor or left > 0.0:
			ci.draw_rect(rc, Color(0.05, 0.05, 0.1, 0.45))
		if poor:
			# 露珠不够：价格变红
			ci.draw_rect(Rect2(rc.position + Vector2(4, 96), Vector2(rc.size.x - 8, 18)), Color(0.55, 0.1, 0.08, 0.85))
			ci.draw_string(f, rc.position + Vector2(0, 110), str(pd["cost"]), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, 17, Color(1, 0.85, 0.8))
		if left > 0.0:
			var k := left / float(pd["cd"])
			ci.draw_rect(Rect2(rc.position, Vector2(rc.size.x, rc.size.y * k)), Color(0, 0, 0, 0.4))
			# 冷却扫光：下沿一条亮线跟着往上走
			ci.draw_line(rc.position + Vector2(2, rc.size.y * k), rc.position + Vector2(rc.size.x - 2, rc.size.y * k), Color(1, 1, 0.85, 0.7), 2.0)
			card_flash[id] = 0.35
			ci.draw_string(f, rc.position + Vector2(0, 58), "%d" % int(ceil(left)), HORIZONTAL_ALIGNMENT_CENTER, rc.size.x, 26, Color(1, 1, 1, 0.95))
		if left <= 0.0 and float(card_flash.get(id, 0.0)) > 0.0 and float(card_flash[id]) < 0.34:
			# 冷却结束的一闪
			var cf := float(card_flash[id]) / 0.34
			ci.draw_rect(rc, Color(1, 1, 0.85, 0.55 * cf))
		if left > 0.0:
			pass
		elif not poor:
			# 可以种：卡片边缘淡淡发光
			ci.draw_rect(rc.grow(1), Color(1, 0.95, 0.55, 0.35 + 0.2 * sin(fog_t * 3.0)), false, 2.0)
		if selected == id:
			ci.draw_rect(rc.grow(3), Color(1, 0.95, 0.3, 0.75 + 0.25 * sin(fog_t * 8.0)), false, 5.0)
	# 冰晶果全屏冷光、蒲扇叶的风
	if freeze_flash > 0.0:
		ci.draw_rect(Rect2(-G.off().x - 20, -20, 1320 + G.off().x * 2.0, 760), Color(0.7, 0.9, 1.0, 0.3 * freeze_flash))
	if wind_t > 0.0:
		for i in 18:
			var wy := LAWN_Y + fmod(float(i * 47), CH * ROWS)
			var wx := LAWN_X + fmod(float(i * 139) + (1.2 - wind_t) * 900.0, CW * COLS + 200.0)
			ci.draw_line(Vector2(wx, wy), Vector2(wx + 70, wy - 6), Color(1, 1, 1, 0.55 * wind_t), 3.0)
	# 卡片提示（电脑：鼠标悬停；手机：选中时）
	var tip_id := ""
	var tip_i := -1
	var mp := get_global_mouse_position() - position
	if state == "play" and not touch:
		for i in cards.size():
			if card_rect(i).has_point(mp):
				tip_id = cards[i]
				tip_i = i
	if tip_id != "" and D.PLANTS.has(tip_id):
		var pd2: Dictionary = D.PLANTS[tip_id]
		var desc: String = str(pd2["desc"])
		var tr := Rect2(card_rect(tip_i).position + Vector2(0, CARD_H + 10), Vector2(300, 74))
		tr.position.x = clampf(tr.position.x, 10.0, 1270.0 - tr.size.x)
		ci.draw_rect(tr.grow(3), Color(0.3, 0.2, 0.1, 0.95))
		ci.draw_rect(tr, Color(0.98, 0.94, 0.8, 0.97))
		ci.draw_string(G.font_bold, tr.position + Vector2(10, 22), "%s  ·  %d 露珠" % [pd2["name"], int(pd2["cost"])], HORIZONTAL_ALIGNMENT_LEFT, 280, 17, Color(0.35, 0.2, 0.08))
		ci.draw_multiline_string(G.font, tr.position + Vector2(10, 44), desc, HORIZONTAL_ALIGNMENT_LEFT, 280, 13, 2, Color(0.3, 0.25, 0.2))
	if msg_t > 0.0:
		# v2.1：提示改成草地上方居中的小气泡，不再压住卡片栏
		var ma := minf(1.0, msg_t * 2.0)
		var mw := f.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36.0
		var mr := Rect2(LAWN_X + CW * COLS * 0.5 - mw * 0.5, CARD_Y + CARD_H + 26.0, mw, 36)
		var msb := StyleBoxFlat.new()
		msb.bg_color = Color(0.25, 0.12, 0.06, 0.82 * ma)
		msb.set_corner_radius_all(18)
		ci.draw_style_box(msb, mr)
		ci.draw_string(f, mr.position + Vector2(18, 26), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.9, 0.75, ma))
	if fun_mode == "weather" and weather != "":
		_draw_weather_card(ci)
	# 关卡名和进度条
	var sre := shovel_rect().end.x if not conveyor else card_rect(8).position.x + 80.0
	var px := maxf(820.0, sre + 16.0)
	var bw := minf(320.0, (pause_btn.position.x - 14.0 if pause_btn != null else 1150.0) - px)
	var title_s: String = ("沙盒演武 · " + str(D.THEME_NAMES[theme_idx])) if sandbox else (("无尽模式 · " + str(level["name"])) if endless else ("%s · %s" % [level["id"], level["name"]]))
	if endless and not season_mod.is_empty():
		var ma: Dictionary = season_mod.get("a", {})
		var mb: Dictionary = season_mod.get("b", {})
		title_s += "　本周：" + str(ma.get("name", "")) + " / " + str(mb.get("name", ""))
	ci.draw_string(f, Vector2(px, 40), title_s, HORIZONTAL_ALIGNMENT_LEFT, maxf(80.0, bw), 22 if bw >= 300.0 else (17 if bw >= 165.0 else 14), Color(1, 0.95, 0.8))
	if not sandbox:
		var bar := Rect2(px, 58, bw, 22)
		ci.draw_rect(bar.grow(3), Color(0.25, 0.15, 0.06))
		ci.draw_rect(bar, Color(0.35, 0.3, 0.25))
		var prog := float(wave_idx) / float(maxi(1, waves.size()))
		if endless:
			prog = float(wave_idx % 10) / 10.0
		ci.draw_rect(Rect2(bar.position, Vector2(bar.size.x * prog, bar.size.y)), Color(0.55, 0.85, 0.3))
		for i in waves.size():
			if waves[i]["big"]:
				var fx := bar.position.x + bar.size.x * float(i + 1) / float(waves.size()) - 6.0
				ci.draw_line(Vector2(fx, 52), Vector2(fx, 84), Color(0.3, 0.2, 0.1), 2.0)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(fx, 52), Vector2(fx - 14, 57), Vector2(fx, 62)]), Color(0.9, 0.2, 0.2) if wave_idx > i else Color(0.85, 0.8, 0.7))
		DU.ellipse(ci, Vector2(bar.position.x + bar.size.x * prog, 69), 10, 8, Color(0.8, 0.2, 0.15))
		ci.draw_circle(Vector2(bar.position.x + bar.size.x * prog - 8, 66), 5, Color(0.8, 0.2, 0.15))
	if boss != null and is_instance_valid(boss):
		# 蝗虫大王血条放在顶部栏里，不再压在草地上
		var bb := Rect2(px + 70, 94, bw - 70, 16)
		ci.draw_string(f, Vector2(px, 109), str(D.ENEMIES[boss.kind]["name"]).substr(0, 4), HORIZONTAL_ALIGNMENT_LEFT, 68, 15, Color(1, 0.85, 0.4))
		if boss.kind != "king":
			for ph in ([0.6, 0.25] if boss.kind == "longhorn" else [0.66, 0.33]):
				var phx: float = bb.position.x + bb.size.x * ph
				ci.draw_line(Vector2(phx, bb.position.y - 2), Vector2(phx, bb.end.y + 2), Color(0.3, 0.1, 0.05), 2.0)
		ci.draw_rect(bb.grow(3), Color(0.25, 0.08, 0.05))
		ci.draw_rect(bb, Color(0.35, 0.18, 0.12))
		ci.draw_rect(Rect2(bb.position, Vector2(bb.size.x * maxf(0.0, boss.hp) / boss.max_hp, bb.size.y)), Color(0.95, 0.68, 0.15))
		ci.draw_rect(Rect2(bb.position, Vector2(bb.size.x * maxf(0.0, boss.hp) / boss.max_hp, 5)), Color(1, 0.88, 0.45))
	elif not sandbox:
		var wt := ("关卡进度  第 %d / %d 波" if bw >= 300.0 else "第 %d / %d 波") % [wave_idx, waves.size()]
		if endless:
			wt = "第 %d 波 · 最佳 %d" % [wave_idx, G.endless_best]
		ci.draw_string(G.font, Vector2(px, 110), wt, HORIZONTAL_ALIGNMENT_LEFT, 330, 18, Color(1, 0.95, 0.8))
	_draw_nectar_hud(ci)
	_draw_boss_overlay(ci)
	if selected == "shovel":
		_draw_shovel_cursor(ci)
	elif selected == "nectar":
		_draw_nectar_drop(ci, get_global_mouse_position() - position, 1.15, fog_t)


# ---------------- v2.1 趣味模式：天气大乱斗 ----------------
func weather_mul() -> float:
	return 0.6 if weather == "cold" else 1.0

func _next_weather() -> void:
	if weather_bag.is_empty():
		weather_bag = ["sun", "wind", "storm", "cold", "pollen"]
		weather_bag.shuffle()
		if weather_bag[0] == weather:
			weather_bag.append(weather_bag.pop_front())
	weather = weather_bag.pop_front()
	# 测试 / 截图用：--weather=storm 固定某种天气
	var fw := G.arg_value("--weather", "")
	if WEATHERS.has(fw):
		weather = fw
	weather_t = 22.0
	weather_fx_t = 2.5
	weather_flash = 1.0
	var wd: Dictionary = WEATHERS[weather]
	_show_banner("天气变了：%s！" % wd["name"], wd["col"], 1.8, wd["sub"])
	G.play("weather_change", 0.2)
	if weather == "sun":
		sky_t = minf(sky_t, 0.8)

func _weather_tick(delta: float) -> void:
	weather_flash = maxf(0.0, weather_flash - delta)
	for b in weather_bolts:
		b[2] -= delta
	weather_bolts = weather_bolts.filter(func(b): return b[2] > 0.0)
	weather_t -= delta
	if weather == "" or weather_t <= 0.0:
		_next_weather()
		return
	weather_fx_t -= delta
	if weather_fx_t > 0.0:
		return
	match weather:
		"wind":
			weather_fx_t = 5.0
			wind_t = 1.2
			G.play("fan_gust", 0.2)
			for e in enemies:
				if e.dead or e.is_boss() or e.under:
					continue
				e.position.x = minf(e.position.x + (110.0 if e.is_air() else 60.0), LAWN_X + CW * COLS + 40.0)
		"storm":
			weather_fx_t = 3.2
			var cands := enemies.filter(func(e): return not e.dead and not e.under and e.position.x < LAWN_X + CW * COLS + 20.0)
			if cands.is_empty():
				return
			var e = cands[rng.randi_range(0, cands.size() - 1)]
			var hp: Vector2 = e.hit_point()
			weather_bolts.append([Vector2(hp.x + rng.randf_range(-40, 40), 120.0), hp, 0.35])
			G.play("thunder", 0.2)
			add_shake(0.25, 5.0)
			var dmg := 170.0 if not e.is_boss() else 120.0
			var k: bool = e.take_damage(dmg, false, "lightning", 6.0)
			hit_fx("lightning", hp, dmg, k)
		"cold":
			weather_fx_t = 9.0
			var rows := active_rows.filter(func(r): return grid[r].any(func(p): return p != null))
			if rows.is_empty():
				return
			frost_row = rows[rng.randi_range(0, rows.size() - 1)]
			frost_flash = 1.2
			for p in grid[frost_row]:
				if p != null and p.freeze(2.5):
					spawn_fx("ice", p.body_pos(), Color(0.8, 0.95, 1.0))
			G.play("frost_wave", 0.05)
			_say("寒潮冻住了第 %d 行的植物" % (frost_row + 1))
		_:
			weather_fx_t = 99.0

func _draw_weather_fx(ci: CanvasItem) -> void:
	var lw := Rect2(-300, LAWN_Y - 95, 1880, CH * ROWS + 200)
	match weather:
		"sun":
			for i in 6:
				var a := 0.06 + 0.03 * sin(fog_t * 1.3 + float(i))
				var x0 := LAWN_X + float(i) * 170.0 + 40.0
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x0, LAWN_Y - 100), Vector2(x0 + 70, LAWN_Y - 100), Vector2(x0 - 60, LAWN_Y + CH * ROWS), Vector2(x0 - 170, LAWN_Y + CH * ROWS)]), Color(1, 0.95, 0.6, a))
		"storm":
			ci.draw_rect(lw, Color(0.1, 0.12, 0.25, 0.22))
			for i in 60:
				var rx := lw.position.x + fmod(float(i * 97) + fog_t * 60.0, lw.size.x)
				var ry := lw.position.y + fmod(float(i * 53) + fog_t * 700.0, lw.size.y)
				ci.draw_line(Vector2(rx, ry), Vector2(rx - 6, ry + 22), Color(0.8, 0.88, 1.0, 0.45), 1.5)
			for b in weather_bolts:
				var a: Vector2 = b[0]
				var z: Vector2 = b[1]
				var pts := PackedVector2Array([a])
				for k in range(1, 7):
					var q := a.lerp(z, float(k) / 7.0)
					pts.append(q + Vector2(sin(float(k) * 12.9 + a.x) * 18.0, 0))
				pts.append(z)
				ci.draw_polyline(pts, Color(0.75, 0.85, 1.0, 0.7), 9.0)
				ci.draw_polyline(pts, Color(1, 1, 0.9), 3.5)
				if float(b[2]) > 0.25:
					ci.draw_rect(lw, Color(1, 1, 1, 0.18))
		"cold":
			ci.draw_rect(lw, Color(0.75, 0.9, 1.0, 0.1))
			for i in 40:
				var sx := lw.position.x + fmod(float(i * 131) + sin(fog_t + float(i)) * 30.0 + fog_t * 20.0, lw.size.x)
				var sy := lw.position.y + fmod(float(i * 71) + fog_t * 70.0, lw.size.y)
				ci.draw_circle(Vector2(sx, sy), 3.0, Color(1, 1, 1, 0.8))
		"pollen":
			for i in 36:
				var px := lw.position.x + fmod(float(i * 151) + fog_t * 35.0 + sin(fog_t * 2.0 + float(i)) * 25.0, lw.size.x)
				var py := lw.position.y + fmod(float(i * 67) + sin(fog_t + float(i) * 0.7) * 40.0 + fog_t * 12.0, lw.size.y)
				ci.draw_circle(Vector2(px, py), 4.0, Color(1, 0.9, 0.35, 0.75))
				ci.draw_circle(Vector2(px, py), 7.0, Color(1, 0.95, 0.5, 0.2))
	if weather_flash > 0.0:
		ci.draw_rect(lw, Color(1, 1, 1, 0.15 * weather_flash))

func _draw_weather_card(ci: CanvasItem) -> void:
	var wd: Dictionary = WEATHERS[weather]
	var r := Rect2(10, CARD_Y + CARD_H + 14, 228, 66)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.94, 0.8, 0.95)
	sb.border_color = Color(0.45, 0.28, 0.1)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	ci.draw_style_box(sb, r)
	var tex: Texture2D = G.weather_icon(weather)
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(r.position + Vector2(6, 3), Vector2(60, 60)), false)
	ci.draw_string(G.font_bold, r.position + Vector2(72, 30), str(wd["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.4, 0.22, 0.06))
	var k := clampf(weather_t / 22.0, 0.0, 1.0)
	ci.draw_rect(Rect2(r.position + Vector2(72, 42), Vector2(140, 10)), Color(0.5, 0.4, 0.3, 0.4))
	ci.draw_rect(Rect2(r.position + Vector2(72, 42), Vector2(140 * k, 10)), wd["col"].darkened(0.15))
	ci.draw_string(G.font, r.position + Vector2(150, 30), "%d 秒" % int(ceil(weather_t)), HORIZONTAL_ALIGNMENT_RIGHT, 70, 16, Color(0.45, 0.32, 0.18))


# ---------------- v2.4 黄金花蜜（植物大招爆发系统） ----------------
func nectar_rect() -> Rect2:
	return Rect2(250, 646, 248, 60)

func _toggle_nectar() -> void:
	if selected == "nectar":
		selected = ""
		G.play("click", 0.05)
		return
	if not sandbox and nectar <= 0:
		_say("黄金花蜜不足，击杀发光害虫即可掉落！")
		G.play("deny", 0.08)
		return
	selected = "nectar"
	sel_idx = -1
	G.play("nectar_drop", 0.05)
	_say("点击任意已种植物释放「花蜜爆发」！")

func spawn_nectar(pos: Vector2) -> void:
	var dst := Vector2(clampf(pos.x + randf_range(-28, 28), LAWN_X + 30, LAWN_X + CW * COLS - 30), clampf(pos.y + randf_range(-10, 18), LAWN_Y + 25, LAWN_Y + CH * ROWS - 15))
	nectar_drops.append({"from": pos, "to": dst, "pos": pos, "pop": 0.0, "t": 0.0, "life": 14.0})
	G.play("nectar_drop", 0.08)

func _collect_nectar_drop(idx: int) -> void:
	if idx < 0 or idx >= nectar_drops.size():
		return
	var nd: Dictionary = nectar_drops[idx]
	nectar_drops.remove_at(idx)
	if nectar < NECTAR_MAX:
		nectar += 1
	else:
		add_dew(50)
		_say("花蜜已满，自动转化为 +50 露珠！")
	spawn_fx("sparkle", nd["pos"], Color(1.0, 0.88, 0.25))
	G.play("nectar_drop", 0.05)

func _tick_nectar(delta: float) -> void:
	for i in range(nectar_drops.size() - 1, -1, -1):
		var nd: Dictionary = nectar_drops[i]
		nd["t"] = float(nd["t"]) + delta
		if float(nd["pop"]) < 0.45:
			nd["pop"] = minf(0.45, float(nd["pop"]) + delta)
			var k := float(nd["pop"]) / 0.45
			nd["pos"] = (nd["from"] as Vector2).lerp(nd["to"], k) - Vector2(0, sin(k * PI) * 42.0)
		else:
			nd["life"] = float(nd["life"]) - delta
			if (G.auto_dew or float(nd["t"]) > 2.2) and nectar < NECTAR_MAX:
				_collect_nectar_drop(i)
				continue
			if float(nd["life"]) <= 0.0:
				nectar_drops.remove_at(i)

func _nectar_skill_tag(pos: Vector2, sname: String, col: Color = Color(1.0, 0.88, 0.25)) -> void:
	var fx = spawn_fx("skill_tag", pos + Vector2(0, -34), col)
	fx.text = "【%s】" % sname
	fx.z_index = 95

func _nectar_spawn_proj(k: String, r: int, pos: Vector2, dmg: float, src: String):
	var b = ProjS.new()
	b.kind = k
	b.game = self
	b.row = r
	b.dmg = dmg
	b.src_plant = src
	b.position = pos
	b.origin_x = pos.x
	b.z_index = clampi(r, 0, ROWS - 1) * 10 + 7
	world.add_child(b)
	return b

func _nectar_pick_enemies(max_n: int, prefer_air: bool = false) -> Array:
	var alive: Array = []
	for e in enemies:
		if not e.dead:
			alive.append(e)
	if prefer_air:
		alive.sort_custom(func(a, b):
			if a.is_air() != b.is_air():
				return a.is_air()
			return a.position.x < b.position.x)
	else:
		alive.sort_custom(func(a, b): return a.position.x < b.position.x)
	return alive.slice(0, mini(max_n, alive.size()))

const NECTAR_POSE := {
	# A. 经济产露 / 辅助经济 (7)
	"dew": "bloom", "twin": "bloom", "honey": "crouch", "moss": "root",
	"sunbell": "bloom", "lotusbank": "bloom", "glow": "recoil",
	# B. 射手 / 弹幕 / 穿透 / 炮击 (22)
	"burr": "recoil", "burrking": "recoil", "frost": "recoil", "puff": "swell",
	"thistle": "crouch", "reed": "recoil", "cone": "stomp", "pome": "swell",
	"prism": "recoil", "acorn": "spin", "puffball": "spin", "hyacinth": "float",
	"netfern": "lunge", "ember": "swell", "corona": "swell", "crossbow": "recoil",
	"piercer": "recoil", "ricochet": "spin", "mortar": "swell", "starflower": "spin",
	"coralspike": "recoil", "glowcap": "recoil",
	# C. 控场 / 元素 / 召唤 (13)
	"bell": "sway", "voltivy": "crouch", "bubble": "swell", "hive": "float",
	"mint": "root", "crystal": "crouch", "fan": "spin", "lantern": "float",
	"snare": "root", "gluepod": "crouch", "gustreed": "sway", "charmorchid": "bloom",
	"frostbell": "sway",
	# D. 治疗 / 光环 / 辅助 (4)
	"aloe": "bloom", "marigold": "sway", "healbell": "sway", "warhorn": "sway",
	# E. 防御 / 坦克 / 护盾 (6)
	"shell": "stomp", "bamboo": "lunge", "pear": "spin", "armor": "root",
	"ironbark": "stomp", "shieldmoss": "root",
	# F. 近战 / 陷阱 / 爆发 (8)
	"vine": "lunge", "chili": "swell", "berry": "swell", "thump": "stomp",
	"caltrop": "float", "nettle": "root", "snaptrap": "lunge", "popcorn": "swell",
}

const NECTAR_SFX := {
	"dew": ["dew_make", 1.15], "twin": ["golden", 1.12], "honey": ["honey", 1.05], "moss": ["moss", 1.15],
	"sunbell": ["marigold", 1.18], "lotusbank": ["collect", 1.15], "glow": ["shoot_spore", 1.15],
	"burr": ["burrking", 0.96], "burrking": ["burrking", 1.12], "frost": ["frost_wave", 1.05], "puff": ["lob", 1.2],
	"thistle": ["shoot_spine", 1.18], "reed": ["shoot_needle", 0.92], "cone": ["acorn_thunk", 0.85], "pome": ["pome_burst", 0.95],
	"prism": ["prism_beam", 1.08], "acorn": ["acorn_thunk", 1.15], "puffball": ["puff_cloud", 0.95], "hyacinth": ["plant_water", 1.08],
	"netfern": ["net_shoot", 1.12], "ember": ["shoot_ember", 0.92], "corona": ["corona_blast", 1.0], "crossbow": ["shoot_needle", 1.18],
	"piercer": ["prism_beam", 1.25], "ricochet": ["clink", 1.22], "mortar": ["pome_burst", 0.82], "starflower": ["fun_star", 1.12],
	"coralspike": ["shoot_water", 1.2], "glowcap": ["fun_star", 0.92],
	"bell": ["thunder", 1.05], "voltivy": ["zap", 1.18], "bubble": ["shoot_bubble", 0.95], "hive": ["bees", 1.05],
	"mint": ["mint", 1.1], "crystal": ["crystal", 1.0], "fan": ["fan_gust", 1.0], "lantern": ["lantern", 1.12],
	"snare": ["snare", 0.95], "gluepod": ["web_land", 0.9], "gustreed": ["fan_gust", 1.22], "charmorchid": ["pollinate", 1.15],
	"frostbell": ["shoot_ice", 1.15],
	"aloe": ["heal", 1.05], "marigold": ["marigold", 1.0], "healbell": ["heal", 1.2], "warhorn": ["banner_big", 1.05],
	"shell": ["armor_on", 0.9], "bamboo": ["lash", 1.15], "pear": ["pear_thorn", 1.1], "armor": ["armor_on", 1.08],
	"ironbark": ["stomp", 0.85], "shieldmoss": ["armor_on", 1.22],
	"vine": ["lash", 1.0], "chili": ["boom", 1.0], "berry": ["boom_small", 1.08], "thump": ["stomp", 1.02],
	"caltrop": ["caltrop", 0.95], "nettle": ["nettle", 1.12], "snaptrap": ["chomp", 0.9], "popcorn": ["pop", 1.15],
}

func _trigger_nectar_burst(p) -> void:
	G.play("nectar_burst", 0.05)
	if not demo and not autoplay and not sandbox:
		G.stat_add("nectar_used", 1)
	p.nectar_glow = 1.8
	p.nectar_buff = maxf(p.nectar_buff, 8.0)
	p.hp = p.max_hp
	nectar_burst_flash = 0.65
	add_shake(0.12, 2.5)
	# v2.5.3 通用激活特效保持柔和的金色花蜜充能光环（无爆炸烟云）
	spawn_fx("nectar_aura", p.position, Color(1.0, 0.86, 0.3))
	spawn_fx("sparkle", p.position + Vector2(0, -18), Color(1.0, 0.95, 0.5))
	var k: String = p.kind
	var pnm := str(D.PLANTS[k]["name"])
	var sinfo: Dictionary = D.NECTAR_SKILLS.get(k, {"name": "黄金花蜜爆发", "desc": ""})
	var sname := str(sinfo["name"])
	var mz: Vector2 = p.muzzle()
	# Phase 3 差异化分类音效 + 音高微调
	if NECTAR_SFX.has(k):
		var sfx_pair: Array = NECTAR_SFX[k]
		G.play(str(sfx_pair[0]), 0.04, float(sfx_pair[1]))
	# Phase 1 植物专属三段施法动作
	var pose: String = str(NECTAR_POSE.get(k, "bloom"))

	match k:
		# ==================== A. 经济产露 / 辅助经济类 (7 种) ====================
		"dew":
			p.start_nectar_cast(pose, Color(0.45, 0.92, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.45, 0.9, 1.0))
			for i in 6:
				spawn_dew(p.position + Vector2(randf_range(-52, 52), randf_range(-28, 22)), 35, false)
			for ck in cd.keys():
				cd[ck] = maxf(0.0, float(cd[ck]) * 0.7)
			spawn_fx("splash", p.position + Vector2(0, -12), Color(0.45, 0.92, 1.0))
			spawn_lingering_fx("lingering_petals", p.position, Color(0.45, 0.92, 1.0), 1.0)
		"twin":
			p.start_nectar_cast(pose, Color(1.0, 0.92, 0.35))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.92, 0.35))
			add_dew(260)
			# 去掉光束雷同，改为双生花绽放金色露珠喷泉
			spawn_fx("twin_fountain", p.position, Color(1.0, 0.92, 0.35))
			spawn_lingering_fx("lingering_petals", p.position, Color(1.0, 0.9, 0.35), 1.15)
			for c in COLS:
				var fp = grid[p.row][c]
				if fp != null and is_instance_valid(fp):
					fp.nectar_buff = maxf(fp.nectar_buff, 10.0)
					spawn_fx("sparkle", fp.position, Color(1.0, 0.95, 0.4))
		"honey":
			p.start_nectar_cast(pose, Color(1.0, 0.78, 0.14))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.78, 0.14))
			spawn_fx("honey_pour", p.position, Color(1.0, 0.78, 0.14))
			spawn_lingering_fx("lingering_petals", p.position, Color(1.0, 0.78, 0.14), 1.0)
			for i in 3:
				spawn_dew(p.position + Vector2(randf_range(-40, 40), randf_range(-22, 18)), 80, false)
			for i in 5:
				var b = _nectar_spawn_proj("gold_bee", p.row, mz + Vector2(randf_range(-12, 12), randf_range(-16, 16)), 75.0, k)
				b.vel = Vector2(randf_range(120, 240), randf_range(-220, 120))
				b.life = 8.0
		"moss":
			p.start_nectar_cast(pose, Color(0.45, 1.0, 0.65))
			_nectar_skill_tag(p.position, sname, Color(0.45, 1.0, 0.65))
			p.grow_t = 999.0
			for i in 4:
				spawn_dew(p.position + Vector2(randf_range(-44, 44), randf_range(-24, 18)), 45, false)
			fog_clear_t = maxf(fog_clear_t, 15.0)
			spawn_lingering_fx("lingering_petals", p.position, Color(0.45, 1.0, 0.68), 1.25)
			for r in ROWS:
				for c in COLS:
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.nectar_buff = maxf(fp.nectar_buff, 15.0)
						fp.iced = 0.0
						if fp.kind in D.NIGHT_ONLY:
							spawn_fx("sparkle", fp.position, Color(0.45, 1.0, 0.68))
		"sunbell":
			p.start_nectar_cast(pose, Color(1.0, 0.88, 0.22))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.88, 0.22))
			add_dew(150)
			var bc = spawn_fx("bell_chime", p.position, Color(1.0, 0.9, 0.28))
			bc.amount = 1.6
			spawn_lingering_fx("lingering_stardust", p.position, Color(1.0, 0.9, 0.3), 1.2)
			for r in ROWS:
				for c in COLS:
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.nectar_buff = maxf(fp.nectar_buff, 10.0)
						fp.timer = minf(fp.timer, 0.05)
						spawn_fx("sparkle", fp.position, Color(1.0, 0.92, 0.4))
		"lotusbank":
			p.start_nectar_cast(pose, Color(1.0, 0.78, 0.88))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.78, 0.88))
			var bonus: int = 0
			for d in dews.duplicate():
				if is_instance_valid(d):
					bonus += int(d.value) * 2
					spawn_fx("sparkle", d.position, Color(1.0, 0.92, 0.35))
					d.queue_free()
			dews.clear()
			if bonus > 0:
				add_dew(bonus)
			for i in 4:
				spawn_dew(p.position + Vector2(randf_range(-44, 44), randf_range(-20, 20)), 40, false)
			p.armor_max = maxf(p.armor_max, 1800.0)
			p.armor_hp = p.armor_max
			spawn_fx("hex_shield", p.position, Color(1.0, 0.78, 0.88))
			spawn_lingering_fx("lingering_petals", p.position, Color(1.0, 0.78, 0.88), 1.1)
		"glow":
			p.start_nectar_cast(pose, Color(0.55, 0.88, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.55, 0.88, 1.0))
			add_dew(50)
			for dr in [-1, 0, 1]:
				var rr: int = clampi(p.row + dr, 0, ROWS - 1)
				for i in 4:
					var b = _nectar_spawn_proj("spore", rr, cell_center(rr, p.col) + Vector2(22.0 + float(i) * 26.0, -18.0), 52.0, k)
					b.range_left = 1100.0
			spawn_lingering_fx("lingering_stardust", p.position, Color(0.55, 0.88, 1.0), 1.05)

		# ==================== B. 射手 / 弹幕 / 穿透 / 炮击类 (22 种) ====================
		"burr":
			p.start_nectar_cast(pose, Color(0.82, 0.45, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.82, 0.45, 1.0))
			_nectar_spawn_proj("mega_burr", p.row, mz, 240.0, k)
			spawn_fx("muzzle", mz, Color(0.85, 0.45, 1.0))
		"burrking":
			p.start_nectar_cast(pose, Color(0.92, 0.38, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.92, 0.38, 1.0))
			for dr in [-1, 0, 1]:
				var rr: int = p.row + dr
				if rr >= 0 and rr < ROWS:
					_nectar_spawn_proj("mega_burr", rr, cell_center(rr, p.col) + Vector2(28, -22), 200.0, k)
			spawn_fx("ring", p.position, Color(0.9, 0.4, 1.0))
		"frost":
			p.start_nectar_cast(pose, Color(0.45, 0.92, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.45, 0.92, 1.0))
			spawn_fx("ice_pillars", p.position, Color(0.45, 0.92, 1.0))
			for ci in 3:
				spawn_lingering_fx("lingering_ice", p.position + Vector2(float(ci + 1) * 220.0, 0), Color(0.45, 0.92, 1.0), 0.95)
			for e in enemies.duplicate():
				if not e.dead and e.row == p.row and e.position.x >= p.position.x - 20.0:
					e.hold(4.5, "ice")
					e.slow_t = maxf(e.slow_t, 8.0)
					var kf: bool = e.take_damage(220.0, true, "ice", 30.0)
					record_dmg(k, 220.0, kf)
		"puff":
			p.start_nectar_cast(pose, Color(1.0, 0.96, 0.78))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.96, 0.78))
			var tgts := _nectar_pick_enemies(10)
			for i in 10:
				var dst: Vector2 = Vector2(randf_range(LAWN_X + 260.0, LAWN_X + CW * COLS - 30.0), LAWN_Y + CH * (float(i % ROWS) + 0.5))
				var t_e = tgts[i % tgts.size()] if tgts.size() > 0 else null
				if t_e != null:
					dst = t_e.hit_point()
				# 降落伞绒球伞兵缓降
				var b = _nectar_spawn_proj("puff_chute", t_e.row if t_e != null else (i % ROWS), mz, 85.0, k)
				b.start = mz; b.target = t_e; b.target_pos = dst; b.origin_x = float(i) * 19.0; b.flight = 0.85 + float(i) * 0.08
		"thistle":
			p.start_nectar_cast(pose, Color(0.88, 0.55, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.88, 0.55, 1.0))
			var tgts := _nectar_pick_enemies(14, true)
			for i in 14:
				var b = _nectar_spawn_proj("spine", p.row, mz + Vector2(randf_range(-10, 10), -10), 90.0, k)
				b.target = tgts[i % tgts.size()] if tgts.size() > 0 else null
				var ang: float = -PI * 0.42 + float(i - 7) * 0.08
				b.vel = Vector2(cos(ang), sin(ang)) * 520.0; b.life = 2.6
		"reed":
			p.start_nectar_cast(pose, Color(1.0, 0.95, 0.65))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.95, 0.65))
			# 实体金白龙枪贯穿整行（不再与棱镜/箭竹笋共用 ultra_beam）
			_nectar_spawn_proj("dragon_spear", p.row, mz, 290.0, k)
			spawn_fx("muzzle", mz, Color(1.0, 0.95, 0.65))
			spawn_lingering_fx("lingering_stardust", p.position + Vector2(120, 0), Color(1.0, 0.94, 0.62), 0.95)
		"cone":
			p.start_nectar_cast(pose, Color(0.95, 0.68, 0.25))
			_nectar_skill_tag(p.position, sname, Color(0.95, 0.68, 0.25))
			var b = _nectar_spawn_proj("rolling_cone", p.row, mz, 165.0, k)
			b.start = mz; b.target_x = minf(1160.0, p.position.x + 250.0); b.end_y = p.position.y; b.flight = 0.42
		"pome":
			p.start_nectar_cast(pose, Color(1.0, 0.28, 0.38))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.28, 0.38))
			var tgts := _nectar_pick_enemies(1)
			var dst: Vector2 = tgts[0].hit_point() if tgts.size() > 0 else Vector2(minf(1100.0, p.position.x + 360.0), p.position.y)
			var b = _nectar_spawn_proj("cluster_pome", p.row, mz, 320.0, k)
			b.start = mz; b.target = tgts[0] if tgts.size() > 0 else null; b.target_pos = dst; b.flight = 0.55
		"prism":
			p.start_nectar_cast(pose, Color(1.0, 0.55, 0.92))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.55, 0.92))
			# 彩虹三向棱镜折射（主行满伤 + 上下行折射 60% 伤害）
			var pm = spawn_fx("prism_refract", mz, Color(1.0, 0.55, 0.92))
			pm.amount = 1080.0
			spawn_lingering_fx("lingering_stardust", p.position + Vector2(140, 0), Color(1.0, 0.6, 0.95), 1.1)
			for e in enemies.duplicate():
				if not e.dead and e.position.x >= p.position.x - 20.0:
					if e.row == p.row:
						e.shield = 0.0
						var kp: bool = e.take_damage(340.0, false, "prism", 40.0)
						record_dmg(k, 340.0, kp)
						spawn_fx("sparkle", e.hit_point(), Color(1.0, 0.85, 0.95))
					elif absi(e.row - p.row) == 1 and e.position.x >= p.position.x + 120.0:
						e.shield = maxf(0.0, e.shield - 180.0)
						var kp2: bool = e.take_damage(200.0, false, "prism", 25.0)
						record_dmg(k, 200.0, kp2)
						spawn_fx("sparkle", e.hit_point(), Color(0.55, 0.92, 1.0))
		"acorn":
			p.start_nectar_cast(pose, Color(1.0, 0.78, 0.24))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.78, 0.24))
			for i in 2:
				var b = _nectar_spawn_proj("boomerang", p.row, mz + Vector2(float(i) * 48.0, float(i) * -10.0), 150.0, k)
				b.origin_x = p.position.x
		"puffball":
			p.start_nectar_cast(pose, Color(0.75, 0.42, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.75, 0.42, 1.0))
			var cl = spawn_fx("spore_swamp", p.position + Vector2(30, -10), Color(0.7, 0.35, 0.95))
			cl.amount = 480.0
			spawn_lingering_fx("lingering_vines", p.position + Vector2(180, 0), Color(0.68, 0.38, 0.95), 1.2)
			for e in enemies.duplicate():
				if not e.dead and absi(e.row - p.row) <= 1 and e.position.x >= p.position.x - 30.0 and e.position.x <= p.position.x + CW * 5.2:
					e.cloaked = false
					e.slow_t = maxf(e.slow_t, 8.0)
					e.burn_t = maxf(e.burn_t, 6.0)
					var kpb: bool = e.take_damage(210.0, true, "spore", 20.0)
					record_dmg(k, 210.0, kpb)
		"hyacinth":
			p.start_nectar_cast(pose, Color(0.28, 0.85, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.28, 0.85, 1.0))
			_nectar_spawn_proj("tidal_wave", p.row, p.position + Vector2(20, -10), 230.0, k)
			spawn_fx("splash", p.position + Vector2(24, 0), Color(0.35, 0.88, 1.0))
		"netfern":
			p.start_nectar_cast(pose, Color(0.55, 1.0, 0.48))
			_nectar_skill_tag(p.position, sname, Color(0.55, 1.0, 0.48))
			var tgts := _nectar_pick_enemies(6, true)
			for e in tgts:
				if e.is_air():
					e.ground_it()
				e.hold(4.0, "snare")
				spawn_fx("web", e.hit_point(), Color(0.65, 1.0, 0.58))
				var knf: bool = e.take_damage(130.0, true, "net", 10.0)
				record_dmg(k, 130.0, knf)
			if tgts.is_empty():
				spawn_fx("web", p.position + Vector2(120, -10), Color(0.65, 1.0, 0.58))
		"ember":
			p.start_nectar_cast(pose, Color(1.0, 0.48, 0.12))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.48, 0.12))
			_nectar_spawn_proj("fire_tornado", p.row, p.position + Vector2(24, -10), 260.0, k)
			for r in ROWS:
				for c in COLS:
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.iced = 0.0
		"corona":
			p.start_nectar_cast(pose, Color(1.0, 0.72, 0.14))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.72, 0.14))
			var tgts := _nectar_pick_enemies(1)
			var dst: Vector2 = tgts[0].hit_point() if tgts.size() > 0 else Vector2(LAWN_X + CW * 5.5, LAWN_Y + CH * 2.5)
			var cfx = spawn_fx("blast", dst, Color(1.0, 0.65, 0.12))
			cfx.amount = 0.65
			for ch in cfx.get_children():
				ch.amount = 0.65
			var cgfx = spawn_fx("blast_glow", dst, Color(1.0, 0.85, 0.25))
			cgfx.amount = 0.65
			spawn_lingering_fx("lingering_scorch", dst, Color(1.0, 0.55, 0.12), 1.4)
			add_shake(0.35, 8.0)
			for e in enemies.duplicate():
				if not e.dead and e.hit_point().distance_to(dst) < 230.0:
					e.burn_t = maxf(e.burn_t, 7.0)
					var kc: bool = e.take_damage(420.0 if not e.is_boss() else 300.0, false, "blast", 85.0)
					record_dmg(k, 380.0, kc)
		"crossbow":
			p.start_nectar_cast(pose, Color(0.45, 0.96, 0.45))
			_nectar_skill_tag(p.position, sname, Color(0.45, 0.96, 0.45))
			spawn_fx("crossbow_burst", p.position, Color(0.42, 0.98, 0.48))
			for wave in 2:
				for i in 5:
					var ang: float = (float(i) - 2.0) * 0.22
					var b = _nectar_spawn_proj("fan_arrow", p.row, mz + Vector2(float(wave) * 28.0, 0), 95.0, k)
					b.vel = Vector2(cos(ang), sin(ang)) * 660.0
					b.life = 1.6
					b.col_tint = Color(0.42, 0.98, 0.48)
		"piercer":
			p.start_nectar_cast(pose, Color(0.35, 1.0, 0.62))
			_nectar_skill_tag(p.position, sname, Color(0.35, 1.0, 0.62))
			# 蓄力收缩 -> 极速翡翠轨道炮（命中首领触发额外爆裂）
			var rb = spawn_fx("rail_beam", mz, Color(0.3, 1.0, 0.58))
			rb.amount = 1100.0
			for e in enemies.duplicate():
				if not e.dead and e.row == p.row and e.position.x >= p.position.x - 20.0:
					e.shield = 0.0
					var dm := 480.0 if e.is_boss() else 310.0
					var kpi: bool = e.take_damage(dm, false, "needle", 60.0)
					record_dmg(k, dm, kpi)
					if e.is_boss():
						spawn_fx("ring", e.hit_point(), Color(0.35, 1.0, 0.65))
						spawn_fx("spark", e.hit_point(), Color(0.85, 1.0, 0.9))
		"ricochet":
			p.start_nectar_cast(pose, Color(1.0, 0.72, 0.16))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.72, 0.16))
			for i in 3:
				var b = _nectar_spawn_proj("mega_ricochet", p.row, mz + Vector2(float(i) * 18.0, (float(i) - 1.0) * 16.0), 85.0, k)
				b.bounces = 10
				b.vel = Vector2(560.0, (float(i) - 1.0) * 110.0)
				b.life = 4.0
		"mortar":
			p.start_nectar_cast(pose, Color(1.0, 0.52, 0.14))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.52, 0.14))
			var tgts := _nectar_pick_enemies(5)
			for i in 5:
				var dst: Vector2 = tgts[i % tgts.size()].hit_point() if tgts.size() > 0 else Vector2(LAWN_X + CW * (3.5 + float(i)), LAWN_Y + CH * (float(i % ROWS) + 0.5))
				var b = _nectar_spawn_proj("mega_mortar", p.row, mz, 190.0, k)
				b.start = mz; b.target = tgts[i % tgts.size()] if tgts.size() > 0 else null; b.target_pos = dst; b.flight = 0.54 + float(i) * 0.1
				b.col_tint = Color(1.0, 0.55, 0.12)
			spawn_fx("muzzle", mz, Color(1.0, 0.55, 0.18))
			spawn_fx("dust", mz + Vector2(10, -8), Color(0.55, 0.45, 0.35))
		"starflower":
			p.start_nectar_cast(pose, Color(1.0, 0.92, 0.35))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.92, 0.35))
			var tgts := _nectar_pick_enemies(12)
			for i in 12:
				var dst: Vector2 = tgts[i % tgts.size()].hit_point() if tgts.size() > 0 else Vector2(randf_range(LAWN_X + 200.0, LAWN_X + CW * COLS - 30.0), LAWN_Y + CH * (float(i % ROWS) + 0.5))
				var st: Vector2 = dst + Vector2(-210.0, -360.0)
				var b = _nectar_spawn_proj("star_meteor", i % ROWS, st, 125.0, k)
				b.start = st; b.target_pos = dst; b.flight = 0.32 + float(i) * 0.05
		"coralspike":
			p.start_nectar_cast(pose, Color(1.0, 0.45, 0.68))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.45, 0.68))
			spawn_fx("coral_ring", p.position + Vector2(60, 0), Color(1.0, 0.45, 0.68))
			spawn_lingering_fx("lingering_water", p.position + Vector2(60, 0), Color(1.0, 0.48, 0.72), 1.0)
			for i in 8:
				var b = _nectar_spawn_proj("coral_twin", p.row, mz + Vector2(float(i) * 22.0, sin(float(i) * 1.2) * 16.0), 75.0, k)
				b.z_index = p.row * 10 + 7
		"glowcap":
			p.start_nectar_cast(pose, Color(0.68, 0.55, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.68, 0.55, 1.0))
			fog_clear_t = maxf(fog_clear_t, 16.0)
			var sb = spawn_fx("stardust_beams", p.position + Vector2(20, -18), Color(0.68, 0.55, 1.0))
			sb.amount = 1020.0
			spawn_lingering_fx("lingering_stardust", p.position + Vector2(180, 0), Color(0.72, 0.58, 1.0), 1.25)
			for e in enemies.duplicate():
				if not e.dead:
					e.cloaked = false
					if absi(e.row - p.row) <= 1 and e.position.x >= p.position.x - 20.0:
						var kgc: bool = e.take_damage(210.0, false, "magic", 30.0)
						record_dmg(k, 210.0, kgc)

		# ==================== C. 控场 / 元素 / 召唤类 (13 种) ====================
		"bell":
			p.start_nectar_cast(pose, Color(0.55, 0.82, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.55, 0.82, 1.0))
			spawn_fx("bell_chime", p.position, Color(0.55, 0.85, 1.0))
			var tgts := _nectar_pick_enemies(8)
			for e in tgts:
				var bolt = spawn_fx("bolt", Vector2.ZERO)
				bolt.pts = PackedVector2Array([Vector2(e.position.x + randf_range(-20, 20), 60.0), e.hit_point()])
				bolt._jag()
				e.stun_t = maxf(e.stun_t, 2.2)
				var kbl: bool = e.take_damage(210.0, false, "lightning", 20.0)
				record_dmg(k, 210.0, kbl)
			if tgts.is_empty():
				var bolt = spawn_fx("bolt", Vector2.ZERO)
				bolt.pts = PackedVector2Array([p.position + Vector2(180, -240), p.position + Vector2(180, 0)])
				bolt._jag()
		"voltivy":
			p.start_nectar_cast(pose, Color(0.35, 0.88, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.35, 0.88, 1.0))
			# 从植物本体出发跳跃的高压连锁电弧（不再用通用 emp_wave）
			var vc = spawn_fx("volt_chain", Vector2.ZERO, Color(0.35, 0.88, 1.0))
			var chain_pts := PackedVector2Array([p.position + Vector2(0, -16)])
			var tgts := _nectar_pick_enemies(10)
			for te in tgts:
				chain_pts.append(te.hit_point())
			vc.pts = chain_pts
			spawn_lingering_fx("lingering_stardust", p.position, Color(0.35, 0.88, 1.0), 1.15)
			for e in enemies.duplicate():
				if not e.dead:
					if e.shield > 0.0:
						e.shield = 0.0
						spawn_fx("shards", e.hit_point(), Color(0.5, 0.92, 1.0))
					e.stun_t = maxf(e.stun_t, 2.5)
					var kv: bool = e.take_damage(155.0, false, "lightning", 15.0)
					record_dmg(k, 155.0, kv)
		"bubble":
			p.start_nectar_cast(pose, Color(0.75, 0.92, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.75, 0.92, 1.0))
			spawn_lingering_fx("lingering_water", p.position, Color(0.72, 0.94, 1.0), 0.95)
			for i in 5:
				var rr: int = clampi(p.row + (i % 3 - 1), 0, ROWS - 1)
				_nectar_spawn_proj("mega_bubble", rr, cell_center(rr, p.col) + Vector2(20.0 + float(i) * 28.0, -16.0), 115.0, k)
		"hive":
			p.start_nectar_cast(pose, Color(1.0, 0.85, 0.2))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.85, 0.2))
			spawn_fx("hive_open", p.position, Color(1.0, 0.85, 0.2))
			for i in 10:
				var b = _nectar_spawn_proj("gold_bee", p.row, mz + Vector2(randf_range(-16, 16), randf_range(-20, 14)), 72.0, k)
				b.vel = Vector2(randf_range(100, 260), randf_range(-260, 180))
				b.life = 8.5
		"mint":
			p.start_nectar_cast(pose, Color(0.45, 0.96, 0.88))
			_nectar_skill_tag(p.position, sname, Color(0.45, 0.96, 0.88))
			spawn_fx("mint_cyclone", p.position, Color(0.45, 0.96, 0.88))
			spawn_lingering_fx("lingering_ice", p.position, Color(0.45, 0.96, 0.88), 1.35)
			for e in enemies.duplicate():
				if not e.dead and absi(e.row - p.row) <= 2 and absf(e.position.x - p.position.x) < CW * 3.4:
					e.slow_t = maxf(e.slow_t, 8.0)
					e.hold(2.2, "ice")
					var kmt: bool = e.take_damage(145.0, true, "ice", 35.0)
					record_dmg(k, 145.0, kmt)
		"crystal":
			p.start_nectar_cast(pose, Color(0.48, 0.92, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.48, 0.92, 1.0))
			spawn_fx("frost_veil", Vector2(LAWN_X + CW * 4.5, LAWN_Y + CH * 2.5), Color(0.55, 0.95, 1.0))
			spawn_lingering_fx("lingering_ice", p.position, Color(0.55, 0.95, 1.0), 1.5)
			for e in enemies.duplicate():
				if not e.dead:
					var bonus: float = 140.0 if (e.slow_t > 0.0 or e.hold_t > 0.0) else 0.0
					e.hold(5.0, "ice")
					e.slow_t = maxf(e.slow_t, 9.0)
					var kcr: bool = e.take_damage(160.0 + bonus, true, "ice", 10.0)
					record_dmg(k, 160.0 + bonus, kcr)
					spawn_fx("ice", e.hit_point(), Color(0.6, 0.95, 1.0))
					spawn_fx("shards", e.hit_point(), Color(0.75, 0.98, 1.0))
		"fan":
			p.start_nectar_cast(pose, Color(0.55, 1.0, 0.72))
			_nectar_skill_tag(p.position, sname, Color(0.55, 1.0, 0.72))
			fog_clear_t = maxf(fog_clear_t, 18.0)
			spawn_fx("wind_gust", Vector2(LAWN_X, LAWN_Y + CH * 2.5), Color(0.55, 1.0, 0.75))
			for e in enemies.duplicate():
				if not e.dead:
					if e.is_air() and not e.is_boss():
						var kf2: bool = e.take_damage(9999.0, false, "wind", 200.0)
						record_dmg(k, 300.0, kf2)
					else:
						var kf3: bool = e.take_damage(120.0, false, "wind", 260.0)
						record_dmg(k, 120.0, kf3)
		"lantern":
			p.start_nectar_cast(pose, Color(1.0, 0.85, 0.35))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.85, 0.35))
			fog_clear_t = maxf(fog_clear_t, 20.0)
			spawn_fx("lantern_flash", p.position + Vector2(0, -16), Color(1.0, 0.9, 0.42))
			spawn_lingering_fx("lingering_stardust", p.position, Color(1.0, 0.9, 0.42), 1.3)
			for e in enemies.duplicate():
				if not e.dead:
					e.cloaked = false
					e.stun_t = maxf(e.stun_t, 3.0)
					spawn_fx("dizzy_stars", e.hit_point(), Color(1.0, 0.94, 0.35))
					var kla: bool = e.take_damage(110.0, false, "magic", 20.0)
					record_dmg(k, 110.0, kla)
			for r in range(maxi(0, p.row - 1), mini(ROWS, p.row + 2)):
				for c in range(maxi(0, p.col - 1), mini(COLS, p.col + 2)):
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.hp = minf(fp.max_hp, fp.hp + fp.max_hp * 0.5)
						spawn_fx("sparkle", fp.position, Color(1.0, 0.9, 0.45))
		"snare":
			p.start_nectar_cast(pose, Color(0.38, 0.92, 0.35))
			_nectar_skill_tag(p.position, sname, Color(0.38, 0.92, 0.35))
			spawn_fx("web", p.position + Vector2(CW * 1.2, 0), Color(0.45, 1.0, 0.55))
			spawn_fx("leaves", p.position, Color(0.35, 0.9, 0.4))
			spawn_lingering_fx("lingering_vines", p.position + Vector2(180, 0), Color(0.38, 0.94, 0.38), 1.3)
			for e in enemies.duplicate():
				if not e.dead and e.row == p.row and e.position.x >= p.position.x - 20.0:
					e.hold(4.5, "snare")
					var ksn: bool = e.take_damage(215.0, true, "whip", 0.0)
					record_dmg(k, 215.0, ksn)
					spawn_fx("web", e.hit_point(), Color(0.4, 0.95, 0.5))
		"gluepod":
			p.start_nectar_cast(pose, Color(1.0, 0.78, 0.14))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.78, 0.14))
			var tgts := _nectar_pick_enemies(1)
			var dst: Vector2 = tgts[0].hit_point() if tgts.size() > 0 else Vector2(minf(1120.0, p.position.x + 320.0), p.position.y)
			var b = _nectar_spawn_proj("amber_bomb", p.row, mz, 195.0, k)
			b.start = mz; b.target = tgts[0] if tgts.size() > 0 else null; b.target_pos = dst; b.flight = 0.5
		"gustreed":
			p.start_nectar_cast(pose, Color(0.55, 0.96, 0.88))
			_nectar_skill_tag(p.position, sname, Color(0.55, 0.96, 0.88))
			# 螺旋青风音符聚怪涡 + 真正把本行非首领害虫推聚到最右端
			spawn_fx("flute_vortex", p.position, Color(0.5, 0.96, 0.9))
			var right_cluster_x := LAWN_X + CW * (float(COLS) - 0.55)
			for e in enemies.duplicate():
				if not e.dead and e.row == p.row and e.position.x >= p.position.x - 20.0:
					var dm := 280.0 if e.is_air() else 145.0
					if not e.is_boss() and e.position.x < right_cluster_x:
						e.kb_left += maxf(180.0, right_cluster_x - e.position.x)
					var kgr: bool = e.take_damage(dm, false, "wind", 160.0)
					record_dmg(k, dm, kgr)
		"charmorchid":
			p.start_nectar_cast(pose, Color(1.0, 0.52, 0.88))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.52, 0.88))
			spawn_fx("butterfly_mist", p.position + Vector2(20, -10), Color(1.0, 0.5, 0.88))
			spawn_lingering_fx("lingering_petals", p.position + Vector2(100, 0), Color(1.0, 0.55, 0.9), 1.2)
			for e in enemies.duplicate():
				if not e.dead and absi(e.row - p.row) <= 1 and absf(e.position.x - p.position.x) < CW * 3.8:
					e.confuse_t = maxf(e.confuse_t, 5.0)
					var kch: bool = e.take_damage(165.0, false, "magic", 35.0)
					record_dmg(k, 165.0, kch)
					spawn_fx("sparkle", e.hit_point(), Color(1.0, 0.58, 0.9))
		"frostbell":
			p.start_nectar_cast(pose, Color(0.55, 0.92, 1.0))
			_nectar_skill_tag(p.position, sname, Color(0.55, 0.92, 1.0))
			spawn_fx("bell_chime", p.position, Color(0.55, 0.92, 1.0))
			var tgts := _nectar_pick_enemies(5)
			for i in 5:
				var dst: Vector2 = tgts[i % tgts.size()].hit_point() if tgts.size() > 0 else Vector2(LAWN_X + CW * (3.0 + float(i)), LAWN_Y + CH * (float(i % ROWS) + 0.5))
				var st: Vector2 = dst + Vector2(-100.0, -320.0)
				var b = _nectar_spawn_proj("ice_hail", i % ROWS, st, 155.0, k)
				b.start = st; b.target_pos = dst; b.flight = 0.36 + float(i) * 0.08

		# ==================== D. 治疗 / 光环 / 辅助类 (4 种) ====================
		"aloe":
			p.start_nectar_cast(pose, Color(0.38, 1.0, 0.62))
			_nectar_skill_tag(p.position, sname, Color(0.38, 1.0, 0.62))
			var drop_fx = spawn_fx("aloe_droplets", p.position, Color(0.38, 1.0, 0.62))
			var dsts := PackedVector2Array()
			for r in ROWS:
				for c in COLS:
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.hp = minf(fp.max_hp, fp.hp + fp.max_hp * 0.6)
						fp.iced = 0.0; fp.dazed = 0.0; fp.mud_t = 0.0; fp.webbed = 0.0
						if fp != p and dsts.size() < 12:
							dsts.append(fp.position - p.position)
						spawn_fx("sparkle", fp.position, Color(0.45, 1.0, 0.65))
			drop_fx.pts = dsts
			spawn_lingering_fx("lingering_petals", p.position, Color(0.38, 1.0, 0.62), 1.2)
		"marigold":
			p.start_nectar_cast(pose, Color(1.0, 0.85, 0.2))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.85, 0.2))
			var bc = spawn_fx("bell_chime", p.position, Color(1.0, 0.85, 0.22))
			bc.amount = 1.4
			spawn_lingering_fx("lingering_petals", p.position, Color(1.0, 0.86, 0.22), 1.3)
			for r in range(maxi(0, p.row - 2), mini(ROWS, p.row + 3)):
				for c in range(maxi(0, p.col - 2), mini(COLS, p.col + 3)):
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.nectar_buff = maxf(fp.nectar_buff, 12.0)
						fp.nectar_glow = maxf(fp.nectar_glow, 1.2)
						spawn_fx("sparkle", fp.position, Color(1.0, 0.9, 0.3))
		"healbell":
			p.start_nectar_cast(pose, Color(0.55, 1.0, 0.78))
			_nectar_skill_tag(p.position, sname, Color(0.55, 1.0, 0.78))
			spawn_fx("petal_rain", Vector2(LAWN_X + CW * 4.5, LAWN_Y + CH * 2.5), Color(1.0, 0.75, 0.88))
			spawn_lingering_fx("lingering_petals", p.position, Color(1.0, 0.75, 0.88), 1.35)
			for r in ROWS:
				for c in COLS:
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.hp = minf(fp.max_hp, fp.hp + fp.max_hp * 0.8)
						fp.iced = 0.0; fp.dazed = 0.0; fp.mud_t = 0.0; fp.webbed = 0.0
						spawn_fx("leaves", fp.position, Color(0.55, 1.0, 0.78))
			for e in enemies.duplicate():
				if not e.dead and e.position.x < LAWN_X + CW * 5.0:
					var khb: bool = e.take_damage(95.0, false, "magic", 95.0)
					record_dmg(k, 95.0, khb)
		"warhorn":
			p.start_nectar_cast(pose, Color(1.0, 0.65, 0.2))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.65, 0.2))
			var wc = spawn_fx("bell_chime", p.position, Color(1.0, 0.58, 0.16))
			wc.amount = 1.5
			add_shake(0.18, 4.0)
			for r in ROWS:
				for c in COLS:
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.nectar_buff = maxf(fp.nectar_buff, 10.0)
						if absi(r - p.row) <= 1 and absi(c - p.col) <= 1:
							# Phase 0 对齐描述：3x3 友方立刻免费齐射一波金色劲箭 + 攻击计时归零
							fp.timer = 0.0
							fp.recoil = 1.0
							spawn_fx("muzzle", fp.position + Vector2(18, -16), Color(1.0, 0.8, 0.3))
							var fb = _nectar_spawn_proj("fan_arrow", fp.row, fp.muzzle(), 75.0, k)
							fb.vel = Vector2(680.0, 0.0)
							fb.life = 1.5
							fb.col_tint = Color(1.0, 0.82, 0.25)

		# ==================== E. 防御 / 坦克 / 护盾类 (6 种) ====================
		"shell":
			p.start_nectar_cast(pose, Color(1.0, 0.86, 0.28))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.86, 0.28))
			p.armor_max = maxf(p.armor_max, 3000.0)
			p.armor_hp = p.armor_max
			spawn_fx("basalt_runes", p.position, Color(1.0, 0.86, 0.3))
			for e in enemies.duplicate():
				if not e.dead and absi(e.row - p.row) <= 1 and e.position.x >= p.position.x - 40.0 and e.position.x <= p.position.x + CW * 2.8:
					var ksh: bool = e.take_damage(195.0, false, "blunt", 145.0)
					record_dmg(k, 195.0, ksh)
		"bamboo":
			p.start_nectar_cast(pose, Color(0.42, 0.96, 0.45))
			_nectar_skill_tag(p.position, sname, Color(0.42, 0.96, 0.45))
			p.armor_max = maxf(p.armor_max, 2500.0)
			p.armor_hp = p.armor_max
			# 专属青竹月牙剑气（不再复用 crossbow 的 fan_arrow）
			spawn_fx("bamboo_qi", p.position + Vector2(12, -20), Color(0.38, 0.98, 0.48))
			for i in 8:
				var ang: float = -0.82 + float(i) * 0.21
				var b = _nectar_spawn_proj("bamboo_qi", p.row, p.position + Vector2(18, -24), 105.0, k)
				b.vel = Vector2(cos(ang), sin(ang)) * 640.0
				b.life = 1.5
				b.col_tint = Color(0.38, 0.98, 0.48)
		"pear":
			p.start_nectar_cast(pose, Color(1.0, 0.82, 0.25))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.82, 0.25))
			p.armor_max = maxf(p.armor_max, 2200.0)
			p.armor_hp = p.armor_max
			spawn_fx("bell_chime", p.position, Color(1.0, 0.85, 0.3))
			spawn_lingering_fx("lingering_vines", p.position, Color(1.0, 0.82, 0.25), 1.0)
			for i in 16:
				var ang: float = float(i) * TAU / 16.0
				var b = _nectar_spawn_proj("pear_needle", p.row, p.position + Vector2(0, -16), 90.0, k)
				b.vel = Vector2(cos(ang), sin(ang)) * 580.0
				b.life = 0.85
				b.col_tint = Color(1.0, 0.88, 0.3)
		"armor":
			p.start_nectar_cast(pose, Color(0.85, 0.72, 0.35))
			_nectar_skill_tag(p.position, sname, Color(0.85, 0.72, 0.35))
			spawn_lingering_fx("lingering_vines", p.position, Color(0.88, 0.76, 0.32), 1.25)
			for r in range(maxi(0, p.row - 1), mini(ROWS, p.row + 2)):
				for c in range(maxi(0, p.col - 1), mini(COLS, p.col + 2)):
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						fp.armor_max = maxf(fp.armor_max, 2000.0)
						fp.armor_hp = fp.armor_max
						spawn_fx("vine_wrap", fp.position, Color(0.92, 0.78, 0.32))
		"ironbark":
			p.start_nectar_cast(pose, Color(0.95, 0.72, 0.3))
			_nectar_skill_tag(p.position, sname, Color(0.95, 0.72, 0.3))
			p.armor_max = maxf(p.armor_max, 4000.0)
			p.armor_hp = p.armor_max
			add_shake(0.35, 8.5)
			var gc = spawn_fx("ground_crack", p.position, Color(0.95, 0.72, 0.3))
			gc.amount = 1.25
			spawn_fx("dust", p.position, Color(0.7, 0.55, 0.3))
			spawn_lingering_fx("lingering_vines", p.position, Color(0.85, 0.62, 0.25), 1.25)
			for e in enemies.duplicate():
				if not e.dead and absi(e.row - p.row) <= 1 and absf(e.position.x - p.position.x) < CW * 2.8:
					e.stun_t = maxf(e.stun_t, 2.5)
					spawn_fx("dizzy_stars", e.hit_point(), Color(1.0, 0.88, 0.35))
					var kib: bool = e.take_damage(240.0, false, "blunt", 110.0)
					record_dmg(k, 240.0, kib)
					spawn_fx("shards", e.hit_point(), Color(0.9, 0.7, 0.35))
		"shieldmoss":
			p.start_nectar_cast(pose, Color(0.38, 0.98, 0.68))
			_nectar_skill_tag(p.position, sname, Color(0.38, 0.98, 0.68))
			for r in ROWS:
				for c in COLS:
					var fp = grid[r][c]
					if fp != null and is_instance_valid(fp):
						if r == p.row or (absi(r - p.row) <= 1 and absi(c - p.col) <= 1):
							fp.armor_max = maxf(fp.armor_max, 1600.0)
							fp.armor_hp = fp.armor_max
							spawn_fx("hex_shield", fp.position, Color(0.42, 1.0, 0.72))

		# ==================== F. 近战 / 陷阱 / 爆发类 (8 种) ====================
		"vine":
			p.start_nectar_cast(pose, Color(0.55, 1.0, 0.35))
			_nectar_skill_tag(p.position, sname, Color(0.55, 1.0, 0.35))
			p.lash_t = 0.0
			for i in 5:
				spawn_fx("lash", p.position + Vector2(55.0 + float(i) * 44.0, (float(i % 2) - 0.5) * 18.0), Color(0.6, 1.0, 0.35))
			spawn_lingering_fx("lingering_vines", p.position + Vector2(140, 0), Color(0.55, 1.0, 0.35), 1.15)
			for e in enemies.duplicate():
				if not e.dead and e.row == p.row and e.position.x >= p.position.x - 20.0 and e.position.x <= p.position.x + CW * 3.4:
					# Phase 0 强力击退（即使有盾也受震退）
					if not e.is_boss():
						e.kb_left += 45.0
					var kvi: bool = e.take_damage(310.0, false, "whip", 190.0)
					record_dmg(k, 310.0, kvi)
		"chili":
			p.start_nectar_cast(pose, Color(1.0, 0.32, 0.12))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.32, 0.12))
			spawn_fx("cross_fire", p.position, Color(1.0, 0.35, 0.1))
			spawn_lingering_fx("lingering_scorch", p.position, Color(1.0, 0.35, 0.1), 1.45)
			add_shake(0.38, 9.0)
			for e in enemies.duplicate():
				if not e.dead and (e.row == p.row or absf(e.position.x - p.position.x) < CW * 0.9):
					e.burn_t = maxf(e.burn_t, 5.0)
					var kcl: bool = e.take_damage(420.0 if not e.is_boss() else 300.0, false, "blast", 65.0)
					record_dmg(k, 380.0, kcl)
					spawn_fx("boom", e.hit_point(), Color(1.0, 0.45, 0.12))
		"berry":
			p.start_nectar_cast(pose, Color(1.0, 0.35, 0.65))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.35, 0.65))
			p.armed = true; p.arm_t = 0.0
			var bfx = spawn_fx("blast", p.position, Color(1.0, 0.35, 0.65))
			bfx.amount = 0.45
			for ch in bfx.get_children():
				ch.amount = 0.45
			spawn_lingering_fx("lingering_scorch", p.position, Color(1.0, 0.35, 0.65), 1.1)
			for e in enemies.duplicate():
				if not e.dead and absi(e.row - p.row) <= 1 and absf(e.position.x - p.position.x) < CW * 2.2:
					if e.under:
						e.surface()
					var kbe: bool = e.take_damage(360.0 if not e.is_boss() else 250.0, false, "blast", 70.0)
					record_dmg(k, 320.0, kbe)
			var empties: Array = []
			for r in ROWS:
				if is_water(r):
					continue
				for c in range(2, COLS):
					if grid[r][c] == null:
						empties.append(Vector2i(r, c))
			empties.shuffle()
			for cell in empties.slice(0, mini(3, empties.size())):
				var mp = PlantS.new()
				mp.setup("berry")
				mp.game = self
				mp.row = cell.x; mp.col = cell.y
				mp.position = cell_center(cell.x, cell.y)
				mp.z_index = cell.x * 10 + 2
				mp.armed = true; mp.arm_t = 0.0
				world.add_child(mp)
				grid[cell.x][cell.y] = mp
				spawn_fx("sparkle", mp.position, Color(1.0, 0.45, 0.72))
		"thump":
			p.start_nectar_cast(pose, Color(0.95, 0.68, 0.32))
			_nectar_skill_tag(p.position, sname, Color(0.95, 0.68, 0.32))
			add_shake(0.35, 8.5)
			for i in 3:
				var gc = spawn_fx("ground_crack", p.position + Vector2(float(i) * 165.0, 0), Color(1.0, 0.76, 0.32))
				gc.amount = 0.9
			spawn_lingering_fx("lingering_vines", p.position + Vector2(160, 0), Color(0.95, 0.72, 0.32), 1.2)
			for e in enemies.duplicate():
				if not e.dead:
					if e.under:
						e.surface()
					if e.row == p.row and e.position.x >= p.position.x - 20.0:
						e.stun_t = maxf(e.stun_t, 2.0)
						if not e.is_boss():
							e.kb_left += 35.0
						var kth: bool = e.take_damage(290.0, false, "blunt", 165.0)
						record_dmg(k, 290.0, kth)
		"caltrop":
			p.start_nectar_cast(pose, Color(0.25, 0.85, 0.95))
			_nectar_skill_tag(p.position, sname, Color(0.25, 0.85, 0.95))
			spawn_fx("water_drag", p.position + Vector2(120, 0), Color(0.18, 0.76, 1.0))
			spawn_lingering_fx("lingering_water", p.position + Vector2(120, 0), Color(0.2, 0.78, 1.0), 1.2)
			var dragged := 0
			for e in enemies.duplicate():
				if not e.dead and e.row == p.row and e.position.x >= p.position.x - 20.0 and e.position.x <= p.position.x + CW * 3.5:
					if not e.is_boss() and dragged < 3:
						dragged += 1
						spawn_fx("splash", e.hit_point(), Color(0.3, 0.88, 1.0))
						var kct: bool = e.take_damage(9999.0, false, "water", 0.0)
						record_dmg(k, 350.0, kct)
					elif e.is_boss():
						var kcb: bool = e.take_damage(320.0, true, "water", 60.0)
						record_dmg(k, 320.0, kcb)
		"nettle":
			p.start_nectar_cast(pose, Color(0.95, 0.82, 0.25))
			_nectar_skill_tag(p.position, sname, Color(0.95, 0.82, 0.25))
			spawn_fx("spike_wave", p.position, Color(1.0, 0.84, 0.25))
			for ci in 3:
				spawn_lingering_fx("lingering_vines", p.position + Vector2(float(ci + 1) * 210.0, 0), Color(1.0, 0.84, 0.25), 0.95)
			for e in enemies.duplicate():
				if not e.dead and e.row == p.row and not e.is_air() and e.position.x >= p.position.x - 20.0:
					e.shield = 0.0
					e.slow_t = maxf(e.slow_t, 4.0)
					var knt: bool = e.take_damage(260.0, true, "pierce", 25.0)
					record_dmg(k, 260.0, knt)
		"snaptrap":
			p.start_nectar_cast(pose, Color(0.92, 0.35, 0.68))
			_nectar_skill_tag(p.position, sname, Color(0.92, 0.35, 0.68))
			p.chew_t = 0.0
			# 专属巨颚张合咬噬（不再复用 caltrop 的 whirlpool）
			spawn_fx("jaw_chomp", p.position + Vector2(96, -12), Color(0.95, 0.36, 0.68))
			var eaten := 0
			for e in enemies.duplicate():
				if not e.dead and e.row == p.row and e.position.x >= p.position.x - 20.0 and e.position.x <= p.position.x + CW * 2.8:
					if not e.is_boss() and eaten < 3:
						eaten += 1
						var kst: bool = e.take_damage(9999.0, false, "blunt", 0.0)
						record_dmg(k, 320.0, kst)
						spawn_fx("chew", e.hit_point(), Color(0.95, 0.4, 0.72))
					elif e.is_boss():
						var ksb: bool = e.take_damage(340.0, false, "blunt", 45.0)
						record_dmg(k, 340.0, ksb)
			spawn_dew(p.position + Vector2(0, -16), 75, false)
		"popcorn":
			p.start_nectar_cast(pose, Color(1.0, 0.85, 0.22))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.85, 0.22))
			var tgts := _nectar_pick_enemies(14)
			for i in 14:
				var dst: Vector2 = tgts[i % tgts.size()].hit_point() if tgts.size() > 0 else Vector2(randf_range(LAWN_X + 120.0, LAWN_X + CW * COLS - 30.0), LAWN_Y + CH * (float(i % ROWS) + 0.5))
				var b = _nectar_spawn_proj("popcorn_ult", i % ROWS, mz, 145.0, k)
				b.start = mz; b.target_pos = dst; b.flight = 0.32 + float(i) * 0.045
		_:
			p.start_nectar_cast(pose, Color(1.0, 0.88, 0.3))
			_nectar_skill_tag(p.position, sname, Color(1.0, 0.88, 0.3))
			spawn_fx("ring", p.position, Color(1.0, 0.88, 0.3))
	_say("%s 释放【%s】！" % [pnm, sname])

func _draw_nectar_drop(ci: CanvasItem, c: Vector2, sc: float, tt: float) -> void:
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

func _draw_nectar_hud(ci: CanvasItem) -> void:
	# 场内掉落的黄金花蜜滴
	for nd in nectar_drops:
		var p: Vector2 = nd["pos"]
		var bob := sin(float(nd["t"]) * 4.5) * 4.0
		DU.ellipse(ci, p + Vector2(0, 16), 14, 5, Color(0, 0, 0, 0.25))
		_draw_nectar_drop(ci, p + Vector2(0, -6 + bob), 1.05, float(nd["t"]))
	# 爆发金色闪光
	if nectar_burst_flash > 0.0:
		ci.draw_rect(Rect2(-G.off().x - 20, -20, 1320 + G.off().x * 2.0, 760), Color(1.0, 0.9, 0.35, 0.18 * nectar_burst_flash))
	# 底部黄金花蜜槽位
	var nr := nectar_rect()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.28, 0.18, 0.06, 0.92) if selected != "nectar" else Color(0.55, 0.38, 0.08, 0.96)
	sb.border_color = Color(1.0, 0.88, 0.3) if selected == "nectar" else Color(0.78, 0.6, 0.25)
	sb.set_border_width_all(3 if selected == "nectar" else 2)
	sb.set_corner_radius_all(18)
	ci.draw_style_box(sb, nr)
	_draw_nectar_drop(ci, nr.position + Vector2(28, 30), 0.9, fog_t)
	ci.draw_string(G.font_bold, nr.position + Vector2(50, 26), "黄金花蜜 [E]" if not touch else "黄金花蜜", HORIZONTAL_ALIGNMENT_LEFT, 160, 16, Color(1.0, 0.93, 0.65))
	if sandbox:
		ci.draw_string(G.font_bold, nr.position + Vector2(54, 49), "无限爆发", HORIZONTAL_ALIGNMENT_LEFT, 160, 17, Color(1.0, 0.88, 0.3))
	else:
		for i in NECTAR_MAX:
			var cx := nr.position.x + 68.0 + float(i) * 44.0
			var cy := nr.position.y + 44.0
			var full := i < nectar
			ci.draw_circle(Vector2(cx, cy), 12.0, Color(0.18, 0.11, 0.04))
			ci.draw_circle(Vector2(cx, cy), 9.5, Color(1.0, 0.82, 0.18) if full else Color(0.35, 0.26, 0.16))
			if full:
				ci.draw_circle(Vector2(cx - 2.5, cy - 2.5), 3.0, Color(1.0, 0.98, 0.8))

func _draw_boss_overlay(ci: CanvasItem) -> void:
	# 狂暴红金闪光
	if boss_rage_flash > 0.0:
		ci.draw_rect(Rect2(-G.off().x - 20, -20, 1320 + G.off().x * 2.0, 760), Color(1.0, 0.22, 0.12, 0.22 * boss_rage_flash))
	# 醒目顶部居中 BOSS 大血条（位于顶栏 y=122 与草坪 y=215 之间，不挡操作）
	if boss != null and is_instance_valid(boss) and not boss.dead:
		var br := Rect2(310, 134, 660, 38)
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color(0.18, 0.05, 0.04, 0.92)
		bsb.border_color = Color(1.0, 0.35, 0.2) if boss.boss_enraged else Color(0.95, 0.75, 0.28)
		bsb.set_border_width_all(3)
		bsb.set_corner_radius_all(10)
		ci.draw_style_box(bsb, br)
		var ratio := clampf(boss.hp / maxf(1.0, boss.max_hp), 0.0, 1.0)
		var inner := Rect2(br.position + Vector2(174, 9), Vector2(br.size.x - 312, 20))
		ci.draw_rect(inner, Color(0.28, 0.12, 0.1))
		var fill_col := Color(0.95, 0.25, 0.18) if boss.boss_enraged else Color(0.95, 0.62, 0.15)
		ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x * ratio, inner.size.y)), fill_col)
		ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x * ratio, 6)), Color(1.0, 0.9, 0.6, 0.65))
		# 50% 狂暴阶段刻度线
		var mx := inner.position.x + inner.size.x * 0.5
		ci.draw_line(Vector2(mx, inner.position.y - 3), Vector2(mx, inner.end.y + 3), Color(1.0, 0.95, 0.75), 2.5)
		var bnm := str(D.ENEMIES[boss.kind]["name"])
		var tag := "【狂暴】" if boss.boss_enraged else "【首领】"
		ci.draw_string(G.font_bold, br.position + Vector2(12, 26), tag + bnm, HORIZONTAL_ALIGNMENT_LEFT, 166, 16, Color(1.0, 0.45, 0.35) if boss.boss_enraged else Color(1.0, 0.9, 0.55))
		ci.draw_string(G.font_bold, Vector2(inner.end.x + 8, br.position.y + 26), "%d / %d" % [int(ceil(maxf(0.0, boss.hp))), int(boss.max_hp)], HORIZONTAL_ALIGNMENT_RIGHT, 128, 15, Color(1.0, 0.95, 0.85))
	# 专属首领登场横幅（2.4 秒自动滑入淡出，不挡操作）
	if boss_intro_t > 0.0 and D.ENEMIES.has(boss_intro_kind):
		var a := clampf(minf((2.4 - boss_intro_t) * 4.0, boss_intro_t * 2.2), 0.0, 1.0)
		var hr := Rect2(260, 224, 760, 104)
		var hsb := StyleBoxFlat.new()
		hsb.bg_color = Color(0.22, 0.04, 0.04, 0.9 * a)
		hsb.border_color = Color(1.0, 0.8, 0.25, 0.95 * a)
		hsb.set_border_width_all(4)
		hsb.set_corner_radius_all(16)
		ci.draw_style_box(hsb, hr)
		var info: Array = BOSS_INFO.get(boss_intro_kind, ["强力首领", "全力守卫花园防线！"])
		var head := "⚠ 首领降临 · %s（%s）" % [D.ENEMIES[boss_intro_kind]["name"], info[0]]
		ci.draw_string(G.font_bold, hr.position + Vector2(0, 48), head, HORIZONTAL_ALIGNMENT_CENTER, hr.size.x, 30, Color(1.0, 0.9, 0.35, a))
		ci.draw_string(G.font, hr.position + Vector2(0, 82), str(info[1]), HORIZONTAL_ALIGNMENT_CENTER, hr.size.x, 20, Color(1.0, 0.92, 0.82, a))


# ---------------- v2.4 自由沙盒演武场 ----------------
func _sb_enemy_pool() -> Array:
	var pool: Array = []
	for k in D.ENEMIES.keys():
		if k != "caterpillar_small":
			pool.append(str(k))
	return pool

func _sb_apply_page(pg: int) -> void:
	var per := 8
	var total_pages := maxi(1, int(ceil(float(D.PLANT_ORDER.size()) / float(per))))
	sb_page = posmod(pg, total_pages)
	cards.clear()
	var i0 := sb_page * per
	for i in range(i0, mini(i0 + per, D.PLANT_ORDER.size())):
		var pid: String = str(D.PLANT_ORDER[i])
		cards.append(pid)
		cd[pid] = 0.0
	selected = ""
	sel_idx = -1
	_setup_cards()
	# v2.4.1：_setup_cards 会给部分植物加初始冷却，沙盒要求无冷却，这里再清零一次
	for pid2 in cards:
		cd[pid2] = 0.0
	if sb_page_lbl != null:
		sb_page_lbl.text = "%d/%d" % [sb_page + 1, total_pages]

func _sb_set_theme(ti: int) -> void:
	theme_idx = posmod(ti, THEMES.size())
	theme = THEMES[theme_idx]
	# v2.4.1：切换场景时同步水路 / 屋顶 / 雪地规则
	water_rows = Array(D.THEME_WATER.get(theme_idx, [])).filter(func(r): return active_rows.has(r))
	roof = D.ROOF_THEMES.has(theme_idx)
	snow = D.SNOW_THEMES.has(theme_idx)
	if world != null:
		world.modulate = ENT_TINT[theme_idx]
	ambient_init = false
	G.play_music("ch%d" % (theme_idx + 1))
	if sb_scene_btn != null:
		sb_scene_btn.text = "场景:" + D.THEME_NAMES[theme_idx]

func _sb_spawn_selected(force_boss: bool = false) -> void:
	var r := sb_row if sb_row >= 0 else rng.randi_range(0, ROWS - 1)
	var kind := ""
	if force_boss:
		kind = str(D.BOSSES[posmod(sb_boss_idx, D.BOSSES.size())])
		sb_boss_idx = posmod(sb_boss_idx + 1, D.BOSSES.size())
	else:
		var pool := _sb_enemy_pool()
		kind = str(pool[posmod(sb_enemy_idx, pool.size())])
	spawn_enemy(kind, r, LAWN_X + CW * COLS + 35.0)
	_say("已刷出：%s（第 %d 行）" % [D.ENEMIES[kind]["name"], r + 1])

func _sb_clear_plants() -> void:
	for r in ROWS:
		for c in COLS:
			if grid[r][c] != null:
				remove_plant(grid[r][c])
	G.play("shovel")
	_say("已清空全部植物")

func _sb_clear_enemies() -> void:
	for e in enemies.duplicate():
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	boss = null
	G.play("pop")
	_say("已清空全部害虫")

func _build_sandbox_ui() -> void:
	var ui_layer := CanvasLayer.new()
	# v2.4.1：放在游戏 HUD / 弹窗所在的 layer 10 之下，暂停、设置、结算弹窗始终盖在沙盒工具栏上面
	ui_layer.layer = 5
	ui_layer.name = "SandboxLayer"
	add_child(ui_layer)
	# 植物卡片翻页按钮（放在铲子右侧、顶栏下半区，不挡进度条）
	var pbox := HBoxContainer.new()
	pbox.position = Vector2(G.off().x + 820, 56)
	pbox.add_theme_constant_override("separation", 4)
	ui_layer.add_child(pbox)
	var prev_p := UI.button("◀植物", Vector2(72, 34), 14)
	prev_p.pressed.connect(func(): _sb_apply_page(sb_page - 1))
	pbox.add_child(prev_p)
	sb_page_lbl = UI.label("1/8", 16, Color(1, 0.95, 0.65), true, 4)
	sb_page_lbl.custom_minimum_size = Vector2(44, 34)
	pbox.add_child(sb_page_lbl)
	var next_p := UI.button("植物▶", Vector2(72, 34), 14)
	next_p.pressed.connect(func(): _sb_apply_page(sb_page + 1))
	pbox.add_child(next_p)

	# 底部沙盒演武控制栏（位于黄金花蜜槽右侧 y=650，绝不遮挡草坪）
	sb_bar = HBoxContainer.new()
	sb_bar.position = Vector2(G.off().x + 506, 650)
	sb_bar.add_theme_constant_override("separation", 5)
	ui_layer.add_child(sb_bar)
	sb_scene_btn = UI.button("场景:" + D.THEME_NAMES[theme_idx], Vector2(116, 48), 15)
	sb_scene_btn.pressed.connect(func(): _sb_set_theme(theme_idx + 1))
	sb_bar.add_child(sb_scene_btn)
	var pool := _sb_enemy_pool()
	sb_enemy_btn = UI.button("虫:" + str(D.ENEMIES[pool[0]]["name"]), Vector2(126, 48), 15)
	sb_enemy_btn.pressed.connect(func():
		var pl := _sb_enemy_pool()
		sb_enemy_idx = posmod(sb_enemy_idx + 1, pl.size())
		sb_enemy_btn.text = "虫:" + str(D.ENEMIES[pl[sb_enemy_idx]]["name"]))
	sb_bar.add_child(sb_enemy_btn)
	sb_row_btn = UI.button("行:随机", Vector2(74, 48), 15)
	sb_row_btn.pressed.connect(func():
		sb_row = -1 if sb_row >= ROWS - 1 else sb_row + 1
		sb_row_btn.text = "行:随机" if sb_row < 0 else "第%d行" % (sb_row + 1))
	sb_bar.add_child(sb_row_btn)
	var sp_btn := UI.button("刷虫", Vector2(56, 48), 16)
	sp_btn.pressed.connect(func(): _sb_spawn_selected(false))
	sb_bar.add_child(sp_btn)
	var boss_btn := UI.button("刷BOSS", Vector2(82, 48), 16)
	boss_btn.modulate = Color(1.05, 0.88, 0.72)
	boss_btn.pressed.connect(func(): _sb_spawn_selected(true))
	sb_bar.add_child(boss_btn)
	var cp_btn := UI.button("清植物", Vector2(68, 48), 15)
	cp_btn.pressed.connect(_sb_clear_plants)
	sb_bar.add_child(cp_btn)
	var ce_btn := UI.button("清害虫", Vector2(68, 48), 15)
	ce_btn.pressed.connect(_sb_clear_enemies)
	sb_bar.add_child(ce_btn)
	var rst_btn := UI.button("重置", Vector2(56, 48), 15)
	rst_btn.pressed.connect(func():
		_sb_clear_plants()
		_sb_clear_enemies()
		dew = 99999
		nectar = NECTAR_MAX)
	sb_bar.add_child(rst_btn)

func _demo_trigger_nectar() -> void:
	await get_tree().create_timer(2.4).timeout
	if grid.size() > 2 and grid[2][2] != null:
		_trigger_nectar_burst(grid[2][2])
	if grid.size() > 0 and grid[0][1] != null:
		_trigger_nectar_burst(grid[0][1])
