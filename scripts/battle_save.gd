extends RefCounted
# v2.6 战斗中途按波次自动存档与续玩恢复（受 --no-save / --uitest / --demo 保护）

const D = preload("res://scripts/data.gd")
const PlantS = preload("res://scripts/plant.gd")

const SAVE_PATH := "user://mid_battle_save.json"
const SAVE_VER := 1

static func _save_disabled() -> bool:
	return G.has_arg("--no-save") or G.has_arg("--uitest") or G.has_arg("--demo")

static func can_save_game(game) -> bool:
	if game == null or game.sandbox or game.demo or game.autoplay or game.conveyor:
		return false
	if str(game.fun_mode) != "":
		return false
	if game.tut != null or game.state != "play":
		return false
	if game.level_idx == D.CUSTOM_IDX:
		return false
	var valid_normal: bool = game.level_idx >= 0 and game.level_idx < D.LEVELS.size()
	var valid_special: bool = game.endless or game.level_idx == D.LEVELS.size() + 1 or game.level_idx == D.WEEKLY_IDX
	return valid_normal or valid_special

static func serialize(game) -> Dictionary:
	var plants_arr: Array = []
	for r in game.ROWS:
		for c in game.COLS:
			var p = game.grid[r][c]
			if p != null and is_instance_valid(p):
				plants_arr.append({
					"id": str(p.kind),
					"r": int(r),
					"c": int(c),
					"hp": float(p.hp),
					"max_hp": float(p.max_hp),
					"armor_hp": float(p.armor_hp),
					"armor_max": float(p.armor_max),
					"armed": bool(p.armed),
					"arm_t": float(p.arm_t),
					"grow_t": float(p.grow_t),
					"chew_t": float(p.chew_t),
					"timer": float(p.timer),
				})
	var mowers_arr: Array = []
	for r in game.mowers.size():
		var m = game.mowers[r]
		var intact: bool = m != null and is_instance_valid(m) and not m.is_queued_for_deletion() and not bool(m.running)
		mowers_arr.append(intact)
	return {
		"version": SAVE_VER,
		"level_idx": int(game.level_idx),
		"level_id": str(game.level.get("id", "")),
		"level_name": str(game.level.get("name", "")),
		"endless": bool(game.endless),
		"wave_idx": int(game.wave_idx),
		"total_waves": int(game.waves.size()),
		"dew": int(game.dew),
		"nectar": int(game.nectar),
		"nectar_spawn_cnt": int(game.nectar_spawn_cnt),
		"cards": Array(game.cards).duplicate(),
		"cd": (game.cd as Dictionary).duplicate(true),
		"difficulty": int(G.difficulty),
		"weather": str(game.weather),
		"weather_t": float(game.weather_t),
		"plants": plants_arr,
		"mowers": mowers_arr,
		"stats": game.battle_stats.to_dict() if game.battle_stats != null else {},
		"saved_at": int(Time.get_unix_time_from_system()),
	}

static func save_snapshot(game) -> bool:
	if _save_disabled() or not can_save_game(game):
		return false
	var snap := serialize(game)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(snap, "", true))
	f.close()
	return true

static func load_snapshot() -> Dictionary:
	if _save_disabled() or not FileAccess.file_exists(SAVE_PATH):
		return {}
	var txt := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return {}
	var snap: Dictionary = parsed
	if int(snap.get("version", 0)) != SAVE_VER:
		return {}
	if not (snap.get("cards") is Array) or (snap["cards"] as Array).is_empty():
		return {}
	return snap

static func has_snapshot() -> bool:
	return not load_snapshot().is_empty()

static func clear_snapshot() -> void:
	if _save_disabled():
		return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)

static func summary_text(snap: Dictionary) -> String:
	if snap.is_empty():
		return ""
	var lid := str(snap.get("level_id", ""))
	var lname := str(snap.get("level_name", ""))
	var title := ("%s %s" % [lid, lname]).strip_edges()
	var w := maxi(1, int(snap.get("wave_idx", 1)))
	if bool(snap.get("endless", false)):
		return "%s · 第 %d 波" % [title, w]
	var tw := maxi(w, int(snap.get("total_waves", w)))
	return "%s · 第 %d/%d 波" % [title, w, tw]

