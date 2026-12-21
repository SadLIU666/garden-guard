extends Node2D
# 子弹：v2.5.0 软胶通透发光质感全面升级 + 60 植物黄金花蜜专属大招投射物

const DU = preload("res://scripts/draw_util.gd")
const D = preload("res://scripts/data.gd")

var kind := "seed"
var game = null
var row := 0
var dmg := 20.0
var src_plant := ""   # 战后统计：来源植物
var bounces := 0      # 弹珠果剩余弹射次数
var t := 0.0
# 抛射用
var start := Vector2.ZERO
var target_x := 0.0
var flight := 1.0
var target = null
var target_pos := Vector2.ZERO
# 蜜蜂 / 向量飞行用
var vel := Vector2(120, -160)
var life := 6.0
var trail: Array = []
var hit_list: Array = []
var range_left := 99999.0
# 直线子弹：从发射口出来后平滑落到目标身体的高度（INF = 不调整）
var aim_y := INF
var end_y := INF
var origin_x := -INF   # 发射植物的位置（屋顶：屋脊左边的直线子弹会撞墙）
var y_speed := 260.0
# v2.5.0 大招投射物辅助状态
var returning := false
var phase_cnt := 0
var col_tint := Color(1.0, 0.85, 0.3)

func _process(delta: float) -> void:
	# v1.2.1 倍速：一帧推进太多时拆成小步（每步不超过 1/60 秒游戏时间），避免子弹穿过害虫
	var n := clampi(int(ceil(delta * 60.0 - 0.001)), 1, 16)
	var sd := delta / float(n)
	for i in n:
		_step(sd)
		if is_queued_for_deletion() or not is_processing():
			return

func _step(delta: float) -> void:
	t += delta
	queue_redraw()
	trail.push_front(position)
	var max_trail := 14 if kind in ["bee", "gold_bee", "star", "star_meteor", "boomerang", "mega_ricochet", "dragon_spear", "bamboo_qi"] else 8
	if trail.size() > max_trail:
		trail.pop_back()
	match kind:
		"spine", "net":
			_spine(delta)
			return
		"mega_burr":
			_mega_burr(delta)
			return
		"boomerang":
			_boomerang(delta)
			return
		"tidal_wave":
			_tidal_wave(delta)
			return
		"fire_tornado":
			_fire_tornado(delta)
			return
		"mega_bubble":
			_mega_bubble(delta)
			return
		"fan_arrow", "pear_needle", "bamboo_qi":
			_fan_arrow(delta)
			return
		"dragon_spear":
			_dragon_spear(delta)
			return
		"puff_chute":
			_puff_chute(delta)
			return
		"coral_twin":
			_coral_twin(delta)
			return
		"rolling_cone":
			_rolling_cone(delta)
			return
		"mega_ricochet":
			_mega_ricochet(delta)
			return
		"cluster_pome", "mega_mortar", "popcorn_ult", "amber_bomb", "ice_hail", "star_meteor":
			_ult_lob(delta)
			return
		"acorn", "pome", "sun", "mortar", "frostbell":
			var k2 := clampf(t / flight, 0.0, 1.0)
			if target != null and is_instance_valid(target) and not target.dead:
				target_x = target.position.x
				end_y = target.hit_point().y
			if end_y == INF:
				end_y = start.y + 30.0
			position.x = lerpf(start.x, target_x, k2)
			position.y = lerpf(start.y, end_y, k2) - sin(k2 * PI) * (220.0 if kind == "sun" else 160.0)
			if k2 >= 1.0:
				game.lob2_land(self)
				queue_free()
			return
		"bomb":
			var k3 := clampf(t / flight, 0.0, 1.0)
			position = start.lerp(target_pos, k3 * k3)
			if k3 >= 1.0:
				game.bomb_land(self)
				queue_free()
			return
		"needle":
			position.x += 560.0 * delta
			if aim_y != INF:
				position.y = move_toward(position.y, aim_y, 260.0 * delta)
			for e in game.enemies:
				if e.row == row and not e.dead and not e.under and not e.high and not hit_list.has(e) and absf(e.position.x - position.x) < 26.0 * maxf(e.size_mul, 0.8):
					hit_list.append(e)
					var kn: bool = e.take_damage(dmg, false, "needle")
					game.record_dmg(src_plant, dmg, kn)
					game.hit_fx("needle", Vector2(position.x, e.hit_point().y), dmg, kn)
			if position.x > 1320.0:
				queue_free()
			return
		"puff", "cone":
			var k := clampf(t / flight, 0.0, 1.0)
			if target != null and is_instance_valid(target) and not target.dead:
				target_x = target.position.x
				end_y = target.hit_point().y
			if end_y == INF:
				end_y = start.y + 30.0
			position.x = lerpf(start.x, target_x, k)
			position.y = lerpf(start.y, end_y, k) - sin(k * PI) * 150.0
			if k >= 1.0:
				if kind == "cone":
					game.cone_land(self)
				else:
					game.puff_land(self)
				queue_free()
			return
		"web":
			var k := clampf(t / flight, 0.0, 1.0)
			position = start.lerp(target_pos, k) - Vector2(0, sin(k * PI) * 70.0)
			if k >= 1.0:
				game.web_land(self)
				queue_free()
			return
		"bee", "star", "gold_bee":
			_bee(delta)
			return
	var spd := 300.0 if kind == "bubble" else 430.0
	position.x += spd * delta
	if aim_y != INF:
		position.y = move_toward(position.y, aim_y, (200.0 if kind == "bubble" else y_speed) * delta)
	if game.ridge_blocks(origin_x) and position.x > game.ridge_x() - 8.0:
		game.spawn_fx("pop", position, Color(0.85, 0.6, 0.45))
		game.spawn_fx("dust", position + Vector2(0, 6), Color(0.8, 0.55, 0.45))
		G.play("hit_blunt", 0.08, 1.4)
		queue_free()
		return
	range_left -= spd * delta
	if range_left <= 0.0:
		game.spawn_fx("pop", position, Color(0.6, 0.85, 1.0))
		queue_free()
		return
	var e = game.enemy_hit_at(row, position.x, kind == "bubble", kind == "water")
	if e != null:
		if kind == "ember":
			var ke: bool = e.take_damage(dmg, false, "ember")
			game.record_dmg(src_plant, dmg, ke)
			game.hit_fx("ember", Vector2(position.x, e.hit_point().y), dmg, ke)
			for o in game.enemies.duplicate():
				if o != e and o.row == row and o.ground_ok() and absf(o.position.x - e.position.x) < 60.0:
					var ks2: bool = o.take_damage(D.EMBER_SPLASH, false, "ember")
					game.record_dmg(src_plant, D.EMBER_SPLASH, ks2)
		elif kind == "water":
			var kw: bool = e.take_damage(dmg, false, "water")
			game.record_dmg(src_plant, dmg, kw)
			game.hit_fx("water", Vector2(position.x, e.hit_point().y), dmg, kw)
		elif kind == "bubble":
			game.bubble_hit(self, e)
		elif kind == "glue":
			var kg: bool = e.take_damage(dmg, true, "glue")
			if not e.dead and not e.is_boss():
				e.stun_t = maxf(e.stun_t, 1.8)
			game.record_dmg(src_plant, dmg, kg)
			game.hit_fx("seed", Vector2(position.x, e.hit_point().y), dmg, kg)
			queue_free()
		elif kind == "ricochet":
			var kr: bool = e.take_damage(dmg, false, "ricochet")
			game.record_dmg(src_plant, dmg, kr)
			game.hit_fx("seed", Vector2(position.x, e.hit_point().y), dmg, kr)
			hit_list.append(e)
			if bounces > 0:
				var nxt = game.ricochet_next(position, hit_list)
				if nxt != null:
					bounces -= 1
					dmg *= 0.85
					var k2: bool = nxt.take_damage(dmg, false, "ricochet")
					game.record_dmg(src_plant, dmg, k2)
					game.spawn_fx("sparkle", nxt.hit_point(), Color(1.0, 0.82, 0.3))
					hit_list.append(nxt)
			queue_free()
		else:
			var heavy: bool = e.take_damage(dmg, kind == "ice", kind)
			game.record_dmg(src_plant, dmg, heavy)
			game.hit_fx(kind if kind == "ice" or kind == "spore" else "seed", Vector2(position.x, e.hit_point().y), dmg, heavy)
			queue_free()
	elif position.x > 1320.0:
		queue_free()

