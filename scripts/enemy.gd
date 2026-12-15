extends Node2D
# 原创害虫（3D 模型渲染的精灵帧 + 代码特效）

const D = preload("res://scripts/data.gd")
const DU = preload("res://scripts/draw_util.gd")

const STRAIGHT := ["seed", "ice", "bubble", "spore"]   # 会被盾甲瓢虫的护盾挡住

var kind := "snail"
var game = null
var row := 0
var hp := 200.0
var max_hp := 200.0
var speed := 10.0
var dps := 40.0
var t := 0.0
var flash := 0.0
var slow_t := 0.0
var eating := false
var jumped := false
var jump_t := -1.0
var jump_from := 0.0
var dead := false
var summon_t := 10.0
var chomp_t := 0.0
var size_mul := 1.0
var hop_y := 0.0
# 打击手感
var sq := 0.0
var kb_left := 0.0
# 新害虫
var trap_t := 0.0
var flying := false
var fly_target = null
var shield := 0.0
var max_shield := 1.0
var shield_flash := 0.0
var web_t := 3.0
var spit_t := 0.0
var stomp_t := 6.0
var stomp_anim := -1.0
# 第三批害虫
var under := false        # 掘土蝼蛄：在地下
var high := false         # 蓝晶蜻蜓：高空
var rolling := false      # 滚滚鼠妇：滚动中
var carry := ""           # 切叶蚁：偷到的植物
var grab_t := 0.0
var leaving := false
var heal_t := 2.0
var heal_anim := 0.0
var dust_t := 0.0
var roll_a := 0.0

func setup(k: String) -> void:
	kind = k
	var d: Dictionary = D.ENEMIES[k]
	max_hp = float(d["hp"])
	hp = max_hp
	speed = float(d["speed"]) * randf_range(0.9, 1.1)
	dps = float(d["dps"])
	t = randf() * 10.0
	match kind:
		"king": size_mul = 1.9
		"caterpillar_small": size_mul = 0.62
		"moth":
			flying = true
			hop_y = -42.0
		"ladybug":
			max_shield = float(d["shield"])
			shield = max_shield
		"spider": web_t = randf_range(2.0, 3.5)
		"aphid": size_mul = 0.72
		"pillbug":
			rolling = true
			speed = float(d["roll"]) * randf_range(0.9, 1.1)
		"dragonfly":
			high = true
			hop_y = -74.0
		"mole": under = true
		"medic": heal_t = randf_range(1.0, 2.0)

func blocks(dtype: String) -> bool:
	return shield > 0.0 and STRAIGHT.has(dtype)

func hit_shield(d: float) -> void:
	shield -= d
	shield_flash = 0.12
	sq = 0.35
	if shield <= 0.0:
		shield = 0.0
		if game != null:
			game.shield_break(self)
	elif game != null:
		game.shield_hit(self)

# 返回 true 表示这一下把它打倒了
func take_damage(d: float, slow: bool = false, _dtype: String = "seed", kb: float = 0.0) -> bool:
	if dead:
		return false
	if blocks(_dtype):
		hit_shield(d)
		return false
	if rolling:
		d *= D.PILL_ARMOR
	hp -= d
	flash = 0.09
	sq = 1.0
	if slow:
		slow_t = D.SLOW_TIME
	if kb > 0.0:
		kb_left += kb * (D.KING_KB_RESIST if kind == "king" else 1.0)
	if hp <= 0.0:
		die()
		return true
	return false

# 掘土蝼蛄钻出地面
func surface() -> void:
	if not under:
		return
	under = false
	if game != null:
		game.spawn_fx("dust", position + Vector2(0, 20))
		game.spawn_fx("leaves", position + Vector2(0, 24), Color(0.55, 0.4, 0.25))
		G.play("emerge", 0.1)

func trap(dur: float) -> void:
	trap_t = dur
	jump_t = -1.0
	eating = false

func die() -> void:
	if dead:
		return
	dead = true
	if game != null:
		game.on_enemy_dead(self)
	# 啵——先压扁再弹开消失
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(1.35, 0.7), 0.07)
	tw.tween_property(self, "scale", Vector2(0.8, 1.25), 0.07)
	tw.tween_property(self, "scale", Vector2(0.1, 0.1), 0.18)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(queue_free)

