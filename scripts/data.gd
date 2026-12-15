extends RefCounted
# 游戏数据：全部为原创角色

const CELL_W := 100.0   # 一格的宽度（像素）
const COLS := 9

const PLANTS := {
	"dew": {"name": "晨露花", "cost": 50, "cd": 7.5, "hp": 300, "desc": "定时产出露珠"},
	"burr": {"name": "刺球藤", "cost": 100, "cd": 7.5, "hp": 300, "desc": "向前发射尖刺种子"},
	"shell": {"name": "石壳瓜", "cost": 50, "cd": 25.0, "hp": 4000, "desc": "坚硬护墙，拖住害虫"},
	"frost": {"name": "冰霜蕨", "cost": 150, "cd": 7.5, "hp": 300, "desc": "冰晶减速害虫"},
	"chili": {"name": "辣椒炮", "cost": 125, "cd": 35.0, "hp": 99999, "desc": "炸飞周围一圈害虫"},
	"puff": {"name": "蒲公英炮手", "cost": 125, "cd": 7.5, "hp": 300, "desc": "抛射绒球，越过护墙"},
	"vine": {"name": "藤鞭草", "cost": 125, "cd": 7.5, "hp": 450, "desc": "近战鞭打前方两格内所有害虫，并把它们击退"},
	"bell": {"name": "雷铃花", "cost": 175, "cd": 10.0, "hp": 300, "desc": "释放连锁闪电，最多在 3 只害虫之间跳跃"},
	"bubble": {"name": "泡泡莲", "cost": 150, "cd": 12.0, "hp": 300, "desc": "吐出泡泡困住一只害虫，让它漂浮约 2 秒"},
	"hive": {"name": "蜂巢树", "cost": 200, "cd": 15.0, "hp": 350, "desc": "定期放出追踪小蜜蜂，可攻击任意一行"},
	"bamboo": {"name": "高墙竹", "cost": 150, "cd": 25.0, "hp": 3000, "desc": "又高又硬的竹墙，蝗虫跳不过、夜蛾飞不过"},
	"berry": {"name": "爆浆莓", "cost": 25, "cd": 25.0, "hp": 300, "desc": "埋好 10 秒后就绪，害虫踩上去就爆炸，地下的也跑不掉"},
	"thistle": {"name": "天蓟", "cost": 125, "cd": 7.5, "hp": 300, "desc": "向空中射出尖刺，专打飞行害虫"},
	"mint": {"name": "薄荷草", "cost": 100, "cd": 15.0, "hp": 300, "desc": "清凉光环让周围 3×3 格的害虫全部减速"},
	"aloe": {"name": "芦荟医生", "cost": 100, "cd": 15.0, "hp": 400, "desc": "定时给周围 3×3 格的植物回血"},
	"reed": {"name": "芦苇长枪", "cost": 150, "cd": 7.5, "hp": 300, "desc": "长针穿透一整行的害虫，还能刺穿护盾"},
	"glow": {"name": "月光菇", "cost": 25, "cd": 7.5, "hp": 200, "desc": "夜里才醒来的便宜射手，射程 3 格半"},
	"twin": {"name": "双生露花", "cost": 125, "cd": 7.5, "hp": 300, "desc": "两朵花一起开，每次产出两颗露珠"},
	"cone": {"name": "松果炮", "cost": 175, "cd": 7.5, "hp": 300, "desc": "抛出沉重的松果，砸中后还会溅射旁边的害虫"},
	"thump": {"name": "跺跺菇", "cost": 125, "cd": 10.0, "hp": 400, "desc": "用力跺地震伤前方的害虫，还能把地下的害虫震出来"},
}
# 按获得顺序排列（图鉴、选植物界面都用这个顺序）
const PLANT_ORDER := ["dew", "burr", "shell", "frost", "vine", "mint", "chili", "bell", "bamboo", "berry",
	"puff", "twin", "thistle", "reed", "cone", "glow", "bubble", "aloe", "thump", "hive"]
const HEAVY_PLANTS := ["shell", "bamboo"]   # 切叶蚁偷不动
const NIGHT_THEMES := [3, 4]                # 月光菇在这些场景醒着

