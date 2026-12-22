extends Node2D
# 原创害虫（3D 模型渲染的精灵帧 + 代码特效）

const D = preload("res://scripts/data.gd")
const DU = preload("res://scripts/draw_util.gd")
const CB = preload("res://scripts/combat_banter.gd")

const STRAIGHT := ["seed", "ice", "bubble", "spore", "water", "ember"]   # 会被盾甲瓢虫的护盾挡住
const PIERCE_ALL := ["blast", "mower", "freeze"]                          # 无视穹顶/雪球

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
var jump_dist := D.HOP_DIST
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
var under := false        # 掘土蝼蛄 / 地老虎：在地下
var cut_ate := false      # 地老虎：啃过植物后钻出地面
var high := false         # 高空飞虫
var rolling := false      # 滚滚鼠妇：滚动中
var carry := ""           # 切叶蚁：偷到的植物
var grab_t := 0.0
var leaving := false
var heal_t := 2.0
var heal_anim := 0.0
var dust_t := 0.0
var roll_a := 0.0
# v2.0 第四批害虫
var swim := false         # 水面害虫
var submerged := false    # 潜水龙虱：在水下
var cloaked := false       # 隐身螳螂：隐身中
var hover := false        # 大胡蜂：悬停蜇植物
var hold_t := 0.0         # 被冻住 / 被缠住：不能动也不能啃
var hold_kind := ""
var burn_t := 0.0
var boost_t := 0.0        # 被蟋蟀鼓舞：加速
var hops_left := 0        # 叩头虫：还能跳几次
var vaulted := false
var rammed := false       # 犀牛甲 / 虎甲：第一次撞上植物
var skill_t := 5.0        # 各种周期技能的计时
var skill_anim := 0.0
var frozen_plants: Array = []
var phase := 1            # 首领阶段
var phase_t := 0.0
var bomb_t := 4.0
var burrow_t := -1.0
var stun_t := 0.0
var confuse_t := 0.0
var charge_left := 0.0
var thorn_acc := 0.0
var giant := false
var eat_ph := 0.0
var bite_blend := 0.0
var bite_pulse := 0.0
var bite_banter_cd := 0.0
var bite_banter_seen := false
var spawn_in := 0.0       # 刚被召唤：从地里钻出/从天上落下
var nectar_carrier := false  # v2.4 发光精英虫：击杀必定掉落黄金花蜜
var boss_enraged := false    # v2.4 首领半血狂暴阶段标记

func setup(k: String) -> void:
	kind = k
	var d: Dictionary = D.ENEMIES[k]
	max_hp = float(d["hp"])
	hp = max_hp
	speed = float(d["speed"]) * randf_range(0.9, 1.1)
	dps = float(d["dps"])
	t = randf() * 10.0
	if d.has("shield"):
		max_shield = float(d["shield"])
		shield = max_shield
	match kind:
		"king": size_mul = 1.9
		"caterpillar_small": size_mul = 0.62
		"moth":
			flying = true
			hop_y = -42.0
		"spider": web_t = randf_range(2.0, 3.5)
		"aphid": size_mul = 0.72
		"pillbug":
			rolling = true
			speed = float(d["roll"]) * randf_range(0.9, 1.1)
		"dragonfly", "eggfly", "snowmoth":
			high = true
			hop_y = -74.0
			skill_t = randf_range(2.0, 4.0)
		"hornet":
			high = true
			hop_y = D.HORNET_H
		"balloon":
			high = true
			hop_y = -58.0
		"mole", "cutworm": under = true
		"medic": heal_t = randf_range(1.0, 2.0)
		"strider": swim = true
		"diver":
			swim = true
			submerged = true
		"mantis": cloaked = true
		"clicker": hops_left = D.CLICK_HOPS
		"slug_m": size_mul = 0.78
		"slug_s": size_mul = 0.58
		"maggot": size_mul = 0.9
		"cricket": skill_t = randf_range(1.5, 3.0)
		"shepherd": skill_t = randf_range(3.0, 5.0)
		"cicada": skill_t = randf_range(3.0, 5.0)
		"longhorn":
			summon_t = 6.0
		"termqueen":
			summon_t = 5.0
		"charger":
			charge_left = 320.0
		"flea":
			hops_left = 2
		"wasp", "broodfly", "dewthief":
			high = true
			hop_y = -62.0
			skill_t = randf_range(2.2, 4.0)
		"shadowmoth":
			high = true
			hop_y = -58.0
			skill_t = 2.5
		"tunnelworm":
			under = true
		"drummer", "aegisbug", "mudspitter":
			skill_t = randf_range(2.5, 4.2)
		"crystalcrab":
			swim = true
		"goliath":
			size_mul = 1.25
		"boss_mantis", "boss_crab", "boss_moth", "boss_beetle", "boss_centipede":
			summon_t = 5.5
			phase_t = 6.0
			if kind == "boss_moth":
				high = true
				hop_y = -54.0

func is_boss() -> bool:
	return D.BOSSES.has(kind)

# 能不能被地面攻击（直线子弹、抛射、近战）打到
func ground_ok() -> bool:
	return not dead and not under and not high and not cloaked and not submerged and burrow_t < 0.0