# ---- v2.5.0 专属黄金花蜜大招投射物逻辑 ----
func _mega_burr(delta: float) -> void:
	position.x += 520.0 * delta
	for e in game.enemies.duplicate():
		if not e.dead and e.row == row and not hit_list.has(e) and absf(e.position.x - position.x) < 44.0:
			hit_list.append(e)
			var k: bool = e.take_damage(dmg, false, "pierce", 65.0)
			game.record_dmg(src_plant, dmg, k)
			game.spawn_fx("spark", e.hit_point(), Color(0.85, 0.45, 1.0))
			game.spawn_fx("ring", e.hit_point(), Color(0.75, 0.35, 1.0))
	if position.x > 1240.0:
		game.spawn_fx("boom", position, Color(0.78, 0.4, 1.0))
		for i in 6:
			var a := float(i) * TAU / 6.0
			var sp = load("res://scripts/projectile.gd").new()
			sp.kind = "fan_arrow"; sp.game = game; sp.row = row; sp.dmg = 45.0; sp.src_plant = src_plant
			sp.position = position; sp.vel = Vector2(cos(a), sin(a)) * 460.0; sp.life = 0.75
			sp.col_tint = Color(0.82, 0.42, 1.0); sp.z_index = z_index
			game.world.add_child(sp)
		queue_free()

func _boomerang(delta: float) -> void:
	var spd := 620.0
	if not returning:
		position.x += spd * delta
		if position.x >= 1210.0:
			returning = true
			hit_list.clear()
			game.spawn_fx("sparkle", position, Color(1.0, 0.85, 0.3))
	else:
		position.x -= spd * delta
		if position.x <= maxf(origin_x, 220.0):
			queue_free()
			return
	for e in game.enemies.duplicate():
		if not e.dead and e.row == row and not hit_list.has(e) and absf(e.position.x - position.x) < 40.0:
			hit_list.append(e)
			var k: bool = e.take_damage(dmg, false, "pierce", 28.0 if not returning else 0.0)
			game.record_dmg(src_plant, dmg, k)
			game.spawn_fx("spark", e.hit_point(), Color(1.0, 0.8, 0.25))

func _tidal_wave(delta: float) -> void:
	position.x += 460.0 * delta
	for e in game.enemies.duplicate():
		if not e.dead and e.row == row and not hit_list.has(e) and absf(e.position.x - position.x) < 52.0:
			hit_list.append(e)
			if e.submerged:
				e.surface()
			var k: bool = e.take_damage(dmg, true, "water", 130.0)
			game.record_dmg(src_plant, dmg, k)
			game.spawn_fx("splash", e.hit_point(), Color(0.28, 0.82, 1.0))
	if int(t * 5.0) != int((t - delta) * 5.0):
		game.spawn_lingering_fx("lingering_water", Vector2(position.x, game.row_y(row)), Color(0.32, 0.88, 1.0), 0.9)
	if position.x > 1300.0:
		queue_free()

func _fire_tornado(delta: float) -> void:
	position.x += 380.0 * delta
	if int(t * 20.0) != int((t - delta) * 20.0):
		game.spawn_fx("fire", position + Vector2(randf_range(-16, 16), randf_range(-20, 16)), Color(1.0, 0.55, 0.12))
	for e in game.enemies.duplicate():
		if not e.dead and e.row == row and not hit_list.has(e) and absf(e.position.x - position.x) < 50.0:
			hit_list.append(e)
			e.burn_t = maxf(e.burn_t, 5.0)
			var k: bool = e.take_damage(dmg, false, "ember", 50.0)
			game.record_dmg(src_plant, dmg, k)
			game.spawn_fx("boom", e.hit_point(), Color(1.0, 0.45, 0.1))
	if int(t * 4.0) != int((t - delta) * 4.0):
		game.spawn_lingering_fx("lingering_scorch", Vector2(position.x, game.row_y(row)), Color(1.0, 0.45, 0.12), 0.85)
	if position.x > 1300.0:
		queue_free()

func _mega_bubble(delta: float) -> void:
	position.x += 270.0 * delta
	position.y += sin(t * 6.0) * 22.0 * delta
	for e in game.enemies.duplicate():
		if not e.dead and absi(e.row - row) <= 1 and not hit_list.has(e) and position.distance_to(e.hit_point()) < 52.0:
			hit_list.append(e)
			if not e.is_boss():
				e.trap(3.2)
			var k: bool = e.take_damage(dmg, true, "water", 25.0)
			game.record_dmg(src_plant, dmg, k)
			game.spawn_fx("splash", e.hit_point(), Color(0.65, 0.92, 1.0))
			if hit_list.size() >= 3:
				game.spawn_fx("ring", position, Color(0.75, 0.95, 1.0))
				queue_free()
				return
	if position.x > 1280.0:
		game.spawn_fx("ring", position, Color(0.75, 0.95, 1.0))
		queue_free()