# 植物战斗数值（伤害 / 间隔）——游戏逻辑和图鉴都读这里，改数值只改这一处
const DEW_FIRST := 15.0      # 晨露花第一次产出露珠的等待时间
const DEW_RATE := 22.0
const DEW_VALUE := 25
const SKY_DEW_GAP := [8.0, 11.0]
const SKY_DEW_GAP_NIGHT := [11.0, 14.0]
const DEW_LIFE := 11.0
const SEED_DMG := 20.0
const SEED_RATE := 1.45
const ICE_DMG := 15.0
const ICE_RATE := 1.7
const SLOW_TIME := 3.5
const SLOW_FACTOR := 0.5     # 减速后的移动/啃咬速度倍率
const PUFF_DMG := 32.0
const PUFF_RATE := 2.6
const CHILI_DMG := 1800.0
const CHILI_FUSE := 0.9
const CHILI_COLS := 1.5      # 左右各多少格
const CHILI_ROWS := 1        # 上下各几行
const BUBBLE_DMG := 8.0
const VINE_KB := 26.0
const KING_KB_RESIST := 0.15 # 蝗虫大王只吃这么多比例的击退
const HOP_DIST := 120.0      # 跳跳蝗虫一跳的距离（像素）
const WEB_TIME := 3.0
const WEB_RATE := 7.0
const WEB_RANGE_COLS := 4.5
const KING_SUMMON := 11.0
const MOWER_SPEED := 420.0
const MOWER_KING_DMG := 1500.0
const MOWER_DMG := 99999.0
const CATERPILLAR_SPLIT := 2
const VINE_DMG := 40.0
const VINE_RATE := 1.4
const VINE_RANGE := 2.0
const BELL_DMG := [36.0, 28.0, 22.0]
const BELL_RATE := 2.4
const BELL_JUMP := 210.0
const BUBBLE_RATE := 4.5
const BUBBLE_TRAP := 2.0
const HIVE_RATE := 4.0
const HIVE_BEES := 2
const BEE_DMG := 20.0
# 第三批植物
const BERRY_ARM := 10.0
const BERRY_DMG := 1800.0
const BERRY_TRIGGER := 40.0   # 害虫离它多近会引爆（像素）
const BERRY_RANGE := 0.75     # 爆炸半径（格）
const THISTLE_RATE := 1.2
const THISTLE_AIR_DMG := 60.0
const THISTLE_DMG := 12.0
const MINT_COLS := 1.5
const MINT_ROWS := 1
const ALOE_RATE := 3.0
const ALOE_HEAL := 90.0
const REED_RATE := 2.3
const REED_DMG := 26.0
const GLOW_RATE := 1.5
const GLOW_DMG := 18.0
const GLOW_RANGE := 3.5
const TWIN_FIRST := 18.0
const TWIN_RATE := 26.0
const CONE_RATE := 3.0
const CONE_DMG := 50.0
const CONE_SPLASH := 25.0
const CONE_SPLASH_R := 75.0
const THUMP_RATE := 3.5
const THUMP_DMG := 35.0
const THUMP_RANGE := 1.5
# 第三批害虫
const APHID_GROUP := 3
const PILL_ARMOR := 0.5       # 滚动时只受这么多比例的伤害
const PILL_BUMP := 40.0
const MEDIC_RATE := 3.0
const MEDIC_HEAL := 50.0
const MEDIC_RANGE := 150.0
const THIEF_GRAB := 1.2
const MOLE_SURFACE := 2.0     # 掘土蝼蛄钻到第几列从地下出来

const ENEMIES := {
	"snail": {"name": "慢吞蜗牛", "hp": 220, "speed": 11.0, "dps": 45.0, "cost": 1, "desc": "慢慢爬，但很执着"},
	"ant": {"name": "疾行蚂蚁", "hp": 140, "speed": 30.0, "dps": 35.0, "cost": 1, "desc": "跑得飞快"},
	"beetle": {"name": "硬壳甲虫", "hp": 650, "speed": 13.0, "dps": 60.0, "cost": 2, "desc": "外壳坚硬，很耐打"},
	"hopper": {"name": "跳跳蝗虫", "hp": 320, "speed": 19.0, "dps": 50.0, "cost": 2, "desc": "会跳过第一株植物"},
	"weevil": {"name": "铁甲象鼻虫", "hp": 1100, "speed": 9.0, "dps": 90.0, "cost": 4, "desc": "全身铁甲，啃得很凶"},
	"caterpillar": {"name": "分裂毛虫", "hp": 260, "speed": 13.0, "dps": 45.0, "cost": 2, "desc": "被打倒后分裂成 2 只快速小毛虫"},
	"caterpillar_small": {"name": "小毛虫", "hp": 80, "speed": 27.0, "dps": 25.0, "cost": 1, "desc": "分裂毛虫的孩子，跑得很快"},
	"moth": {"name": "夜蛾", "hp": 220, "speed": 21.0, "dps": 40.0, "cost": 2, "desc": "飞过遇到的第一株植物，然后落地"},
	"ladybug": {"name": "盾甲瓢虫", "hp": 300, "speed": 14.0, "dps": 45.0, "cost": 3, "shield": 350, "desc": "前方护盾挡住直线子弹，打碎才能伤到它"},
	"spider": {"name": "织网蜘蛛", "hp": 380, "speed": 12.0, "dps": 50.0, "cost": 3, "desc": "吐网让植物 3 秒无法行动"},
	"aphid": {"name": "蚜虫", "hp": 60, "speed": 24.0, "dps": 20.0, "cost": 1, "desc": "成群结队，一次来 3 只"},
	"pillbug": {"name": "滚滚鼠妇", "hp": 380, "speed": 13.0, "roll": 36.0, "dps": 40.0, "cost": 2, "desc": "缩成球高速滚动，滚动时只受 40% 伤害，撞上植物才展开"},
	"dragonfly": {"name": "蓝晶蜻蜓", "hp": 200, "speed": 26.0, "dps": 0.0, "cost": 2, "desc": "一直在高空飞，只有对空攻击、闪电、蜜蜂和光环够得着"},
	"medic": {"name": "急救甲虫", "hp": 400, "speed": 12.0, "dps": 30.0, "cost": 3, "desc": "每 3 秒给附近的害虫回血"},
	"thief": {"name": "切叶蚁", "hp": 220, "speed": 24.0, "dps": 30.0, "cost": 2, "desc": "会把遇到的植物偷走！太重的植物偷不动"},
	"leafbug": {"name": "叶伞椿象", "hp": 520, "speed": 13.0, "dps": 45.0, "cost": 3, "desc": "举着叶子伞，挡住所有从天上落下的抛射攻击"},
	"mole": {"name": "掘土蝼蛄", "hp": 480, "speed": 20.0, "dps": 60.0, "cost": 3, "desc": "从地下钻过防线，在后排钻出来啃植物"},
	"king": {"name": "蝗虫大王", "hp": 7000, "speed": 5.0, "dps": 400.0, "cost": 0, "desc": "害虫军团的首领，会踩地并召唤蚂蚁"},
}

