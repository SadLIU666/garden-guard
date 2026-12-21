extends RefCounted
# v2.6.2 推荐阵容：按本关地形 / 规则 / 害虫逐关生成，选卡页「推荐阵容」与失败重试提示共用。
# 克制表与战斗代码（game.gd / plant.gd / projectile.gd / enemy.gd）核对过：
#   钻地：跺跺菇震出地下害虫、爆浆莓炸到地下、荨麻毯扎到地下（thump / berry / nettle）
#   对空：天蓟、粘网蕨专打空中；蜂巢树蜜蜂、星芒草追踪全场（含空中）；雷铃花闪电可跳到空中；
#         蒲扇叶吹飞所有飞虫；风笛苇对飞虫伤害更高。高墙竹只拦得住夜蛾，不算通用对空。
#   破甲：直线子弹会被盾甲瓢虫护盾挡住；芦苇长枪 / 棱镜花 / 箭竹笋穿透，雷铃花 / 电光蔓闪电，
#         抛射（蒲公英炮手 / 松果炮 / 橡果投手 / 石榴炮 / 南瓜臼）越过护盾，爆炸无视护盾。
#   隐身 / 浓雾：灯笼果、夜星伞照亮 3×3 驱雾并让螳螂现形；蒲扇叶吹散浓雾。
#   寒潮：炭火菊暖意护住周围 3×3 不被冻，青囊草能解除冰冻。
#   水面：水生植物 水葫芦 / 菱刺 / 珊瑚棘（聚露莲水陆两栖）；潜水龙虱只有水弹、菱刺打得到。

const D = preload("res://scripts/data.gd")

const DIG_PESTS := ["mole", "cutworm", "tunnelworm"]
const AIR_PESTS := ["dragonfly", "hornet", "eggfly", "snowmoth", "balloon", "wasp", "broodfly", "dewthief", "shadowmoth"]
const ARMOR_PESTS := ["ladybug", "tortoise", "dung", "armadillo", "mirrorbug", "aegisbug", "crystalcrab", "weevil", "goliath", "rhino"]
const INVIS_PESTS := ["mantis", "shadowmoth"]
const DIVE_PESTS := ["diver"]
const JUMP_PESTS := ["hopper", "clicker", "stick", "flea"]
const SPLIT_PESTS := ["caterpillar", "slug", "sporesplit", "aphid", "shepherd", "eggfly", "broodfly"]
const FAST_PESTS := ["ant", "tiger", "charger", "strider", "pillbug", "flea", "caterpillar_small"]
const THIEF_PESTS := ["thief"]
const HEALER_PESTS := ["medic", "leechslug"]
const WALLBREAK_PESTS := ["termite", "vinecutter", "dung", "rhino"]
const UMBRELLA_PESTS := ["leafbug"]
const ICE_IMMUNE := ["frostbeetle"]

const C_DIG := ["thump", "berry", "nettle"]
const C_AIR := ["thistle", "netfern", "hive", "starflower", "bell", "fan", "gustreed"]
const C_MOTH := ["bamboo", "thistle", "netfern", "hive", "starflower", "bell", "fan", "gustreed"]
const C_ARMOR := ["reed", "prism", "piercer", "bell", "voltivy", "pome", "cone", "mortar", "puff", "acorn", "chili", "popcorn", "hive", "glowcap"]
const C_FIRE_ARMOR := ["ember", "corona", "popcorn"]          # 龟甲穹顶 / 雪球怕火
const C_REVEAL := ["lantern", "glowcap", "fan"]
const C_FOG := ["lantern", "glowcap", "fan"]
const C_SNOW := ["ember", "healbell"]
const C_WATER := ["hyacinth", "coralspike", "caltrop", "lotusbank"]
const C_DIVE := ["hyacinth", "coralspike", "caltrop"]
const C_ROOF := ["acorn", "puff", "cone", "pome", "mortar", "corona", "frostbell"]
const C_BOSS := ["chili", "corona", "piercer", "starflower", "burrking", "snaptrap", "marigold", "warhorn", "popcorn", "crystal", "mortar", "frost", "bell"]
const C_JUMP := ["bamboo", "snare", "gluepod", "vine", "ironbark", "pear"]
const C_SPLIT := ["bell", "voltivy", "pome", "mortar", "vine", "reed", "ricochet", "crossbow", "cone", "corona", "mint"]
const C_FAST := ["frost", "mint", "snare", "gluepod", "frostbell", "bubble", "charmorchid", "vine"]
const C_THIEF := ["bamboo", "shell", "pear", "ironbark"]
const C_HEAL := ["reed", "piercer", "chili", "snaptrap", "berry", "prism", "mortar", "corona"]
const C_WALLBREAK := ["ironbark", "shieldmoss", "aloe", "healbell", "chili", "snare", "ember"]
const C_UMBRELLA := ["burr", "glow", "reed", "bell", "piercer", "crossbow", "burrking", "ember", "prism"]
const C_NOICE := ["ember", "bell", "vine", "reed", "snare", "pome", "mortar", "chili"]