func _fan_arrow(delta: float) -> void:
	life -= delta
	position += vel * delta
	for e in game.enemies.duplicate():
		if not e.dead and not hit_list.has(e) and position.distance_to(e.hit_point()) < 34.0:
			hit_list.append(e)
			if e.is_air():
				e.ground_it()
			var k: bool = e.take_damage(dmg, false, "needle", 18.0)
			game.record_dmg(src_plant, dmg, k)
			game.spawn_fx("spark", e.hit_point(), col_tint)
			if hit_list.size() >= 3:
				queue_free()
				return
	if life <= 0.0 or position.x > 1340.0 or position.x < -40.0 or position.y < -40.0 or position.y > 760.0:
		queue_free()

func _coral_twin(delta: float) -> void:
	position.x += 540.0 * delta
	for e in game.enemies.duplicate():
		if not e.dead and absi(e.row - row) <= 1 and not hit_list.has(e) and position.distance_to(e.hit_point()) < 36.0:
			hit_list.append(e)
			var k: bool = e.take_damage(dmg, false, "water", 24.0)
			game.record_dmg(src_plant, dmg, k)
			game.spawn_fx("splash", e.hit_point(), Color(1.0, 0.45, 0.65))
			queue_free()
			return
	if position.x > 1320.0:
		queue_free()

func _rolling_cone(delta: float) -> void:
	var k := clampf(t / maxf(0.15, flight), 0.0, 1.0)
	position.x = lerpf(start.x, target_x, k)
	position.y = lerpf(start.y, end_y, k) - sin(k * PI) * (130.0 if phase_cnt == 0 else 80.0)
	if k >= 1.0:
		game.spawn_fx("boom", position, Color(0.95, 0.65, 0.25))
		game.spawn_fx("ring", position, Color(1.0, 0.8, 0.35))
		game.add_shake(0.16, 4.0)
		for e in game.enemies.duplicate():
			if not e.dead and absi(e.row - row) <= 1 and absf(e.position.x - position.x) < 95.0:
				var kk: bool = e.take_damage(dmg, false, "blunt", 45.0)
				game.record_dmg(src_plant, dmg, kk)
		phase_cnt += 1
		if phase_cnt >= 3 or position.x > 1160.0:
			queue_free()
		else:
			start = position
			target_x = minf(1200.0, position.x + 210.0)
			end_y = position.y
			flight = 0.38
			t = 0.0

func _mega_ricochet(delta: float) -> void:
	life -= delta
	if target == null or not is_instance_valid(target) or target.dead:
		target = game.ricochet_next(position, [])
	if target != null:
		var tp: Vector2 = target.hit_point()
		var dir: Vector2 = (tp - position).normalized()
		vel = dir * 680.0
		position += vel * delta
		if position.distance_to(tp) < 32.0:
			var k: bool = target.take_damage(dmg, false, "ricochet", 25.0)
			game.record_dmg(src_plant, dmg, k)
			game.spawn_fx("sparkle", tp, Color(1.0, 0.82, 0.2))
			game.spawn_fx("ring", tp, Color(1.0, 0.65, 0.15))
			hit_list.append(target)
			bounces -= 1
			dmg = minf(260.0, dmg * 1.12)
			if bounces <= 0:
				queue_free()
				return
			target = game.ricochet_next(position, [target])
			if target == null:
				target = game.ricochet_next(position, [])
	else:
		position += vel * delta
	if life <= 0.0 or position.x > 1340.0 or position.x < -40.0:
		queue_free()

func _dragon_spear(delta: float) -> void:
	position.x += 980.0 * delta
	if int(t * 24.0) != int((t - delta) * 24.0):
		game.spawn_fx("sparkle", position + Vector2(-24, randf_range(-10, 10)), Color(1.0, 0.95, 0.62))
	for e in game.enemies.duplicate():
		if not e.dead and e.row == row and not hit_list.has(e) and absf(e.position.x - position.x) < 58.0:
			hit_list.append(e)
			if e.shield > 0.0:
				e.shield = 0.0
				game.spawn_fx("shards", e.hit_point(), Color(0.88, 0.96, 1.0))
				G.play("shield_break", 0.05)
			var kr: bool = e.take_damage(dmg, false, "needle", 65.0)
			game.record_dmg(src_plant, dmg, kr)
			game.spawn_fx("spark", e.hit_point(), Color(1.0, 0.94, 0.58))
	if position.x > 1340.0:
		queue_free()

func _puff_chute(delta: float) -> void:
	var k := clampf(t / maxf(0.2, flight), 0.0, 1.0)
	if target != null and is_instance_valid(target) and not target.dead:
		target_pos = target.hit_point()
	if k < 0.35:
		# 前段急升到高空
		var u := k / 0.35
		var apex := Vector2(lerpf(start.x, target_pos.x, 0.45), minf(start.y, target_pos.y) - 210.0)
		position = start.lerp(apex, sin(u * PI * 0.5))
	else:
		# 后段打开降落伞左右飘摇缓降
		var d := (k - 0.35) / 0.65
		var apex := Vector2(lerpf(start.x, target_pos.x, 0.45), minf(start.y, target_pos.y) - 210.0)
		var base := apex.lerp(target_pos, d)
		position = base + Vector2(sin(d * TAU * 1.6 + origin_x * 0.05) * 20.0 * (1.0 - d), 0.0)
	if k >= 1.0:
		game.spawn_fx("pop", position, Color(1.0, 0.98, 0.85))
		game.spawn_fx("sparkle", position, Color(1.0, 0.96, 0.78))
		game.spawn_lingering_fx("lingering_petals", position, Color(1.0, 0.97, 0.84), 0.7)
		for e in game.enemies.duplicate():
			if not e.dead and position.distance_to(e.hit_point()) < 95.0:
				var kp: bool = e.take_damage(dmg, false, "puff", 22.0)
				game.record_dmg(src_plant, dmg, kp)
		queue_free()