# ---------------- 关卡 ----------------
# 5 章 24 关 + 无尽模式。字段说明：
#   pool: [敌人, 从第几波开始出现, 权重]   waves/base/growth: 波数与每波预算
#   reward: 首次通关奖励 {"plant": id} / {"slot": 1} / {"dew": 25} / {"endless": true}
#   特殊规则：rows 只开放这些行；fog 从第几列起有浓雾；speed 害虫速度倍率；no_sky 没有天降露珠；
#            no_carts 没有喷水小车；slots 本关最多带几种植物；fixed 固定阵容；belt 传送带植物池；
#            boss 最终首领；mini 首领只来探路（血量减少）
const CHAPTERS := [
	{"name": "清晨菜园", "sub": "害虫军团的先头部队", "theme": 0},
	{"name": "午后花圃", "sub": "硬壳甲虫与分裂毛虫", "theme": 1},
	{"name": "黄昏果园", "sub": "会跳的、会飞的、举盾的", "theme": 2},
	{"name": "月夜温室", "sub": "蜘蛛与铁甲在夜色中出没", "theme": 3},
	{"name": "大王巢穴", "sub": "与蝗虫大王的最终决战", "theme": 4},
]

const START_PLANTS := ["dew", "burr"]
const BASE_SLOTS := 6
const MAX_SLOTS := 9