const ECON := ["dew", "twin", "sunbell", "honey", "moss", "lotusbank"]
const NIGHT_ONLY := ["glow", "moss", "puffball"]
const PRODUCER := ["dew", "twin", "sunbell", "honey", "moss", "lotusbank"]

# 章节主题流派（每章 2~3 种轮换，相邻关卡流派不同）
const STYLES := {
	"ice": {"name": "冰冻减速流", "plants": ["frost", "mint", "frostbell", "crystal", "gluepod", "snare"]},
	"fire": {"name": "火焰爆发流", "plants": ["ember", "corona", "chili", "popcorn", "mortar"]},
	"volt": {"name": "雷电连锁流", "plants": ["bell", "voltivy", "ricochet", "starflower"]},
	"pierce": {"name": "穿透狙击流", "plants": ["reed", "prism", "piercer", "glowcap", "crossbow"]},
	"melee": {"name": "召唤近战流", "plants": ["hive", "vine", "snaptrap", "starflower", "thump"]},
	"poison": {"name": "孢子持续流", "plants": ["puffball", "charmorchid", "nettle", "glow", "snare"]},
	"lob": {"name": "抛投轰炸流", "plants": ["puff", "cone", "acorn", "pome", "mortar", "frostbell"]},
	"guard": {"name": "护盾反伤流", "plants": ["pear", "ironbark", "shieldmoss", "armor", "shell", "aloe"]},
	"multi": {"name": "多线齐射流", "plants": ["crossbow", "burrking", "ricochet", "starflower", "hive"]},
	"support": {"name": "增益辅助流", "plants": ["marigold", "warhorn", "sunbell", "healbell", "aloe"]},
}
const CHAPTER_STYLES := [
	["guard", "ice", "melee"],            # 1 清晨菜园
	["volt", "ice", "lob"],               # 2 午后花圃
	["pierce", "lob", "guard"],           # 3 黄昏果园
	["poison", "volt", "ice"],            # 4 月夜温室
	["fire", "pierce", "support"],        # 5 大王巢穴
	["lob", "ice", "multi"],              # 6 荷塘水园
	["poison", "support", "melee"],       # 7 雾夜竹林
	["lob", "guard", "fire"],             # 8 温室屋顶
	["fire", "guard", "lob"],             # 9 冬雪花园
	["pierce", "multi", "fire"],          # 10 虫后深巢
	["multi", "volt", "poison"],          # 11 星光温室
	["volt", "pierce", "support"],        # 12 珊瑚溪畔
	["fire", "lob", "guard"],             # 13 云端露台
]

