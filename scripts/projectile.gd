extends Node2D
# 子弹：尖刺种子、冰晶、抛物线绒球、泡泡、追踪小蜜蜂、蜘蛛网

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
# 蜜蜂用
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
	if trail.size() > (10 if kind == "bee" else 7):
		trail.pop_back()
	match kind:
		"spine", "net":
			_spine(delta)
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
		"bee", "star":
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
			game.hit_fx("ember", Vector2(position.x, e.hit_point().y), dmg, ke)
			for o in game.enemies.duplicate():
				if o != e and o.row == row and o.ground_ok() and absf(o.position.x - e.position.x) < 60.0:
					o.take_damage(D.EMBER_SPLASH, false, "ember")
		elif kind == "water":
			var kw: bool = e.take_damage(dmg, false, "water")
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
	var want := Vector2(1, 0) * 220.0
	if target != null:
		var tp: Vector2 = target.hit_point()
		want = (tp - position).normalized() * 300.0
		if position.distance_to(tp) < 24.0:
			var heavy: bool = target.take_damage(dmg, false, kind)
			game.record_dmg(src_plant, dmg, heavy)
			game.hit_fx("bee", position, dmg, heavy)
			queue_free()
			return
	vel = vel.lerp(want, minf(1.0, delta * 4.0))
	position += vel * delta + Vector2(0, sin(t * 18.0) * 0.8)
	if life <= 0.0 or position.x > 1340.0 or position.x < -40.0:
		var tw := create_tween()
		set_process(false)
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.tween_callback(queue_free)

const PROJ_S := {"seed": 0.95, "ice": 0.85, "puff": 0.9, "bee": 0.8, "cone": 0.85}

