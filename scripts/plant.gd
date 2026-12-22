extends Node2D
# 原创植物（3D 模型渲染的精灵 + 代码特效）

const D = preload("res://scripts/data.gd")
const DU = preload("res://scripts/draw_util.gd")
const CB = preload("res://scripts/combat_banter.gd")

var kind := "dew"
var game = null
var row := 0
var col := 0
var hp := 300.0
var max_hp := 300.0
var rate := 1.0     # 升级带来的攻击/产出速度倍率
var tier := 0
var t := 0.0
var timer := 0.0
var icon := false
var flash := 0.0
var fuse := -1.0
var recoil := 0.0
var fire_t := -1.0     # 攻击动画：从发射帧开始计时（-1 = 没在播放）
var aiming := false    # 发射前的蓄力帧只在“马上要打”时播放
const ANTIC_T := 0.25  # 蓄力 3 帧 ≈ 0.25 秒
var glow := 0.0
var ghost := false
# 打击手感 / 新植物
var hurt_cd := 0.0
var sq := 0.0
var hit_anim := 0.0
var hit_phase := 0.0
var hit_style := ""
var banter_cd := 0.0
var banter_seen := false
var low_hp_banter_seen := false
const HIT_ANIM_DUR := 0.34
var webbed := 0.0
var lash_t := -1.0
var charge := 0.0
# 第三批植物
var arm_t := 0.0
var armed := false
var pulse := 0.0
var aura_t := 0.0
# v2.0 第四批植物
var buff := 1.0          # 鼓舞金盏的加速
var warm := false        # 炭火菊的暖意（不会被冻住）
var iced := 0.0          # 被寒潮 / 雪蛾冻住
var dazed := 0.0         # 被鸣蝉吵晕
var armor_hp := 0.0      # 藤编甲
var armor_max := 1.0
var grow_t := 0.0        # 萤光苔长大
var tick_t := 0.0
var mud_t := 0.0          # 被泥浆蠹减速
var regen_t := 0.0        # 铁木桩自回护甲
var chew_t := 0.0         # 夹子草咀嚼冷却
var nectar_glow := 0.0    # v2.4 黄金花蜜爆发光效
var nectar_buff := 0.0    # v2.4 花蜜爆发强化光环（攻速+45%）
var nectar_cast_t := -1.0 # v2.5.3 黄金花蜜施法三段动效（蓄力0.25s -> 释放0.30s -> 余韵0.60s）
var nectar_pose := "bloom"
var nectar_cast_col := Color(1.0, 0.88, 0.3)
const NECTAR_WINDUP := 0.25
const NECTAR_RELEASE := 0.30
const NECTAR_SETTLE := 0.60
const NECTAR_CAST_TOTAL := 1.15

func start_nectar_cast(pose: String, col: Color = Color(1.0, 0.88, 0.3)) -> void:
	nectar_pose = pose
	nectar_cast_t = 0.0
	nectar_cast_col = col
	nectar_glow = maxf(nectar_glow, 1.8)
	pulse = maxf(pulse, 0.65)

func setup(k: String) -> void:
	kind = k
	material = G.plant_skin_mat(k)   # v1.2 皮肤
	tier = G.upg_tier(k)
	rate = G.upg_rate(k)
	max_hp = float(D.PLANTS[k]["hp"]) * G.upg_hp(k)
	hp = max_hp
	t = randf() * 10.0
	match kind:
		"dew": timer = D.DEW_FIRST
		"chili": fuse = D.CHILI_FUSE
		"vine": timer = 0.4
		"bell": timer = 1.2
		"bubble": timer = 1.0
		"hive": timer = 2.5
		"berry": arm_t = D.BERRY_ARM
		"thistle": timer = 0.6
		"mint": timer = 0.3
		"aloe": timer = D.ALOE_RATE
		"reed": timer = 0.8
		"glow": timer = 0.6
		"twin": timer = D.TWIN_FIRST
		"cone": timer = 1.2
		"thump": timer = 1.0
		"honey": timer = D.HONEY_FIRST
		"moss": timer = D.MOSS_FIRST
		"crystal", "fan": fuse = 0.55
		"pome": timer = 1.5
		"prism": timer = 1.0
		"acorn": timer = 1.0
		"puffball": timer = 0.8
		"hyacinth": timer = 0.6
		"netfern": timer = 0.6
		"marigold": timer = 0.5
		"ember": timer = 0.8
		"snare": timer = 1.0
		"corona": timer = D.CORONA_CHARGE
		"burrking": timer = 0.5
		"sunbell": timer = 10.0
		"lotusbank": timer = 16.0
		"crossbow": timer = 0.7
		"piercer": timer = 1.1
		"ricochet": timer = 0.8
		"mortar": timer = 1.8
		"starflower": timer = 1.2
		"voltivy": timer = 1.2
		"gluepod": timer = 0.9
		"gustreed": timer = 1.4
		"charmorchid": timer = 1.6
		"frostbell": timer = 1.5
		"ironbark": regen_t = 12.0
		"shieldmoss": timer = 2.0
		"healbell": timer = 2.8
		"warhorn": timer = 0.5
		"snaptrap": timer = 0.4
		"popcorn": fuse = 0.5
		"coralspike": timer = 0.6
		"glowcap": timer = 0.8

func take_damage(d: float) -> void:
	if D.INSTANT.has(kind):
		return
	if armor_hp > 0.0:
		armor_hp -= d
		if hurt_cd <= 0.0:
			flash = 0.11
			sq = 0.65
			hit_anim = HIT_ANIM_DUR
			hit_phase = randf() * TAU
			hit_style = "armor"
			hurt_cd = 0.36
			if game != null:
				game.spawn_hit_debris(body_pos() + Vector2(10, -4), "armor", CB.plant_debris_color("armor"))
				game.try_spawn_banter(self, false)
		if armor_hp <= 0.0:
			armor_hp = 0.0
			if game != null:
				game.spawn_fx("leaves", position + Vector2(0, 20), Color(0.75, 0.55, 0.3))
				G.play("wilt", 0.1, 1.3)
		return
	hp -= d
	if hurt_cd <= 0.0:
		flash = 0.14
		sq = 1.15
		hit_anim = HIT_ANIM_DUR
		hit_phase = randf() * TAU
		hit_style = CB.plant_hit_style(kind)
		hurt_cd = 0.36
		if game != null and hp > 0.0:
			game.spawn_hit_debris(body_pos() + Vector2(10, -6), hit_style, CB.plant_debris_color(kind))
			game.try_spawn_banter(self, false)
	if hp <= 0.0 and game != null:
		game.remove_plant(self, true)

func web(dur: float) -> void:
	if D.INSTANT.has(kind):
		return
	webbed = dur