func is_air() -> bool:
	return not dead and (high or (kind == "moth" and flying))

func blocks(dtype: String) -> bool:
	if shield <= 0.0 or PIERCE_ALL.has(dtype):
		return false
	if kind == "tortoise" or kind == "dung":
		return dtype != "beam" or kind == "tortoise"
	return STRAIGHT.has(dtype)

func hit_shield(d: float, dtype: String = "") -> void:
	if (kind == "tortoise" or kind == "dung") and (dtype == "fire" or dtype == "ember"):
		d *= D.DOME_FIRE_MUL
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
		hit_shield(d, _dtype)
		return false
	if rolling:
		d *= D.PILL_ARMOR
	if kind == "longhorn" and phase == 1:
		d *= 0.6
	if kind == "armadillo" and shield > 0.0:
		d *= 0.5
	if kind == "crystalcrab" and STRAIGHT.has(_dtype):
		d *= 0.55
	if (kind == "pyrobug" or kind == "boss_beetle") and (_dtype == "fire" or _dtype == "ember" or _dtype == "sun"):
		d *= 0.45
	if kind == "boss_crab" and phase == 1:
		d *= 0.7
	hp -= d
	flash = 0.14
	sq = 1.25
	if slow and kind != "frostbeetle" and not is_boss():
		slow_t = D.SLOW_TIME
	elif slow:
		slow_t = D.SLOW_TIME * 0.5
	if _dtype == "ember" or _dtype == "sun":
		burn_t = D.BURN_TIME
	if kb > 0.0:
		kb_left += kb * (D.KING_KB_RESIST if is_boss() else 1.0)
	if hp <= 0.0:
		die()
		return true
	if is_boss() and game != null:
		game.boss_hp_check(self)
	return false

# 掘土害虫钻出地面
func surface() -> void:
	if not under:
		return
	under = false
	if game != null:
		game.spawn_fx("dust", position + Vector2(0, 20))
		game.spawn_fx("leaves", position + Vector2(0, 24), Color(0.55, 0.4, 0.25))
		G.play("emerge", 0.1)

# 被粘网蕨网下来 / 被大风吹落
func ground_it() -> void:
	if is_boss() or not is_air():
		return
	if kind == "balloon":
		G.play("balloon_pop", 0.05)
		die()
		return
	high = false
	flying = false
	hover = false
	hop_y = -50.0
	slow_t = D.SLOW_TIME
	if dps <= 0.0:
		dps = 20.0
	if game != null:
		game.spawn_fx("dust", position + Vector2(0, 30))
	G.play("flutter", 0.1, 0.7)

func trap(dur: float) -> void:
	trap_t = dur
	jump_t = -1.0
	eating = false

func hold(dur: float, k: String) -> void:
	if dead:
		return
	if is_boss():
		dur *= 0.35
	hold_t = maxf(hold_t, dur)
	hold_kind = k
	eating = false

func die() -> void:
	if dead:
		return
	dead = true
	if game != null:
		game.on_enemy_dead(self)
	# 死亡动画：先压扁，翻个身弹起，再缩小淡出
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2(1.35, 0.7), 0.07)
	tw.tween_property(self, "scale", Vector2(0.8, 1.25), 0.07)
	tw.parallel().tween_property(self, "rotation", (0.5 if randf() < 0.5 else -0.5), 0.12)
	tw.tween_property(self, "scale", Vector2(0.1, 0.1), 0.2)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(queue_free)

func move_mul() -> float:
	var m := D.SLOW_FACTOR if slow_t > 0.0 else 1.0
	if boost_t > 0.0:
		m *= D.CRICKET_BOOST
	if game != null and game.fun_mode == "weather":
		m *= game.weather_mul()
	return m