# 可靠基础输出 / 前排（按泛用强度排序），保证推荐阵容零门槛能打
const CORE_ATK := ["burr", "puff", "bell", "reed", "cone", "pome", "crossbow", "piercer", "ember", "frost", "glow", "acorn", "ricochet", "mortar", "burrking", "glowcap", "thistle", "hive", "starflower", "voltivy", "prism"]
# 持续输出植物（一次性的辣椒炮 / 冰晶果 / 爆米花穗 / 陷阱不算）
const SUSTAINED := ["burr", "frost", "puff", "vine", "bell", "hive", "thistle", "reed", "glow", "cone", "thump",
	"pome", "prism", "acorn", "puffball", "hyacinth", "netfern", "burrking", "nettle", "ember", "snare", "corona",
	"crossbow", "piercer", "ricochet", "mortar", "starflower", "voltivy", "gluepod", "gustreed", "charmorchid",
	"frostbell", "snaptrap", "coralspike", "glowcap"]
# 不输出的辅助 / 护墙（阵容里最多 2~3 个，避免推荐出打不动的阵容）
const PASSIVE := ["shell", "bamboo", "pear", "armor", "ironbark", "shieldmoss", "aloe", "healbell", "marigold", "warhorn", "lantern", "mint"]

const CORE_FRONT := ["shell", "bamboo", "pear", "ironbark", "vine", "shieldmoss"]

static func level_pests(lv: Dictionary) -> Array:
	var res := []
	for pe in lv.get("pool", []):
		if not res.has(pe[0]):
			res.append(pe[0])
	var bk := D.boss_key(lv)
	if bk != "" and not res.has(bk):
		res.append(bk)
	return res

static func _any(pests: Array, group: Array) -> bool:
	for p in pests:
		if group.has(p):
			return true
	return false

# 本关的需求清单：[{key, label, cands, weight}]，weight 越大越优先
static func needs_of(lv: Dictionary) -> Array:
	var pests := level_pests(lv)
	var th := D.theme_of(lv)
	var night := D.NIGHT_THEMES.has(th)
	var water := D.THEME_WATER.has(th) or bool(lv.get("water", false))
	var roof := D.ROOF_THEMES.has(th)
	var snow := D.SNOW_THEMES.has(th)
	var fog := int(lv.get("fog", 0)) > 0
	var bk := D.boss_key(lv)
	var needs := []
	if water:
		needs.append({"key": "water", "label": "水路", "cands": C_WATER, "w": 100})
	if _any(pests, DIG_PESTS) or bk == "termqueen" or bk == "boss_centipede":
		needs.append({"key": "dig", "label": "克钻地", "cands": C_DIG, "w": 95})
	if _any(pests, AIR_PESTS) or bk == "boss_moth" or bk == "longhorn":
		needs.append({"key": "air", "label": "对空", "cands": C_AIR, "w": 92})
	elif pests.has("moth"):
		needs.append({"key": "air", "label": "防夜蛾", "cands": C_MOTH, "w": 80})
	if fog:
		needs.append({"key": "fog", "label": "驱雾", "cands": C_FOG, "w": 90})
	if _any(pests, INVIS_PESTS):
		needs.append({"key": "invis", "label": "显形", "cands": C_REVEAL if not pests.has("shadowmoth") or pests.has("mantis") else ["lantern", "glowcap", "fan", "thistle", "netfern"], "w": 88})
	if _any(pests, DIVE_PESTS):
		needs.append({"key": "dive", "label": "克潜水", "cands": C_DIVE, "w": 86})
	if roof:
		needs.append({"key": "roof", "label": "抛投过屋脊", "cands": C_ROOF, "w": 84})
	if snow or pests.has("snowmoth"):
		needs.append({"key": "snow", "label": "防寒潮", "cands": C_SNOW, "w": 82})
	if pests.has("tortoise") or pests.has("dung"):
		needs.append({"key": "fire_armor", "label": "火焰破壳", "cands": C_FIRE_ARMOR + C_ARMOR, "w": 78})
	if _any(pests, ARMOR_PESTS):
		needs.append({"key": "armor", "label": "破甲", "cands": C_ARMOR, "w": 76})
	if bk != "":
		needs.append({"key": "boss", "label": "克首领", "cands": C_BOSS, "w": 60})
	if _any(pests, THIEF_PESTS):
		needs.append({"key": "thief", "label": "防偷盗", "cands": C_THIEF, "w": 58})
	if _any(pests, JUMP_PESTS):
		needs.append({"key": "jump", "label": "拦跳跃", "cands": C_JUMP, "w": 50})
	if _any(pests, SPLIT_PESTS):
		needs.append({"key": "split", "label": "清分裂群", "cands": C_SPLIT, "w": 46})
	if _any(pests, UMBRELLA_PESTS):
		needs.append({"key": "umbrella", "label": "直线破伞", "cands": C_UMBRELLA, "w": 44})
	if _any(pests, WALLBREAK_PESTS):
		needs.append({"key": "wallbreak", "label": "护墙守护", "cands": C_WALLBREAK, "w": 40})
	if _any(pests, HEALER_PESTS):
		needs.append({"key": "healer", "label": "爆发破疗", "cands": C_HEAL, "w": 38})
	if _any(pests, ICE_IMMUNE):
		needs.append({"key": "noice", "label": "非冰输出", "cands": C_NOICE, "w": 30})
	if _any(pests, FAST_PESTS) or float(lv.get("speed", 1.0)) > 1.0:
		needs.append({"key": "fast", "label": "减速控场", "cands": C_FAST, "w": 34})
	if night:
		pass
	return needs