const LEVELS := [
	# ---- 第 1 章 清晨菜园 ----
	{"id": "1-1", "ch": 0, "name": "嫩芽初绽", "sub": "先种晨露花收集露珠，再用刺球藤打退蜗牛！", "waves": 5, "base": 1.0, "growth": 0.5,
		"pool": [["snail", 0, 1]], "start": 150, "reward": {"plant": "shell"}},
	{"id": "1-2", "ch": 0, "name": "蚂蚁快跑", "sub": "蚂蚁跑得飞快，用石壳瓜挡住它们。", "waves": 6, "base": 1.0, "growth": 0.7,
		"pool": [["snail", 0, 3], ["ant", 1, 2]], "start": 150, "reward": {"plant": "frost"}},
	{"id": "1-3", "ch": 0, "name": "蚜虫成群", "sub": "两边的田垄被水淹了。蚜虫一来就是一群！", "waves": 6, "base": 1.0, "growth": 0.8,
		"pool": [["snail", 0, 2], ["ant", 0, 1], ["aphid", 1, 3]], "start": 125, "rows": [1, 2, 3], "reward": {"plant": "vine"}},
	{"id": "1-4", "ch": 0, "name": "晨跑大军", "sub": "害虫们吃了早饭，跑得比平时快！", "waves": 7, "base": 1.2, "growth": 0.8,
		"pool": [["snail", 0, 2], ["ant", 0, 3], ["aphid", 1, 2]], "start": 150, "speed": 1.25, "reward": {"plant": "mint"}},
	{"id": "1-5", "ch": 0, "name": "甲虫来袭", "sub": "章节决战：硬壳甲虫带着大部队压过来了！", "waves": 8, "base": 1.2, "growth": 0.9,
		"pool": [["snail", 0, 3], ["ant", 0, 2], ["aphid", 1, 1], ["beetle", 3, 2]], "start": 150, "finale": true, "reward": {"plant": "chili"}},
	# ---- 第 2 章 午后花圃 ----
	{"id": "2-1", "ch": 1, "name": "硬壳甲虫", "sub": "甲虫很耐打，冰霜蕨减速、辣椒炮爆破。", "waves": 7, "base": 1.5, "growth": 1.0,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2]], "start": 150, "reward": {"plant": "bell"}},
	{"id": "2-2", "ch": 1, "name": "分裂毛虫", "sub": "毛虫被打倒会分裂成两只小毛虫，雷铃花连锁电它们！", "waves": 8, "base": 1.5, "growth": 0.95,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["caterpillar", 1, 3], ["beetle", 3, 1]], "start": 175, "reward": {"plant": "bamboo"}},
	{"id": "2-3", "ch": 1, "name": "花圃传送带", "sub": "露珠用不上了！传送带会送来植物，抓紧时间种下。", "waves": 8, "base": 1.8, "growth": 1.0,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["aphid", 0, 2], ["beetle", 1, 2], ["caterpillar", 2, 2]], "start": 0,
		"belt": [["burr", 5], ["shell", 2], ["frost", 3], ["vine", 2], ["mint", 1], ["chili", 1], ["bell", 2]], "belt_gap": 5.2, "reward": {"slot": 1}},
	{"id": "2-4", "ch": 1, "name": "滚滚鼠妇", "sub": "鼠妇缩成球滚过来，撞上植物才会展开。", "waves": 8, "base": 1.5, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["pillbug", 1, 2], ["caterpillar", 2, 1]], "start": 250, "reward": {"plant": "berry"}},
	{"id": "2-5", "ch": 1, "name": "烈日甲虫军", "sub": "章节决战：太阳太晒不掉露珠，甲虫大军压境！", "waves": 10, "base": 1.5, "growth": 0.72,
		"pool": [["snail", 0, 3], ["ant", 0, 2], ["beetle", 0, 2], ["pillbug", 2, 2], ["caterpillar", 2, 2]], "start": 325, "no_sky": true, "finale": true, "reward": {"plant": "puff"}},
	# ---- 第 3 章 黄昏果园 ----
	{"id": "3-1", "ch": 2, "name": "跳跳蝗虫", "sub": "蝗虫会跳过第一株植物，高墙竹它可跳不过去！", "waves": 8, "base": 1.8, "growth": 1.05,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["hopper", 1, 3], ["aphid", 2, 1]], "start": 150, "reward": {"plant": "twin"}},
	{"id": "3-2", "ch": 2, "name": "夜蛾低飞", "sub": "限带 6 种植物！夜蛾会飞过第一株植物。", "waves": 8, "base": 1.8, "growth": 1.0,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["hopper", 1, 2], ["moth", 1, 3], ["caterpillar", 2, 1]], "start": 150, "slots": 6, "reward": {"plant": "thistle"}},
	{"id": "3-3", "ch": 2, "name": "盾甲瓢虫", "sub": "瓢虫的盾挡住直线子弹，从上面打或者干脆刺穿它！", "waves": 9, "base": 2.0, "growth": 0.95,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["hopper", 2, 1], ["ladybug", 1, 2]], "start": 150, "reward": {"plant": "reed"}},
	{"id": "3-4", "ch": 2, "name": "蜻蜓与雾", "sub": "果园起雾了，蓝晶蜻蜓从高空飞来！", "waves": 9, "base": 1.8, "growth": 0.95,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["hopper", 1, 2], ["moth", 2, 1], ["dragonfly", 2, 2], ["ladybug", 3, 1]], "start": 200, "fog": 5, "reward": {"plant": "cone"}},
	{"id": "3-5", "ch": 2, "name": "大王来探路", "sub": "章节决战：蝗虫大王亲自来探路了！把它打跑！", "waves": 9, "base": 2.0, "growth": 1.2,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["hopper", 1, 3], ["caterpillar", 1, 1], ["moth", 2, 2], ["dragonfly", 2, 1], ["ladybug", 3, 2]], "start": 200, "boss": true, "mini": true, "finale": true, "reward": {"slot": 1}},
	# ---- 第 4 章 月夜温室（月光菇在夜里醒着）----
	{"id": "4-1", "ch": 3, "name": "织网蜘蛛", "sub": "夜里天上的露珠变少了。蜘蛛会吐网定住植物，喷水小车也送去修理了！", "waves": 9, "base": 2.0, "growth": 1.05,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["moth", 1, 2], ["spider", 1, 3]], "start": 200, "no_carts": true, "reward": {"plant": "glow"}},
	{"id": "4-2", "ch": 3, "name": "叶伞椿象", "sub": "椿象举着叶子伞，抛射攻击打不着它。", "waves": 9, "base": 2.0, "growth": 1.05,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 1, 2], ["leafbug", 1, 3], ["spider", 2, 1]], "start": 200, "reward": {"plant": "bubble"}},
	{"id": "4-3", "ch": 3, "name": "铁甲象鼻虫", "sub": "象鼻虫全身铁甲，啃得又快又狠。传送带来帮忙！", "waves": 10, "base": 2.0, "growth": 1.15,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 1, 2], ["moth", 1, 2], ["ladybug", 2, 1], ["spider", 2, 2], ["weevil", 3, 2]], "start": 0,
		"belt": [["burr", 4], ["shell", 2], ["frost", 3], ["bamboo", 1], ["chili", 1], ["bell", 2], ["reed", 2], ["cone", 1], ["glow", 3], ["thistle", 1]], "belt_gap": 4.6, "reward": {"plant": "aloe"}},
	{"id": "4-4", "ch": 3, "name": "地下来客", "sub": "掘土蝼蛄从地下钻到后排！在它路上埋几颗爆浆莓吧。", "waves": 9, "base": 1.8, "growth": 1.05,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["moth", 1, 2], ["mole", 1, 2], ["spider", 2, 1]], "start": 250, "reward": {"plant": "thump"}},
	{"id": "4-5", "ch": 3, "name": "月夜突袭", "sub": "章节决战：浓雾里，害虫们加快脚步杀过来了！", "waves": 10, "base": 2.0, "growth": 1.1,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 1, 2], ["moth", 1, 1], ["dragonfly", 1, 1], ["caterpillar", 1, 1], ["spider", 2, 2], ["leafbug", 2, 1], ["mole", 3, 1], ["weevil", 4, 2]], "start": 250, "fog": 6, "speed": 1.15, "finale": true, "reward": {"plant": "hive"}},
	# ---- 第 5 章 大王巢穴 ----
	{"id": "5-1", "ch": 4, "name": "急救甲虫", "sub": "急救甲虫会给周围的害虫回血，优先干掉它！", "waves": 10, "base": 2.0, "growth": 0.95,
		"pool": [["snail", 0, 1], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 0, 2], ["moth", 0, 1], ["medic", 1, 2], ["ladybug", 1, 2], ["spider", 2, 1], ["weevil", 3, 1]], "start": 250, "reward": {"slot": 1}},
	{"id": "5-2", "ch": 4, "name": "切叶蚁大盗", "sub": "只有中间三行，切叶蚁会把植物偷走！", "waves": 9, "base": 1.8, "growth": 0.95,
		"pool": [["ant", 0, 2], ["beetle", 0, 2], ["thief", 0, 3], ["hopper", 1, 2], ["aphid", 1, 2], ["pillbug", 1, 1], ["medic", 2, 1], ["weevil", 3, 1]], "start": 225, "rows": [1, 2, 3], "speed": 1.15, "reward": {"dew": 25}},
	{"id": "5-3", "ch": 4, "name": "最后的补给", "sub": "限带 6 种植物，天上也不掉露珠了。", "waves": 10, "base": 1.9, "growth": 0.85,
		"pool": [["snail", 0, 1], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 0, 1], ["moth", 0, 1], ["dragonfly", 1, 1], ["ladybug", 1, 2], ["leafbug", 1, 1], ["spider", 1, 1], ["mole", 2, 1], ["thief", 2, 1], ["medic", 2, 1], ["weevil", 2, 2]], "start": 400, "no_sky": true, "slots": 6, "reward": {"dew": 25}},
	{"id": "5-4", "ch": 4, "name": "蝗虫大王", "sub": "最终决战！击败蝗虫大王，保卫花园！", "waves": 10, "base": 2.0, "growth": 1.0,
		"pool": [["snail", 0, 1], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 0, 2], ["caterpillar", 0, 1], ["moth", 0, 1], ["dragonfly", 1, 1], ["ladybug", 1, 2], ["spider", 1, 1], ["medic", 2, 1], ["leafbug", 2, 1], ["weevil", 2, 2]], "start": 350, "boss": true, "finale": true, "reward": {"endless": true}},
]