func _ult_lob(delta: float) -> void:
	var k := clampf(t / maxf(0.15, flight), 0.0, 1.0)
	if target != null and is_instance_valid(target) and not target.dead and kind != "star_meteor" and not (kind == "popcorn_ult" and phase_cnt > 0):
		target_pos = target.hit_point()
	if kind == "star_meteor" or kind == "ice_hail":
		position = start.lerp(target_pos, k)
	elif kind == "mega_mortar":
		position = start.lerp(target_pos, k) - Vector2(0, sin(k * PI) * 255.0)
		if int(t * 14.0) != int((t - delta) * 14.0):
			game.spawn_fx("dust", position, Color(0.55, 0.45, 0.35))
	elif kind == "popcorn_ult" and phase_cnt > 0:
		position = start.lerp(target_pos, k) - Vector2(0, sin(k * PI) * 95.0)
	else:
		position = start.lerp(target_pos, k) - Vector2(0, sin(k * PI) * 190.0)
	if k >= 1.0:
		match kind:
			"cluster_pome":
				game.spawn_fx("blast", position, Color(1.0, 0.22, 0.35))
				game.spawn_fx("blast_glow", position, Color(1.0, 0.3, 0.4))
				game.spawn_lingering_fx("lingering_scorch", position, Color(1.0, 0.25, 0.35), 1.1)
				game.add_shake(0.22, 5.5)
				for e in game.enemies.duplicate():
					if not e.dead and position.distance_to(e.hit_point()) < 165.0:
						var kc: bool = e.take_damage(dmg, false, "blast", 55.0)
						game.record_dmg(src_plant, dmg, kc)
				for i in 5:
					var a := float(i) * TAU / 5.0 + randf() * 0.4
					var sp = load("res://scripts/projectile.gd").new()
					sp.kind = "fan_arrow"; sp.game = game; sp.row = row; sp.dmg = 58.0; sp.src_plant = src_plant
					sp.position = position; sp.vel = Vector2(cos(a), sin(a)) * 420.0; sp.life = 0.55
					sp.col_tint = Color(1.0, 0.24, 0.36); sp.z_index = z_index
					game.world.add_child(sp)
			"mega_mortar":
				game.spawn_fx("boom", position, Color(1.0, 0.55, 0.15))
				game.spawn_fx("blast_glow", position, Color(1.0, 0.62, 0.2))
				game.spawn_fx("dust", position, Color(0.85, 0.55, 0.25))
				game.spawn_lingering_fx("lingering_scorch", position, Color(1.0, 0.48, 0.12), 1.25)
				game.add_shake(0.28, 6.5)
				for e in game.enemies.duplicate():
					if not e.dead and position.distance_to(e.hit_point()) < 175.0:
						e.burn_t = maxf(e.burn_t, 3.5)
						var km: bool = e.take_damage(dmg, false, "blast", 70.0)
						game.record_dmg(src_plant, dmg, km)
				for i in 4:
					var a := float(i) * TAU / 4.0 + 0.4
					game.spawn_fx("fire", position + Vector2(cos(a) * 70.0, sin(a) * 40.0), Color(1.0, 0.5, 0.12))
			"popcorn_ult":
				game.spawn_fx("pop", position, Color(1.0, 0.9, 0.32))
				game.spawn_fx("sparkle", position, Color(1.0, 0.95, 0.55))
				G.play("pop", 0.04, randf_range(0.95, 1.35))
				for e in game.enemies.duplicate():
					if not e.dead and position.distance_to(e.hit_point()) < (115.0 if phase_cnt == 0 else 85.0):
						var kp: bool = e.take_damage(dmg if phase_cnt == 0 else dmg * 0.55, false, "blast", 35.0)
						game.record_dmg(src_plant, dmg, kp)
				if phase_cnt == 0:
					phase_cnt = 1
					start = position
					target = null
					target_pos = position + Vector2(randf_range(-85.0, 95.0), randf_range(-42.0, 42.0))
					flight = 0.28
					t = 0.0
					return
				else:
					game.spawn_lingering_fx("lingering_scorch", position, Color(1.0, 0.82, 0.22), 0.7)
			"amber_bomb":
				game.spawn_fx("ring", position, Color(1.0, 0.78, 0.14))
				game.spawn_fx("splash", position, Color(1.0, 0.82, 0.22))
				game.spawn_lingering_fx("lingering_petals", position, Color(1.0, 0.78, 0.14), 1.15)
				for e in game.enemies.duplicate():
					if not e.dead and position.distance_to(e.hit_point()) < 155.0:
						e.hold(4.0, "ice")
						e.slow_t = maxf(e.slow_t, 7.0)
						var ka: bool = e.take_damage(dmg, true, "glue", 15.0)
						game.record_dmg(src_plant, dmg, ka)
			"ice_hail":
				game.spawn_fx("ice", position, Color(0.55, 0.92, 1.0))
				game.spawn_fx("bell_chime", position, Color(0.55, 0.94, 1.0))
				game.spawn_lingering_fx("lingering_ice", position, Color(0.55, 0.94, 1.0), 1.15)
				G.play("shoot_ice", 0.04, 1.25)
				for e in game.enemies.duplicate():
					if not e.dead and position.distance_to(e.hit_point()) < 145.0:
						e.hold(3.0, "ice")
						e.slow_t = maxf(e.slow_t, 6.0)
						var ki: bool = e.take_damage(dmg, true, "ice", 25.0)
						game.record_dmg(src_plant, dmg, ki)
			"star_meteor":
				game.spawn_fx("sparkle", position, Color(1.0, 0.94, 0.42))
				game.spawn_fx("ring", position, Color(0.95, 0.85, 0.35))
				game.spawn_lingering_fx("lingering_stardust", position, Color(1.0, 0.9, 0.38), 0.95)
				G.play("fun_star", 0.04, randf_range(0.95, 1.25))
				for e in game.enemies.duplicate():
					if not e.dead and position.distance_to(e.hit_point()) < 115.0:
						var ks: bool = e.take_damage(dmg, false, "magic", 35.0)
						game.record_dmg(src_plant, dmg, ks)
		queue_free()

# 天蓟的尖刺：追踪空中目标
func _spine(delta: float) -> void:
	life -= delta
	if target != null and is_instance_valid(target) and not target.dead:
		var tp: Vector2 = target.hit_point()
		var want: Vector2 = (tp - position).normalized() * 560.0
		vel = vel.lerp(want, minf(1.0, delta * 9.0))
		if position.distance_to(tp) < 28.0:
			if kind == "net":
				game.net_hit(self, target)
				queue_free()
				return
			var k: bool = target.take_damage(dmg, false, "spine")
			game.record_dmg(src_plant, dmg, k)
			game.hit_fx("spine", position, dmg, k)
			queue_free()
			return
	position += vel * delta
	if life <= 0.0 or position.y < -40.0 or position.x > 1340.0:
		queue_free()