static func apply_snapshot(game, snap: Dictionary) -> bool:
	if game == null or snap.is_empty():
		return false
	if int(snap.get("version", 0)) != SAVE_VER:
		return false
	# 恢复卡片与冷却
	var saved_cards: Array = []
	for pid in snap.get("cards", []):
		var s := str(pid)
		if D.PLANTS.has(s) and not saved_cards.has(s):
			saved_cards.append(s)
	if saved_cards.is_empty():
		return false
	game.cards = saved_cards
	game.cd = {}
	var saved_cd = snap.get("cd", {})
	for pid in game.cards:
		game.cd[pid] = maxf(0.0, float(saved_cd.get(pid, 0.0))) if saved_cd is Dictionary else 0.0
	game.dew = maxi(0, int(snap.get("dew", game.dew)))
	game.nectar = clampi(int(snap.get("nectar", game.nectar)), 0, game.NECTAR_MAX)
	game.nectar_spawn_cnt = maxi(0, int(snap.get("nectar_spawn_cnt", 0)))
	game.weather = str(snap.get("weather", ""))
	game.weather_t = maxf(0.0, float(snap.get("weather_t", 0.0)))
	# 波次（无尽模式自动补齐波次表；恢复到本波起始前，避免跳波）
	var target_w := maxi(1, int(snap.get("wave_idx", 1)))
	if game.endless:
		while game.waves.size() <= target_w + 2:
			game.waves.append(game._make_wave(game.waves.size()))
		game.wave_idx = maxi(0, target_w - 1)
	else:
		game.wave_idx = clampi(target_w - 1, 0, maxi(0, game.waves.size() - 1))
	game.spawn_queue.clear()
	game.wave_timer = 29.0
	game.spawn_t = 0.0
	# 恢复喷水小车状态
	var saved_mowers = snap.get("mowers", [])
	if saved_mowers is Array:
		for r in mini(game.mowers.size(), saved_mowers.size()):
			var m = game.mowers[r]
			if m != null and is_instance_valid(m) and not bool(saved_mowers[r]):
				m.queue_free()
				game.mowers[r] = null
	# 恢复草坪植物
	for r in game.ROWS:
		for c in game.COLS:
			if game.grid[r][c] != null and is_instance_valid(game.grid[r][c]):
				game.grid[r][c].queue_free()
			game.grid[r][c] = null
	var saved_plants = snap.get("plants", [])
	if saved_plants is Array:
		for item in saved_plants:
			if not (item is Dictionary):
				continue
			var pid := str(item.get("id", ""))
			var r := int(item.get("r", -1))
			var c := int(item.get("c", -1))
			if not D.PLANTS.has(pid) or r < 0 or r >= game.ROWS or c < 0 or c >= game.COLS:
				continue
			if game.grid[r][c] != null:
				continue
			var p = PlantS.new()
			p.setup(pid)
			p.game = game
			p.row = r
			p.col = c
			p.position = game.cell_center(r, c)
			p.z_index = r * 10 + 2
			p.max_hp = maxf(1.0, float(item.get("max_hp", p.max_hp)))
			p.hp = clampf(float(item.get("hp", p.max_hp)), 1.0, p.max_hp)
			p.armor_max = maxf(1.0, float(item.get("armor_max", 1.0)))
			p.armor_hp = clampf(float(item.get("armor_hp", 0.0)), 0.0, p.armor_max)
			p.armed = bool(item.get("armed", false))
			p.arm_t = maxf(0.0, float(item.get("arm_t", 0.0)))
			p.grow_t = maxf(0.0, float(item.get("grow_t", 0.0)))
			p.chew_t = maxf(0.0, float(item.get("chew_t", 0.0)))
			p.timer = maxf(0.0, float(item.get("timer", 0.0)))
			game.world.add_child(p)
			game.grid[r][c] = p
	# 恢复战斗统计
	if game.battle_stats != null and snap.get("stats") is Dictionary:
		game.battle_stats.from_dict(snap["stats"])
	game.state = "play"
	if game.pause_btn != null:
		game.pause_btn.visible = true
	if game.speed_btn != null:
		game.speed_btn.visible = true
	game._setup_cards()
	game._show_banner("继续上次战斗", Color(1.0, 0.94, 0.45), 1.5, summary_text(snap))
	return true