# 无尽模式：通关最终关后开启，波数无限、越来越难
const ENDLESS := {"id": "∞", "ch": 4, "name": "无尽花园", "sub": "害虫一波接一波，看你能坚持到第几波！", "waves": 999, "base": 2.0, "growth": 0.9,
	"pool": [["snail", 0, 2], ["ant", 0, 2], ["aphid", 0, 2], ["beetle", 0, 2], ["hopper", 1, 2], ["pillbug", 1, 1], ["caterpillar", 1, 1], ["moth", 2, 2], ["dragonfly", 3, 1], ["ladybug", 3, 2], ["leafbug", 4, 1], ["spider", 4, 2], ["mole", 5, 1], ["thief", 5, 1], ["medic", 6, 1], ["weevil", 6, 2]], "start": 300, "endless": true, "reward": {}}
const MINI_BOSS_HP := 3200.0

static func level_at(idx: int) -> Dictionary:
	if idx == LEVELS.size() + 1:
		return make_daily(Time.get_date_string_from_system())
	if idx == LEVELS.size() + 2:
		return make_weekly(iso_week_key())

	if idx >= LEVELS.size():
		return ENDLESS
	return LEVELS[clampi(idx, 0, LEVELS.size() - 1)]

# ---------------- v1.2：难度、每周特别关、皮肤、关卡编辑器 ----------------
const DAILY_IDX := 25
const WEEKLY_IDX := 26
const CUSTOM_IDX := 27
# 难度：害虫血量倍率、每波害虫数量倍率、开局露珠加减、移动速度倍率
const DIFFS := [
	{"name": "简单", "hp": 0.75, "budget": 0.85, "dew": 75, "speed": 0.92, "desc": "害虫血量 -25%，数量更少，开局多 75 露珠"},
	{"name": "普通", "hp": 1.0, "budget": 1.0, "dew": 0, "speed": 1.0, "desc": "标准体验"},
	{"name": "困难", "hp": 1.3, "budget": 1.15, "dew": -25, "speed": 1.06, "desc": "害虫血量 +30%，数量更多，跑得更快"},
]