# 被寒潮 / 雪蛾冻住（炭火菊身边的不会）
func freeze(dur: float) -> bool:
	if D.INSTANT.has(kind) or warm or D.FLAT_PLANTS.has(kind):
		return false
	iced = maxf(iced, dur)
	return true

# 被鸣蝉吵晕
func daze(dur: float) -> void:
	if D.INSTANT.has(kind) or D.FLAT_PLANTS.has(kind):
		return
	dazed = maxf(dazed, dur)

func is_night_sleeper() -> bool:
	return D.NIGHT_ONLY.has(kind) and game != null and not game.is_night()

func _process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta)
	nectar_glow = maxf(0.0, nectar_glow - delta)
	nectar_buff = maxf(0.0, nectar_buff - delta)
	if nectar_cast_t >= 0.0:
		nectar_cast_t += delta
		if nectar_cast_t >= NECTAR_CAST_TOTAL:
			nectar_cast_t = -1.0
	hurt_cd = maxf(0.0, hurt_cd - delta)
	hit_anim = maxf(0.0, hit_anim - delta)
	banter_cd = maxf(0.0, banter_cd - delta)
	sq = maxf(0.0, sq - delta * 5.0)
	if recoil >= 1.0:
		fire_t = 0.0
	elif fire_t >= 0.0:
		fire_t += delta
		if fire_t > 0.7:
			fire_t = -1.0
	if lash_t >= 0.0 and fire_t < 0.0 and kind == "vine":
		fire_t = lash_t
	aiming = false
	if not icon and game != null and timer > 0.0 and timer < ANTIC_T and fire_t < 0.0:
		aiming = _has_target()
	recoil = maxf(0.0, recoil - delta * 4.0)
	pulse = maxf(0.0, pulse - delta)
	aura_t += delta
	mud_t = maxf(0.0, mud_t - delta)
	chew_t = maxf(0.0, chew_t - delta)
	if lash_t >= 0.0:
		lash_t += delta
		if lash_t > 0.32:
			lash_t = -1.0
	queue_redraw()
	if icon or game == null:
		return
	if webbed > 0.0:
		webbed -= delta
		return
	if iced > 0.0 or dazed > 0.0:
		iced = maxf(0.0, iced - delta)
		dazed = maxf(0.0, dazed - delta)
		return
	var ebuff := buff * (1.45 if nectar_buff > 0.0 else 1.0)
	match kind:
		"dew":
			timer -= delta * rate * ebuff
			glow = clampf(1.0 - timer / 2.0, 0.0, 1.0)
			if timer <= 0.0:
				timer = D.DEW_RATE
				recoil = 1.0
				game.spawn_dew(muzzle() + Vector2(randf_range(-6, 6), -4), D.DEW_VALUE, false, kind)
				G.play("dew_make", 0.3)
		"burr", "frost":
			timer -= delta * rate * ebuff
			if timer <= 0.0 and game.enemy_ahead(row, position.x):
				timer = D.SEED_RATE if kind == "burr" else D.ICE_RATE
				recoil = 1.0
				game.shoot(self, "seed" if kind == "burr" else "ice")
		"puff":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				var tgt = game.lob_target(row, position.x)
				if tgt != null:
					timer = D.PUFF_RATE
					recoil = 1.0
					game.lob(self, tgt)
		"chili":
			fuse -= delta
			if fuse <= 0.0:
				game.explode(self)
		"vine":
			timer -= delta * rate * ebuff
			if timer <= 0.0 and game.enemy_in_reach(row, position.x, game.CW * D.VINE_RANGE + 30.0):
				timer = D.VINE_RATE
				lash_t = 0.0
				game.vine_lash(self)
		"bell":
			timer -= delta * rate * ebuff
			charge = clampf(1.0 - timer / 0.8, 0.0, 1.0)
			if timer <= 0.0:
				var tgt = game.first_enemy_ahead(row, position.x)
				if tgt != null:
					timer = D.BELL_RATE
					recoil = 1.0
					game.chain_lightning(self, tgt)
				else:
					timer = 0.15
		"bubble":
			timer -= delta * rate * ebuff
			charge = clampf(1.0 - timer / 1.2, 0.0, 1.0)
			if timer <= 0.0:
				if game.first_enemy_ahead(row, position.x, true) != null:
					timer = D.BUBBLE_RATE
					recoil = 1.0
					game.shoot(self, "bubble")
				else:
					timer = 0.15
		"berry":
			if not armed:
				arm_t -= delta
				if arm_t <= 0.0:
					armed = true
					sq = 1.0
					G.play("berry_arm", 0.05)
					game.spawn_fx("dust", position + Vector2(0, 20))
			elif game.berry_check(self):
				game.berry_pop(self)
		"thistle":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				var air = game.air_target(row, position.x)
				if air != null:
					timer = D.THISTLE_RATE
					recoil = 1.0
					game.shoot_spine(self, air)
				elif game.enemy_ahead(row, position.x):
					timer = D.THISTLE_RATE
					recoil = 1.0
					game.shoot(self, "seed", D.THISTLE_DMG)
				else:
					timer = 0.15
		"mint":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				timer = 0.5
				if game.mint_aura(self):
					if pulse <= 0.0:
						G.play("mint", 1.5)
					pulse = maxf(pulse, 0.25)
		"aloe":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				timer = D.ALOE_RATE
				if game.aloe_heal(self):
					recoil = 1.0
					pulse = 0.6
		"reed":
			timer -= delta * rate * ebuff
			if timer <= 0.0 and game.enemy_ahead(row, position.x):
				timer = D.REED_RATE
				recoil = 1.0
				game.shoot(self, "needle", D.REED_DMG)
		"glow":
			if not game.is_night():
				return
			timer -= delta * rate * ebuff
			if timer <= 0.0 and game.enemy_in_reach(row, position.x, game.CW * D.GLOW_RANGE):
				timer = D.GLOW_RATE
				recoil = 1.0
				game.shoot(self, "spore", D.GLOW_DMG)
		"twin":
			timer -= delta * rate * ebuff
			glow = clampf(1.0 - timer / 2.0, 0.0, 1.0)
			if timer <= 0.0:
				timer = D.TWIN_RATE
				recoil = 1.0
				for i in 2:
					game.spawn_dew(muzzle() + Vector2(-16.0 + 32.0 * float(i), -4), D.DEW_VALUE, false, kind)
				G.play("dew_make", 0.3)
		"cone":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				var tgt = game.lob_target(row, position.x)
				if tgt != null:
					timer = D.CONE_RATE
					recoil = 1.0
					game.lob(self, tgt, "cone")
				else:
					timer = 0.15
		"thump":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				if game.thump_check(self):
					timer = D.THUMP_RATE
					recoil = 1.0
					sq = 1.0
					game.thump(self)
				else:
					timer = 0.2
		"honey":
			timer -= delta * rate * ebuff
			glow = clampf(1.0 - timer / 3.0, 0.0, 1.0)
			if timer <= 0.0:
				timer = D.HONEY_RATE
				recoil = 1.0
				game.spawn_dew(muzzle() + Vector2(0, -4), D.HONEY_VALUE, false, kind)
				if not game.demo and not game.autoplay:
					G.stat_add("honey")
				G.play("honey", 0.3)
		"moss":
			if is_night_sleeper():
				return
			grow_t += delta
			timer -= delta * rate * ebuff
			glow = clampf(1.0 - timer / 2.0, 0.0, 1.0)
			if timer <= 0.0:
				timer = D.MOSS_RATE
				recoil = 1.0
				game.spawn_dew(muzzle(), D.DEW_VALUE if grow_t >= D.MOSS_GROW else D.MOSS_SMALL, false, kind)
				G.play("moss", 0.3)
		"crystal", "fan":
			fuse -= delta
			if fuse <= 0.0:
				if kind == "crystal":
					game.freeze_all(self)
				else:
					game.blow(self)
		"pome", "acorn":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				var tgt = game.lob_target(row, position.x)
				if tgt != null:
					timer = D.POME_RATE if kind == "pome" else D.ACORN_RATE
					recoil = 1.0
					game.lob(self, tgt, kind)
				else:
					timer = 0.15
		"prism":
			timer -= delta * rate * ebuff
			charge = clampf(1.0 - timer / 0.8, 0.0, 1.0)
			if timer <= 0.0:
				if game.enemy_ahead(row, position.x):
					timer = D.PRISM_RATE
					recoil = 1.0
					game.prism_beam(self)
				else:
					timer = 0.15
		"puffball":
			if is_night_sleeper():
				return
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				if game.puff_cloud_check(self):
					timer = D.PUFFBALL_RATE
					recoil = 1.0
					game.puff_cloud(self)
				else:
					timer = 0.2
		"hyacinth":
			timer -= delta * rate * ebuff
			if timer <= 0.0 and game.first_enemy_ahead(row, position.x, false, true) != null:
				timer = D.HYACINTH_RATE
				recoil = 1.0
				game.shoot(self, "water", D.HYACINTH_DMG)
		"caltrop":
			if game.caltrop_check(self):
				game.caltrop_drag(self)
		"netfern":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				var air = game.air_target(row, position.x)
				if air != null:
					timer = D.NETFERN_RATE
					recoil = 1.0
					game.shoot_net(self, air)
				elif game.enemy_ahead(row, position.x):
					timer = D.NETFERN_RATE
					recoil = 1.0
					game.shoot(self, "seed", 10.0)
				else:
					timer = 0.15
		"marigold":
			timer -= delta
			if timer <= 0.0:
				timer = 1.0
				pulse = 0.4
		"nettle":
			tick_t -= delta
			if tick_t <= 0.0:
				tick_t = D.NETTLE_RATE
				if game.nettle_tick(self):
					pulse = 0.3
		"ember":
			timer -= delta * rate * ebuff
			if timer <= 0.0 and game.enemy_ahead(row, position.x):
				timer = D.EMBER_RATE
				recoil = 1.0
				game.shoot(self, "ember", D.EMBER_DMG)
		"snare":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				var tgt = game.snare_target(self)
				if tgt != null:
					timer = D.SNARE_RATE
					recoil = 1.0
					game.snare(self, tgt)
				else:
					timer = 0.2
		"corona":
			timer -= delta * rate * ebuff
			charge = clampf(1.0 - timer / D.CORONA_CHARGE, 0.0, 1.0)
			if timer <= 0.0:
				var tgt = game.lob_target(row, position.x)
				if tgt != null:
					timer = D.CORONA_CHARGE
					recoil = 1.0
					game.lob(self, tgt, "sun")
				else:
					timer = 0.1
		"burrking":
			timer -= delta * rate * ebuff
			if timer <= 0.0 and game.burrking_has_target(self):
				timer = D.SEED_RATE
				recoil = 1.0
				game.burrking_fire(self)
		"sunbell":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			glow = clampf(1.0 - timer / 2.5, 0.0, 1.0)
			if timer <= 0.0:
				timer = 18.0
				recoil = 1.0
				pulse = 0.6
				game.spawn_dew(muzzle() + Vector2(0, -6), 25, false, kind)
				G.play("dew_make", 0.3)
		"lotusbank":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			glow = clampf(1.0 - timer / 4.0, 0.0, 1.0)
			if timer <= 0.0:
				timer = 26.0
				recoil = 1.0
				for i in 3:
					game.spawn_dew(muzzle() + Vector2(-22.0 + 22.0 * float(i), -6), 25, false, kind)
				G.play("dew_make", 0.3)
		"crossbow":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0:
				if game.crossbow_has_target(self):
					timer = 1.55
					recoil = 1.0
					game.crossbow_fire(self)
				else:
					timer = 0.15
		"piercer":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0 and game.enemy_ahead(row, position.x):
				timer = 2.0
				recoil = 1.0
				game.shoot(self, "needle", 38.0)
		"ricochet":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0 and game.enemy_ahead(row, position.x):
				timer = 1.5
				recoil = 1.0
				game.shoot(self, "ricochet", 28.0)
		"mortar":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0:
				var tgt = game.farthest_enemy(row, position.x)
				if tgt != null:
					timer = 3.2
					recoil = 1.0
					game.lob(self, tgt, "mortar")
				else:
					timer = 0.2
		"starflower":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0:
				if game.bee_target(position) != null:
					timer = 1.9
					recoil = 1.0
					game.shoot_star(self)
				else:
					timer = 0.2
		"voltivy":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			charge = clampf(1.0 - timer / 0.9, 0.0, 1.0)
			if timer <= 0.0:
				var tgt = game.first_enemy_ahead(row, position.x)
				if tgt != null:
					timer = 2.1
					recoil = 1.0
					game.volt_chain(self, tgt)
				else:
					timer = 0.15
		"gluepod":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0 and game.enemy_ahead(row, position.x):
				timer = 2.2
				recoil = 1.0
				game.shoot(self, "glue", 18.0)
		"gustreed":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0:
				if game.gust_check(self):
					timer = 3.6
					recoil = 1.0
					pulse = 0.5
					game.gust_blast(self)
				else:
					timer = 0.2
		"charmorchid":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0 and game.enemy_in_reach(row, position.x, game.CW * 3.8):
				timer = 3.8
				recoil = 1.0
				pulse = 0.5
				game.charm_mist(self)
		"frostbell":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0:
				var tgt = game.lob_target(row, position.x)
				if tgt != null:
					timer = 2.9
					recoil = 1.0
					game.lob(self, tgt, "frostbell")
				else:
					timer = 0.15
		"ironbark":
			regen_t -= delta
			if regen_t <= 0.0:
				regen_t = 12.0
				if armor_hp < 400.0:
					armor_max = 400.0
					armor_hp = 400.0
					pulse = 0.5
		"shieldmoss":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				timer = 8.0
				recoil = 1.0
				pulse = 0.6
				game.shieldmoss_cast(self)
		"healbell":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				timer = 3.4
				if game.healbell_pulse(self):
					recoil = 1.0
					pulse = 0.6
		"warhorn":
			timer -= delta
			if timer <= 0.0:
				timer = 1.0
				pulse = 0.45
		"snaptrap":
			if chew_t <= 0.0:
				timer -= delta * rate * ebuff
				if timer <= 0.0:
					if game.snaptrap_bite(self):
						chew_t = 12.0
						recoil = 1.0
						sq = 1.0
					else:
						timer = 0.15
		"popcorn":
			fuse -= delta
			if fuse <= 0.0:
				game.popcorn_burst(self)
		"coralspike":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0 and game.first_enemy_ahead(row, position.x, false, true) != null:
				timer = 1.25
				recoil = 1.0
				game.shoot(self, "water", 18.0)
				game.shoot(self, "water", 18.0)
		"glowcap":
			timer -= delta * rate * ebuff * (0.55 if mud_t > 0.0 else 1.0)
			if timer <= 0.0 and game.enemy_ahead(row, position.x):
				timer = 1.85
				recoil = 1.0
				game.shoot(self, "needle", 24.0)
		"hive":
			timer -= delta * rate * ebuff
			if timer <= 0.0:
				if game.bee_target(position) != null:
					timer = D.HIVE_RATE
					recoil = 1.0
					game.release_bees(self)
				else:
					timer = 0.3