func _process(delta: float) -> void:
	var sf := move_mul()
	var held := hold_t > 0.0
	if not held:
		t += delta * sf * (2.2 if flying else 1.0)
	flash = maxf(0.0, flash - delta)
	slow_t = maxf(0.0, slow_t - delta)
	boost_t = maxf(0.0, boost_t - delta)
	sq = maxf(0.0, sq - delta * 7.0)
	bite_banter_cd = maxf(0.0, bite_banter_cd - delta)
	bite_pulse = maxf(0.0, bite_pulse - delta * 3.8)
	var want_bite := 1.0 if (eating and hold_t <= 0.0 and trap_t <= 0.0 and not dead and not rolling) else 0.0
	bite_blend = move_toward(bite_blend, want_bite, delta * (9.0 if want_bite > 0.5 else 7.5))
	shield_flash = maxf(0.0, shield_flash - delta)
	skill_anim = maxf(0.0, skill_anim - delta)
	spawn_in = maxf(0.0, spawn_in - delta)
	queue_redraw()
	if dead or game == null:
		return
	if burn_t > 0.0:
		burn_t -= delta
		hp -= D.BURN_DPS * delta
		if hp <= 0.0:
			die()
			return
	if kind == "mantis":
		var was := cloaked
		cloaked = not eating and not game.is_lit(row, position.x)
		if was and not cloaked:
			game.spawn_fx("sparkle", hit_point(), Color(0.7, 1.0, 0.7))
			G.play("mantis", 0.3)
	if kb_left > 0.0:
		var mv := minf(kb_left, maxf(60.0, kb_left * 10.0) * delta)
		kb_left -= mv
		position.x = minf(position.x + mv, game.LAWN_X + game.CW * game.COLS + 60.0)
	if held:
		hold_t -= delta
		eating = false
		return
	if trap_t > 0.0:
		trap_t -= delta
		eating = false
		hop_y = lerpf(hop_y, -34.0 + sin(t * 4.0) * 4.0, minf(1.0, delta * 6.0))
		if trap_t <= 0.0:
			game.trap_end(self)
		return
	if burrow_t >= 0.0:
		_burrow(delta)
		return
	if jump_t >= 0.0:
		jump_t += delta
		var jt := 0.7 if kind != "stick" else 0.85
		var k := clampf(jump_t / jt, 0.0, 1.0)
		position.x = jump_from - k * jump_dist
		hop_y = -sin(k * PI) * (70.0 if kind != "stick" else 95.0)
		if k >= 1.0:
			jump_t = -1.0
			hop_y = 0.0
			game.spawn_fx("dust", position + Vector2(0, 36))
		return
	_skills(delta)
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
		_high(delta, sf)
		return
	if under:
		if kind == "cutworm":
			var pu = game.plant_in_front(row, position.x, true)
			if pu != null:
				cut_ate = true
				_bite(pu, delta, sf)
				return
			if cut_ate:
				# 啃倒一株植物后吃饱了，钻出地面（这时普通子弹就能打到它）
				surface()
				return
		eating = false
		position.x -= speed * sf * delta
		dust_t -= delta
		if dust_t <= 0.0:
			dust_t = 0.35
			game.spawn_fx("dust", position + Vector2(18, 34))
		if kind == "mole" and position.x < game.LAWN_X + game.CW * D.MOLE_SURFACE:
			surface()
		if position.x < game.LAWN_X - 25.0:
			surface()
			game.enemy_reached_end(self)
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
	if stun_t > 0.0:
		stun_t -= delta
		return
	if confuse_t > 0.0:
		confuse_t -= delta
		position.x += speed * 0.4 * delta
		return
	if kind == "charger" and charge_left > 0.0 and not eating:
		var step_c := speed * 2.2 * delta
		position.x -= step_c
		charge_left -= step_c
	if kind == "armadillo" and shield <= 0.0 and speed < 22.0:
		speed = 22.0
	if kind in ["wasp", "broodfly", "dewthief", "drummer", "aegisbug", "mudspitter", "shadowmoth"]:
		_v3_pest_skill(delta)
	if kind == "longhorn" or kind == "termqueen":
		_boss2(delta)
	if kind in ["boss_mantis", "boss_crab", "boss_moth", "boss_beetle", "boss_centipede"]:
		_boss3(delta)
		if stomp_anim >= 0.0 or burrow_t >= 0.0:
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
	if kind == "rhino" or kind == "dung":
		game.crush_flat(self)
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
		if (kind == "hopper" or kind == "clicker" or kind == "stick") and p.kind == "bamboo" and not jumped:
			# 高墙竹太高，跳不过去
			jumped = true
			hops_left = 0
			vaulted = true
			hop_y = -18.0
			game.spawn_fx("spark", position + Vector2(-30, -10), Color(1, 1, 0.7))
			G.play("hit_blunt", 0.1, 0.8)
		if kind == "hopper" and not jumped and p.kind != "chili":
			jumped = true
			_jump(D.HOP_DIST)
			return
		if kind == "clicker" and hops_left > 0 and p.kind != "bamboo":
			hops_left -= 1
			jumped = true
			_jump(D.HOP_DIST)
			G.play("clicker", 0.1)
			return
		if kind == "stick" and not vaulted:
			vaulted = true
			jumped = true
			speed *= 0.5
			_jump(D.HOP_DIST * 1.1)
			G.play("stick", 0.1)
			return
		if kind == "dung" and shield > 0.0:
			game.dung_crush(self, p)
			return
		if (kind == "rhino" or kind == "tiger") and not rammed:
			rammed = true
			if kind == "rhino":
				game.rhino_ram(self, p)
			else:
				speed = 18.0 * randf_range(0.9, 1.1)
				G.play("tiger", 0.1)
			sq = 1.0
		_bite(p, delta, sf)
	else:
		eating = false
		position.x -= speed * sf * delta
	if position.x < game.LAWN_X - 25.0:
		game.enemy_reached_end(self)

func _jump(dist: float) -> void:
	jump_t = 0.0
	jump_from = position.x
	jump_dist = dist
	eating = false
	G.play("hop", 0.1)