func _process(delta: float) -> void:
	var sf := D.SLOW_FACTOR if slow_t > 0.0 else 1.0
	t += delta * sf * (2.2 if flying else 1.0)
	flash = maxf(0.0, flash - delta)
	slow_t = maxf(0.0, slow_t - delta)
	sq = maxf(0.0, sq - delta * 7.0)
	shield_flash = maxf(0.0, shield_flash - delta)
	queue_redraw()
	if dead or game == null:
		return
	if kb_left > 0.0:
		var mv := minf(kb_left, maxf(60.0, kb_left * 10.0) * delta)
		kb_left -= mv
		position.x = minf(position.x + mv, game.LAWN_X + game.CW * game.COLS + 60.0)
	if trap_t > 0.0:
		trap_t -= delta
		eating = false
		hop_y = lerpf(hop_y, -34.0 + sin(t * 4.0) * 4.0, minf(1.0, delta * 6.0))
		if trap_t <= 0.0:
			game.trap_end(self)
		return
	if jump_t >= 0.0:
		jump_t += delta
		var k := clampf(jump_t / 0.7, 0.0, 1.0)
		position.x = jump_from - k * D.HOP_DIST
		hop_y = -sin(k * PI) * 70.0
		if k >= 1.0:
			jump_t = -1.0
			hop_y = 0.0
		return
	if flying:
		_fly(delta, sf)
		return
	heal_anim = maxf(0.0, heal_anim - delta)
	if kind == "medic":
		heal_t -= delta
		if heal_t <= 0.0 and position.x < game.LAWN_X + game.CW * game.COLS + 10.0:
			heal_t = D.MEDIC_RATE
			heal_anim = 0.6
			game.medic_heal(self)
	if high:
		hop_y = -74.0 + sin(t * 2.5) * 6.0
		position.x -= speed * sf * delta
		if position.x < game.LAWN_X - 25.0:
			game.enemy_reached_end(self)
		return
	if under:
		position.x -= speed * sf * delta
		dust_t -= delta
		if dust_t <= 0.0:
			dust_t = 0.35
			game.spawn_fx("dust", position + Vector2(18, 34))
		if position.x < game.LAWN_X + game.CW * D.MOLE_SURFACE:
			surface()
		return
	if leaving:
		position.x += speed * 1.5 * delta
		if position.x > game.LAWN_X + game.CW * game.COLS + 70.0:
			game.enemy_escaped(self)
		return
	hop_y = move_toward(hop_y, 0.0, delta * 240.0)
	if kind == "king":
		_king(delta)
		if stomp_anim >= 0.0:
			return
	if kind == "spider":
		if spit_t > 0.0:
			spit_t -= delta
			return
		web_t -= delta * sf
		if web_t <= 0.0 and position.x < game.LAWN_X + game.CW * game.COLS + 10.0:
			var tgt = game.plant_for_web(row, position.x)
			if tgt != null:
				spit_t = 0.55
				web_t = D.WEB_RATE
				game.spit_web(self, tgt)
				return
			web_t = 1.0
	var p = game.plant_in_front(row, position.x)
	if p != null and rolling:
		# 滚滚鼠妇撞上植物：展开，开始啃
		rolling = false
		speed = float(D.ENEMIES["pillbug"]["speed"]) * randf_range(0.9, 1.1)
		p.take_damage(D.PILL_BUMP)
		kb_left += 14.0
		sq = 1.0
		game.spawn_fx("dust", position + Vector2(-20, 20))
		G.play("pill_bump", 0.05)
		return
	if p != null and kind == "thief" and not D.HEAVY_PLANTS.has(p.kind) and p.kind != "chili":
		eating = true
		grab_t += delta * sf
		p.sq = 0.5
		if grab_t >= D.THIEF_GRAB:
			grab_t = 0.0
			carry = p.kind
			leaving = true
			eating = false
			game.steal_plant(self, p)
		return
	if p != null:
		if kind == "hopper" and not jumped and p.kind == "bamboo":
			# 高墙竹太高，跳不过去
			jumped = true
			hop_y = -18.0
			game.spawn_fx("spark", position + Vector2(-30, -10), Color(1, 1, 0.7))
			G.play("hit_blunt", 0.1, 0.8)
		if kind == "hopper" and not jumped and p.kind != "chili":
			jumped = true
			jump_t = 0.0
			jump_from = position.x
			G.play("hop", 0.1)
			return
		eating = true
		p.take_damage(dps * delta * sf)
		chomp_t -= delta
		if chomp_t <= 0.0:
			chomp_t = 0.5
			G.play("chomp", 0.12)
	else:
		eating = false
		position.x -= speed * sf * delta
	if position.x < game.LAWN_X - 25.0:
		game.enemy_reached_end(self)

func is_air() -> bool:
	return high or (kind == "moth" and flying)