# 当前日期所在的 ISO 周，例如 "2026-W51"
static func iso_week_key(unix_day: int = -1) -> String:
	if unix_day < 0:
		var dd := Time.get_date_dict_from_system()
		unix_day = int(Time.get_unix_time_from_datetime_dict({"year": dd["year"], "month": dd["month"], "day": dd["day"], "hour": 12, "minute": 0, "second": 0}) / 86400)
	var wd := posmod(unix_day + 3, 7)          # 1970-01-01 是星期四：周一 = 0
	var thu := unix_day - wd + 3
	var ty := int(Time.get_date_dict_from_unix_time(thu * 86400)["year"])
	var jan1 := int(Time.get_unix_time_from_datetime_dict({"year": ty, "month": 1, "day": 1, "hour": 12, "minute": 0, "second": 0}) / 86400)
	var wk := int(floor(float(thu - jan1) / 7.0)) + 1
	return "%d-W%02d" % [ty, wk]

const WEEKLY_NAMES := ["周末花市", "长夜守望", "虫潮来袭", "风雨花园", "铁甲行军", "园丁大考", "星光温室", "丰收保卫战"]
const WEEKLY_TWISTS := ["fixed", "mini_boss", "swarm", "armored", "night"]
const TWIST_TEXT := {"fixed": "固定阵容：只能用本周指定的 8 种植物", "mini_boss": "最后一波蝗虫大王亲自来探路", "swarm": "虫潮：小虫数量翻倍", "armored": "铁甲周：硬壳害虫特别多", "night": "长夜：整关都在月夜温室"}

# 每周特别关：同一周（ISO 周）所有玩家拿到同一关，12 波，一个本周特色 + 一条随机规则
static func make_weekly(week: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("garden-guard-weekly-" + week)
	var twist: String = WEEKLY_TWISTS[r.randi_range(0, WEEKLY_TWISTS.size() - 1)]
	var lv := {"id": "每周", "ch": r.randi_range(0, 4), "name": WEEKLY_NAMES[r.randi_range(0, WEEKLY_NAMES.size() - 1)], "weekly": true, "week": week, "twist": twist,
		"waves": 12, "base": 2.0, "growth": 0.9, "start": 300, "reward": {}}
	var pool := [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2]]
	var extra := DAILY_PESTS.slice(3)
	for i in 5:
		var k := r.randi_range(0, extra.size() - 1)
		pool.append(extra[k])
		extra.remove_at(k)
	match twist:
		"fixed":
			var pl := PLANT_ORDER.duplicate()
			pl.erase("dew")
			var pick := ["dew"]
			while pick.size() < 8:
				var q: String = pl[r.randi_range(0, pl.size() - 1)]
				pl.erase(q)
				pick.append(q)
			if not pick.has("burr") and not pick.has("reed") and not pick.has("cone"):
				pick[7] = "burr"
			lv["fixed"] = pick
			lv["start"] = 325
		"mini_boss":
			lv["boss"] = true
			lv["mini"] = true
			lv["growth"] = 0.8
		"swarm":
			pool.append(["aphid", 0, 4])
			pool.append(["ant", 1, 3])
			lv["base"] = 2.6
		"armored":
			pool.append(["beetle", 0, 3])
			pool.append(["weevil", 4, 2])
			lv["growth"] = 0.8
		"night":
			lv["ch"] = 3
			lv["fog"] = 7
	lv["pool"] = pool
	var mods := ["speed", "rows", "no_carts", "slots"]
	var m: String = mods[r.randi_range(0, mods.size() - 1)]
	match m:
		"speed": lv["speed"] = 1.12
		"rows":
			lv["rows"] = [1, 2, 3]
			lv["growth"] = float(lv["growth"]) * 0.85
		"no_carts": lv["no_carts"] = true
		"slots":
			if not lv.has("fixed"):
				lv["slots"] = 7
	lv["sub"] = "%s 的每周特别关：%s。本周第一次通关奖励 5 颗花种！" % [week, TWIST_TEXT[twist]]
	return lv