const FEET := Vector2(0, 40)
# 各植物特效挂点（相对节点原点；脚下接地点在 FEET）
const HEAD := {"dew": Vector2(0, -12), "burr": Vector2(4, -20), "shell": Vector2(0, 0), "frost": Vector2(0, -26),
	"chili": Vector2(0, 22), "puff": Vector2(4, -26), "vine": Vector2(-2, -22), "bell": Vector2(0, -16),
	"bubble": Vector2(0, 6), "hive": Vector2(0, -24), "bamboo": Vector2(0, -30), "berry": Vector2(0, 14), "thistle": Vector2(0, -20),
	"mint": Vector2(0, -6), "aloe": Vector2(0, 2), "reed": Vector2(0, -14), "glow": Vector2(0, -12), "twin": Vector2(0, -10),
	"cone": Vector2(-8, -22), "thump": Vector2(0, -8)}
const MUZZLE := {"burr": Vector2(32, -22), "frost": Vector2(26, -26), "bubble": Vector2(30, 2), "puff": Vector2(14, -34),
	"thistle": Vector2(4, -36), "reed": Vector2(40, -26), "glow": Vector2(16, -8), "cone": Vector2(-10, -40)}

# 发射口：取 3D 模型上对应部件（炮口/嘴/铃铛/蜂巢口/花心……）在“发射帧”(攻击帧 1) 的投影位置
func muzzle() -> Vector2:
	var p := G.spr_pt(kind, "muzzle", 0, G.FIRE_FRAME)
	if p != Vector2.INF:
		return position + FEET + p
	return position + MUZZLE.get(kind, Vector2(28, -12))