# 夜蛾：飞越遇到的第一株植物，然后落地
func _fly(delta: float, sf: float) -> void:
	hop_y = lerpf(hop_y, -42.0 + sin(t * 3.0) * 5.0, minf(1.0, delta * 5.0))
	if fly_target == null:
		var p = game.plant_in_front(row, position.x)
		if p != null and p.kind == "bamboo":
			# 高墙竹太高，飞不过去：直接落地
			flying = false
			G.play("flutter", 0.2, 0.8)
			game.spawn_fx("dust", position + Vector2(0, 4))
			return
		if p != null:
			fly_target = p
			G.play("flutter", 0.2)
	position.x -= speed * sf * delta * (1.6 if fly_target != null else 1.0)
	if fly_target != null and (not is_instance_valid(fly_target) or position.x < fly_target.position.x - 62.0):
		flying = false
		G.play("flutter", 0.2, 0.8)
		game.spawn_fx("dust", position + Vector2(0, 4))
	if position.x < game.LAWN_X - 25.0:
		game.enemy_reached_end(self)

func _king(delta: float) -> void:
	summon_t -= delta
	if summon_t <= 0.0:
		summon_t = D.KING_SUMMON
		game.boss_summon(self)
	if stomp_anim >= 0.0:
		stomp_anim += delta
		var k := clampf(stomp_anim / 0.55, 0.0, 1.0)
		hop_y = -sin(k * PI) * 26.0
		if k >= 1.0:
			stomp_anim = -1.0
			hop_y = 0.0
			game.boss_stomp(self)
		return
	stomp_t -= delta
	if stomp_t <= 0.0:
		stomp_t = 6.5
		stomp_anim = 0.0


const FEET := Vector2(0, 40)

# 当前用哪张精灵、绘制缩放（和 _draw 保持一致）
func spr_key() -> String:
	if kind == "caterpillar_small":
		return "caterpillar"
	if kind == "ladybug" and shield <= 0.0:
		return "ladybug_noshield"
	if rolling:
		return "pillbug_ball"
	if under:
		return "mole_mound"
	return kind

func draw_mul() -> float:
	return KING_DRAW if kind == "king" else size_mul * (0.86 if kind == "moth" else 1.0)

# 模型上的挂点（世界坐标）：body=身体中心（命中点），mouth=嘴，carry=背上搬运点
func pt(pname: String, fallback: Vector2 = Vector2(0, -30)) -> Vector2:
	var p := G.spr_pt(spr_key(), pname, 0, -1, fallback)
	if p == Vector2.INF:
		p = fallback
	var m := draw_mul()
	var o := Vector2(p.x * m * (-1.0 if leaving else 1.0), p.y * m)
	return position + FEET + o + Vector2(0, hop_y)

func hit_point() -> Vector2:
	return pt("body")
const KING_DRAW := 0.74   # 蝗虫大王缩小一点，避免盖住太多行