# 植物皮肤：用着色器改颜色（不增加安装包体积）。mode 0 全身 / 1 只改叶子 / 2 只改花和身体
const SKINS := [
	{"id": "base", "name": "原色", "cost": 0, "desc": "植物本来的样子"},
	{"id": "autumn", "name": "秋叶", "cost": 3, "mode": 1, "shift": -0.2, "sat": 1.12, "val": 1.0, "desc": "叶子换上秋天的橙红"},
	{"id": "sakura", "name": "樱语", "cost": 4, "mode": 2, "set_hue": 0.93, "sat": 0.75, "val": 1.08, "desc": "花朵和身体染成樱花粉"},
	{"id": "moon", "name": "月白", "cost": 4, "mode": 0, "shift": 0.0, "sat": 0.35, "val": 1.12, "tint": [0.88, 0.94, 1.0], "desc": "淡淡的月光白"},
	{"id": "gold", "name": "金辉", "cost": 6, "mode": 2, "set_hue": 0.12, "sat": 1.15, "val": 1.08, "desc": "闪闪发亮的金色"},
]

static func skin_def(id: String) -> Dictionary:
	for s in SKINS:
		if s["id"] == id:
			return s
	return SKINS[0]

# 关卡编辑器
const EDITOR_PESTS := ["snail", "ant", "aphid", "beetle", "caterpillar", "pillbug", "hopper", "moth", "ladybug", "dragonfly", "spider", "leafbug", "medic", "thief", "mole", "weevil", "king"]
const EDITOR_MAX_WAVES := 12
const EDITOR_MAX_PER_WAVE := 30
const THEME_NAMES := ["清晨菜园", "午后花圃", "黄昏果园", "月夜温室", "大王巢穴"]

static func empty_custom() -> Dictionary:
	return {"name": "我的关卡", "ch": 0, "start": 200, "fixed": ["dew", "burr", "shell", "frost", "chili", "mint"],
		"wave_list": [["snail", "snail", "ant"], ["snail", "ant", "ant", "beetle"], ["beetle", "ant", "ant", "snail", "snail", "aphid"]],
		"fog": false, "speed": false, "no_sky": false, "no_carts": false, "rows3": false}

# 把编辑器里的数据变成游戏能玩的关卡
static func custom_to_level(c: Dictionary) -> Dictionary:
	var wl: Array = []
	for w in c.get("wave_list", []):
		var ww: Array = []
		for k in w:
			if ENEMIES.has(str(k)):
				ww.append(str(k))
		if not ww.is_empty():
			wl.append(ww)
	if wl.is_empty():
		wl = [["snail"]]
	var kinds := []
	for w in wl:
		for k in w:
			if not kinds.has(k) and k != "king":
				kinds.append(k)
	var pool := []
	for k in kinds:
		pool.append([k, 0, 1])
	var lv := {"id": "自制", "ch": clampi(int(c.get("ch", 0)), 0, 4), "name": str(c.get("name", "我的关卡")), "custom": true,
		"waves": wl.size(), "wave_list": wl, "base": 0.0, "growth": 0.0, "pool": pool, "start": clampi(int(c.get("start", 200)), 50, 1000), "reward": {},
		"sub": "自制关卡 · %d 波" % wl.size()}
	var fx: Array = []
	for p in c.get("fixed", []):
		if PLANTS.has(str(p)) and not fx.has(str(p)):
			fx.append(str(p))
	if fx.is_empty():
		fx = ["dew", "burr"]
	lv["fixed"] = fx.slice(0, MAX_SLOTS)
	if c.get("fog", false): lv["fog"] = 6
	if c.get("speed", false): lv["speed"] = 1.15
	if c.get("no_sky", false): lv["no_sky"] = true
	if c.get("no_carts", false): lv["no_carts"] = true
	if c.get("rows3", false): lv["rows"] = [1, 2, 3]
	for w in wl:
		if w.has("king"):
			lv["boss_custom"] = true
	return lv