func _bite(p, delta: float, sf: float) -> void:
	eating = true
	if submerged:
		submerged = false
		game.spawn_fx("splash", position + Vector2(0, 24), Color(0.6, 0.85, 1.0))
		G.play("diver", 0.1)
	eat_ph += delta * sf
	var d := dps * delta * sf
	if kind == "termite" and D.DEFENSIVE.has(p.kind):
		d *= D.TERMITE_MUL
	p.take_damage(d)
	if p.kind == "pear":
		thorn_acc += D.PEAR_THORN * delta
		if thorn_acc >= 10.0:
			var k := take_damage(thorn_acc, false, "thorn")
			game.record_dmg(p.kind, thorn_acc, k)
			game.hit_fx("seed", hit_point() + Vector2(-10, 0), thorn_acc, k)
			G.play("pear_thorn", 0.2)
			thorn_acc = 0.0
	chomp_t -= delta
	if chomp_t <= 0.0:
		chomp_t = 0.5
		bite_pulse = 1.0
		G.play({"stag": "stag", "termite": "termite", "cutworm": "cutworm", "maggot": "maggot"}.get(kind, "chomp"), 0.12)
		if is_instance_valid(p):
			var bs := CB.enemy_bite_style(kind)
			if bs == "boss":
				var bf = game.spawn_fx("bite_burst", p.position + Vector2(14, -12), Color(1.0, 0.55, 0.22))
				if bf != null:
					bf.amount = 1.35
			elif bs == "heavy":
				var hf = game.spawn_fx("bite_burst", p.position + Vector2(16, -8), Color(1.0, 0.82, 0.42))
				if hf != null:
					hf.amount = 0.9
			elif bs == "burrow":
				game.spawn_fx("dust", p.position + Vector2(14, 14))
			game.spawn_fx("chew", p.position + Vector2(18, -6), CB.plant_debris_color(p.kind))
		game.try_spawn_banter(self, true)

# 周期技能（召唤、鼓舞、尖鸣、下蛋、冻植物）
func _skills(delta: float) -> void:
	var on_lawn: bool = position.x < game.LAWN_X + game.CW * game.COLS + 10.0
	match kind:
		"cricket":
			skill_t -= delta
			if skill_t <= 0.0 and on_lawn:
				skill_t = D.CRICKET_RATE
				skill_anim = 0.6
				game.cricket_chirp(self)
		"shepherd":
			skill_t -= delta
			if skill_t <= 0.0 and on_lawn:
				skill_t = D.SHEPHERD_RATE
				skill_anim = 0.6
				game.shepherd_herd(self)
		"cicada":
			skill_t -= delta
			if skill_t <= 0.0 and on_lawn:
				skill_t = D.CICADA_RATE
				skill_anim = 0.8
				game.cicada_screech(self)
		"eggfly":
			if high:
				skill_t -= delta
				if skill_t <= 0.0 and on_lawn:
					skill_t = D.MAGGOT_RATE
					skill_anim = 0.5
					game.eggfly_drop(self)
		"snowmoth":
			if high:
				game.snowmoth_pass(self)

# 高空飞虫：直线飞向小屋；大胡蜂遇到植物就悬停蜇它
func _high(delta: float, sf: float) -> void:
	if kind == "longhorn":
		_longhorn_air(delta)
		return
	var base_h := -74.0
	if kind == "hornet":
		base_h = D.HORNET_H
	elif kind == "balloon":
		base_h = -58.0
	hop_y = base_h + sin(t * (2.5 if kind != "balloon" else 1.6)) * 6.0
	if kind == "hornet":
		var p = game.plant_in_front(row, position.x)
		if p != null:
			hover = true
			eating = true
			p.take_damage(dps * delta * sf)
			chomp_t -= delta
			if chomp_t <= 0.0:
				chomp_t = 0.6
				bite_pulse = 1.0
				G.play("hornet", 0.3)
				game.spawn_fx("spark", p.body_pos(), Color(1, 0.9, 0.4))
				game.try_spawn_banter(self, true)
			return
		hover = false
		eating = false
	position.x -= speed * sf * delta
	if position.x < game.LAWN_X - 25.0:
		game.enemy_reached_end(self)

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

# v2.0 首领：天牛将军 / 白蚁女王
func _boss2(delta: float) -> void:
	summon_t -= delta
	if summon_t <= 0.0:
		summon_t = (D.LONGHORN_SUMMON if kind == "longhorn" else D.QUEEN_SUMMON) * (0.6 if phase == 3 else 1.0)
		game.boss_summon(self)
	if kind == "termqueen" and phase == 2:
		phase_t -= delta
		if phase_t <= 0.0:
			phase_t = 14.0
			burrow_t = 0.0
			eating = false
			G.play("emerge", 0.1, 0.6)
	if kind == "termqueen" and phase == 3:
		bomb_t -= delta
		if bomb_t <= 0.0:
			bomb_t = 4.0
			game.queen_eggs(self)
	if stomp_anim >= 0.0:
		stomp_anim += delta
		var k := clampf(stomp_anim / 0.55, 0.0, 1.0)
		hop_y = -sin(k * PI) * 22.0
		if k >= 1.0:
			stomp_anim = -1.0
			hop_y = 0.0
			game.boss_stomp(self)
		return
	stomp_t -= delta
	if stomp_t <= 0.0:
		stomp_t = 7.0 if phase < 3 else 4.5
		stomp_anim = 0.0