func _draw() -> void:
	# 拖尾
	for i in trail.size():
		var p: Vector2 = trail[i] - position
		var k := 1.0 - float(i) / float(trail.size())
		match kind:
			"seed": draw_circle(p, 5.0 * k, Color(0.8, 0.5, 0.9, 0.35 * k))
			"ice": draw_circle(p, 6.0 * k, Color(0.8, 0.97, 1.0, 0.4 * k))
			"puff": draw_circle(p, 3.0 * k, Color(1, 1, 1, 0.45 * k))
			"bubble":
				if i % 2 == 1:
					draw_circle(p + Vector2(0, sin(float(i) + t * 8.0) * 4.0), 3.0 * k, Color(0.75, 0.9, 1.0, 0.5 * k))
			"bee": draw_circle(p, 2.0 * k, Color(1, 0.9, 0.4, 0.35 * k))
			"web": draw_circle(p, 3.0 * k, Color(1, 1, 1, 0.4 * k))
			"spine": draw_circle(p, 3.0 * k, Color(0.9, 0.6, 1.0, 0.45 * k))
			"needle": draw_line(p, p + Vector2(8, 0), Color(1, 1, 0.9, 0.4 * k), 2.0)
			"spore": draw_circle(p, 5.0 * k, Color(0.55, 0.85, 1.0, 0.35 * k))
			"cone": draw_circle(p, 2.5 * k, Color(0.7, 0.5, 0.3, 0.35 * k))
			"water": draw_circle(p, 5.0 * k, Color(0.6, 0.85, 1.0, 0.35 * k))
			"ember": draw_circle(p + Vector2(0, -2.0 * float(i)), 7.0 * k, Color(1.0, 0.5 + 0.3 * k, 0.15, 0.4 * k))
			"net": draw_circle(p, 2.5 * k, Color(0.8, 1.0, 0.7, 0.4 * k))
			"acorn": draw_circle(p, 2.5 * k, Color(0.7, 0.5, 0.3, 0.3 * k))
			"pome": draw_circle(p, 3.5 * k, Color(1.0, 0.35, 0.4, 0.3 * k))
			"sun": draw_circle(p, 12.0 * k, Color(1.0, 0.8, 0.3, 0.3 * k))
			"bomb": draw_circle(p, 3.0 * k, Color(0.4, 0.3, 0.25, 0.3 * k))
			"ricochet": draw_circle(p, 5.5 * k, Color(1.0, 0.65, 0.2, 0.45 * k))
			"glue": draw_circle(p, 5.5 * k, Color(1.0, 0.78, 0.18, 0.45 * k))
			"star": draw_circle(p, 6.0 * k, Color(1.0, 0.94, 0.42, 0.5 * k))
			"mortar": draw_circle(p, 7.0 * k, Color(0.95, 0.5, 0.15, 0.4 * k))
			"frostbell": draw_circle(p, 6.0 * k, Color(0.65, 0.92, 1.0, 0.45 * k))
	match kind:
		"seed":
			# 3D 渲染的尖刺种子，边飞边转
			draw_set_transform(Vector2.ZERO, t * 14.0, Vector2.ONE)
			G.draw_spr(self, "proj_seed", 0, Vector2.ZERO, PROJ_S["seed"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"ice":
			draw_circle(Vector2.ZERO, 13, Color(0.7, 0.95, 1.0, 0.25))
			draw_set_transform(Vector2.ZERO, t * 8.0, Vector2.ONE)
			G.draw_spr(self, "proj_ice", 0, Vector2.ZERO, PROJ_S["ice"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"puff":
			draw_set_transform(Vector2.ZERO, t * 5.0, Vector2.ONE)
			G.draw_spr(self, "proj_puff", 0, Vector2.ZERO, PROJ_S["puff"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"cone":
			draw_set_transform(Vector2.ZERO, t * 6.0, Vector2.ONE)
			G.draw_spr(self, "proj_cone", 0, Vector2.ZERO, PROJ_S["cone"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"water":
			var wv := 1.0 + sin(t * 24.0) * 0.08
			DU.ellipse(self, Vector2.ZERO, 12.0 * wv, 8.0 / wv, Color(0.35, 0.65, 0.95, 0.9))
			DU.ellipse(self, Vector2(-1, -1), 9.0 * wv, 5.5 / wv, Color(0.6, 0.85, 1.0))
			draw_circle(Vector2(-4, -3), 2.5, Color(1, 1, 1, 0.9))
		"ember":
			var fl := 1.0 + sin(t * 30.0) * 0.12
			draw_circle(Vector2.ZERO, 15.0 * fl, Color(1.0, 0.45, 0.1, 0.25))
			draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-4, -11 * fl), Vector2(9, -6), Vector2(12, 2), Vector2(4, 9), Vector2(-6, 7)]), Color(0.95, 0.35, 0.12))
			draw_circle(Vector2(3, 0), 7.0, Color(1.0, 0.7, 0.25))
			draw_circle(Vector2(5, -1), 3.5, Color(1.0, 0.95, 0.7))
		"net":
			for i in 6:
				var a := float(i) * TAU / 6.0 + t * 4.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 13.0, Color(0.85, 1.0, 0.75, 0.9), 1.5)
			draw_arc(Vector2.ZERO, 8.0, 0, TAU, 6, Color(0.85, 1.0, 0.75, 0.9), 1.5)
			draw_arc(Vector2.ZERO, 12.0, 0, TAU, 6, Color(0.7, 0.95, 0.6, 0.7), 1.2)
		"acorn":
			draw_set_transform(Vector2.ZERO, t * 7.0, Vector2.ONE)
			DU.ellipse(self, Vector2(0, 3), 8.5, 10.0, Color(0.72, 0.45, 0.2))
			DU.ellipse(self, Vector2(-2, 2), 4.0, 6.0, Color(0.85, 0.6, 0.32))
			DU.ellipse(self, Vector2(0, -5), 10.0, 5.5, Color(0.45, 0.3, 0.16))
			draw_line(Vector2(0, -9), Vector2(2, -14), Color(0.4, 0.26, 0.12), 2.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"ricochet":
			draw_circle(Vector2.ZERO, 9.0, Color(0.96, 0.52, 0.18))
			draw_circle(Vector2(-2, -2), 4.0, Color(1.0, 0.88, 0.4))
		"glue":
			draw_circle(Vector2.ZERO, 10.0, Color(0.98, 0.72, 0.14, 0.9))
			draw_circle(Vector2(-2, -3), 4.0, Color(1.0, 0.95, 0.65, 0.9))
		"star":
			draw_circle(Vector2.ZERO, 12.0, Color(1.0, 0.92, 0.35, 0.35))
			draw_circle(Vector2.ZERO, 7.5, Color(1.0, 0.96, 0.6))
		"mortar":
			draw_circle(Vector2.ZERO, 14.0, Color(0.95, 0.46, 0.12))
			draw_circle(Vector2(-3, -3), 5.0, Color(1.0, 0.78, 0.3))
		"frostbell":
			draw_circle(Vector2.ZERO, 12.0, Color(0.68, 0.92, 1.0, 0.9))
			draw_circle(Vector2(-2, -3), 4.5, Color(1, 1, 1, 0.9))
		"pome":
			draw_set_transform(Vector2.ZERO, t * 4.0, Vector2.ONE)
			draw_circle(Vector2.ZERO, 14.0, Color(0.7, 0.12, 0.18))
			draw_circle(Vector2(-2, -2), 12.0, Color(0.9, 0.22, 0.28))
			draw_circle(Vector2(-5, -5), 4.0, Color(1.0, 0.6, 0.6, 0.85))
			draw_colored_polygon(PackedVector2Array([Vector2(-5, -13), Vector2(0, -19), Vector2(5, -13), Vector2(0, -11)]), Color(0.55, 0.12, 0.15))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"sun":
			var sg := 1.0 + sin(t * 12.0) * 0.08
			draw_circle(Vector2.ZERO, 30.0 * sg, Color(1.0, 0.75, 0.25, 0.2))
			for i in 10:
				var a := float(i) * TAU / 10.0 + t * 3.0
				draw_line(Vector2(cos(a), sin(a)) * 16.0, Vector2(cos(a), sin(a)) * 25.0 * sg, Color(1.0, 0.8, 0.3, 0.8), 3.0)
			draw_circle(Vector2.ZERO, 16.0, Color(1.0, 0.68, 0.2))
			draw_circle(Vector2(-2, -2), 12.0, Color(1.0, 0.85, 0.4))
			draw_circle(Vector2(-5, -5), 4.5, Color(1.0, 0.97, 0.8))
		"bomb":
			draw_circle(Vector2.ZERO, 10.0, Color(0.35, 0.26, 0.2))
			draw_circle(Vector2(-3, -3), 4.0, Color(0.6, 0.48, 0.38))
			draw_line(Vector2(4, -8), Vector2(8, -14), Color(0.9, 0.8, 0.5), 2.0)
			draw_circle(Vector2(8, -15), 2.5 + sin(t * 30.0), Color(1.0, 0.7, 0.2))
		"spine":
			var dirv := vel.normalized() if vel.length() > 1.0 else Vector2.UP
			var tip := dirv * 14.0
			draw_line(-tip, tip, Color(0.45, 0.25, 0.5), 5.0, true)
			draw_line(-tip * 0.6, tip, Color(0.95, 0.75, 1.0), 2.5, true)
			draw_circle(tip, 3.0, Color(1, 0.95, 1))
		"needle":
			draw_line(Vector2(-26, 0), Vector2(18, 0), Color(0.5, 0.36, 0.2), 4.0, true)
			draw_line(Vector2(-26, -1), Vector2(18, -1), Color(0.75, 0.6, 0.35), 1.5, true)
			draw_colored_polygon(PackedVector2Array([Vector2(16, -4), Vector2(30, 0), Vector2(16, 4)]), Color(0.88, 0.92, 1.0))
			DU.ellipse(self, Vector2(-10, 0), 9, 3.5, Color(0.55, 0.33, 0.17))
		"spore":
			var g := 1.0 + sin(t * 20.0) * 0.1
			draw_circle(Vector2.ZERO, 11.0 * g, Color(0.45, 0.75, 1.0, 0.3))
			draw_circle(Vector2.ZERO, 6.0 * g, Color(0.75, 0.95, 1.0, 0.9))
			draw_circle(Vector2(-2, -2), 2.0, Color(1, 1, 1))
		"bubble":
			var s := 1.0 + sin(t * 14.0) * 0.06
			draw_circle(Vector2.ZERO, 14.0 * s, Color(0.7, 0.88, 1.0, 0.35))
			draw_arc(Vector2.ZERO, 14.0 * s, 0, TAU, 24, Color(0.85, 0.95, 1.0, 0.9), 2.0)
			draw_arc(Vector2.ZERO, 10.0 * s, PI * 1.1, PI * 1.5, 8, Color(1, 1, 1, 0.9), 2.5)
			draw_circle(Vector2(5, 5), 2.0, Color(1, 0.8, 0.95, 0.8))
		"bee":
			var face := -1.0 if vel.x < 0.0 else 1.0
			var bob := sin(t * 30.0) * 1.2
			draw_set_transform(Vector2(0, bob), clampf(vel.y / 600.0, -0.4, 0.4) * face, Vector2(face, 1.0))
			G.draw_spr(self, "proj_bee", 0, Vector2.ZERO, PROJ_S["bee"])
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var wing := absf(sin(t * 40.0))
			DU.ellipse(self, Vector2(-2 * face, -8 + bob), 4, 6 * wing + 1, Color(1, 1, 1, 0.55), 0.4 * face)
		"web":
			for i in 6:
				var a := float(i) * TAU / 6.0 + t * 5.0
				draw_line(Vector2.ZERO, Vector2(cos(a), sin(a)) * 10.0, Color(1, 1, 1, 0.85), 1.5)
			draw_arc(Vector2.ZERO, 6.0, 0, TAU, 6, Color(1, 1, 1, 0.85), 1.5)
			draw_circle(Vector2.ZERO, 3.0, Color(0.92, 0.92, 0.95))