# 每日挑战：用日期做种子，随机场景、害虫组合和两条特殊规则
const DAILY_PESTS := [["snail", 0, 2], ["ant", 0, 2], ["aphid", 0, 2], ["beetle", 1, 2], ["caterpillar", 1, 2], ["pillbug", 1, 2], ["hopper", 1, 2], ["moth", 2, 2], ["ladybug", 2, 2], ["dragonfly", 2, 1], ["spider", 2, 2], ["leafbug", 2, 1], ["medic", 3, 1], ["thief", 3, 1], ["mole", 3, 1], ["weevil", 4, 1]]
const DAILY_MODS := ["speed", "fog", "rows", "no_sky", "slots", "no_carts", "belt"]
const DAILY_NAMES := ["露珠与风", "花园奇遇", "今日来客", "小虫狂欢", "园丁的考验", "叶影迷踪", "午夜访客", "花开时分"]

static func make_daily(date: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("garden-guard-daily-" + date)
	var lv := {"id": "每日", "ch": r.randi_range(0, 4), "name": DAILY_NAMES[r.randi_range(0, DAILY_NAMES.size() - 1)], "daily": true,
		"waves": r.randi_range(8, 10), "base": 1.8, "growth": 1.0, "start": 250, "reward": {}}
	lv["sub"] = "%s 的每日挑战：每天都不一样！第一次通关奖励 3 颗花种。" % date
	var pool := [["snail", 0, 2], ["ant", 0, 2]]
	var extra := DAILY_PESTS.slice(2)
	for i in 5:
		var k := r.randi_range(0, extra.size() - 1)
		pool.append(extra[k])
		extra.remove_at(k)
	lv["pool"] = pool
	var mods := DAILY_MODS.duplicate()
	for i in 2:
		var m: String = mods[r.randi_range(0, mods.size() - 1)]
		mods.erase(m)
		match m:
			"speed": lv["speed"] = 1.15
			"fog": lv["fog"] = 6
			"rows":
				lv["rows"] = [1, 2, 3]
				lv["growth"] = 0.85
			"no_sky":
				lv["no_sky"] = true
				lv["start"] = 350
			"slots": lv["slots"] = 6
			"no_carts": lv["no_carts"] = true
			"belt":
				lv["start"] = 0
				lv["belt"] = [["burr", 4], ["shell", 2], ["frost", 3], ["bamboo", 1], ["chili", 1], ["bell", 2], ["reed", 2], ["cone", 1], ["thistle", 1], ["mint", 1]]
				lv["belt_gap"] = 4.8
	return lv

static func theme_of(lv: Dictionary) -> int:
	return int(CHAPTERS[int(lv["ch"])]["theme"])

# 本关的特殊规则（显示在选关、选植物和图鉴里）
static func rules_of(lv: Dictionary) -> Array:
	var r := []
	if lv.has("belt"):
		r.append(["传送带", "不用露珠，种传送带送来的植物"])
	if lv.has("rows"):
		r.append(["只有 %d 行" % Array(lv["rows"]).size(), "其他行无法种植，害虫也不会走"])
	if lv.has("fog"):
		r.append(["浓雾", "右边 %d 列被雾挡住，看不清害虫" % (COLS - int(lv["fog"]))])
	if lv.has("speed"):
		r.append(["急行军", "害虫移动速度 ×%s" % str(lv["speed"])])
	if lv.get("no_sky", false):
		r.append(["无天降露珠", "只能靠晨露花产出露珠"])
	if lv.get("no_carts", false):
		r.append(["没有小车", "害虫走到尽头就直接失败"])
	if lv.has("slots"):
		r.append(["限带 %d 种" % int(lv["slots"]), "本关最多带 %d 种植物" % int(lv["slots"])])
	if lv.get("mini", false):
		r.append(["首领探路", "蝗虫大王会来，打掉一部分血它就会逃走"])
	elif lv.get("boss", false):
		r.append(["最终首领", "蝗虫大王会在最后一波登场"])
	if lv.get("endless", false):
		r.append(["无尽", "波数无限，越往后越难"])
	return r

static func reward_text(rw: Dictionary) -> String:
	if rw.has("plant"):
		return "新植物：" + str(PLANTS[rw["plant"]]["name"])
	if rw.has("slot"):
		return "卡槽 +1"
	if rw.has("dew"):
		return "开局露珠 +%d" % int(rw["dew"])
	if rw.has("endless"):
		return "开启无尽模式"
	return ""

# 某植物在哪一关获得（-1 = 初始拥有）
static func plant_reward_level(id: String) -> int:
	for i in LEVELS.size():
		if Dictionary(LEVELS[i]["reward"]).get("plant", "") == id:
			return i
	return -1

# 某害虫第一次登场的关卡
static func pest_first_level(id: String) -> int:
	var key := "caterpillar" if id == "caterpillar_small" else id
	for i in LEVELS.size():
		var lv: Dictionary = LEVELS[i]
		if key == "king":
			if lv.get("boss", false):
				return i
		else:
			for pe in lv["pool"]:
				if pe[0] == key:
					return i
	return 0