# 身体中心（蜘蛛网、治疗特效的落点）
func body_pos() -> Vector2:
	var p := G.spr_pt(kind, "body", 0, -1, Vector2(0, -40))
	return position + FEET + p

func head_pos() -> Vector2:
	return position + HEAD.get(kind, Vector2(0, -10))

const PRE_SHOT := ["burr", "frost", "puff", "thistle", "reed", "cone"]

# 发射前是否有目标（决定要不要播放蓄力帧）
func _has_target() -> bool:
	match kind:
		"burr", "frost", "reed", "thistle":
			return game.enemy_ahead(row, position.x) or (kind == "thistle" and game.air_target(row, position.x) != null)
		"puff", "cone", "bell":
			return game.lob_target(row, position.x) != null
		"bubble":
			return game.first_enemy_ahead(row, position.x, true) != null
		"vine":
			return game.enemy_in_reach(row, position.x, game.CW * D.VINE_RANGE + 30.0)
		"glow":
			return game.is_night() and game.enemy_in_reach(row, position.x, game.CW * D.GLOW_RANGE)
		"thump":
			return game.thump_check(self)
		"dew", "twin", "hive", "honey", "moss", "marigold", "corona":
			return true
		"pome", "acorn", "prism", "ember", "burrking":
			return game.first_enemy_ahead(row, position.x) != null
		"hyacinth":
			return game.first_enemy_ahead(row, position.x, false, true) != null
		"netfern":
			return game.air_target(row, position.x) != null or game.enemy_ahead(row, position.x)
		"puffball":
			return game.is_night() and game.puff_cloud_check(self)
		"snare":
			return game.snare_target(self) != null
		"sunbell", "lotusbank", "shieldmoss", "healbell", "warhorn":
			return true
		"crossbow":
			return game.crossbow_has_target(self)
		"piercer", "ricochet", "voltivy", "gluepod", "glowcap":
			return game.enemy_ahead(row, position.x)
		"mortar", "frostbell":
			return game.lob_target(row, position.x) != null
		"starflower":
			return game.bee_target(position) != null
		"gustreed":
			return game.gust_check(self)
		"charmorchid":
			return game.enemy_in_reach(row, position.x, game.CW * 3.8)
		"coralspike":
			return game.first_enemy_ahead(row, position.x, false, true) != null
	return false

# 当前该用哪张攻击帧（-1 = 待机循环）：8 帧攻击动画按 12 帧/秒逐帧播放
func _atk_frame() -> int:
	if icon:
		return -1
	var n := G.spr_atk_frames(kind)
	if n < 8:
		return -1
	if (kind == "glow" or kind == "moss" or kind == "puffball") and game != null and not game.is_night():
		return -1
	if recoil >= 1.0:
		return G.FIRE_FRAME
	if fire_t >= 0.0:
		var f := G.FIRE_FRAME + int(fire_t * G.ANIM_FPS)
		return f if f < n else -1
	if aiming:
		return clampi(int((1.0 - timer / ANTIC_T) * float(G.FIRE_FRAME)), 0, G.FIRE_FRAME - 1)
	return -1