static func _usable(pid: String, pool: Array, night: bool, water: bool) -> bool:
	if not pool.has(pid):
		return false
	if NIGHT_ONLY.has(pid) and not night:
		return false
	if D.AQUATIC.has(pid) and not water:
		return false
	return true

static func _level_no(lv: Dictionary, idx: int) -> int:
	var id := str(lv.get("id", ""))
	var parts := id.split("-")
	if parts.size() == 2 and parts[1].is_valid_int():
		return int(parts[1])
	return idx + 1

static func style_of(lv: Dictionary, idx: int) -> String:
	var ch := clampi(int(lv.get("ch", 0)), 0, CHAPTER_STYLES.size() - 1)
	var arr: Array = CHAPTER_STYLES[ch]
	var n := _level_no(lv, idx)
	# 屋顶必须抛投，冬雪偏火
	if D.ROOF_THEMES.has(D.theme_of(lv)) and n % 2 == 1:
		return "lob"
	return str(arr[(n - 1) % arr.size()])

# 生成推荐阵容。pool = 本关可选植物（G.owned_plants() 或模拟进度），n = 本关卡槽数
static func recommend(lv: Dictionary, pool: Array, n: int, idx: int = 0) -> Array:
	var out := []
	var target: int = mini(n, pool.size())
	if target <= 0:
		return out
	var th := D.theme_of(lv)
	var night := D.NIGHT_THEMES.has(th)
	var water := D.THEME_WATER.has(th) or bool(lv.get("water", false))
	var no_sky := bool(lv.get("no_sky", false))
	var lno := _level_no(lv, idx)
	var needs := needs_of(lv)

	var add := func(pid: String) -> bool:
		if out.size() >= target or out.has(pid):
			return false
		if not _usable(pid, pool, night, water):
			return false
		if pid == "burrking" and not pool.has("burr"):
			return false
		out.append(pid)
		return true

	# 1. 经济位
	var econ_opts := []
	if night:
		econ_opts = ["moss", "dew", "twin", "sunbell", "lotusbank", "honey"] if lno % 2 == 1 else ["dew", "moss", "twin", "sunbell", "honey", "lotusbank"]
	else:
		var day := [["dew", "twin", "sunbell", "honey"], ["twin", "dew", "honey", "sunbell"], ["dew", "sunbell", "twin", "honey"], ["sunbell", "dew", "twin", "honey"]]
		econ_opts = day[(int(lv.get("ch", 0)) + lno) % day.size()].duplicate()
		if water:
			econ_opts.insert(1, "lotusbank")
	var econ_want := 1
	if no_sky or int(lv.get("waves", 8)) >= 10 or target >= 8:
		econ_want = 2
	if target <= 6 and needs.size() >= 4:
		econ_want = 1
	if target <= 3:
		econ_want = 1
	# 需求很多时先给需求留位置
	var hard := 0
	for nd in needs:
		if int(nd["w"]) >= 76:
			hard += 1
	if econ_want + hard >= target and target > hard:
		econ_want = target - hard
	econ_want = maxi(econ_want, 1 if target >= 2 else 0)
	var econ_n := 0
	for p in econ_opts:
		if econ_n >= econ_want:
			break
		if add.call(p):
			econ_n += 1
	if econ_n == 0:
		for p in PRODUCER:
			if add.call(p):
				econ_n += 1
				break

	# 2~3. 地形刚需 + 害虫克制（按权重）
	needs.sort_custom(func(a, b): return int(a["w"]) > int(b["w"]))
	var style := style_of(lv, idx)
	var style_plants: Array = STYLES[style]["plants"]
	for nd in needs:
		var cands: Array = nd["cands"]
		var covered := false
		for p in out:
			if cands.has(p):
				covered = true
				break
		if covered:
			continue
		if out.size() >= target:
			break
		# 候选里优先挑：符合本关流派的 > 最近解锁的 > 列表顺序
		var best := ""
		var best_s := -1.0
		for ci in cands.size():
			var p: String = cands[ci]
			if out.has(p) or not _usable(p, pool, night, water):
				continue
			var s := 100.0 - float(ci) * 3.0
			if style_plants.has(p):
				s += 12.0
			var rl := D.plant_reward_level(p)
			if rl >= 0 and idx - rl >= 0 and idx - rl <= 3:
				s += 6.0
			if s > best_s:
				best_s = s
				best = p
		if best != "":
			add.call(best)
			if best == "burrking" and not out.has("burr"):
				pass

	# 4. 基础输出保障：至少 2 个可靠输出
	var atk_n := 0
	for p in out:
		if CORE_ATK.has(p):
			atk_n += 1
	var rot := (int(lv.get("ch", 0)) * 2 + lno) % CORE_ATK.size()
	var ci2 := 0
	while atk_n < mini(2, target - 1) and ci2 < CORE_ATK.size() and out.size() < target:
		var p: String = CORE_ATK[(ci2 + rot / 3) % CORE_ATK.size()]
		ci2 += 1
		if add.call(p):
			atk_n += 1

	# 5. 流派主力：按关卡轮换起点，避免每关同一套
	var start := (lno * 2 + int(lv.get("ch", 0))) % maxi(1, style_plants.size())
	for k in style_plants.size():
		if out.size() >= target - (1 if target >= 6 else 0):
			break
		add.call(style_plants[(start + k) % style_plants.size()])

	# 6. 前排 / 控场保障
	var has_front := false
	for p in out:
		if CORE_FRONT.has(p) or C_FAST.has(p):
			has_front = true
	if not has_front and out.size() < target:
		for k in CORE_FRONT.size():
			if add.call(CORE_FRONT[(k + lno) % CORE_FRONT.size()]):
				break
		if not out.any(func(p): return CORE_FRONT.has(p) or C_FAST.has(p)):
			for p in C_FAST:
				if add.call(p):
					break

	# 7. 最近解锁的特色植物（体现推进进度）
	var recent := []
	for p in pool:
		var rl := D.plant_reward_level(p)
		if rl >= 0 and idx - rl >= 0 and idx - rl <= 2:
			recent.append(p)
	for p in recent:
		if out.size() >= target:
			break
		if not ECON.has(p) or econ_n < 2:
			add.call(p)

	# 8. 继续用流派与轮换填充
	for k in style_plants.size():
		add.call(style_plants[(start + k) % style_plants.size()])
	var fill := []
	fill.append_array(CORE_ATK)
	fill.append_array(CORE_FRONT)
	fill.append_array(["chili", "crystal", "mint", "bubble", "snare", "marigold", "aloe"])
	var fs := (lno * 3 + int(lv.get("ch", 0)) * 5) % fill.size()
	for k in fill.size():
		add.call(fill[(fs + k) % fill.size()])
	for p in D.PLANT_ORDER:
		if out.size() >= target:
			break
		add.call(p)
	# 仍不足（例如可用植物都是夜里睡觉的）：放宽昼夜限制
	for p in pool:
		if out.size() >= target:
			break
		if not out.has(p) and not (D.AQUATIC.has(p) and not water):
			out.append(p)
	for p in pool:
		if out.size() >= target:
			break
		if not out.has(p):
			out.append(p)

	_balance(out, lv, pool, target, needs, night, water, style_plants, idx)

	# 刺球王必须搭配刺球藤
	if out.has("burrking") and not out.has("burr"):
		if pool.has("burr"):
			# 替换最后一个非关键植物
			for i in range(out.size() - 1, -1, -1):
				if out[i] != "burrking" and not PRODUCER.has(out[i]):
					out[i] = "burr"
					break
		else:
			out.erase("burrking")
	return out.slice(0, target)