func _bee(delta: float) -> void:
	life -= delta
	if target == null or not is_instance_valid(target) or target.dead:
		target = game.bee_target(position)
	var spd := 380.0 if kind == "gold_bee" else 300.0
	var want := Vector2(1, 0) * (spd * 0.75)
	if target != null:
		var tp: Vector2 = target.hit_point()
		want = (tp - position).normalized() * spd
		if position.distance_to(tp) < 26.0:
			var heavy: bool = target.take_damage(dmg, false, "bee")
			game.record_dmg(src_plant, dmg, heavy)
			game.hit_fx("bee", position, dmg, heavy)
			if kind == "gold_bee":
				game.spawn_fx("sparkle", position, Color(1.0, 0.9, 0.25))
			queue_free()
			return
	vel = vel.lerp(want, minf(1.0, delta * 5.0))
	position += vel * delta + Vector2(0, sin(t * 18.0) * 0.8)
	if life <= 0.0 or position.x > 1340.0 or position.x < -40.0:
		var tw := create_tween()
		set_process(false)
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.tween_callback(queue_free)

const PROJ_S := {"seed": 0.95, "ice": 0.85, "puff": 0.9, "bee": 0.8, "cone": 0.85}

func _gloss_orb(c: Vector2, r: float, glow_col: Color, body_col: Color, rim_col: Color = Color(1, 1, 1, 0.92)) -> void:
	draw_circle(c, r * 1.55, Color(glow_col.r, glow_col.g, glow_col.b, 0.24))
	draw_circle(c, r * 1.18, Color(glow_col.r, glow_col.g, glow_col.b, 0.38))
	draw_circle(c, r, body_col)
	draw_circle(c + Vector2(-r * 0.22, -r * 0.22), r * 0.62, body_col.lightened(0.26))
	draw_circle(c + Vector2(-r * 0.32, -r * 0.32), r * 0.28, rim_col)