# 白蚁女王钻地换行：钻下去 1 秒，在别的行钻出来
func _burrow(delta: float) -> void:
	burrow_t += delta
	if burrow_t < 1.0:
		hop_y = burrow_t * 40.0
		modulate.a = 1.0 - burrow_t
		if int(burrow_t * 10.0) % 3 == 0:
			game.spawn_fx("dust", position + Vector2(randf_range(-40, 40), 34))
		return
	if burrow_t < 1.05:
		game.queen_resurface(self)
		burrow_t = 1.05
	var k := clampf((burrow_t - 1.05) / 0.6, 0.0, 1.0)
	hop_y = (1.0 - k) * 40.0
	modulate.a = k
	if k >= 1.0:
		burrow_t = -1.0
		hop_y = 0.0
		modulate.a = 1.0

# 首领进入新阶段
func set_phase(n: int) -> void:
	if n <= phase:
		return
	phase = n
	flash = 0.3
	sq = 1.0
	match kind:
		"longhorn":
			if n == 2:
				high = true
				hop_y = -60.0
				speed = 9.0
				bomb_t = 2.5
			elif n == 3:
				high = false
				speed = 13.0
				dps *= 1.2
		"termqueen":
			if n == 2:
				phase_t = 2.0
			elif n == 3:
				speed = 7.0
				dps *= 1.3
		"boss_mantis", "boss_crab", "boss_moth", "boss_beetle", "boss_centipede":
			phase_t = 1.5
			if n == 2:
				speed *= 1.15
				if kind == "boss_moth":
					high = false
					hop_y = 0.0
			elif n == 3:
				speed *= 1.25
				dps *= 1.25
				if kind == "boss_beetle" or kind == "boss_centipede":
					max_shield = 1200.0
					shield = 1200.0

func _longhorn_air(delta: float) -> void:
	hop_y = -60.0 + sin(t * 2.0) * 8.0
	summon_t -= delta
	if summon_t <= 0.0:
		summon_t = D.LONGHORN_SUMMON
		game.boss_summon(self)
	bomb_t -= delta
	if bomb_t <= 0.0:
		bomb_t = 3.5
		game.longhorn_bomb(self)
	position.x -= speed * delta * 0.6
	if position.x < game.LAWN_X + game.CW * 2.0:
		position.x = game.LAWN_X + game.CW * 2.0


const FEET := Vector2(0, 40)

# 当前用哪张精灵、绘制缩放（和 _draw 保持一致）
func spr_key() -> String:
	if kind == "caterpillar_small":
		return "caterpillar"
	if kind == "slug_m" or kind == "slug_s":
		return "slug"
	if kind == "ladybug" and shield <= 0.0:
		return "ladybug_noshield"
	if kind == "tortoise" and shield <= 0.0:
		return "tortoise_nodome"
	if kind == "dung" and shield <= 0.0:
		return "dung_noball"
	if kind == "longhorn" and phase >= 2:
		return "longhorn_noarmor"
	if rolling:
		return "pillbug_ball"
	if under:
		return "mole_mound"
	return kind

func _v3_pest_skill(delta: float) -> void:
	skill_t -= delta
	if skill_t > 0.0:
		return
	match kind:
		"wasp":
			skill_t = 3.8
			game.v3_enemy_skill(self, "wasp")
		"broodfly":
			skill_t = 6.5
			game.v3_enemy_skill(self, "broodfly")
		"dewthief":
			skill_t = 1.2
			game.v3_enemy_skill(self, "dewthief")
		"drummer":
			skill_t = 2.5
			game.v3_enemy_skill(self, "drummer")
		"aegisbug":
			skill_t = 4.5
			game.v3_enemy_skill(self, "aegisbug")
		"mudspitter":
			skill_t = 4.8
			game.v3_enemy_skill(self, "mudspitter")
		"shadowmoth":
			skill_t = 3.0
			cloaked = not cloaked

func _boss3(delta: float) -> void:
	summon_t -= delta
	if summon_t <= 0.0:
		summon_t = 8.5 if phase < 3 else 5.5
		game.boss_summon(self)
	phase_t -= delta
	if phase_t <= 0.0:
		phase_t = 7.0 if phase < 3 else 4.5
		game.boss3_skill(self)
	if stomp_anim >= 0.0:
		stomp_anim += delta
		var k := clampf(stomp_anim / 0.55, 0.0, 1.0)
		hop_y = (-54.0 if high else 0.0) - sin(k * PI) * 24.0
		if k >= 1.0:
			stomp_anim = -1.0
			hop_y = -54.0 if high else 0.0
			game.boss_stomp(self)
		return
	stomp_t -= delta
	if stomp_t <= 0.0:
		stomp_t = 7.5 if phase < 3 else 4.8
		stomp_anim = 0.0

const BOSS_DRAW := {"king": 0.74, "longhorn": 1.0, "termqueen": 0.88, "boss_mantis": 0.96, "boss_crab": 0.96, "boss_moth": 0.96, "boss_beetle": 1.0, "boss_centipede": 1.0}

func draw_mul() -> float:
	if BOSS_DRAW.has(kind):
		return BOSS_DRAW[kind]
	return size_mul * (0.86 if kind == "moth" else 1.0) * (1.25 if giant else 1.0)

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