# 关键植物：产露位，或某个需求在阵容里唯一的克制植物
static func _protected(out: Array, needs: Array) -> Array:
	var prot := []
	for p in out:
		if PRODUCER.has(p):
			prot.append(p)
	for nd in needs:
		var hit := []
		for p in out:
			if Array(nd["cands"]).has(p):
				hit.append(p)
		if hit.size() == 1 and not prot.has(hit[0]):
			prot.append(hit[0])
	return prot

static func _balance(out: Array, lv: Dictionary, pool: Array, target: int, needs: Array, night: bool, water: bool, style_plants: Array, idx: int) -> void:
	if target < 5:
		return
	var sus_want := 2 if target <= 6 else (3 if target <= 8 else 4)
	var passive_max := 2 if target <= 7 else 3
	var roof := D.ROOF_THEMES.has(D.theme_of(lv))
	var cands := []
	cands.append_array(style_plants)
	cands.append_array(CORE_ATK)
	cands.append_array(SUSTAINED)
	for guard in 12:
		var prot := _protected(out, needs)
		var sus := out.filter(func(p): return SUSTAINED.has(p)).size()
		var passive := out.filter(func(p): return PASSIVE.has(p))
		var victim := ""
		if passive.size() > passive_max:
			for i in range(passive.size() - 1, -1, -1):
				if not prot.has(passive[i]):
					victim = passive[i]
					break
		if victim == "" and sus < sus_want:
			for i in range(out.size() - 1, -1, -1):
				var p: String = out[i]
				if not prot.has(p) and not SUSTAINED.has(p):
					victim = p
					break
		if victim == "":
			return
		var rep := ""
		for c in cands:
			if out.has(c) or not SUSTAINED.has(c) or not _usable(c, pool, night, water):
				continue
			if c == "burrking" and not out.has("burr"):
				continue
			if roof and not D.LOBBERS.has(c) and rep == "":
				continue
			rep = c
			break
		if rep == "":
			return
		out[out.find(victim)] = rep

# 推荐后提示文字：「已推荐：含克钻地·对空·驱雾，适配本关」
static func summary(lv: Dictionary, line: Array) -> String:
	var tags := []
	var needs := needs_of(lv)
	needs.sort_custom(func(a, b): return int(a["w"]) > int(b["w"]))
	for nd in needs:
		for p in line:
			if Array(nd["cands"]).has(p):
				var lb := str(nd["label"])
				if lb == "水路":
					lb = "水生"
				if not tags.has(lb):
					tags.append(lb)
				break
		if tags.size() >= 3:
			break
	var st: String = STYLES[style_of(lv, 0)]["name"]
	if tags.is_empty():
		return "已推荐：%s，适配本关" % st
	return "已推荐：含%s · %s" % ["·".join(tags), st]