func _draw() -> void:
	# 拖尾（多层柔光粒子拖尾）
	for i in trail.size():
		var p: Vector2 = trail[i] - position
		var k := 1.0 - float(i) / float(trail.size())
		var kk := k * k
		match kind:
			"seed":
				draw_circle(p, 7.5 * k, Color(0.75, 0.38, 1.0, 0.24 * kk))
				draw_circle(p, 3.8 * k, Color(0.95, 0.78, 1.0, 0.45 * kk))
			"mega_burr":
				draw_circle(p, 19.0 * k, Color(0.78, 0.32, 1.0, 0.34 * kk))
				draw_circle(p, 10.0 * k, Color(1.0, 0.86, 0.42, 0.55 * kk))
			"ice", "ice_hail":
				draw_circle(p, 9.0 * k, Color(0.45, 0.9, 1.0, 0.35 * kk))
				draw_circle(p, 4.5 * k, Color(0.9, 0.99, 1.0, 0.55 * kk))
			"puff": draw_circle(p, 4.5 * k, Color(1, 1, 0.96, 0.5 * kk))
			"bubble", "mega_bubble":
				if i % 2 == 1:
					draw_circle(p + Vector2(0, sin(float(i) + t * 8.0) * 5.0), (8.0 if kind == "mega_bubble" else 3.8) * k, Color(0.75, 0.94, 1.0, 0.55 * k))
			"bee": draw_circle(p, 3.2 * k, Color(1, 0.9, 0.35, 0.45 * kk))
			"gold_bee":
				draw_circle(p, 6.5 * k, Color(1.0, 0.85, 0.2, 0.45 * kk))
				draw_circle(p, 3.0 * k, Color(1.0, 0.98, 0.78, 0.7 * kk))
			"web": draw_circle(p, 3.5 * k, Color(1, 1, 1, 0.45 * k))
			"spine": draw_circle(p, 4.5 * k, Color(0.92, 0.58, 1.0, 0.52 * kk))
			"needle": draw_line(p, p + Vector2(12, 0), Color(0.9, 1.0, 0.82, 0.55 * k), 3.2 * k)
			"fan_arrow": draw_line(p, p - vel.normalized() * 14.0, Color(col_tint.r, col_tint.g, col_tint.b, 0.65 * k), 4.0 * k)
			"dragon_spear": draw_line(p, p - Vector2(28.0, 0.0), Color(1.0, 0.94, 0.58, 0.72 * k), 9.0 * k)
			"bamboo_qi": draw_circle(p, 8.0 * k, Color(0.35, 1.0, 0.52, 0.42 * k))
			"puff_chute": draw_circle(p, 5.5 * k, Color(1.0, 0.98, 0.88, 0.36 * k))
			"spore": draw_circle(p, 7.0 * k, Color(0.45, 0.88, 1.0, 0.42 * kk))
			"cone", "rolling_cone": draw_circle(p, (10.0 if kind == "rolling_cone" else 4.0) * k, Color(0.95, 0.68, 0.25, 0.42 * kk))
			"water", "coral_twin": draw_circle(p, 7.0 * k, Color(0.35, 0.86, 1.0, 0.45 * kk))
			"tidal_wave":
				draw_circle(p + Vector2(0, sin(float(i) * 1.4) * 14.0), 18.0 * k, Color(0.28, 0.85, 1.0, 0.35 * kk))
			"ember", "fire_tornado":
				draw_circle(p + Vector2(0, -3.0 * float(i)), (18.0 if kind == "fire_tornado" else 9.0) * k, Color(1.0, 0.48 + 0.35 * k, 0.12, 0.48 * kk))
			"net": draw_circle(p, 3.5 * k, Color(0.65, 1.0, 0.58, 0.48 * k))
			"acorn", "boomerang": draw_circle(p, (10.0 if kind == "boomerang" else 4.0) * k, Color(1.0, 0.8, 0.28, 0.48 * kk))
			"pome", "cluster_pome": draw_circle(p, (10.0 if kind == "cluster_pome" else 5.0) * k, Color(1.0, 0.28, 0.38, 0.45 * kk))
			"sun": draw_circle(p, 16.0 * k, Color(1.0, 0.82, 0.25, 0.4 * kk))
			"bomb", "popcorn_ult": draw_circle(p, 7.5 * k, Color(1.0, 0.78, 0.22, 0.45 * kk))
			"ricochet", "mega_ricochet": draw_circle(p, (10.0 if kind == "mega_ricochet" else 6.5) * k, Color(1.0, 0.68, 0.15, 0.55 * kk))
			"glue", "amber_bomb": draw_circle(p, (11.0 if kind == "amber_bomb" else 6.5) * k, Color(1.0, 0.78, 0.14, 0.5 * kk))
			"star", "star_meteor": draw_circle(p, (12.0 if kind == "star_meteor" else 7.5) * k, Color(1.0, 0.94, 0.38, 0.6 * kk))
			"mortar": draw_circle(p, 9.0 * k, Color(1.0, 0.52, 0.14, 0.48 * kk))
			"frostbell": draw_circle(p, 8.0 * k, Color(0.55, 0.92, 1.0, 0.52 * kk))

	match kind:
		"seed":
			draw_circle(Vector2.ZERO, 15.0, Color(0.75, 0.4, 1.0, 0.24))
			draw_set_transform(Vector2.ZERO, t * 14.0, Vector2.ONE)
			G.draw_spr(self, "proj_seed", 0, Vector2.ZERO, PROJ_S["seed"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"mega_burr":
			var pulse := 1.0 + sin(t * 18.0) * 0.08
			draw_circle(Vector2.ZERO, 36.0 * pulse, Color(0.72, 0.28, 1.0, 0.28))
			draw_circle(Vector2.ZERO, 26.0 * pulse, Color(1.0, 0.85, 0.32, 0.32))
			draw_set_transform(Vector2.ZERO, t * 16.0, Vector2(2.05, 2.05))
			G.draw_spr(self, "proj_seed", 0, Vector2.ZERO, PROJ_S["seed"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_arc(Vector2.ZERO, 28.0 * pulse, 0, TAU, 24, Color(1.0, 0.92, 0.5, 0.85), 3.0)
		"boomerang":
			draw_set_transform(Vector2.ZERO, t * 22.0, Vector2.ONE)
			draw_circle(Vector2.ZERO, 26.0, Color(1.0, 0.84, 0.25, 0.26))
			var pts := PackedVector2Array([Vector2(-22, -6), Vector2(0, -18), Vector2(22, -6), Vector2(8, 2), Vector2(0, -6), Vector2(-8, 2)])
			draw_colored_polygon(pts, Color(1.0, 0.78, 0.18))
			draw_colored_polygon(PackedVector2Array([Vector2(-16, -5), Vector2(0, -13), Vector2(16, -5), Vector2(0, -8)]), Color(1.0, 0.96, 0.72))
			draw_arc(Vector2.ZERO, 22.0, 0, TAU, 20, Color(1.0, 0.92, 0.55, 0.65), 2.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"tidal_wave":
			var wv := 1.0 + sin(t * 16.0) * 0.08
			DU.ellipse(self, Vector2(-6, 0), 34.0 * wv, 44.0 / wv, Color(0.18, 0.78, 1.0, 0.36))
			DU.ellipse(self, Vector2(0, 0), 26.0 * wv, 36.0 / wv, Color(0.32, 0.88, 1.0, 0.85))
			DU.ellipse(self, Vector2(4, -6), 16.0 * wv, 24.0 / wv, Color(0.75, 0.97, 1.0, 0.9))
			draw_arc(Vector2(6, -12), 20.0, -PI * 0.6, PI * 0.5, 16, Color(1, 1, 1, 0.95), 4.0)
		"fire_tornado":
			for i in 5:
				var yy := 24.0 - float(i) * 13.0
				var rr := 12.0 + float(i) * 6.5
				var ox := sin(t * 24.0 + float(i) * 1.3) * 8.0
				DU.ellipse(self, Vector2(ox, yy), rr * 1.25, rr * 0.52, Color(1.0, 0.38 + float(i) * 0.1, 0.08, 0.72))
				DU.ellipse(self, Vector2(ox, yy), rr * 0.72, rr * 0.3, Color(1.0, 0.92, 0.45, 0.88))
		"mega_bubble":
			var s := 1.0 + sin(t * 12.0) * 0.06
			draw_circle(Vector2.ZERO, 34.0 * s, Color(0.68, 0.92, 1.0, 0.34))
			draw_arc(Vector2.ZERO, 34.0 * s, 0, TAU, 32, Color(0.92, 0.82, 1.0, 0.92), 3.2)
			draw_arc(Vector2.ZERO, 28.0 * s, PI * 1.08, PI * 1.55, 12, Color(1, 1, 1, 0.95), 4.5)
			draw_circle(Vector2(12, 12), 5.0, Color(1.0, 0.78, 0.95, 0.88))
		"fan_arrow":
			var ang := vel.angle()
			draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
			draw_line(Vector2(-20, 0), Vector2(18, 0), Color(col_tint.r, col_tint.g, col_tint.b, 0.35), 9.0, true)
			draw_line(Vector2(-18, 0), Vector2(16, 0), col_tint, 4.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(10, -7), Vector2(26, 0), Vector2(10, 7)]), Color(1.0, 0.98, 0.88))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"dragon_spear":
			# 芦苇长枪：实体金白龙枪突进
			draw_line(Vector2(-54, 0), Vector2(36, 0), Color(1.0, 0.9, 0.35, 0.42), 18.0, true)
			draw_line(Vector2(-48, 0), Vector2(32, 0), Color(1.0, 0.96, 0.7), 6.5, true)
			draw_colored_polygon(PackedVector2Array([Vector2(18, -11), Vector2(46, 0), Vector2(18, 11), Vector2(24, 0)]), Color(1.0, 1.0, 0.92))
			draw_arc(Vector2(12, 0), 18.0, -1.1, 1.1, 12, Color(1.0, 0.95, 0.65, 0.9), 3.5)
		"bamboo_qi":
			# 高墙竹：青竹月牙剑气
			var ang := vel.angle()
			draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
			draw_arc(Vector2(-6, 0), 22.0, -1.05, 1.05, 16, Color(0.35, 1.0, 0.5, 0.5), 11.0)
			draw_arc(Vector2(-4, 0), 20.0, -0.95, 0.95, 14, Color(0.88, 1.0, 0.88, 0.96), 4.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"puff_chute":
			# 蒲公英炮手：降落伞绒球伞兵
			draw_arc(Vector2(0, -18), 18.0, PI, TAU, 16, Color(1.0, 0.98, 0.86, 0.92), 4.5)
			draw_colored_polygon(PackedVector2Array([Vector2(-18, -18), Vector2(-10, -32), Vector2(0, -36), Vector2(10, -32), Vector2(18, -18)]), Color(1.0, 0.97, 0.82, 0.78))
			draw_line(Vector2(-15, -18), Vector2(-3, 2), Color(1.0, 0.95, 0.78, 0.85), 1.6)
			draw_line(Vector2(15, -18), Vector2(3, 2), Color(1.0, 0.95, 0.78, 0.85), 1.6)
			draw_circle(Vector2(0, 4), 10.0, Color(1.0, 0.99, 0.9, 0.95))
			draw_circle(Vector2(-3, 2), 4.0, Color(1.0, 1.0, 1.0))
		"coral_twin":
			_gloss_orb(Vector2(0, -6), 8.5, Color(1.0, 0.45, 0.65), Color(1.0, 0.38, 0.58))
			_gloss_orb(Vector2(0, 6), 8.5, Color(0.3, 0.92, 1.0), Color(0.28, 0.85, 0.98))
		"rolling_cone":
			draw_circle(Vector2.ZERO, 30.0, Color(1.0, 0.82, 0.25, 0.3))
			draw_set_transform(Vector2.ZERO, t * 14.0, Vector2(1.85, 1.85))
			G.draw_spr(self, "proj_cone", 0, Vector2.ZERO, PROJ_S["cone"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"mega_ricochet":
			_gloss_orb(Vector2.ZERO, 15.0, Color(1.0, 0.8, 0.15), Color(1.0, 0.62, 0.12))
			draw_arc(Vector2.ZERO, 19.0, 0, TAU, 20, Color(1.0, 0.96, 0.65, 0.85), 2.5)
		"cluster_pome":
			_gloss_orb(Vector2.ZERO, 20.0, Color(1.0, 0.22, 0.32), Color(0.92, 0.16, 0.28))
			draw_arc(Vector2.ZERO, 24.0, 0, TAU, 24, Color(1.0, 0.82, 0.35, 0.85), 2.8)
		"popcorn_ult":
			_gloss_orb(Vector2.ZERO, 14.0, Color(1.0, 0.86, 0.22), Color(1.0, 0.94, 0.68))
			draw_circle(Vector2(6, -4), 7.5, Color(1.0, 0.98, 0.82))
			draw_circle(Vector2(-6, 4), 7.0, Color(1.0, 0.86, 0.35))
		"amber_bomb":
			_gloss_orb(Vector2.ZERO, 19.0, Color(1.0, 0.78, 0.12), Color(0.98, 0.68, 0.08))
		"ice_hail":
			_gloss_orb(Vector2.ZERO, 18.0, Color(0.45, 0.92, 1.0), Color(0.62, 0.94, 1.0))
			draw_set_transform(Vector2.ZERO, t * 10.0, Vector2(1.4, 1.4))
			G.draw_spr(self, "proj_ice", 0, Vector2.ZERO, PROJ_S["ice"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"star_meteor":
			var sg := 1.0 + sin(t * 22.0) * 0.12
			draw_circle(Vector2.ZERO, 26.0 * sg, Color(1.0, 0.88, 0.28, 0.34))
			for i in 5:
				var a := float(i) * TAU / 5.0 + t * 6.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 18.0 * sg, Color(1.0, 0.96, 0.62), 4.5, true)
			draw_circle(Vector2.ZERO, 9.0, Color(1, 1, 0.92))
		"ice":
			draw_circle(Vector2.ZERO, 17.0, Color(0.48, 0.92, 1.0, 0.3))
			draw_set_transform(Vector2.ZERO, t * 8.0, Vector2.ONE)
			G.draw_spr(self, "proj_ice", 0, Vector2.ZERO, PROJ_S["ice"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"puff":
			draw_circle(Vector2.ZERO, 13.0, Color(1.0, 0.98, 0.88, 0.22))
			draw_set_transform(Vector2.ZERO, t * 5.0, Vector2.ONE)
			G.draw_spr(self, "proj_puff", 0, Vector2.ZERO, PROJ_S["puff"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"cone":
			draw_set_transform(Vector2.ZERO, t * 6.0, Vector2.ONE)
			G.draw_spr(self, "proj_cone", 0, Vector2.ZERO, PROJ_S["cone"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"water":
			var wv := 1.0 + sin(t * 24.0) * 0.08
			DU.ellipse(self, Vector2.ZERO, 16.0 * wv, 11.0 / wv, Color(0.32, 0.82, 1.0, 0.28))
			DU.ellipse(self, Vector2.ZERO, 12.5 * wv, 8.5 / wv, Color(0.24, 0.66, 0.98, 0.94))
			DU.ellipse(self, Vector2(-1.5, -1.5), 9.0 * wv, 5.5 / wv, Color(0.58, 0.9, 1.0))
			draw_circle(Vector2(-4.5, -3.2), 3.0, Color(1, 1, 1, 0.95))
		"ember":
			var fl := 1.0 + sin(t * 30.0) * 0.12
			draw_circle(Vector2.ZERO, 20.0 * fl, Color(1.0, 0.45, 0.1, 0.3))
			draw_colored_polygon(PackedVector2Array([Vector2(-15, 0), Vector2(-4, -12 * fl), Vector2(10, -7), Vector2(13, 2), Vector2(5, 10), Vector2(-7, 8)]), Color(0.98, 0.34, 0.1))
			draw_circle(Vector2(3, 0), 8.0, Color(1.0, 0.72, 0.22))
			draw_circle(Vector2(5, -1.5), 4.0, Color(1.0, 0.97, 0.76))
		"net":
			draw_circle(Vector2.ZERO, 15.0, Color(0.65, 1.0, 0.55, 0.2))
			for i in 6:
				var a := float(i) * TAU / 6.0 + t * 4.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 13.5, Color(0.85, 1.0, 0.75, 0.95), 1.8)
			draw_arc(Vector2.ZERO, 8.5, 0, TAU, 6, Color(0.85, 1.0, 0.75, 0.95), 1.8)
			draw_arc(Vector2.ZERO, 13.0, 0, TAU, 6, Color(0.7, 0.95, 0.6, 0.8), 1.4)
		"acorn":
			draw_set_transform(Vector2.ZERO, t * 7.0, Vector2.ONE)
			draw_circle(Vector2.ZERO, 13.0, Color(0.95, 0.72, 0.35, 0.22))
			DU.ellipse(self, Vector2(0, 3), 9.0, 10.5, Color(0.78, 0.48, 0.18))
			DU.ellipse(self, Vector2(-2.5, 1.5), 4.5, 6.5, Color(0.95, 0.7, 0.35))
			draw_circle(Vector2(-3.5, -1), 2.2, Color(1, 0.95, 0.82, 0.9))
			DU.ellipse(self, Vector2(0, -5), 10.5, 5.8, Color(0.46, 0.28, 0.14))
			draw_line(Vector2(0, -9), Vector2(2, -14), Color(0.4, 0.26, 0.12), 2.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"ricochet":
			_gloss_orb(Vector2.ZERO, 10.0, Color(1.0, 0.62, 0.15), Color(0.98, 0.5, 0.14))
		"glue":
			_gloss_orb(Vector2.ZERO, 11.0, Color(1.0, 0.8, 0.16), Color(0.98, 0.7, 0.1))
		"star":
			var ss := 1.0 + sin(t * 20.0) * 0.1
			draw_circle(Vector2.ZERO, 16.0 * ss, Color(1.0, 0.92, 0.35, 0.38))
			for i in 4:
				var a := float(i) * PI * 0.5 + t * 5.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 11.0 * ss, Color(1.0, 0.98, 0.72), 3.0, true)
			draw_circle(Vector2.ZERO, 6.5, Color(1.0, 0.99, 0.85))
		"mortar", "mega_mortar":
			var ms := 1.35 if kind == "mega_mortar" else 1.0
			_gloss_orb(Vector2.ZERO, 15.0 * ms, Color(1.0, 0.48, 0.12), Color(0.96, 0.42, 0.1))
			draw_line(Vector2(4, -12) * ms, Vector2(9, -18) * ms, Color(1.0, 0.9, 0.5), 2.5 * ms)
			draw_circle(Vector2(9, -19) * ms, 3.5 * ms, Color(1.0, 0.82, 0.25))
			if kind == "mega_mortar":
				draw_circle(Vector2.ZERO, 22.0, Color(1.0, 0.55, 0.15, 0.22))
		"frostbell":
			_gloss_orb(Vector2.ZERO, 13.0, Color(0.5, 0.92, 1.0), Color(0.62, 0.92, 1.0))
		"pome":
			draw_set_transform(Vector2.ZERO, t * 4.0, Vector2.ONE)
			draw_circle(Vector2.ZERO, 19.0, Color(1.0, 0.28, 0.35, 0.28))
			draw_circle(Vector2.ZERO, 14.5, Color(0.76, 0.12, 0.2))
			draw_circle(Vector2(-2, -2), 12.2, Color(0.96, 0.22, 0.3))
			draw_circle(Vector2(-5, -5), 4.5, Color(1.0, 0.78, 0.8, 0.92))
			draw_colored_polygon(PackedVector2Array([Vector2(-5, -13), Vector2(0, -19), Vector2(5, -13), Vector2(0, -11)]), Color(0.58, 0.12, 0.16))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"sun":
			var sg := 1.0 + sin(t * 12.0) * 0.08
			draw_circle(Vector2.ZERO, 36.0 * sg, Color(1.0, 0.76, 0.22, 0.28))
			for i in 10:
				var a := float(i) * TAU / 10.0 + t * 3.0
				draw_line(Vector2(cos(a), sin(a)) * 16.0, Vector2(cos(a), sin(a)) * 27.0 * sg, Color(1.0, 0.84, 0.3, 0.88), 3.4)
			_gloss_orb(Vector2.ZERO, 16.5, Color(1.0, 0.78, 0.2), Color(1.0, 0.68, 0.16))
		"bomb":
			_gloss_orb(Vector2.ZERO, 10.5, Color(1.0, 0.5, 0.15), Color(0.32, 0.24, 0.2))
			draw_line(Vector2(4, -8), Vector2(8, -14), Color(0.95, 0.85, 0.55), 2.2)
			draw_circle(Vector2(8, -15), 3.2 + sin(t * 30.0), Color(1.0, 0.78, 0.22))
		"spine":
			var dirv := vel.normalized() if vel.length() > 1.0 else Vector2.UP
			var tip := dirv * 15.0
			draw_line(-tip, tip, Color(0.75, 0.38, 1.0, 0.35), 9.0, true)
			draw_line(-tip, tip, Color(0.55, 0.25, 0.72), 5.0, true)
			draw_line(-tip * 0.6, tip, Color(0.98, 0.84, 1.0), 2.8, true)
			draw_circle(tip, 3.5, Color(1, 0.97, 1))
		"pear_needle":
			var dirn := vel.normalized() if vel.length() > 1.0 else Vector2.RIGHT
			var tip := dirn * 18.0
			draw_line(-tip * 0.7, tip, Color(1.0, 0.9, 0.35, 0.35), 9.0, true)
			draw_line(-tip * 0.7, tip, Color(1.0, 0.78, 0.2), 4.2, true)
			draw_line(-tip * 0.4, tip, Color(1.0, 0.95, 0.7), 2.0, true)
			draw_colored_polygon(PackedVector2Array([tip + dirn.rotated(-0.5) * 5.0, tip + dirn * 10.0, tip + dirn.rotated(0.5) * 5.0]), Color(1.0, 0.95, 0.75))
		"needle":
			draw_line(Vector2(-28, 0), Vector2(20, 0), Color(0.85, 1.0, 0.75, 0.32), 8.0, true)
			draw_line(Vector2(-26, 0), Vector2(18, 0), Color(0.52, 0.4, 0.22), 4.0, true)
			draw_line(Vector2(-26, -1), Vector2(18, -1), Color(0.82, 0.7, 0.42), 1.8, true)
			draw_colored_polygon(PackedVector2Array([Vector2(16, -4.5), Vector2(32, 0), Vector2(16, 4.5)]), Color(0.92, 0.96, 1.0))
			DU.ellipse(self, Vector2(-10, 0), 9, 3.5, Color(0.62, 0.38, 0.18))
		"spore":
			var g := 1.0 + sin(t * 20.0) * 0.1
			_gloss_orb(Vector2.ZERO, 7.5 * g, Color(0.45, 0.86, 1.0), Color(0.65, 0.94, 1.0, 0.94))
		"bubble":
			var s := 1.0 + sin(t * 14.0) * 0.06
			draw_circle(Vector2.ZERO, 15.0 * s, Color(0.68, 0.9, 1.0, 0.38))
			draw_arc(Vector2.ZERO, 15.0 * s, 0, TAU, 24, Color(0.9, 0.96, 1.0, 0.95), 2.2)
			draw_arc(Vector2.ZERO, 10.5 * s, PI * 1.1, PI * 1.5, 8, Color(1, 1, 1, 0.95), 2.8)
			draw_circle(Vector2(5, 5), 2.5, Color(1, 0.8, 0.95, 0.88))
		"bee", "gold_bee":
			var face := -1.0 if vel.x < 0.0 else 1.0
			var bob := sin(t * 30.0) * 1.2
			if kind == "gold_bee":
				draw_circle(Vector2(0, bob), 16.0, Color(1.0, 0.86, 0.22, 0.36))
			draw_set_transform(Vector2(0, bob), clampf(vel.y / 600.0, -0.4, 0.4) * face, Vector2(face * (1.28 if kind == "gold_bee" else 1.0), 1.28 if kind == "gold_bee" else 1.0))
			G.draw_spr(self, "proj_bee", 0, Vector2.ZERO, PROJ_S["bee"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var wing := absf(sin(t * 40.0))
			DU.ellipse(self, Vector2(-2 * face, -8 + bob), 4.5, 6.5 * wing + 1, Color(1, 1, 1, 0.65), 0.4 * face)
		"web":
			for i in 6:
				var a := float(i) * TAU / 6.0 + t * 5.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 10.5, Color(1, 1, 1, 0.9), 1.8)
			draw_arc(Vector2.ZERO, 6.5, 0, TAU, 6, Color(1, 1, 1, 0.9), 1.6)
			draw_circle(Vector2.ZERO, 3.2, Color(0.95, 0.95, 1.0))