func _draw() -> void:
	var base_mod := Color(1, 1, 1, 0.5 if ghost else 1.0)
	if iced > 0.0:
		base_mod = Color(0.7, 0.85, 1.25, base_mod.a)
	elif webbed > 0.0:
		base_mod = Color(0.75, 0.75, 0.8, base_mod.a)
	if flash > 0.0:
		var fk := clampf(flash / 0.14, 0.0, 1.0)
		var fc: Color = CB.plant_hit_flash_color("armor" if hit_style == "armor" else kind)
		modulate = Color(lerpf(base_mod.r, fc.r, fk), lerpf(base_mod.g, fc.g, fk), lerpf(base_mod.b, fc.b, fk), base_mod.a)
	else:
		modulate = base_mod
	var w := G.spr_width(kind)
	if not icon:
		G.draw_shadow(self, FEET + Vector2(2, -1), w * 0.42, w * 0.13, 0.42)
		if nectar_buff > 0.0 or nectar_glow > 0.0:
			var ga := clampf(maxf(nectar_glow, 0.55), 0.0, 1.0)
			DU.ellipse(self, FEET + Vector2(0, -2), w * 0.48 + sin(t * 9.0) * 3.0, w * 0.18, Color(1.0, 0.86, 0.25, 0.38 * ga))
			if nectar_glow > 0.0:
				draw_circle(Vector2(0, -18), 32.0 + (1.6 - nectar_glow) * 20.0, Color(1.0, 0.9, 0.35, 0.22 * clampf(nectar_glow, 0.0, 1.0)))
		for j in tier:
			var c := FEET + Vector2(-float(tier - 1) * 7.0 + j * 14.0, 8.0)
			draw_circle(c, 5.5, Color(0.45, 0.25, 0.05, 0.8))
			draw_circle(c, 4.0, Color(1.0, 0.85, 0.25))
	# 播放攻击帧时不再叠加代码里的挤压拉伸（帧里已经有蓄力/后坐动作）
	var af := _atk_frame()
	var sqk := 0.0 if af >= 0 else sq
	var sx := 1.0 + 0.12 * sqk
	var sy := 1.0 - 0.12 * sqk
	var mod := Color.WHITE
	if kind == "berry" and not armed and not icon and not ghost:
		# 还没就绪：半埋在土里，颜色暗一些
		sy *= 0.72
		mod = Color(0.62, 0.55, 0.55)
	if (kind == "glow" or kind == "moss" or kind == "puffball") and not icon and game != null and not game.is_night():
		mod = Color(0.65, 0.65, 0.78)
	if kind == "moss" and not icon and grow_t < D.MOSS_GROW:
		sx *= 0.8
		sy *= 0.8
	if D.INSTANT.has(kind) and kind != "chili" and fuse >= 0.0 and not icon:
		var swell2 := 1.0 + (0.55 - fuse) * 0.7
		sx *= swell2
		sy *= swell2
	if kind == "chili" and fuse >= 0.0 and not icon:
		var swell := 1.0 + (D.CHILI_FUSE - fuse) * 0.45 + sin(t * 40.0) * 0.04
		sx *= swell
		sy *= swell
		if int(t * 12.0) % 2 == 0:
			mod = Color(1.6, 1.0, 0.55)
	var c_rot := 0.0
	var c_off := Vector2.ZERO
	if nectar_cast_t >= 0.0 and not icon:
		var ct := nectar_cast_t
		var wu := clampf(ct / NECTAR_WINDUP, 0.0, 1.0)
		var r := clampf((ct - NECTAR_WINDUP) / NECTAR_RELEASE, 0.0, 1.0)
		var s := clampf((ct - NECTAR_WINDUP - NECTAR_RELEASE) / NECTAR_SETTLE, 0.0, 1.0)
		var in_w := ct < NECTAR_WINDUP
		var in_r := ct >= NECTAR_WINDUP and ct < NECTAR_WINDUP + NECTAR_RELEASE
		var s_env := (1.0 - s) * (1.0 - s)
		var c_sx := 1.0
		var c_sy := 1.0
		match nectar_pose:
			"bloom":
				if in_w:
					c_sx = lerpf(1.0, 0.88, wu); c_sy = lerpf(1.0, 0.90, wu); c_off.y = 4.0 * wu
				elif in_r:
					var pk := sin(r * PI)
					c_sx = 1.0 + 0.30 * pk; c_sy = 1.0 + 0.18 * pk; c_off.y = -10.0 * pk
				else:
					var wb := sin(s * TAU * 1.5) * 0.08 * s_env
					c_sx = 1.0 + wb; c_sy = 1.0 - wb * 0.6
			"recoil":
				if in_w:
					c_off.x = -6.0 * wu; c_rot = -0.10 * wu; c_sx = 1.0 - 0.10 * wu; c_sy = 1.0 + 0.08 * wu
				elif in_r:
					if r < 0.35:
						var f := r / 0.35
						c_off.x = lerpf(-6.0, 11.0, f); c_rot = lerpf(-0.10, 0.12, f); c_sx = 1.0 + 0.22 * f; c_sy = 1.0 - 0.12 * f
					else:
						var b := (r - 0.35) / 0.65
						var kb := sin(b * PI)
						c_off.x = lerpf(11.0, -14.0, b); c_rot = -0.22 * kb; c_sx = 1.0 - 0.16 * kb; c_sy = 1.0 + 0.16 * kb
				else:
					c_off.x = -14.0 * s_env * cos(s * PI * 1.5); c_rot = -0.12 * s_env
			"spin":
				if in_w:
					c_rot = -0.35 * wu; c_sy = 1.0 - 0.12 * wu; c_sx = 1.0 + 0.10 * wu
				elif in_r:
					c_rot = -0.35 + (TAU + 0.35) * r; c_off.y = -14.0 * sin(r * PI)
					c_sx = 1.0 + 0.14 * sin(r * PI); c_sy = 1.0 + 0.14 * sin(r * PI)
				else:
					c_rot = sin(s * PI * 2.0) * 0.18 * s_env
			"stomp":
				if in_w:
					c_sy = lerpf(1.0, 0.76, wu); c_sx = lerpf(1.0, 1.20, wu); c_off.y = 4.0 * wu
				elif in_r:
					if r < 0.55:
						var j := sin((r / 0.55) * PI)
						c_off.y = -34.0 * j; c_sy = 1.0 + 0.22 * j; c_sx = 1.0 - 0.12 * j
					else:
						var sm := sin(((r - 0.55) / 0.45) * PI)
						c_off.y = 5.0 * sm; c_sy = 1.0 - 0.28 * sm; c_sx = 1.0 + 0.30 * sm
				else:
					var bnc := sin(s * TAU * 1.5) * 0.12 * s_env
					c_sy = 1.0 - bnc; c_sx = 1.0 + bnc
			"sway":
				if in_w:
					c_rot = -0.24 * wu; c_off.y = -3.0 * wu
				elif in_r:
					c_rot = sin(r * TAU * 2.2) * 0.34; c_off.y = -8.0 * sin(r * PI); c_sx = 1.0 + 0.10 * sin(r * PI)
				else:
					c_rot = sin(s * TAU * 1.8) * 0.20 * s_env
			"swell":
				if in_w:
					var tr := sin(ct * 48.0) * 0.035 * wu
					c_sx = 1.0 + 0.26 * wu + tr; c_sy = 1.0 + 0.24 * wu - tr
				elif in_r:
					var pk := sin(r * PI)
					c_sx = 1.0 + 0.36 * pk - 0.12 * (1.0 - pk); c_sy = 1.0 + 0.32 * pk - 0.10 * (1.0 - pk)
				else:
					var jly := sin(s * TAU * 2.0) * 0.14 * s_env
					c_sx = 1.0 + jly; c_sy = 1.0 - jly * 0.85
			"crouch":
				if in_w:
					c_sy = lerpf(1.0, 0.72, wu); c_sx = lerpf(1.0, 1.24, wu); c_off.y = 5.0 * wu
				elif in_r:
					var pk := sin(r * PI)
					c_sy = 1.0 + 0.34 * pk; c_sx = 1.0 - 0.16 * pk; c_off.y = -20.0 * pk
				else:
					var sp := sin(s * TAU * 1.5) * 0.10 * s_env
					c_sy = 1.0 + sp; c_sx = 1.0 - sp
			"lunge":
				if in_w:
					c_off.x = -12.0 * wu; c_rot = -0.16 * wu; c_sx = 1.0 - 0.10 * wu
				elif in_r:
					var pk := sin(r * PI)
					c_off.x = 22.0 * pk; c_rot = 0.24 * pk; c_sx = 1.0 + 0.22 * pk; c_sy = 1.0 - 0.10 * pk
				else:
					c_off.x = 8.0 * s_env * cos(s * PI); c_rot = 0.08 * s_env
			"float":
				if in_w:
					c_off.y = -10.0 * wu; c_sy = 1.0 + 0.08 * wu
				elif in_r:
					c_off.y = -24.0 - 4.0 * sin(r * TAU); c_rot = sin(r * TAU) * 0.14; c_sx = 1.0 + 0.10 * sin(r * PI)
				else:
					c_off.y = -24.0 * s_env; c_rot = sin(s * PI) * 0.06 * s_env
			"root":
				if in_w:
					c_off.y = 6.0 * wu; c_sy = lerpf(1.0, 0.84, wu); c_sx = lerpf(1.0, 1.16, wu)
				elif in_r:
					var pk := sin(r * PI)
					c_off.x = sin(ct * 55.0) * 3.0 * pk; c_sx = 1.0 + 0.26 * pk; c_sy = 1.0 + 0.08 * pk
				else:
					c_sx = 1.0 + 0.10 * s_env; c_off.y = 2.0 * s_env
		sx *= c_sx
		sy *= c_sy
		# 蓄力与爆发期的植物本色充能光晕
		var cast_a := (wu * 0.55 if in_w else (0.75 * sin(r * PI) + 0.2 if in_r else 0.35 * s_env))
		draw_circle(Vector2(0, -18) + c_off, 28.0 + 18.0 * cast_a, Color(nectar_cast_col.r, nectar_cast_col.g, nectar_cast_col.b, 0.28 * cast_a))
	if hit_anim > 0.0 and not icon:
		# 6 类植物差异化受击动作：纯视觉偏移叠加，结束后精确归零不漂移格位
		var hp_k := 1.0 - hit_anim / HIT_ANIM_DUR
		var env := (1.0 - hp_k) * (1.0 - hp_k)
		var snap := sin(minf(hp_k * 2.6, 1.0) * PI)
		var h_off := Vector2.ZERO
		var h_rot := 0.0
		var h_sx := 1.0
		var h_sy := 1.0
		match hit_style:
			"armor":
				# 沉稳微震 + 硬朗压实回弹
				h_off.x = sin(hp_k * TAU * 4.5 + hit_phase) * 3.2 * env - 2.2 * snap
				h_rot = -0.045 * snap + sin(hp_k * TAU * 3.5) * 0.02 * env
				h_sx = 1.0 + 0.08 * snap
				h_sy = 1.0 - 0.07 * snap
			"frost":
				# 寒霜高频细颤
				h_off.x = sin(hp_k * TAU * 7.0 + hit_phase) * 4.8 * env - 3.0 * snap
				h_off.y = cos(hp_k * TAU * 6.0) * 1.8 * env
				h_rot = -0.09 * snap + sin(hp_k * TAU * 6.0) * 0.045 * env
				h_sx = 1.0 + 0.09 * snap
				h_sy = 1.0 - 0.09 * snap
			"fire":
				# 暴躁大幅晃动 + 膨胀脉冲
				h_off.x = sin(hp_k * TAU * 4.0 + hit_phase) * 5.8 * env - 4.0 * snap
				h_off.y = -5.5 * snap
				h_rot = -0.15 * snap + sin(hp_k * TAU * 3.0) * 0.10 * env
				h_sx = 1.0 + 0.16 * snap
				h_sy = 1.0 + 0.08 * snap - 0.12 * env * sin(hp_k * TAU * 2.0)
			"electric":
				# 高频电震抖动
				h_off.x = sin(hp_k * TAU * 9.5 + hit_phase) * 5.6 * env - 2.5 * snap
				h_off.y = sin(hp_k * TAU * 8.0 + 1.1) * 3.2 * env
				h_rot = sin(hp_k * TAU * 7.5) * 0.11 * env - 0.07 * snap
				h_sx = 1.0 + 0.10 * sin(hp_k * TAU * 5.0) * env
				h_sy = 1.0 - 0.10 * sin(hp_k * TAU * 5.0) * env
			"water":
				# Q弹大幅果冻摇晃 + 压扁回弹
				var jly := sin(hp_k * TAU * 2.6) * env
				h_off.x = -5.5 * snap + jly * 4.0
				h_off.y = 3.5 * snap - absf(jly) * 2.0
				h_rot = -0.18 * snap + jly * 0.12
				h_sx = 1.0 + 0.22 * snap - 0.11 * jly
				h_sy = 1.0 - 0.20 * snap + 0.11 * jly
			_:
				# 弹性向后仰倾 + 横向微颤抖 + 纵向压扁回弹
				h_off.x = -6.0 * snap + sin(hp_k * TAU * 5.0 + hit_phase) * 3.8 * env
				h_off.y = 2.5 * snap
				h_rot = -0.17 * snap + sin(hp_k * TAU * 3.0) * 0.07 * env
				h_sx = 1.0 + 0.16 * snap
				h_sy = 1.0 - 0.15 * snap
		c_off += h_off
		c_rot += h_rot
		sx *= h_sx
		sy *= h_sy
	var xf := Transform2D(c_rot, Vector2(sx, sy), 0.0, Vector2.ZERO)
	xf.origin = FEET - xf.basis_xform(FEET) + c_off
	draw_set_transform_matrix(xf)
	var h: Vector2 = HEAD.get(kind, Vector2(0, -10))
	# 身后的光晕
	if kind == "dew" and glow > 0.0:
		draw_circle(h, 30 + glow * 8.0, Color(0.6, 0.9, 1.0, 0.28 * glow))
	if (kind == "twin") and glow > 0.0:
		draw_circle(h, 34 + glow * 8.0, Color(1.0, 0.9, 0.5, 0.25 * glow))
	if kind == "mint" and not icon and game != null:
		var rr := 70.0 + sin(aura_t * 2.0) * 6.0
		DU.ellipse(self, FEET + Vector2(0, -4), rr * 1.9, rr * 0.75, Color(0.6, 1.0, 0.9, 0.08 + pulse * 0.25))
	if kind == "aloe" and pulse > 0.0:
		var k := 1.0 - pulse / 0.6
		DU.ellipse(self, FEET + Vector2(0, -6), 40.0 + k * 110.0, 16.0 + k * 50.0, Color(0.5, 1.0, 0.55, 0.35 * (1.0 - k)))
	if (kind == "honey" or kind == "moss") and glow > 0.0:
		draw_circle(h, 30 + glow * 8.0, Color(1.0, 0.8, 0.35, 0.25 * glow))
	if kind == "lantern" and not icon:
		var lr := 1.0 + sin(aura_t * 2.0) * 0.05
		DU.ellipse(self, FEET + Vector2(0, -10), 150.0 * lr, 70.0 * lr, Color(1.0, 0.75, 0.35, 0.07))
		draw_circle(h, 34.0 * lr, Color(1.0, 0.7, 0.3, 0.18))
	if kind == "marigold" and not icon and game != null:
		DU.ellipse(self, FEET + Vector2(0, -4), 150.0, 60.0, Color(1.0, 0.65, 0.2, 0.05 + pulse * 0.12))
	if kind == "ember" and not icon and game != null:
		DU.ellipse(self, FEET + Vector2(0, -4), 140.0, 56.0, Color(1.0, 0.45, 0.15, 0.06 + 0.02 * sin(aura_t * 3.0)))
	if kind == "corona" and charge > 0.0 and not icon:
		var cp: Vector2 = muzzle() - position
		draw_circle(cp, 10.0 + charge * 22.0, Color(1.0, 0.8, 0.3, 0.15 + 0.25 * charge))
	if (kind == "prism") and charge > 0.3 and not icon:
		draw_circle(muzzle() - position, 8.0 + charge * 8.0, Color(1, 1, 1, 0.3 * charge))
	if kind == "bell" and charge > 0.2:
		draw_circle(h, 30.0 + charge * 8.0, Color(0.6, 0.8, 1.0, 0.2 * charge))
	# 藤编甲的护栏：后半圈先画，压在植物身后
	if armor_hp > 0.0 and not icon:
		_draw_armor_fence(true)
	if af >= 0:
		G.draw_spr(self, kind, 0, FEET, 1.0, mod, af)
	else:
		# Blender 待机动画（摇摆 + 叶片/花瓣摆动），12 帧/秒逐帧循环
		G.draw_spr_loop(self, kind, t * G.ANIM_FPS, FEET, 1.0, mod)
	# 藤编甲套在外面：放大的藤编护栏前半圈，围在植物身前（不遮住植物的脸）
	if armor_hp > 0.0 and not icon:
		_draw_armor_fence(false)
	# 冻住 / 吵晕 的提示
	if iced > 0.0 and not icon:
		var ib := FEET + Vector2(0, -36)
		draw_colored_polygon(PackedVector2Array([ib + Vector2(-34, 30), ib + Vector2(-26, -26), ib + Vector2(20, -34), ib + Vector2(34, 22), ib + Vector2(0, 36)]), Color(0.75, 0.92, 1.0, 0.35))
		draw_polyline(PackedVector2Array([ib + Vector2(-26, -26), ib + Vector2(20, -34), ib + Vector2(34, 22)]), Color(1, 1, 1, 0.85), 2.0)
	if dazed > 0.0 and not icon:
		for i in 3:
			var a := t * 5.0 + float(i) * TAU / 3.0
			var sp := h + Vector2(cos(a) * 22.0, -30.0 + sin(a) * 6.0)
			DU.star(self, sp, 6.0, 2.5, 5, Color(1.0, 0.95, 0.4))
	# 身前的特效
	match kind:
		"shell":
			_draw_cracks(h)
		"bell":
			if (charge > 0.5 or recoil > 0.3) and not icon:
				for i in 3:
					var a := t * 9.0 + float(i) * TAU / 3.0
					var p0 := h + Vector2(cos(a), sin(a)) * 24.0
					draw_polyline(PackedVector2Array([p0, p0 + Vector2(5, -4), p0 + Vector2(2, 3), p0 + Vector2(8, 0)]), Color(1.0, 0.95, 0.5, 0.9), 2.0)
		"bubble":
			if not icon:
				var br := 3.0 + charge * 9.0 - recoil * 8.0
				if br > 2.0:
					var mp: Vector2 = muzzle() - position
					draw_circle(mp, br, Color(0.7, 0.9, 1.0, 0.45))
					draw_arc(mp, br, 0, TAU, 16, Color(0.9, 0.97, 1.0, 0.9), 1.5)
		"vine":
			if lash_t >= 0.0 and not icon:
				_draw_lash(muzzle() - position)
		"berry":
			if armed and not icon:
				# 已就绪：引信处明亮闪烁 + 脚下红色警示圈，一眼能看出“踩上去会爆”
				var gl := 0.5 + 0.5 * sin(t * 6.0)
				var fp := muzzle() - position
				draw_circle(fp, 10.0 + gl * 7.0, Color(1.0, 0.55, 0.15, 0.25 + gl * 0.3))
				draw_circle(fp, 5.0 + gl * 2.0, Color(1.0, 0.95, 0.6, 0.9))
				draw_arc(FEET + Vector2(0, -4), 30.0 + gl * 6.0, 0, TAU, 32, Color(1.0, 0.4, 0.2, 0.55 - gl * 0.3), 3.0)
			elif not icon and not ghost:
				var k := 1.0 - arm_t / D.BERRY_ARM
				draw_arc(Vector2(0, 52), 16, -PI * 0.5, -PI * 0.5 + TAU * k, 24, Color(1, 0.85, 0.4, 0.9), 3.0)
		"glow":
			if not icon and game != null and not game.is_night():
				var zz := fmod(t, 2.0)
				draw_string(G.font_bold, Vector2(16 + zz * 6.0, -30 - zz * 10.0), "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, 16 + int(zz * 4.0), Color(0.85, 0.9, 1.0, 1.0 - zz * 0.45))
				draw_string(G.font_bold, Vector2(6, -18), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.9, 1.0, 0.7))
			elif not icon:
				draw_circle(Vector2(0, -16), 34, Color(0.5, 0.75, 1.0, 0.12 + 0.05 * sin(t * 3.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if webbed > 0.0:
		_draw_web()
	# 受伤的植物：脚下显示血条；血量很低时红色闪烁警告
	if not icon and not ghost and game != null and hp < max_hp and kind != "chili":
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		var bw := 44.0
		var by := FEET.y + 4.0
		draw_rect(Rect2(-bw / 2 - 1, by - 1, bw + 2, 7), Color(0.1, 0.08, 0.05, 0.65))
		var hc := Color(0.45, 0.85, 0.3) if ratio > 0.5 else (Color(1.0, 0.8, 0.25) if ratio > 0.25 else Color(1.0, 0.3, 0.25))
		draw_rect(Rect2(-bw / 2, by, bw * ratio, 5), hc)
		if ratio <= 0.25:
			var bl := 0.5 + 0.5 * sin(t * 9.0)
			draw_arc(FEET + Vector2(0, -6), 34.0, 0, TAU, 32, Color(1.0, 0.25, 0.2, 0.35 + 0.4 * bl), 3.0)
			draw_string(G.font_bold, Vector2(18, -44), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.3, 0.25, 0.6 + 0.4 * bl))

# 植物套上护甲（藤编甲，或石壳瓜的黄金花蜜“黄金玄武圣甲”）时的围栏：
# 原来直接把藤编甲精灵整张画在植物身前，会遮住植物的样子，也没有“包围”的层次感。
# 这里把同一张藤编甲放大，以围栏左右两侧最宽处（贴图 y≈138）为界拆成后半圈 / 前半圈：
# 后半圈画在植物身后，前半圈画在身前，左右两侧自然闭合，底部着地。
# 石壳瓜沿用 v2.5.1 已确认的参数；其他植物体型略小，围栏稍窄、稍矮一些。
const SHELL_FENCE_SX := 1.6
const SHELL_FENCE_SY := 1.8
const SHELL_FENCE_OFS := Vector2(0, -16)
const ARMOR_FENCE_SX := 1.45
const ARMOR_FENCE_SY := 1.6
const ARMOR_FENCE_OFS := Vector2(0, -14)
const ARMOR_FENCE_SPLIT := 138.0

func _draw_armor_fence(back: bool) -> void:
	var tex: Texture2D = G.spr_tex("armor", 0)
	if tex == null:
		return
	var am := Color(1, 1, 1, 1) if armor_hp > armor_max * 0.4 else Color(0.85, 0.75, 0.65, 1)
	var fsx := SHELL_FENCE_SX if kind == "shell" else ARMOR_FENCE_SX
	var fsy := SHELL_FENCE_SY if kind == "shell" else ARMOR_FENCE_SY
	var fofs := SHELL_FENCE_OFS if kind == "shell" else ARMOR_FENCE_OFS
	var kx := G.SPR_SCALE * fsx
	var ky := G.SPR_SCALE * fsy
	var anchor := Vector2(155.0, 166.4)
	var tsize := tex.get_size()
	var origin := FEET + fofs - anchor * Vector2(kx, ky)
	var split := minf(ARMOR_FENCE_SPLIT, tsize.y)
	if back:
		draw_texture_rect_region(tex, Rect2(origin, Vector2(tsize.x * kx, split * ky)), Rect2(0, 0, tsize.x, split), am)
	else:
		var dst := Rect2(origin + Vector2(0, split * ky), Vector2(tsize.x * kx, (tsize.y - split) * ky))
		draw_texture_rect_region(tex, dst, Rect2(0, split, tsize.x, tsize.y - split), am)

func _draw_cracks(h: Vector2) -> void:
	var ratio := hp / max_hp
	var crack := Color(0.18, 0.16, 0.13)
	if ratio < 0.66:
		draw_polyline(PackedVector2Array([h + Vector2(-26, -26), h + Vector2(-16, -14), h + Vector2(-24, -2), h + Vector2(-14, 8)]), crack, 2.5)
	if ratio < 0.33:
		draw_polyline(PackedVector2Array([h + Vector2(26, -22), h + Vector2(16, -8), h + Vector2(28, 4), h + Vector2(18, 18)]), crack, 2.5)
		draw_polyline(PackedVector2Array([h + Vector2(-4, 14), h + Vector2(4, 22), h + Vector2(-6, 28)]), crack, 2.5)

func _draw_lash(base: Vector2) -> void:
	var green := Color(0.28, 0.6, 0.25)
	var k := clampf(lash_t / 0.32, 0.0, 1.0)
	var reach := sin(minf(k * 1.6, 1.0) * PI * 0.5) * (1.0 - maxf(0.0, k - 0.6) / 0.4) * 215.0
	var pts := PackedVector2Array()
	for i in 16:
		var u := float(i) / 15.0
		pts.append(base + Vector2(u * reach, sin(u * 9.0 - k * 14.0) * 8.0 * u - sin(u * PI) * 16.0 * (1.0 - k) + u * 20.0))
	draw_polyline(pts, green.darkened(0.25), 7.0, true)
	draw_polyline(pts, green.lightened(0.2), 3.5, true)
	for i in range(2, 16, 3):
		draw_line(pts[i], pts[i] + Vector2(-3, -6), Color(0.85, 0.85, 0.5), 2.0)
	var tip: Vector2 = pts[15]
	DU.ellipse(self, tip, 11, 6, Color(0.45, 0.8, 0.3), 0.4)
	if k < 0.7:
		draw_arc(tip, 16.0, -1.2, 1.2, 10, Color(1, 1, 0.8, 0.8 * (1.0 - k)), 3.0)

func _draw_web() -> void:
	var c := Vector2(0, 2)
	var a0 := 0.3
	var wc := Color(1, 1, 1, 0.85 * minf(1.0, webbed * 2.0))
	var rings := [16.0, 30.0, 44.0]
	for i in 8:
		var a := a0 + TAU * float(i) / 8.0
		draw_line(c, c + Vector2(cos(a), sin(a)) * 48.0, wc, 1.5)
	for r in rings:
		var pts := PackedVector2Array()
		for i in 9:
			var a := a0 + TAU * float(i) / 8.0
			var rr: float = r * (0.92 if i % 2 == 0 else 1.0)
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_polyline(pts, wc, 1.5)
	draw_circle(c + Vector2(30, -26), 3, Color(1, 1, 1, 0.9))

# 晨露花：蓝紫色花瓣，花心是一颗会笑的露珠