func _draw() -> void:
	var a := modulate.a
	if cloaked:
		a = 0.22 + 0.08 * sin(t * 6.0)
	elif submerged:
		a = 0.45
	modulate = Color(2.6, 2.6, 2.6, a) if flash > 0.0 else Color(1, 1, 1, a)
	var tint := Color(0.75, 0.9, 1.3) if slow_t > 0.0 else Color.WHITE
	if hold_t > 0.0 and hold_kind == "ice":
		tint = Color(0.65, 0.85, 1.4)
	elif burn_t > 0.0:
		tint = Color(1.3, 0.85, 0.7)
	if submerged:
		tint = Color(0.45, 0.65, 0.95)
	var key := spr_key()
	var dm := draw_mul()
	if nectar_carrier and not dead:
		var gr := 26.0 + sin(t * 7.0) * 4.0
		DU.ellipse(self, FEET + Vector2(0, -2), gr, gr * 0.38, Color(1.0, 0.85, 0.2, 0.45))
		draw_arc(FEET + Vector2(0, -2), gr * 0.85, 0.0, TAU, 24, Color(1.0, 0.95, 0.55, 0.7), 2.5)
	if boss_enraged and is_boss() and not dead:
		DU.ellipse(self, FEET + Vector2(0, -4), 56.0 + sin(t * 10.0) * 6.0, 20.0, Color(1.0, 0.25, 0.15, 0.35))
	var sh := 1.0 if hop_y > -10.0 else 0.7
	if high:
		sh = 0.55
	var w := G.spr_width(key) * dm
	if not submerged:
		G.draw_shadow(self, FEET + Vector2(0, -1), w * 0.4 * sh, w * 0.12 * sh, 0.42 * sh * a)
	if swim and not submerged:
		DU.ellipse(self, FEET + Vector2(0, -2), w * 0.45, w * 0.1, Color(0.8, 0.95, 1.0, 0.35 + 0.1 * sin(t * 5.0)))
	var sx := dm * (1.0 + 0.18 * sq)
	var sy := dm * (1.0 - 0.15 * sq)
	var rot := 0.0
	if stomp_anim >= 0.0:
		rot = sin(stomp_anim * 18.0) * 0.05
	if leaving:
		sx = -sx
	if under:
		sx *= 0.8 + sin(t * 9.0) * 0.04
		sy *= 0.8 - sin(t * 9.0) * 0.04
	if skill_anim > 0.0:
		var k := skill_anim
		sx *= 1.0 + 0.08 * sin(k * 30.0)
		sy *= 1.0 - 0.08 * sin(k * 30.0)
	var bite_off := Vector2.ZERO
	if (bite_blend > 0.001 or bite_pulse > 0.001) and not dead and not rolling:
		# 6 类害虫差异化啃咬动作：纯视觉偏移叠加，停止啃咬平滑复位，绝不漂移逻辑坐标
		var bb := maxf(bite_blend, bite_pulse * 0.85)
		var dir := 1.0 if leaving else -1.0
		var cyc := fmod(eat_ph * 2.0, 1.0)
		var snap := bite_pulse * bite_pulse
		var b_ox := 0.0
		var b_oy := 0.0
		var b_rot := 0.0
		var b_sx := 1.0
		var b_sy := 1.0
		match CB.enemy_bite_style(kind):
			"boss":
				# 8 大 Boss：大幅仰身蓄力 -> 霸气重砸/甩头撕咬
				var wind := sin(cyc * PI) if cyc < 0.55 else 0.0
				var slam := sin(((cyc - 0.55) / 0.45) * PI) if cyc >= 0.55 else 0.0
				var pk := maxf(slam, snap)
				b_ox = (-6.0 * wind + 20.0 * pk) * dir
				b_oy = -10.0 * wind + 6.0 * pk
				b_rot = (0.16 * wind - 0.24 * pk) * (-dir)
				b_sx = 1.0 - 0.08 * wind + 0.16 * pk
				b_sy = 1.0 + 0.10 * wind - 0.14 * pk
			"heavy":
				# 甲虫/重甲/盾虫：蓄力后撤 -> 猛力前冲顶撞
				var back := sin((cyc / 0.58) * PI) if cyc < 0.58 else 0.0
				var ram := sin(((cyc - 0.58) / 0.42) * PI) if cyc >= 0.58 else 0.0
				var pk := maxf(ram, snap)
				b_ox = (-7.5 * back + 17.5 * pk) * dir
				b_oy = -2.0 * back + 3.0 * pk
				b_rot = (0.10 * back - 0.20 * pk) * (-dir)
				b_sx = 1.0 - 0.10 * back + 0.16 * pk
				b_sy = 1.0 + 0.08 * back - 0.14 * pk
			"fly":
				# 蜂/蛾/飞行类：半空悬停高频俯冲啄咬
				var dive := maxf(pow(maxf(0.0, sin(cyc * TAU)), 1.6), snap)
				b_ox = (13.0 * dive + sin(eat_ph * 26.0) * 1.8) * dir
				b_oy = 11.0 * dive - 4.0 * (1.0 - dive)
				b_rot = (-0.25 * dive) * (-dir)
				b_sx = 1.0 + 0.13 * dive
				b_sy = 1.0 - 0.11 * dive
			"crawl":
				# 毛虫/蜗牛/蛞蝓：大幅伸缩起伏拱咬
				var wave := sin(cyc * TAU)
				var lunge := maxf(maxf(0.0, wave), snap)
				var arch := maxf(0.0, -wave)
				b_ox = (12.0 * lunge - 3.5 * arch) * dir
				b_oy = -5.5 * arch + 2.5 * lunge
				b_rot = (-0.15 * lunge + 0.09 * arch) * (-dir)
				b_sx = 1.0 + 0.18 * lunge - 0.14 * arch
				b_sy = 1.0 - 0.15 * lunge + 0.16 * arch
			"burrow":
				# 钻地/掘土类：低伏拱头连续掘咬
				var dig := maxf(absf(sin(cyc * TAU * 1.5)), snap)
				b_ox = (10.5 * dig) * dir
				b_oy = 5.0 * bb + 2.5 * dig
				b_rot = (-0.19 * dig) * (-dir)
				b_sx = 1.0 + 0.14 * dig
				b_sy = 1.0 - 0.16 * dig
			_:
				# 蝗虫/敏捷/蚁/螳螂类：小幅纵跃猛扑啃咬
				var pounce := maxf(pow(maxf(0.0, sin(cyc * PI)), 1.4), snap)
				b_ox = (14.0 * pounce) * dir
				b_oy = -7.5 * sin(cyc * PI)
				b_rot = (-0.21 * pounce) * (-dir)
				b_sx = 1.0 + 0.13 * pounce
				b_sy = 1.0 - 0.11 * pounce
		bite_off = Vector2(b_ox * bb, b_oy * bb)
		rot += b_rot * bb
		sx *= lerpf(1.0, b_sx, bb)
		sy *= lerpf(1.0, b_sy, bb)
	var xf := Transform2D(rot, Vector2(sx, sy), 0.0, Vector2.ZERO)
	xf.origin = FEET - xf.basis_xform(FEET) + Vector2(0, hop_y + (14.0 if submerged else 0.0)) + bite_off
	if rolling:
		# 球体绕自身中心滚动
		var c := FEET + Vector2(0, -20)
		var rx := Transform2D(-position.x / 20.0, Vector2(sx, sy), 0.0, Vector2.ZERO)
		rx.origin = c - rx.basis_xform(c) + Vector2(0, hop_y)
		xf = rx
	draw_set_transform_matrix(xf)
	var moving := not eating and trap_t <= 0.0 and hold_t <= 0.0 and not dead
	var fr := 0
	var ef := -1
	if eating and hold_t <= 0.0 and G.spr_atk_frames(key) >= 4:
		ef = int(eat_ph * 8.0) % G.spr_atk_frames(key)
	if high:
		fr = int(t * 15.0)
	elif under or rolling:
		fr = 0
	elif flying or kind == "moth" and trap_t <= 0.0:
		fr = int(t * (12.0 if flying else 6.0))
	elif moving:
		fr = int(t * (15.0 if kind == "ant" or kind == "caterpillar_small" or kind == "tiger" or kind == "strider" else 12.0))
	G.draw_spr(self, key, fr, FEET, 1.0, tint, ef)
	if carry != "":
		G.draw_spr(self, carry, 0, FEET + G.spr_pt("thief", "carry", 0, -1, Vector2(14, -46)), 0.55)
	if kind == "medic" and heal_anim > 0.0:
		var k := 1.0 - heal_anim / 0.6
		draw_arc(Vector2(0, 30), 30.0 + k * 90.0, 0, TAU, 40, Color(0.5, 1.0, 0.6, 0.7 * (1.0 - k)), 4.0)
	if kind == "ladybug" and shield > 0.0 and shield_flash > 0.0:
		DU.ellipse(self, Vector2(-54, 14), 16, 26, Color(1, 1, 1, 0.55 * shield_flash / 0.12))
	if (kind == "tortoise" or kind == "dung") and shield > 0.0 and shield_flash > 0.0:
		var sc := Vector2(-6, 4) if kind == "tortoise" else Vector2(-56, 4)
		draw_circle(sc, 30.0, Color(1, 1, 1, 0.35 * shield_flash / 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_status(dm)
	if hp < max_hp and not dead and not is_boss() and not under and not cloaked and game != null:
		# 血条放在脚下，伤害数字往上飘，互不遮挡
		var bw := 40.0 * maxf(size_mul, 0.7)
		var by := FEET.y + 5.0
		draw_rect(Rect2(-bw / 2 - 1, by - 1, bw + 2, 6), Color(0.1, 0.05, 0.05, 0.6))
		draw_rect(Rect2(-bw / 2, by, bw * maxf(hp, 0.0) / max_hp, 4), Color(0.95, 0.3, 0.25))
		if max_shield > 1.0 and shield > 0.0:
			draw_rect(Rect2(-bw / 2, by + 5, bw * shield / max_shield, 3), Color(0.75, 0.9, 1.0))

# 各种状态的可读提示：减速、冰冻、缠住、燃烧、鼓舞、地下、潜水
func _draw_status(dm: float) -> void:
	var m := maxf(dm, 0.8)
	if slow_t > 0.0 and not dead and not under:
		var fa := clampf(slow_t / 0.6, 0.0, 1.0)
		DU.ellipse(self, FEET + Vector2(0, -2), 30.0 * m, 9.0 * m, Color(0.7, 0.92, 1.0, 0.35 * fa))
		var sp := pt("body") - position + Vector2(0, -28.0 * m)
		for i in 3:
			var an := float(i) * PI / 3.0 + t * 0.8
			var d := Vector2(cos(an), sin(an)) * 7.0
			draw_line(sp - d, sp + d, Color(0.85, 0.97, 1.0, 0.95 * fa), 2.0, true)
	if hold_t > 0.0 and hold_kind == "ice":
		var c := pt("body") - position
		var r := 34.0 * m
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r, 8), c + Vector2(-r * 0.6, -r), c + Vector2(r * 0.5, -r * 0.9), c + Vector2(r, 4), c + Vector2(r * 0.6, r * 0.6), c + Vector2(-r * 0.7, r * 0.6)]), Color(0.7, 0.9, 1.0, 0.35))
		draw_polyline(PackedVector2Array([c + Vector2(-r * 0.6, -r), c + Vector2(r * 0.5, -r * 0.9), c + Vector2(r, 4)]), Color(1, 1, 1, 0.8), 2.0)
	elif hold_t > 0.0 and hold_kind == "root":
		for i in 4:
			var x0 := -24.0 + float(i) * 16.0
			var hgt := 26.0 + sin(t * 3.0 + float(i)) * 4.0
			draw_polyline(PackedVector2Array([FEET + Vector2(x0, 0), FEET + Vector2(x0 + 6, -hgt * 0.5), FEET + Vector2(x0 - 2, -hgt)]), Color(0.45, 0.3, 0.15), 4.0, true)
			draw_polyline(PackedVector2Array([FEET + Vector2(x0, 0), FEET + Vector2(x0 + 6, -hgt * 0.5), FEET + Vector2(x0 - 2, -hgt)]), Color(0.65, 0.48, 0.28), 1.8, true)
	if burn_t > 0.0 and not dead:
		var b := pt("body") - position
		for i in 3:
			var ph := t * 6.0 + float(i) * 2.1
			var fp := b + Vector2(sin(ph) * 14.0, -10.0 - fmod(ph * 6.0, 26.0))
			draw_circle(fp, 4.0 - fmod(ph * 6.0, 26.0) / 9.0, Color(1.0, 0.55, 0.15, 0.8))
	if boost_t > 0.0 and not dead:
		var bp := FEET + Vector2(18, -6)
		for i in 2:
			draw_line(bp + Vector2(float(i) * 8.0, -float(i) * 6.0), bp + Vector2(16 + float(i) * 8.0, -float(i) * 6.0), Color(1.0, 0.85, 0.3, 0.8), 2.0)
	if under:
		var ua := 0.5 + 0.5 * sin(t * 5.0)
		draw_arc(FEET + Vector2(0, -6), 26.0 + ua * 4.0, PI * 1.05, PI * 1.95, 12, Color(0.4, 0.25, 0.12, 0.6), 3.0)
		for i in 3:
			var dx := -14.0 + float(i) * 14.0 + sin(t * 7.0 + float(i)) * 3.0
			draw_circle(FEET + Vector2(dx + 18.0, -4.0 - absf(sin(t * 6.0 + float(i) * 2.0)) * 10.0), 3.0, Color(0.45, 0.3, 0.15, 0.9))
	if submerged:
		for i in 3:
			var ph := fmod(t * 1.3 + float(i) * 0.33, 1.0)
			draw_arc(FEET + Vector2(-20.0 + float(i) * 18.0, -14.0 - ph * 30.0), 3.0 + ph * 2.0, 0, TAU, 10, Color(0.9, 0.97, 1.0, 0.8 * (1.0 - ph)), 1.5)
		DU.ellipse(self, FEET + Vector2(0, -4), 34, 8, Color(0.85, 0.95, 1.0, 0.25 + 0.1 * sin(t * 4.0)))
	if trap_t > 0.0:
		var c := Vector2(0, hop_y + 12.0)
		var r := 48.0 * maxf(size_mul, 0.8) * (1.0 + sin(t * 7.0) * 0.03)
		draw_circle(c, r, Color(0.65, 0.85, 1.0, 0.28))
		draw_arc(c, r, 0, TAU, 40, Color(0.85, 0.95, 1.0, 0.9), 2.5)
		draw_arc(c, r * 0.8, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.9), 4.0)
		draw_circle(c + Vector2(r * 0.45, r * 0.45), 4.0, Color(1, 0.85, 0.95, 0.7))
	if kind == "cicada" and skill_anim > 0.0:
		var k := 1.0 - skill_anim / 0.8
		for i in 3:
			draw_arc(FEET + Vector2(-30, -30), 20.0 + k * 90.0 + float(i) * 16.0, PI * 0.6, PI * 1.4, 16, Color(1.0, 0.95, 0.6, 0.6 * (1.0 - k)), 3.0)
	if kind == "cricket" and skill_anim > 0.0:
		var k := 1.0 - skill_anim / 0.6
		draw_arc(FEET + Vector2(0, -20), 30.0 + k * D.CRICKET_RANGE, 0, TAU, 40, Color(1.0, 0.85, 0.3, 0.5 * (1.0 - k)), 3.0)