func _draw() -> void:
	modulate = Color(2.2, 2.2, 2.2, modulate.a) if flash > 0.0 else Color(1, 1, 1, modulate.a)
	var tint := Color(0.75, 0.9, 1.3) if slow_t > 0.0 else Color.WHITE
	var key := kind
	if kind == "caterpillar_small":
		key = "caterpillar"
	elif kind == "ladybug" and shield <= 0.0:
		key = "ladybug_noshield"
	elif rolling:
		key = "pillbug_ball"
	elif under:
		key = "mole_mound"
	var dm := KING_DRAW if kind == "king" else size_mul * (0.86 if kind == "moth" else 1.0)
	var sh := 1.0 if hop_y > -10.0 else 0.7
	if high:
		sh = 0.55
	var w := G.spr_width(key) * dm
	G.draw_shadow(self, FEET + Vector2(0, -1), w * 0.4 * sh, w * 0.12 * sh, 0.42 * sh)
	var sx := dm * (1.0 + 0.18 * sq)
	var sy := dm * (1.0 - 0.15 * sq)
	var rot := 0.0
	if eating:
		rot = -absf(sin(t * 8.0)) * 0.12
	elif stomp_anim >= 0.0:
		rot = sin(stomp_anim * 18.0) * 0.05
	if leaving:
		sx = -sx
	if under:
		sx *= 0.8 + sin(t * 9.0) * 0.04
		sy *= 0.8 - sin(t * 9.0) * 0.04
	var xf := Transform2D(rot, Vector2(sx, sy), 0.0, Vector2.ZERO)
	xf.origin = FEET - xf.basis_xform(FEET) + Vector2(0, hop_y)
	if rolling:
		# 球体绕自身中心滚动
		var c := FEET + Vector2(0, -20)
		var rx := Transform2D(-position.x / 20.0, Vector2(sx, sy), 0.0, Vector2.ZERO)
		rx.origin = c - rx.basis_xform(c) + Vector2(0, hop_y)
		xf = rx
	draw_set_transform_matrix(xf)
	var moving := not eating and trap_t <= 0.0 and not dead
	var fr := 0
	if high:
		fr = int(t * 15.0)
	elif under or rolling:
		fr = 0
	elif flying or kind == "moth" and trap_t <= 0.0:
		fr = int(t * (12.0 if flying else 6.0))
	elif moving:
		fr = int(t * (15.0 if kind == "ant" or kind == "caterpillar_small" else 12.0))
	G.draw_spr(self, key, fr, FEET, 1.0, tint)
	if carry != "":
		G.draw_spr(self, carry, 0, FEET + G.spr_pt("thief", "carry", 0, -1, Vector2(14, -46)), 0.55)
	if kind == "medic" and heal_anim > 0.0:
		var k := 1.0 - heal_anim / 0.6
		draw_arc(Vector2(0, 30), 30.0 + k * 90.0, 0, TAU, 40, Color(0.5, 1.0, 0.6, 0.7 * (1.0 - k)), 4.0)
	if kind == "ladybug" and shield > 0.0 and shield_flash > 0.0:
		DU.ellipse(self, Vector2(-54, 14), 16, 26, Color(1, 1, 1, 0.55 * shield_flash / 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 减速：脚下冰霜圈 + 头顶雪花，比单纯变蓝更好认
	if slow_t > 0.0 and not dead and not under:
		var fa := clampf(slow_t / 0.6, 0.0, 1.0)
		DU.ellipse(self, FEET + Vector2(0, -2), 30.0 * maxf(dm, 0.8), 9.0 * maxf(dm, 0.8), Color(0.7, 0.92, 1.0, 0.35 * fa))
		var sp := pt("body") - position + Vector2(0, -28.0 * maxf(dm, 0.8))
		for i in 3:
			var a := float(i) * PI / 3.0 + t * 0.8
			var d := Vector2(cos(a), sin(a)) * 7.0
			draw_line(sp - d, sp + d, Color(0.85, 0.97, 1.0, 0.95 * fa), 2.0, true)
	# 地下的蝼蛄：土堆下方一圈翻动的泥土，提示“这里有东西”
	if under:
		var ua := 0.5 + 0.5 * sin(t * 5.0)
		draw_arc(FEET + Vector2(0, -6), 26.0 + ua * 4.0, PI * 1.05, PI * 1.95, 12, Color(0.4, 0.25, 0.12, 0.6), 3.0)
		for i in 3:
			var dx := -14.0 + float(i) * 14.0 + sin(t * 7.0 + float(i)) * 3.0
			draw_circle(FEET + Vector2(dx + 18.0, -4.0 - absf(sin(t * 6.0 + float(i) * 2.0)) * 10.0), 3.0, Color(0.45, 0.3, 0.15, 0.9))
	if trap_t > 0.0:
		var c := Vector2(0, hop_y + 12.0)
		var r := 48.0 * maxf(size_mul, 0.8) * (1.0 + sin(t * 7.0) * 0.03)
		draw_circle(c, r, Color(0.65, 0.85, 1.0, 0.28))
		draw_arc(c, r, 0, TAU, 40, Color(0.85, 0.95, 1.0, 0.9), 2.5)
		draw_arc(c, r * 0.8, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.9), 4.0)
		draw_circle(c + Vector2(r * 0.45, r * 0.45), 4.0, Color(1, 0.85, 0.95, 0.7))
	if hp < max_hp and not dead and kind != "king" and not under and game != null:
		# 血条放在脚下，伤害数字往上飘，互不遮挡
		var bw := 40.0 * maxf(size_mul, 0.7)
		var by := FEET.y + 5.0
		draw_rect(Rect2(-bw / 2 - 1, by - 1, bw + 2, 6), Color(0.1, 0.05, 0.05, 0.6))
		draw_rect(Rect2(-bw / 2, by, bw * maxf(hp, 0.0) / max_hp, 4), Color(0.95, 0.3, 0.25))
		if max_shield > 1.0 and shield > 0.0:
			draw_rect(Rect2(-bw / 2, by + 5, bw * shield / max_shield, 3), Color(0.75, 0.9, 1.0))
