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

	# ---- v2.0 第四批植物 ----
	"honey": {"name": "蜜罐花", "cost": 100, "cd": 12.0, "hp": 300, "desc": "攒满一罐蜂蜜，产出一颗值 75 的大露珠（起步慢）"},
	"moss": {"name": "萤光苔", "cost": 25, "cd": 7.5, "hp": 200, "desc": "夜里醒来的小苔藓，产出小露珠，长大后露珠变大"},
	"crystal": {"name": "冰晶果", "cost": 125, "cd": 40.0, "hp": 99999, "desc": "一用就碎：冻住全场害虫 4 秒"},
	"fan": {"name": "蒲扇叶", "cost": 75, "cd": 25.0, "hp": 99999, "desc": "一用就碎：大风吹飞所有飞虫，地面害虫后退，浓雾散开"},
	"pome": {"name": "石榴炮", "cost": 250, "cd": 7.5, "hp": 300, "desc": "抛出大石榴，炸开后溅射周围 3×3 格"},
	"prism": {"name": "棱镜花", "cost": 200, "cd": 7.5, "hp": 300, "desc": "射出一道彩虹光束，穿透整行害虫和护盾"},
	"acorn": {"name": "橡果投手", "cost": 100, "cd": 7.5, "hp": 300, "desc": "便宜的抛射手，橡果越过屋脊和护墙"},
	"puffball": {"name": "孢雾菇", "cost": 75, "cd": 7.5, "hp": 300, "desc": "夜里喷出孢子云，伤害前方 3 格半内所有害虫，能熏到隐身的"},
	"hyacinth": {"name": "水葫芦", "cost": 100, "cd": 7.5, "hp": 300, "desc": "只能种在水面上，喷出水弹，能打到潜水的害虫"},
	"caltrop": {"name": "菱刺", "cost": 50, "cd": 20.0, "hp": 300, "desc": "只能种在水面上，把第一只游过来的害虫拖下水"},
	"netfern": {"name": "粘网蕨", "cost": 125, "cd": 7.5, "hp": 300, "desc": "向空中射出粘网，把飞虫网下来；没有飞虫时射小种子"},
	"marigold": {"name": "鼓舞金盏", "cost": 125, "cd": 15.0, "hp": 300, "desc": "为周围 3×3 格的植物加油，攻击和产出速度 +35%"},
	"pear": {"name": "刺梨盾", "cost": 125, "cd": 25.0, "hp": 2600, "desc": "满身尖刺的护墙，啃它的害虫会被扎伤"},
	"armor": {"name": "藤编甲", "cost": 125, "cd": 25.0, "hp": 2000, "desc": "套在已有植物外面的藤编护甲，害虫要先啃坏它"},
	"burrking": {"name": "刺球王", "cost": 200, "cd": 10.0, "hp": 400, "desc": "只能种在刺球藤上：同时向本行和上下两行发射尖刺"},
	"nettle": {"name": "荨麻毯", "cost": 100, "cd": 7.5, "hp": 300, "desc": "铺在地上的荨麻，害虫走过就被扎，不会被啃（会被重甲碾碎）"},
	"lantern": {"name": "灯笼果", "cost": 25, "cd": 20.0, "hp": 300, "desc": "照亮周围 3×3 格：驱散浓雾，让隐身的害虫现形"},
	"ember": {"name": "炭火菊", "cost": 175, "cd": 7.5, "hp": 300, "desc": "发射会燃烧的火种；暖意护住周围 3×3 格不被冰冻，还能融化雪球"},
	"snare": {"name": "缠根草", "cost": 100, "cd": 7.5, "hp": 300, "desc": "伸出根须缠住前方 3 格内的害虫，让它 3 秒动弹不得"},
	"corona": {"name": "日冕花", "cost": 325, "cd": 15.0, "hp": 350, "desc": "蓄力 7 秒，射出炽热日球，炸伤一大片害虫并点燃它们"},
	# ---- v2.3 第五批植物（20 种原创） ----
	"sunbell": {"name": "金铃露", "cost": 100, "cd": 10.0, "hp": 300, "desc": "摇响花铃产出露珠，并加速周围 3×3 格植物的行动"},
	"lotusbank": {"name": "聚露莲", "cost": 125, "cd": 12.0, "hp": 350, "desc": "水陆两栖：蓄满能量后一次爆出 3 颗露珠"},
	"crossbow": {"name": "棘弓藤", "cost": 225, "cd": 10.0, "hp": 300, "desc": "三线射手：同时向本行及上下相邻两行发射尖刺"},
	"piercer": {"name": "箭竹笋", "cost": 175, "cd": 8.0, "hp": 320, "desc": "射出高速穿透竹箭，贯穿整行害虫并破甲"},
	"ricochet": {"name": "弹珠果", "cost": 175, "cd": 8.0, "hp": 300, "desc": "射出弹力坚果弹，命中后在附近害虫间弹射最多 3 次"},
	"mortar": {"name": "南瓜臼", "cost": 250, "cd": 12.0, "hp": 360, "desc": "迫击炮：向最远害虫抛射巨型种子弹，落地大范围溅射"},
	"starflower": {"name": "星芒草", "cost": 225, "cd": 10.0, "hp": 300, "desc": "发射高伤星光弹，自动追踪全场任意行的害虫"},
	"voltivy": {"name": "电光蔓", "cost": 200, "cd": 10.0, "hp": 300, "desc": "释放高频电弧，最多在 4 只害虫之间跳跃并短暂麻痹"},
	"gluepod": {"name": "琥珀豆", "cost": 150, "cd": 10.0, "hp": 300, "desc": "发射黏稠树脂弹，将害虫定身并减速"},
	"gustreed": {"name": "风笛苇", "cost": 150, "cd": 12.0, "hp": 320, "desc": "周期吹出强风波，击退前方 3 格害虫并吹伤飞虫"},
	"charmorchid": {"name": "迷香兰", "cost": 175, "cd": 14.0, "hp": 300, "desc": "喷吐迷香雾，使前方害虫陷入混乱停顿并撞伤同伴"},
	"frostbell": {"name": "雪铃兰", "cost": 200, "cd": 10.0, "hp": 300, "desc": "抛射冰霜花苞，落地形成 3×3 范围冰冻减速"},
	"ironbark": {"name": "铁木桩", "cost": 150, "cd": 22.0, "hp": 5200, "desc": "超高血量铁木护墙，被啃咬反弹尖刺并定期自回护甲"},
	"shieldmoss": {"name": "护盾苔", "cost": 125, "cd": 15.0, "hp": 400, "desc": "定期为自身及前后相邻植物套上吸收伤害的翠绿护盾"},
	"healbell": {"name": "青囊草", "cost": 125, "cd": 14.0, "hp": 380, "desc": "释放治愈花粉，恢复周围 3×3 植物血量并清除冰冻/蛛网"},
	"warhorn": {"name": "号角花", "cost": 150, "cd": 15.0, "hp": 320, "desc": "激昂光环：提升周围 3×3 格所有植物攻击速度 30%"},
	"snaptrap": {"name": "夹子草", "cost": 150, "cd": 14.0, "hp": 450, "desc": "一口吞咬前方近身害虫造成巨额伤害，咀嚼 12 秒后就绪"},
	"popcorn": {"name": "爆米花穗", "cost": 150, "cd": 32.0, "hp": 99999, "desc": "一用就碎：向周围 3×3 格连发 6 枚炽热爆粒重创害虫"},
	"coralspike": {"name": "珊瑚棘", "cost": 150, "cd": 8.0, "hp": 320, "desc": "只能种在水面上，快速连发双发珊瑚水刺，可打潜水害虫"},
	"glowcap": {"name": "夜星伞", "cost": 125, "cd": 8.0, "hp": 300, "desc": "全天清醒且照亮浓雾，射出穿透星尘光球"},
}
# 按获得顺序排列（图鉴、选植物界面都用这个顺序）
const PLANT_ORDER := ["dew", "burr", "shell", "frost", "vine", "mint", "chili", "bell", "bamboo", "berry",
	"puff", "twin", "thistle", "reed", "cone", "glow", "bubble", "aloe", "thump", "hive",
	"hyacinth", "caltrop", "honey", "netfern", "acorn", "pome", "marigold", "pear", "armor", "fan",
	"moss", "lantern", "puffball", "nettle", "snare", "prism", "burrking", "crystal", "corona", "ember",
	"sunbell", "lotusbank", "crossbow", "piercer", "ricochet", "mortar", "starflower", "voltivy", "gluepod", "gustreed",
	"charmorchid", "frostbell", "ironbark", "shieldmoss", "healbell", "warhorn", "snaptrap", "popcorn", "coralspike", "glowcap"]
const HEAVY_PLANTS := ["shell", "bamboo", "pear", "armor", "burrking", "ironbark"]   # 切叶蚁偷不动
const NIGHT_THEMES := [3, 4, 6, 9, 10]                # 月光菇在这些场景醒着

# 植物战斗数值（伤害 / 间隔）——游戏逻辑和图鉴都读这里，改数值只改这一处
# ---------------- v2.0 新植物规则 ----------------
const PLANT_ORDER_V2 := ["caltrop", "honey", "netfern", "acorn", "pome", "marigold", "pear", "armor", "fan",
	"lantern", "puffball", "nettle", "snare", "prism", "burrking", "crystal", "corona", "ember"]
const AQUATIC := ["hyacinth", "caltrop", "coralspike"]                     # 只能种在水面上
const WATER_OK := ["hyacinth", "caltrop", "coralspike", "lotusbank", "chili", "crystal", "fan", "popcorn", "armor"]   # 水面上能放的
const ON_TOP := {"armor": "", "burrking": "burr"}            # 叠种：armor 可套任意植物；burrking 只能种在刺球藤上
const INSTANT := ["chili", "crystal", "fan", "popcorn"]
const NIGHT_ONLY := ["glow", "moss", "puffball"]
const DEFENSIVE := ["shell", "bamboo", "pear", "armor", "ironbark"]
const FLAT_PLANTS := ["nettle"]                              # 害虫从上面走过去，不啃
const LOBBERS := ["puff", "cone", "acorn", "pome", "corona", "mortar", "frostbell"]
const HONEY_FIRST := 24.0
const HONEY_RATE := 30.0
const HONEY_VALUE := 75
const MOSS_FIRST := 8.0
const MOSS_RATE := 20.0
const MOSS_SMALL := 15
const MOSS_GROW := 90.0
const CRYSTAL_FREEZE := 4.0
const CRYSTAL_DMG := 20.0
const FAN_PUSH := 60.0
const POME_RATE := 3.2
const POME_DMG := 70.0
const POME_SPLASH := 35.0
const PRISM_RATE := 2.6
const PRISM_DMG := 40.0
const ACORN_RATE := 2.2
const ACORN_DMG := 30.0
const PUFFBALL_RATE := 2.4
const PUFFBALL_DMG := 22.0
const PUFFBALL_RANGE := 3.5
const HYACINTH_RATE := 1.4
const HYACINTH_DMG := 22.0
const CALTROP_BOSS_DMG := 800.0
const NETFERN_RATE := 1.6
const NETFERN_DMG := 20.0
const MARIGOLD_BOOST := 1.35
const PEAR_THORN := 20.0
const NETTLE_DMG := 20.0
const NETTLE_RATE := 1.0
const EMBER_RATE := 1.6
const EMBER_DMG := 24.0
const BURN_DPS := 10.0
const BURN_TIME := 3.0
const EMBER_SPLASH := 8.0
const SNARE_RATE := 6.0
const SNARE_TIME := 3.0
const SNARE_DMG := 15.0
const SNARE_RANGE := 3.0
const CORONA_CHARGE := 7.0
const CORONA_DMG := 300.0
const CORONA_R := 1.2
# 场景机制：水面行、屋脊、寒潮
const THEME_WATER := {5: [1, 3], 11: [1, 2]}
const ROOF_THEMES := [7]
const ROOF_RIDGE_COL := 4        # 屋脊在第 4 列左侧：左边 4 列的直线子弹会撞上屋脊
const SNOW_THEMES := [8]
const FROST_GAP := [15.0, 21.0]
const FROST_TIME := 3.0
const SWIMMERS := ["strider", "diver", "crystalcrab"]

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

	# ---- v2.0 第四批害虫 ----
	"strider": {"name": "踏水黾", "hp": 260, "speed": 34.0, "dps": 40.0, "cost": 2, "desc": "只在水面行出现，滑得飞快"},
	"diver": {"name": "潜水龙虱", "hp": 420, "speed": 16.0, "dps": 55.0, "cost": 3, "desc": "潜在水下前进，只有水葫芦、菱刺和爆炸打得到；咬植物时才浮上来"},
	"cutworm": {"name": "地老虎", "hp": 380, "speed": 18.0, "dps": 50.0, "cost": 3, "desc": "从地下钻过来，啃倒第一株植物后才钻出地面；跺地、爆浆莓、荨麻能在地下对付它"},
	"hornet": {"name": "大胡蜂", "hp": 240, "speed": 28.0, "dps": 45.0, "cost": 3, "desc": "在空中悬停蜇植物，只有对空攻击打得到"},
	"eggfly": {"name": "播卵飞蝇", "hp": 300, "speed": 18.0, "dps": 0.0, "cost": 3, "desc": "在高空飞，每隔几秒往草坪上丢下蛆宝宝"},
	"maggot": {"name": "蛆宝宝", "hp": 90, "speed": 20.0, "dps": 25.0, "cost": 1, "desc": "播卵飞蝇丢下来的小家伙"},
	"clicker": {"name": "叩头虫", "hp": 340, "speed": 18.0, "dps": 45.0, "cost": 2, "desc": "“啪”地弹起，连续跳过两株植物；高墙竹挡得住"},
	"tortoise": {"name": "龟甲虫", "hp": 300, "speed": 13.0, "dps": 45.0, "cost": 3, "shield": 700, "dome": true, "desc": "透明穹顶挡住所有攻击（火焰伤害加倍），打碎才能伤到它"},
	"slug": {"name": "大蛞蝓", "hp": 500, "speed": 10.0, "dps": 45.0, "cost": 4, "desc": "被打倒后分裂成 2 只中蛞蝓，中蛞蝓还会再分裂"},
	"slug_m": {"name": "中蛞蝓", "hp": 220, "speed": 13.0, "dps": 35.0, "cost": 2, "desc": "大蛞蝓分出来的"},
	"slug_s": {"name": "小蛞蝓", "hp": 90, "speed": 18.0, "dps": 25.0, "cost": 1, "desc": "最小的蛞蝓，爬得最快"},
	"cricket": {"name": "鼓舞蟋蟀", "hp": 320, "speed": 14.0, "dps": 40.0, "cost": 3, "desc": "敲鼓鸣叫，让周围的害虫跑得更快"},
	"shepherd": {"name": "牧蚜蚁", "hp": 450, "speed": 11.0, "dps": 40.0, "cost": 4, "desc": "赶着蚜虫走，每隔一会儿召唤两只蚜虫"},
	"tiger": {"name": "虎甲", "hp": 260, "speed": 55.0, "dps": 70.0, "cost": 2, "desc": "全速冲刺，撞上植物后才慢下来狠狠地咬"},
	"rhino": {"name": "犀牛甲", "hp": 2200, "speed": 8.0, "dps": 120.0, "cost": 6, "desc": "重装坦克：撞上植物先猛冲一下，还会碾碎地上的荨麻和爆浆莓"},
	"cicada": {"name": "鸣蝉", "hp": 400, "speed": 12.0, "dps": 40.0, "cost": 4, "desc": "尖声长鸣，让周围 3×3 格的植物发呆 2.5 秒"},
	"termite": {"name": "白蚁", "hp": 300, "speed": 16.0, "dps": 40.0, "cost": 2, "desc": "专啃护墙，对石壳瓜、高墙竹、刺梨盾、藤编甲伤害 ×4"},
	"stick": {"name": "竹节虫", "hp": 380, "speed": 22.0, "dps": 45.0, "cost": 3, "desc": "撑着长腿跃过第一株植物，之后就走得慢了；高墙竹挡得住"},
	"dung": {"name": "推雪球甲虫", "hp": 400, "speed": 12.0, "dps": 45.0, "cost": 4, "shield": 800, "desc": "推着大雪球挡在前面，雪球撞上植物会把它压扁；火焰能融化雪球"},
	"mantis": {"name": "隐身螳螂", "hp": 420, "speed": 15.0, "dps": 90.0, "cost": 4, "desc": "隐身前进，打不到也看不清；被灯笼果照到、或开始捕食时才现形"},
	"snowmoth": {"name": "雪蛾", "hp": 220, "speed": 22.0, "dps": 0.0, "cost": 3, "desc": "在高空飞，经过的植物会被冻住 3 秒（炭火菊身边的不会）"},
	"balloon": {"name": "蒲公英蚜", "hp": 120, "speed": 20.0, "dps": 0.0, "cost": 2, "desc": "吊着蒲公英种子飘过所有植物；对空攻击能把种子打掉，让它掉下来"},
	"stag": {"name": "锹甲", "hp": 650, "speed": 13.0, "dps": 200.0, "cost": 4, "desc": "一对大颚，咔嚓一下就能剪断植物"},
	"longhorn": {"name": "天牛将军", "hp": 7800, "speed": 6.0, "dps": 420.0, "cost": 0, "desc": "三阶段首领：重甲召唤 → 甲壳碎裂后起飞轰炸 → 落地狂暴"},
	"termqueen": {"name": "白蚁女王", "hp": 12000, "speed": 4.0, "dps": 450.0, "cost": 0, "desc": "最终首领：召唤白蚁 → 钻地换行 → 狂暴产卵"},
	# ---- v2.3 第五批害虫（20 种常规/精英 + 5 全新首领，全部原创） ----
	"armadillo": {"name": "铠甲潮虫", "hp": 520, "speed": 13.0, "dps": 55.0, "cost": 3, "shield": 420, "desc": "分段重甲减伤，破甲后加速推进"},
	"charger": {"name": "冲锋角蝉", "hp": 360, "speed": 18.0, "dps": 60.0, "cost": 3, "desc": "入场高速冲刺，撞到第一株植物造成重击"},
	"flea": {"name": "弹跳跳蚤", "hp": 260, "speed": 22.0, "dps": 40.0, "cost": 2, "desc": "身手敏捷，能连续跳过前方矮植物"},
	"wasp": {"name": "巡航黄蜂", "hp": 320, "speed": 20.0, "dps": 45.0, "cost": 3, "desc": "低空飞行，定期向植物发射远程毒针"},
	"tunnelworm": {"name": "钻地蚓", "hp": 440, "speed": 19.0, "dps": 55.0, "cost": 3, "desc": "从地下潜行到防线中段钻出偷袭"},
	"broodfly": {"name": "育虫蝇", "hp": 380, "speed": 15.0, "dps": 25.0, "cost": 3, "desc": "飞行母虫，定期在身边召唤 2 只小蚜虫"},
	"drummer": {"name": "战鼓甲", "hp": 540, "speed": 13.0, "dps": 45.0, "cost": 4, "desc": "敲击背鼓，让周围同伴移动与啃咬加速 40%"},
	"aegisbug": {"name": "盾卫蝽", "hp": 480, "speed": 13.0, "dps": 45.0, "cost": 4, "shield": 300, "desc": "定期为周围同伴套上临时护盾"},
	"dewthief": {"name": "贪露蜂", "hp": 240, "speed": 30.0, "dps": 25.0, "cost": 2, "desc": "高速飞来吸走场上露珠后加速逃逸"},
	"mudspitter": {"name": "泥浆蠹", "hp": 460, "speed": 13.0, "dps": 45.0, "cost": 3, "desc": "远程喷吐泥团，让植物攻速大幅下降"},
	"frostbeetle": {"name": "寒冰甲", "hp": 760, "speed": 14.0, "dps": 65.0, "cost": 4, "desc": "抗冰精英：免疫冰冻与减速效果"},
	"pyrobug": {"name": "赤焰瓢虫", "hp": 680, "speed": 16.0, "dps": 60.0, "cost": 4, "desc": "抗火精英：减免火焰爆炸伤害，死亡时灼伤近身植物"},
	"sporesplit": {"name": "分裂孢虫", "hp": 420, "speed": 15.0, "dps": 50.0, "cost": 3, "desc": "被击败时分裂成 2 只高速小毛虫继续前进"},
	"bombbeetle": {"name": "爆裂甲", "hp": 460, "speed": 18.0, "dps": 75.0, "cost": 4, "desc": "濒死或贴近植物时自爆，重创周围植物"},
	"shadowmoth": {"name": "影翼蛾", "hp": 300, "speed": 22.0, "dps": 45.0, "cost": 3, "desc": "间歇进入半隐身飞行，靠近植物才显形"},
	"crystalcrab": {"name": "晶壳蟹", "hp": 620, "speed": 15.0, "dps": 60.0, "cost": 4, "desc": "水陆双栖，晶壳折射减免直线子弹伤害"},
	"vinecutter": {"name": "剪枝天牛", "hp": 640, "speed": 14.0, "dps": 85.0, "cost": 4, "desc": "锋利大颚，对防御护墙造成双倍啃咬伤害"},
	"mirrorbug": {"name": "镜背虫", "hp": 520, "speed": 14.0, "dps": 55.0, "cost": 4, "shield": 450, "desc": "晶镜护盾正面吸收高额伤害"},
	"leechslug": {"name": "吸汁蝓", "hp": 720, "speed": 12.0, "dps": 65.0, "cost": 4, "desc": "每次啃咬植物都会回复自身生命值"},
	"goliath": {"name": "巨角兜虫", "hp": 1600, "speed": 9.5, "dps": 110.0, "cost": 5, "desc": "重装精英：巨型硬甲，推进极难阻挡"},
	"boss_mantis": {"name": "翡翠螳螂王", "hp": 10500, "speed": 6.0, "dps": 380.0, "cost": 0, "desc": "星光温室首领：召唤影翼蛾 → 跨行换路镰斩 → 狂暴连斩"},
	"boss_crab": {"name": "珊瑚巨蟹皇", "hp": 11800, "speed": 5.0, "dps": 400.0, "cost": 0, "desc": "珊瑚溪畔中段首领：召唤水军 → 潮汐巨浪减速 → 双钳重砸"},
	"boss_moth": {"name": "星光巨蛾后", "hp": 13000, "speed": 5.5, "dps": 360.0, "cost": 0, "desc": "珊瑚溪畔关底首领：空中召唤 → 幻影鳞粉加速 → 极光风暴"},
	"boss_beetle": {"name": "熔岩独角帝", "hp": 14500, "speed": 5.2, "dps": 460.0, "cost": 0, "desc": "云端露台中段首领：熔岩抗火 → 陨石轰炸 → 狂暴护盾震地"},
	"boss_centipede": {"name": "百足古虫皇", "hp": 16500, "speed": 4.8, "dps": 500.0, "cost": 0, "desc": "终极首领：古甲召唤 → 掘地换路毒雾 → 终极虫潮震地"},
}

# v2.0 害虫数值
const MAGGOT_RATE := 6.0
const CLICK_HOPS := 2
const DOME_FIRE_MUL := 2.0
const CRICKET_RATE := 5.0
const CRICKET_RANGE := 150.0
const CRICKET_BOOST := 1.4
const SHEPHERD_RATE := 10.0
const RHINO_RAM := 400.0
const CICADA_RATE := 8.0
const CICADA_STUN := 2.5
const TERMITE_MUL := 4.0
const SNOWBALL_CRUSH := 800.0
const HORNET_H := -60.0
const LONGHORN_SUMMON := 12.0
const QUEEN_SUMMON := 10.0
const BOSSES := ["king", "longhorn", "termqueen", "boss_mantis", "boss_crab", "boss_moth", "boss_beetle", "boss_centipede"]
const AIR_HIGH := ["dragonfly", "hornet", "eggfly", "snowmoth", "balloon"]

# ---------------- 关卡 ----------------
# 10 章 74 关 + 无尽模式。字段说明：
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
	{"name": "荷塘水园", "sub": "水面上的新对手", "theme": 5},
	{"name": "雾夜竹林", "sub": "浓雾里藏着看不见的东西", "theme": 6},
	{"name": "温室屋顶", "sub": "屋脊挡住了直射，抛射手大显身手", "theme": 7},
	{"name": "冬雪花园", "sub": "寒潮会冻住植物", "theme": 8},
	{"name": "虫后深巢", "sub": "直捣害虫军团的老巢", "theme": 9},
	{"name": "星光温室", "sub": "星辉下的水晶花房，全新夜行与精英害虫登场", "theme": 10},
	{"name": "珊瑚溪畔", "sub": "双水路贯穿花圃，迎战珊瑚巨蟹皇与星光巨蛾后", "theme": 11},
	{"name": "云端露台", "sub": "漂浮云海的花园之巅，决战熔岩独角帝与百足古虫皇", "theme": 12},
]

const START_PLANTS := ["dew", "burr"]
const BASE_SLOTS := 6
const MAX_SLOTS := 10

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
	{"id": "2-4", "ch": 1, "name": "滚滚鼠妇", "sub": "鼠妇缩成球滚过来，撞上植物才会展开。", "waves": 8, "base": 1.5, "growth": 0.8,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["pillbug", 1, 2], ["caterpillar", 2, 1]], "start": 250, "reward": {"plant": "berry"}},
	{"id": "2-5", "ch": 1, "name": "烈日甲虫军", "sub": "章节决战：太阳太晒不掉露珠，甲虫大军压境！", "waves": 10, "base": 1.5, "growth": 0.6,
		"pool": [["snail", 0, 3], ["ant", 0, 2], ["beetle", 0, 2], ["pillbug", 3, 2], ["caterpillar", 2, 2]], "start": 425, "no_sky": true, "finale": true, "reward": {"plant": "puff"}},
	# ---- 第 3 章 黄昏果园 ----
	{"id": "3-1", "ch": 2, "name": "跳跳蝗虫", "sub": "蝗虫会跳过第一株植物，高墙竹它可跳不过去！", "waves": 8, "base": 1.8, "growth": 1.05,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["hopper", 1, 3], ["aphid", 2, 1]], "start": 150, "reward": {"plant": "twin"}},
	{"id": "3-2", "ch": 2, "name": "夜蛾低飞", "sub": "限带 6 种植物！夜蛾会飞过第一株植物。", "waves": 8, "base": 1.8, "growth": 1.0,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["hopper", 1, 2], ["moth", 1, 3], ["caterpillar", 2, 1]], "start": 150, "slots": 6, "reward": {"plant": "thistle"}},
	{"id": "3-3", "ch": 2, "name": "盾甲瓢虫", "sub": "瓢虫的盾挡住直线子弹，从上面打或者干脆刺穿它！", "waves": 9, "base": 2.0, "growth": 0.95,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["hopper", 2, 1], ["ladybug", 1, 2]], "start": 150, "reward": {"plant": "reed"}},
	{"id": "3-4", "ch": 2, "name": "蜻蜓与雾", "sub": "果园起雾了，蓝晶蜻蜓从高空飞来！", "waves": 9, "base": 1.8, "growth": 0.95,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["hopper", 1, 2], ["moth", 2, 1], ["dragonfly", 2, 2], ["ladybug", 3, 1]], "start": 200, "fog": 5, "reward": {"plant": "cone"}},
	{"id": "3-5", "ch": 2, "name": "大王来探路", "sub": "章节决战：蝗虫大王亲自来探路了！把它打跑！", "waves": 9, "base": 1.8, "growth": 1.05,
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
	{"id": "4-5", "ch": 3, "name": "月夜突袭", "sub": "章节决战：浓雾里，害虫们加快脚步杀过来了！", "waves": 10, "base": 2.0, "growth": 1.0,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 1, 2], ["moth", 1, 1], ["dragonfly", 1, 1], ["caterpillar", 1, 1], ["spider", 2, 2], ["leafbug", 2, 1], ["mole", 3, 1], ["weevil", 4, 2]], "start": 250, "fog": 6, "speed": 1.1, "finale": true, "reward": {"plant": "hive"}},
	# ---- 第 5 章 大王巢穴 ----
	{"id": "5-1", "ch": 4, "name": "急救甲虫", "sub": "急救甲虫会给周围的害虫回血，优先干掉它！", "waves": 10, "base": 1.8, "growth": 0.7,
		"pool": [["snail", 0, 1], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 0, 2], ["moth", 0, 1], ["medic", 1, 2], ["ladybug", 1, 2], ["spider", 2, 1], ["weevil", 3, 1]], "start": 300, "reward": {"slot": 1}},
	{"id": "5-2", "ch": 4, "name": "切叶蚁大盗", "sub": "只有中间三行，切叶蚁会把植物偷走！", "waves": 9, "base": 1.8, "growth": 0.95,
		"pool": [["ant", 0, 2], ["beetle", 0, 2], ["thief", 0, 3], ["hopper", 1, 2], ["aphid", 1, 2], ["pillbug", 1, 1], ["medic", 2, 1], ["weevil", 3, 1]], "start": 225, "rows": [1, 2, 3], "speed": 1.15, "reward": {"dew": 25}},
	{"id": "5-3", "ch": 4, "name": "最后的补给", "sub": "限带 6 种植物，天上也不掉露珠了。", "waves": 10, "base": 1.9, "growth": 0.85,
		"pool": [["snail", 0, 1], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 0, 1], ["moth", 0, 1], ["dragonfly", 1, 1], ["ladybug", 1, 2], ["leafbug", 1, 1], ["spider", 1, 1], ["mole", 2, 1], ["thief", 2, 1], ["medic", 2, 1], ["weevil", 2, 2]], "start": 400, "no_sky": true, "slots": 6, "reward": {"dew": 25}},
	{"id": "5-4", "ch": 4, "name": "蝗虫大王", "sub": "最终决战！击败蝗虫大王，保卫花园！", "waves": 10, "base": 1.8, "growth": 0.75,
		"pool": [["snail", 0, 1], ["ant", 0, 2], ["beetle", 0, 2], ["hopper", 0, 2], ["caterpillar", 0, 1], ["moth", 0, 1], ["dragonfly", 1, 1], ["ladybug", 1, 2], ["spider", 1, 1], ["medic", 2, 1], ["leafbug", 2, 1], ["weevil", 2, 2]], "start": 400, "boss": true, "finale": true, "reward": {"endless": true}},
	# ---- 第 6 章 荷塘水园 ----
	{"id": "6-1", "ch": 5, "name": "荷叶初露", "sub": "池塘有两条水路！先种水葫芦守住水面，水面只能种水生植物。", "waves": 7, "base": 1.4, "growth": 0.7,
		"pool": [["snail", 0, 3], ["ant", 0, 2], ["strider", 1, 3]], "start": 200, "reward": {"plant": "caltrop"}, "grant": "hyacinth"},
	{"id": "6-2", "ch": 5, "name": "水黾滑行", "sub": "踏水黾在水面上滑得飞快，菱刺能一口把它拖下水。", "waves": 8, "base": 1.6, "growth": 0.8,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 3], ["beetle", 1, 2], ["caterpillar", 2, 1]], "start": 200, "reward": {"plant": "honey"}},
	{"id": "6-3", "ch": 5, "name": "潜水龙虱", "sub": "龙虱潜在水下，只有水葫芦和菱刺打得到它。", "waves": 8, "base": 1.7, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 2], ["beetle", 1, 2], ["diver", 1, 3], ["aphid", 2, 1]], "start": 225, "reward": {"plant": "netfern"}},
	{"id": "6-4", "ch": 5, "name": "蒲公英飘飘", "sub": "蒲公英蚜会飘过所有植物，用粘网蕨或天蓟把它打下来！", "waves": 9, "base": 1.8, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 2], ["diver", 1, 2], ["balloon", 1, 3], ["beetle", 2, 2], ["moth", 2, 1]], "start": 225, "reward": {"plant": "acorn"}},
	{"id": "6-5", "ch": 5, "name": "龟甲虫", "sub": "龟甲虫的穹顶挡住一切攻击，集中火力打碎它。", "waves": 9, "base": 1.65, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 2], ["diver", 1, 2], ["tortoise", 1, 3], ["beetle", 1, 1], ["ladybug", 2, 1], ["balloon", 3, 1]], "start": 250, "reward": {"plant": "pome"}},
	{"id": "6-6", "ch": 5, "name": "荷塘传送带", "sub": "传送带送来水陆两用的植物，抓紧种下！", "waves": 9, "base": 2.0, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 3], ["diver", 1, 2], ["beetle", 1, 2], ["tortoise", 3, 1]], "start": 0, "reward": {"slot": 1}, "belt": [["hyacinth", 4], ["caltrop", 2], ["burr", 3], ["acorn", 2], ["netfern", 1], ["shell", 2], ["frost", 2], ["chili", 1]], "belt_gap": 4.4},
	{"id": "6-7", "ch": 5, "name": "大蛞蝓", "sub": "大蛞蝓打倒后会分裂两次，溅射的石榴炮最合适。", "waves": 9, "base": 1.9, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 2], ["diver", 1, 2], ["slug", 1, 3], ["caterpillar", 2, 1], ["balloon", 3, 1]], "start": 250, "reward": {"plant": "marigold"}},
	{"id": "6-8", "ch": 5, "name": "大胡蜂", "sub": "大胡蜂悬停在空中蜇植物，地面攻击打不到它！", "waves": 10, "base": 1.75, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 2], ["diver", 1, 2], ["hornet", 1, 2], ["beetle", 1, 2], ["slug", 3, 1], ["tortoise", 4, 1]], "start": 275, "reward": {"plant": "pear"}},
	{"id": "6-9", "ch": 5, "name": "夜雨荷塘", "sub": "下雨天不掉露珠，靠经济植物撑住局面。", "waves": 10, "base": 1.5, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 2], ["diver", 0, 2], ["hopper", 1, 2], ["pillbug", 1, 1], ["tortoise", 2, 1], ["hornet", 2, 1], ["slug", 3, 1]], "start": 550, "reward": {"plant": "armor"}, "no_sky": true},
	{"id": "6-10", "ch": 5, "name": "荷塘决战", "sub": "章节决战：水陆两路一起压过来，蝗虫大王也来探路了！", "waves": 11, "base": 2.0, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["strider", 0, 2], ["diver", 0, 2], ["beetle", 1, 2], ["balloon", 1, 1], ["tortoise", 2, 1], ["slug", 2, 1], ["hornet", 3, 1], ["ladybug", 3, 1]], "start": 275, "reward": {"plant": "fan"}, "finale": true, "boss": true, "mini": true},
	# ---- 第 7 章 雾夜竹林 ----
	{"id": "7-1", "ch": 6, "name": "萤火初明", "sub": "竹林里起了雾，又是夜晚。萤光苔是夜里便宜的露珠来源。", "waves": 8, "base": 1.6, "growth": 0.8,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["moth", 1, 1], ["caterpillar", 2, 1]], "start": 150, "reward": {"plant": "lantern"}, "grant": "moss", "fog": 6},
	{"id": "7-2", "ch": 6, "name": "隐身螳螂", "sub": "螳螂隐身靠近，用灯笼果照亮它！", "waves": 8, "base": 1.7, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["mantis", 1, 2], ["moth", 2, 1]], "start": 175, "reward": {"plant": "puffball"}, "fog": 6},
	{"id": "7-3", "ch": 6, "name": "地老虎", "sub": "地老虎躲在土里啃根，跺跺菇和荨麻毯对付它。", "waves": 9, "base": 1.75, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["cutworm", 1, 3], ["mole", 2, 1], ["mantis", 3, 1]], "start": 175, "reward": {"plant": "nettle"}, "fog": 6},
	{"id": "7-4", "ch": 6, "name": "鼓舞蟋蟀", "sub": "蟋蟀一敲鼓，周围的害虫都跑得更快，优先解决它！", "waves": 9, "base": 1.7, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 3], ["beetle", 1, 2], ["cricket", 1, 2], ["cutworm", 2, 1], ["mantis", 3, 1]], "start": 175, "reward": {"plant": "snare"}, "fog": 5},
	{"id": "7-5", "ch": 6, "name": "竹林传送带", "sub": "雾中的传送带，看清楚再种。", "waves": 9, "base": 2.0, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["mantis", 1, 1], ["cutworm", 2, 1], ["cricket", 2, 1]], "start": 0, "reward": {"seeds": 5}, "belt": [["puffball", 3], ["lantern", 2], ["burr", 3], ["snare", 2], ["nettle", 2], ["glow", 3], ["shell", 2], ["chili", 1]], "belt_gap": 4.4, "fog": 5},
	{"id": "7-6", "ch": 6, "name": "播卵飞蝇", "sub": "飞蝇在高空丢下蛆宝宝，带上对空植物！", "waves": 9, "base": 1.5, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["eggfly", 2, 1], ["moth", 1, 1], ["mantis", 4, 1]], "start": 200, "reward": {"plant": "prism"}, "fog": 6},
	{"id": "7-7", "ch": 6, "name": "牧蚜蚁", "sub": "牧蚜蚁会不停召唤蚜虫，别让它走太远。", "waves": 10, "base": 1.6, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["aphid", 0, 2], ["beetle", 1, 2], ["shepherd", 1, 2], ["cricket", 2, 1], ["cutworm", 3, 1]], "start": 200, "reward": {"dew": 25}, "fog": 6},
	{"id": "7-8", "ch": 6, "name": "竹节虫", "sub": "竹节虫会撑着长腿跃过第一株植物，高墙竹挡得住它。", "waves": 10, "base": 1.75, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["stick", 1, 3], ["hopper", 2, 1], ["mantis", 2, 1], ["eggfly", 3, 1]], "start": 200, "reward": {"skin": "jade"}, "fog": 5},
	{"id": "7-9", "ch": 6, "name": "浓雾围城", "sub": "雾更浓了，害虫从四面八方摸过来。", "waves": 10, "base": 1.95, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["mantis", 1, 1], ["cutworm", 1, 1], ["cricket", 2, 1], ["shepherd", 2, 1], ["stick", 3, 1], ["eggfly", 3, 1]], "start": 225, "reward": {"plant": "burrking"}, "fog": 4},
	{"id": "7-10", "ch": 6, "name": "竹林决战", "sub": "章节决战：雾夜里的大军，蝗虫大王再次探路！", "waves": 11, "base": 1.7, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["mantis", 1, 1], ["cutworm", 1, 1], ["cricket", 1, 1], ["stick", 2, 1], ["shepherd", 2, 1], ["eggfly", 3, 1], ["spider", 3, 1]], "start": 250, "reward": {"plant": "crystal"}, "fog": 5, "finale": true, "boss": true, "mini": true},
	# ---- 第 8 章 温室屋顶 ----
	{"id": "8-1", "ch": 7, "name": "屋顶上的风", "sub": "温室屋顶有一道屋脊：左边 4 列的直线子弹会撞上它，抛射手不受影响。", "waves": 8, "base": 1.8, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["hopper", 2, 1]], "start": 250, "reward": {"skin": "ember"}},
	{"id": "8-2", "ch": 7, "name": "虎甲冲刺", "sub": "虎甲一路狂奔，在前面放护墙接住它。", "waves": 9, "base": 1.9, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["tiger", 1, 3], ["ladybug", 2, 1]], "start": 250, "reward": {"dew": 25}},
	{"id": "8-3", "ch": 7, "name": "白蚁啃墙", "sub": "白蚁啃护墙特别快，别只靠墙挡。", "waves": 9, "base": 1.9, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["termite", 1, 3], ["tiger", 2, 1]], "start": 250, "reward": {"seeds": 5}},
	{"id": "8-4", "ch": 7, "name": "叩头虫", "sub": "叩头虫能连跳两株植物，高墙竹挡得住它。", "waves": 9, "base": 2.0, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["clicker", 1, 3], ["termite", 2, 1], ["leafbug", 3, 1]], "start": 250, "reward": {"seeds": 5}},
	{"id": "8-5", "ch": 7, "name": "露珠雨", "sub": "小游戏：天上下起露珠雨，可害虫也跑得飞快！", "waves": 10, "base": 2.0, "growth": 1.0,
		"pool": [["ant", 0, 3], ["aphid", 0, 2], ["tiger", 1, 2], ["snail", 0, 1], ["termite", 2, 1]], "start": 150, "reward": {"seeds": 5}, "sky_mul": 3, "speed": 1.15},
	{"id": "8-6", "ch": 7, "name": "鸣蝉", "sub": "鸣蝉一叫，周围的植物都会发呆。", "waves": 10, "base": 2.0, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["cicada", 1, 2], ["clicker", 2, 1], ["tiger", 2, 1]], "start": 250, "reward": {"dew": 25}},
	{"id": "8-7", "ch": 7, "name": "屋顶谜题", "sub": "固定阵容：只能用这 8 种植物守住屋顶。", "waves": 9, "base": 2.0, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["termite", 1, 1], ["tiger", 2, 1], ["cicada", 3, 1]], "start": 325, "reward": {"seeds": 5}, "fixed": ["dew", "acorn", "pome", "cone", "pear", "snare", "chili", "marigold"]},
	{"id": "8-8", "ch": 7, "name": "犀牛甲", "sub": "重装的犀牛甲会撞飞植物，准备好重火力。", "waves": 10, "base": 2.1, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["rhino", 2, 1], ["termite", 1, 1], ["clicker", 2, 1]], "start": 275, "reward": {"seeds": 5}},
	{"id": "8-9", "ch": 7, "name": "屋顶大军", "sub": "所有屋顶害虫一起来了！", "waves": 11, "base": 2.2, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["tiger", 1, 1], ["termite", 1, 1], ["clicker", 2, 1], ["cicada", 2, 1], ["rhino", 4, 1], ["leafbug", 3, 1]], "start": 275, "reward": {"skin": "night"}},
	{"id": "8-10", "ch": 7, "name": "天牛将军", "sub": "首领战：天牛将军三个阶段，甲壳碎了它会飞起来，抛射和对空攻击才打得到！", "waves": 10, "base": 1.5, "growth": 0.8,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["tiger", 1, 1], ["termite", 2, 1], ["clicker", 2, 1], ["cicada", 3, 1]], "start": 325, "reward": {"plant": "corona"}, "finale": true, "boss": "longhorn"},
	# ---- 第 9 章 冬雪花园 ----
	{"id": "9-1", "ch": 8, "name": "初雪", "sub": "寒潮会冻住植物！炭火菊的暖意能护住身边的植物。", "waves": 8, "base": 1.9, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["slug", 2, 1]], "start": 250, "reward": {"seeds": 5}, "grant": "ember"},
	{"id": "9-2", "ch": 8, "name": "推雪球", "sub": "雪球挡在甲虫前面，火焰能很快融化它。", "waves": 9, "base": 1.95, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["dung", 1, 2], ["slug", 2, 1]], "start": 250, "reward": {"dew": 25}},
	{"id": "9-3", "ch": 8, "name": "雪蛾", "sub": "雪蛾飞过的地方，植物会被冻住。", "waves": 9, "base": 2.0, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["snowmoth", 1, 2], ["dung", 2, 1], ["balloon", 3, 1]], "start": 250, "reward": {"seeds": 5}},
	{"id": "9-4", "ch": 8, "name": "锹甲", "sub": "锹甲咔嚓一下就能剪断植物，别让它靠近。", "waves": 10, "base": 2.1, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["stag", 1, 2], ["dung", 2, 1], ["snowmoth", 3, 1]], "start": 275, "reward": {"skin": "frost"}},
	{"id": "9-5", "ch": 8, "name": "雪地传送带", "sub": "寒风里的传送带。", "waves": 10, "base": 2.2, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["dung", 1, 1], ["stag", 2, 1], ["slug", 2, 1], ["snowmoth", 3, 1]], "start": 0, "reward": {"seeds": 5}, "belt": [["ember", 2], ["burr", 3], ["pome", 1], ["pear", 2], ["netfern", 2], ["snare", 2], ["crystal", 1], ["chili", 1]], "belt_gap": 4.4},
	{"id": "9-6", "ch": 8, "name": "暴风雪", "sub": "风雪中的害虫跑得更快了。", "waves": 10, "base": 2.1, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["tiger", 1, 1], ["dung", 1, 1], ["stag", 2, 1], ["snowmoth", 2, 1], ["clicker", 3, 1]], "start": 275, "reward": {"dew": 25}, "speed": 1.15},
	{"id": "9-7", "ch": 8, "name": "冰原虫潮", "sub": "小游戏：成群的小虫铺天盖地！", "waves": 10, "base": 3.0, "growth": 1.1,
		"pool": [["aphid", 0, 4], ["ant", 0, 3], ["slug_s", 0, 2], ["maggot", 1, 2], ["tiger", 2, 1]], "start": 250, "reward": {"seeds": 5}},
	{"id": "9-8", "ch": 8, "name": "冬夜", "sub": "雪夜里没有露珠落下。", "waves": 10, "base": 1.95, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["dung", 1, 1], ["stag", 2, 1], ["snowmoth", 2, 1], ["termite", 2, 1], ["slug", 3, 1]], "start": 475, "reward": {"seeds": 5}, "no_sky": true},
	{"id": "9-9", "ch": 8, "name": "雪原重甲", "sub": "犀牛甲、锹甲和龟甲虫组成的重甲部队！", "waves": 11, "base": 2.2, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["rhino", 2, 1], ["stag", 1, 1], ["tortoise", 1, 1], ["dung", 2, 1], ["weevil", 3, 1]], "start": 300, "reward": {"seeds": 5}},
	{"id": "9-10", "ch": 8, "name": "冬雪决战", "sub": "章节决战：蝗虫大王亲自来了，还带着冬天的大军！", "waves": 11, "base": 2.1, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["dung", 1, 1], ["stag", 1, 1], ["snowmoth", 2, 1], ["slug", 2, 1], ["tiger", 2, 1], ["rhino", 4, 1]], "start": 325, "reward": {"seeds": 10}, "finale": true, "boss": true},
	# ---- 第 10 章 虫后深巢 ----
	{"id": "10-1", "ch": 9, "name": "深巢入口", "sub": "害虫的老巢就在前面。", "waves": 9, "base": 2.2, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["termite", 1, 2], ["tiger", 2, 1], ["mantis", 3, 1]], "start": 250, "reward": {"seeds": 5}},
	{"id": "10-2", "ch": 9, "name": "菌光甬道", "sub": "甬道里起了雾。", "waves": 10, "base": 2.2, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["mantis", 1, 1], ["cutworm", 1, 1], ["termite", 2, 1], ["cricket", 2, 1], ["eggfly", 3, 1]], "start": 250, "reward": {"dew": 25}, "fog": 6},
	{"id": "10-3", "ch": 9, "name": "巢穴卫兵", "sub": "蝗虫大王的卫兵和大王本尊一起出现！", "waves": 10, "base": 2.2, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["stag", 1, 1], ["rhino", 3, 1], ["termite", 1, 1], ["shepherd", 2, 1], ["ladybug", 2, 1]], "start": 275, "reward": {"seeds": 5}, "boss": true, "mini": true},
	{"id": "10-4", "ch": 9, "name": "巢穴传送带", "sub": "在老巢里接住传送带送来的植物。", "waves": 10, "base": 2.1, "growth": 0.95,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["termite", 1, 1], ["tiger", 1, 1], ["stag", 2, 1], ["mantis", 2, 1], ["clicker", 3, 1]], "start": 0, "reward": {"seeds": 5}, "belt": [["burrking", 1], ["burr", 3], ["prism", 2], ["pome", 1], ["pear", 2], ["snare", 2], ["lantern", 1], ["puffball", 2], ["chili", 1]], "belt_gap": 4.2},
	{"id": "10-5", "ch": 9, "name": "巨虫狂欢", "sub": "小游戏：所有害虫都变成了巨无霸，血厚但走得慢！", "waves": 9, "base": 1.8, "growth": 0.75,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["termite", 1, 1], ["slug", 2, 1], ["stag", 2, 1]], "start": 300, "reward": {"seeds": 5}, "hp_mul": 1.7, "speed": 0.8, "giant": true},
	{"id": "10-6", "ch": 9, "name": "空袭", "sub": "大批飞虫来袭，对空植物是关键！", "waves": 10, "base": 2.15, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 1], ["hornet", 1, 2], ["eggfly", 1, 1], ["snowmoth", 2, 1], ["balloon", 1, 2], ["dragonfly", 2, 1], ["moth", 1, 1]], "start": 275, "reward": {"seeds": 5}},
	{"id": "10-7", "ch": 9, "name": "地下暗流", "sub": "地下的害虫在你脚下穿行。", "waves": 10, "base": 2.2, "growth": 0.9,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["cutworm", 1, 2], ["mole", 1, 2], ["termite", 2, 1], ["pillbug", 2, 1]], "start": 275, "reward": {"dew": 25}},
	{"id": "10-8", "ch": 9, "name": "天牛再临", "sub": "天牛将军卷土重来，这次只是来探路。", "waves": 10, "base": 1.98, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["tiger", 1, 1], ["cicada", 2, 1], ["clicker", 2, 1], ["rhino", 3, 1], ["hornet", 3, 1]], "start": 300, "reward": {"seeds": 5}, "boss": "longhorn", "mini": true},
	{"id": "10-9", "ch": 9, "name": "最后防线", "sub": "没有天降露珠，限带 8 种植物，守住最后的防线！", "waves": 11, "base": 2.2, "growth": 0.85,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 1, 2], ["stag", 1, 1], ["termite", 1, 1], ["mantis", 2, 1], ["dung", 2, 1], ["slug", 2, 1], ["rhino", 4, 1], ["hornet", 3, 1]], "start": 500, "reward": {"seeds": 5}, "no_sky": true, "slots": 8},
	{"id": "10-10", "ch": 9, "name": "白蚁女王", "sub": "最终决战：击败白蚁女王，彻底保卫花园！", "waves": 11, "base": 1.6, "growth": 0.8,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["beetle", 0, 2], ["termite", 1, 2], ["tiger", 1, 1], ["stag", 2, 1], ["mantis", 2, 1], ["slug", 2, 1], ["hornet", 3, 1], ["rhino", 5, 1]], "start": 350, "reward": {"seeds": 15}, "finale": true, "boss": "termqueen"},
	# ---- 第十一章：星光温室（ch=10，10 关，解锁 7 株新植物，关底首领：翡翠螳螂王） ----
	{"id": "11-1", "ch": 10, "name": "星光初现", "sub": "星光温室夜晚清凉，种下夜星伞照亮战场！", "waves": 8, "base": 1.65, "growth": 0.14,
		"pool": [["snail", 0, 2], ["ant", 0, 2], ["armadillo", 0, 2], ["flea", 1, 2], ["moth", 2, 1]], "start": 250, "reward": {"plant": "glowcap"}},
	{"id": "11-2", "ch": 10, "name": "铃声回荡", "sub": "冲锋角蝉会高速突袭，用金铃露加速布防。", "waves": 8, "base": 1.72, "growth": 0.14,
		"pool": [["armadillo", 0, 2], ["charger", 0, 2], ["flea", 1, 2], ["beetle", 1, 2], ["shadowmoth", 2, 1]], "start": 250, "reward": {"plant": "sunbell"}},
	{"id": "11-3", "ch": 10, "name": "三向齐发", "sub": "影翼蛾与育虫蝇联手骚扰，多线火力最有效。", "waves": 9, "base": 1.78, "growth": 0.15,
		"pool": [["flea", 0, 2], ["shadowmoth", 0, 2], ["broodfly", 1, 2], ["armadillo", 1, 2], ["spider", 2, 1]], "start": 250, "reward": {"plant": "crossbow"}},
	{"id": "11-4", "ch": 10, "name": "地下暗袭", "sub": "钻地蚓会潜到后排钻出，注意保护后方！", "waves": 9, "base": 1.82, "growth": 0.15,
		"pool": [["tunnelworm", 0, 2], ["charger", 0, 2], ["armadillo", 1, 2], ["wasp", 2, 2], ["mole", 3, 1]], "start": 275, "reward": {"plant": "gluepod"}},
	{"id": "11-5", "ch": 10, "name": "迷雾星房", "sub": "右侧飘起星雾，夜星伞与灯笼果都能照亮视野。", "waves": 9, "base": 1.85, "growth": 0.15, "fog": 5,
		"pool": [["shadowmoth", 0, 2], ["tunnelworm", 0, 2], ["mudspitter", 1, 2], ["flea", 1, 2], ["wasp", 2, 2]], "start": 275, "reward": {"plant": "healbell"}},
	{"id": "11-6", "ch": 10, "name": "弹珠乱舞", "sub": "害虫成群涌来，弹珠果的连续弹射能清大片！", "waves": 9, "base": 1.9, "growth": 0.15,
		"pool": [["broodfly", 0, 2], ["sporesplit", 0, 2], ["flea", 1, 2], ["drummer", 2, 2], ["armadillo", 2, 2]], "start": 275, "reward": {"plant": "ricochet"}},
	{"id": "11-7", "ch": 10, "name": "星芒追踪", "sub": "贪露蜂飞来偷露珠，星芒草可以全场追踪拦截。", "waves": 10, "base": 1.95, "growth": 0.16,
		"pool": [["dewthief", 0, 2], ["wasp", 0, 2], ["shadowmoth", 1, 2], ["aegisbug", 2, 2], ["charger", 2, 2]], "start": 300, "reward": {"plant": "starflower"}},
	{"id": "11-8", "ch": 10, "name": "战鼓雷鸣", "sub": "战鼓甲配盾卫蝽，小心敌群加速推进！", "waves": 10, "base": 2.0, "growth": 0.16,
		"pool": [["drummer", 0, 2], ["aegisbug", 0, 2], ["armadillo", 1, 2], ["mudspitter", 1, 2], ["vinecutter", 2, 2]], "start": 300, "reward": {"seeds": 10}},
	{"id": "11-9", "ch": 10, "name": "螳螂前哨", "sub": "翡翠螳螂王的亲卫队已抵达温室入口。", "waves": 10, "base": 2.05, "growth": 0.16,
		"pool": [["shadowmoth", 0, 2], ["charger", 0, 2], ["drummer", 1, 2], ["wasp", 1, 2], ["tunnelworm", 2, 2], ["mirrorbug", 3, 1]], "start": 325, "reward": {"seeds": 12}},
	{"id": "11-10", "ch": 10, "name": "翡翠螳螂王", "sub": "星光温室首领战：击败会跨行镰斩的翡翠螳螂王！", "waves": 10, "base": 1.65, "growth": 0.14,
		"pool": [["shadowmoth", 0, 2], ["armadillo", 0, 2], ["flea", 1, 2], ["wasp", 2, 2], ["drummer", 3, 1]], "start": 350, "reward": {"seeds": 18}, "boss": "boss_mantis"},

	# ---- 第十二章：珊瑚溪畔（ch=11，10 关，双水路，解锁 7 株新植物，中段首领：珊瑚巨蟹皇，关底首领：星光巨蛾后） ----
	{"id": "12-1", "ch": 11, "name": "清溪初涨", "sub": "第 2、3 行是清澈水道，种下珊瑚棘守住水路！", "waves": 9, "base": 1.85, "growth": 0.15,
		"pool": [["strider", 0, 2], ["diver", 0, 2], ["crystalcrab", 0, 2], ["armadillo", 1, 2], ["flea", 2, 2]], "start": 275, "reward": {"plant": "coralspike"}},
	{"id": "12-2", "ch": 11, "name": "聚露生财", "sub": "聚露莲水陆两栖，能为你攒出丰沛露珠。", "waves": 9, "base": 1.9, "growth": 0.15,
		"pool": [["crystalcrab", 0, 2], ["strider", 0, 2], ["dewthief", 1, 2], ["mudspitter", 1, 2], ["leechslug", 2, 1]], "start": 275, "reward": {"plant": "lotusbank"}},
	{"id": "12-3", "ch": 11, "name": "破甲竹箭", "sub": "晶壳蟹与镜背虫正面很硬，箭竹笋的穿透箭最克它们。", "waves": 9, "base": 1.95, "growth": 0.15,
		"pool": [["crystalcrab", 0, 2], ["mirrorbug", 0, 2], ["aegisbug", 1, 2], ["diver", 1, 2], ["vinecutter", 2, 1]], "start": 300, "reward": {"plant": "piercer"}},
	{"id": "12-4", "ch": 11, "name": "翠盾护岸", "sub": "吸汁蝓和剪枝天牛专啃防线，用护盾苔保护前排。", "waves": 10, "base": 2.0, "growth": 0.16,
		"pool": [["leechslug", 0, 2], ["vinecutter", 0, 2], ["crystalcrab", 1, 2], ["broodfly", 1, 2], ["wasp", 2, 2]], "start": 300, "reward": {"plant": "shieldmoss"}},
	{"id": "12-5", "ch": 11, "name": "珊瑚巨蟹皇", "sub": "溪畔中段首领战：迎战掀起潮汐巨浪的珊瑚巨蟹皇！", "waves": 10, "base": 1.65, "growth": 0.14,
		"pool": [["crystalcrab", 0, 2], ["diver", 0, 2], ["strider", 1, 2], ["aegisbug", 2, 2], ["leechslug", 3, 1]], "start": 350, "reward": {"plant": "voltivy"}, "boss": "boss_crab"},
	{"id": "12-6", "ch": 11, "name": "电光水网", "sub": "电光蔓的连锁电弧在密集水军间威力惊人。", "waves": 10, "base": 2.05, "growth": 0.16,
		"pool": [["strider", 0, 2], ["sporesplit", 0, 2], ["broodfly", 1, 2], ["crystalcrab", 1, 2], ["frostbeetle", 2, 2]], "start": 300, "reward": {"plant": "gustreed"}},
	{"id": "12-7", "ch": 11, "name": "迷香溪风", "sub": "寒冰甲不怕减速，用迷香兰混乱它们或风笛苇吹退！", "waves": 10, "base": 2.1, "growth": 0.16,
		"pool": [["frostbeetle", 0, 2], ["charger", 0, 2], ["crystalcrab", 1, 2], ["wasp", 1, 2], ["shadowmoth", 2, 2]], "start": 325, "reward": {"plant": "charmorchid"}},
	{"id": "12-8", "ch": 11, "name": "冰火交锋", "sub": "寒冰甲与赤焰瓢虫联手进攻，搭配多种属性克制。", "waves": 10, "base": 2.15, "growth": 0.16,
		"pool": [["frostbeetle", 0, 2], ["pyrobug", 0, 2], ["crystalcrab", 1, 2], ["drummer", 2, 2], ["bombbeetle", 2, 1]], "start": 325, "reward": {"seeds": 12}},
	{"id": "12-9", "ch": 11, "name": "星蛾先遣", "sub": "大批飞行害虫掠过溪面，备好对空与追踪火力！", "waves": 11, "base": 2.18, "growth": 0.16,
		"pool": [["wasp", 0, 2], ["shadowmoth", 0, 2], ["broodfly", 1, 2], ["dewthief", 1, 2], ["crystalcrab", 2, 2], ["hornet", 3, 2]], "start": 350, "reward": {"seeds": 14}},
	{"id": "12-10", "ch": 11, "name": "星光巨蛾后", "sub": "珊瑚溪畔首领战：击败能召唤极光风暴的星光巨蛾后！", "waves": 11, "base": 1.7, "growth": 0.14,
		"pool": [["shadowmoth", 0, 2], ["wasp", 0, 2], ["broodfly", 1, 2], ["crystalcrab", 2, 2], ["aegisbug", 3, 1]], "start": 375, "reward": {"seeds": 20}, "boss": "boss_moth"},

	# ---- 第十三章：云端露台（ch=12，10 关，解锁最后 6 株新植物，中段首领：熔岩独角帝，终极首领：百足古虫皇） ----
	{"id": "13-1", "ch": 12, "name": "云海初登", "sub": "欢迎来到云端露台！种下铁木桩构筑钢铁防线。", "waves": 10, "base": 2.05, "growth": 0.16,
		"pool": [["armadillo", 0, 2], ["vinecutter", 0, 2], ["charger", 1, 2], ["pyrobug", 1, 2], ["goliath", 3, 1]], "start": 325, "reward": {"plant": "ironbark"}},
	{"id": "13-2", "ch": 12, "name": "云端炮火", "sub": "远处的战鼓甲与泥浆蠹很烦人，用南瓜臼超远点名！", "waves": 10, "base": 2.1, "growth": 0.16,
		"pool": [["drummer", 0, 2], ["mudspitter", 0, 2], ["mirrorbug", 1, 2], ["bombbeetle", 1, 2], ["goliath", 2, 1]], "start": 325, "reward": {"plant": "mortar"}},
	{"id": "13-3", "ch": 12, "name": "雪铃降霜", "sub": "爆裂甲与赤焰瓢虫步步紧逼，雪铃兰范围冰冻控场。", "waves": 10, "base": 2.15, "growth": 0.16,
		"pool": [["pyrobug", 0, 2], ["bombbeetle", 0, 2], ["sporesplit", 1, 2], ["wasp", 1, 2], ["leechslug", 2, 2]], "start": 350, "reward": {"plant": "frostbell"}},
	{"id": "13-4", "ch": 12, "name": "号角齐鸣", "sub": "号角花让周围植物火力全开，迎击重装大军！", "waves": 11, "base": 2.2, "growth": 0.16,
		"pool": [["goliath", 0, 2], ["armadillo", 0, 2], ["aegisbug", 1, 2], ["drummer", 1, 2], ["tunnelworm", 2, 2]], "start": 350, "reward": {"plant": "warhorn"}},
	{"id": "13-5", "ch": 12, "name": "熔岩独角帝", "sub": "云端中段首领战：击败抗火重甲、召唤陨石的熔岩独角帝！", "waves": 11, "base": 1.72, "growth": 0.14,
		"pool": [["pyrobug", 0, 2], ["bombbeetle", 0, 2], ["charger", 1, 2], ["armadillo", 2, 2], ["goliath", 3, 1]], "start": 375, "reward": {"plant": "snaptrap"}, "boss": "boss_beetle"},
	{"id": "13-6", "ch": 12, "name": "一口吞敌", "sub": "夹子草能一口咬碎冲进防线的重甲精英！", "waves": 11, "base": 2.22, "growth": 0.16,
		"pool": [["goliath", 0, 2], ["vinecutter", 0, 2], ["leechslug", 1, 2], ["frostbeetle", 1, 2], ["mirrorbug", 2, 2]], "start": 350, "reward": {"plant": "popcorn"}},
	{"id": "13-7", "ch": 12, "name": "爆粒狂欢", "sub": "露珠充沛但害虫极速冲锋，随时准备爆米花穗救场！", "waves": 11, "base": 2.25, "growth": 0.17, "speed": 1.25, "sky_mul": 1.5,
		"pool": [["charger", 0, 2], ["flea", 0, 2], ["bombbeetle", 1, 2], ["sporesplit", 1, 2], ["dewthief", 2, 2], ["wasp", 2, 2]], "start": 375, "reward": {"seeds": 15}},
	{"id": "13-8", "ch": 12, "name": "精英齐聚", "sub": "所有新老精英齐上阵，检验你的全能卡组！", "waves": 11, "base": 2.28, "growth": 0.17,
		"pool": [["goliath", 0, 2], ["frostbeetle", 0, 2], ["pyrobug", 1, 2], ["mirrorbug", 1, 2], ["drummer", 2, 2], ["aegisbug", 2, 2], ["shadowmoth", 3, 2]], "start": 375, "reward": {"seeds": 18}},
	{"id": "13-9", "ch": 12, "name": "云巅决战前夜", "sub": "限带 8 种植物，守住通往虫皇王座的最后一道门！", "waves": 12, "base": 2.3, "growth": 0.17, "slots": 8,
		"pool": [["goliath", 0, 2], ["vinecutter", 0, 2], ["bombbeetle", 1, 2], ["tunnelworm", 1, 2], ["leechslug", 2, 2], ["wasp", 2, 2], ["drummer", 3, 2]], "start": 400, "reward": {"seeds": 20}},
	{"id": "13-10", "ch": 12, "name": "百足古虫皇", "sub": "终极决战：击败百足古虫皇，守护云端与整个花园！", "waves": 12, "base": 1.75, "growth": 0.15,
		"pool": [["goliath", 0, 2], ["tunnelworm", 0, 2], ["drummer", 1, 2], ["aegisbug", 1, 2], ["bombbeetle", 2, 2], ["shadowmoth", 2, 2], ["leechslug", 3, 1]], "start": 425, "reward": {"seeds": 30}, "finale": true, "boss": "boss_centipede"},
]

# 无尽模式：通关最终关后开启，波数无限、越来越难
const ENDLESS := {"id": "∞", "ch": 4, "name": "无尽花园", "sub": "害虫一波接一波，看你能坚持到第几波！", "waves": 999, "base": 2.0, "growth": 0.9,
	"pool": [["snail", 0, 2], ["ant", 0, 2], ["aphid", 0, 2], ["beetle", 0, 2], ["hopper", 1, 2], ["pillbug", 1, 1], ["caterpillar", 1, 1], ["moth", 2, 2], ["dragonfly", 3, 1], ["ladybug", 3, 2], ["leafbug", 4, 1], ["spider", 4, 2], ["mole", 5, 1], ["thief", 5, 1], ["medic", 6, 1], ["weevil", 6, 2],
		["cutworm", 2, 1], ["clicker", 3, 1], ["slug", 3, 1], ["balloon", 4, 1], ["hornet", 5, 1], ["termite", 5, 1], ["stick", 6, 1], ["cricket", 7, 1], ["tiger", 8, 1],
		["shepherd", 9, 1], ["dung", 10, 1], ["mantis", 11, 1], ["cicada", 12, 1], ["eggfly", 13, 1], ["stag", 14, 1], ["rhino", 16, 1]], "start": 300, "endless": true, "reward": {}}
const MINI_BOSS_HP := 3200.0

static func level_at(idx: int) -> Dictionary:
	if idx == LEVELS.size() + 1:
		return make_daily(Time.get_date_string_from_system())
	if idx == LEVELS.size() + 2:
		# 测试用：--week=2026-W51 指定某一周
		for a in OS.get_cmdline_user_args():
			if str(a).begins_with("--week="):
				return make_weekly(str(a).substr(7))
		return make_weekly(iso_week_key())

	if idx == WEATHER_IDX:
		return make_weather()
	if idx >= LEVELS.size():
		return ENDLESS
	return LEVELS[clampi(idx, 0, LEVELS.size() - 1)]

# ---------------- v1.2：难度、每周特别关、皮肤、关卡编辑器 ----------------
const DAILY_IDX := 75
const WEEKLY_IDX := 76
const CUSTOM_IDX := 77
const WEATHER_IDX := 78

# v2.1 趣味模式「天气大乱斗」：固定阵容，天气每 22 秒变一次
static func make_weather() -> Dictionary:
	return {"id": "趣味", "ch": 1, "name": "天气大乱斗", "fun": "weather",
		"sub": "晴天、大风、雷雨、寒潮、花粉季轮番登场，借天气的力量守住花园！",
		"waves": 9, "base": 1.7, "growth": 0.95, "start": 300, "reward": {},
		"fixed": ["dew", "burr", "shell", "frost", "bell", "ember", "chili", "reed"],
		"pool": [["snail", 0, 3], ["ant", 0, 3], ["aphid", 1, 2], ["beetle", 2, 2], ["hopper", 3, 2], ["moth", 3, 2], ["ladybug", 4, 1], ["pillbug", 5, 1], ["dragonfly", 6, 1]]}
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
	# v2.0：每周关只抽前 16 种经典害虫（新害虫需要特定克制，固定阵容时可能无解）
	var extra := DAILY_PESTS.slice(3, 16)
	for i in 5:
		var k := r.randi_range(0, extra.size() - 1)
		pool.append(extra[k])
		extra.remove_at(k)
	match twist:
		"fixed":
			# v2.0：只从前 20 种基础植物里抽（新植物有水面/叠种/夜间等限制）
			var pl := PLANT_ORDER.slice(0, 20)
			pl.erase("dew")
			pl.erase("glow")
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
			# v2.0 修复：以前第 1 波就刷大量硬壳甲虫，配上「没有小车」会在第 2–3 波直接失败
			pool.append(["beetle", 2, 3])
			pool.append(["weevil", 5, 2])
			lv["base"] = 1.8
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
		"no_carts":
			lv["no_carts"] = true
			lv["base"] = float(lv["base"]) * 0.88
			lv["start"] = int(lv["start"]) + 50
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
	{"id": "jade", "name": "翡翠", "cost": 5, "mode": 2, "set_hue": 0.42, "sat": 0.8, "val": 1.02, "desc": "温润的翡翠绿（7-8 通关奖励）"},
	{"id": "ember", "name": "炭红", "cost": 5, "mode": 2, "set_hue": 0.02, "sat": 1.1, "val": 0.98, "desc": "烧得正旺的炭火红（8-1 通关奖励）"},
	{"id": "night", "name": "夜紫", "cost": 5, "mode": 0, "shift": 0.62, "sat": 0.9, "val": 0.95, "desc": "神秘的夜空紫（8-9 通关奖励）"},
	{"id": "frost", "name": "冰晶", "cost": 5, "mode": 0, "shift": 0.0, "sat": 0.25, "val": 1.15, "tint": [0.8, 0.92, 1.05], "desc": "结了一层薄冰（9-4 通关奖励）"},
	{"id": "starlight", "name": "星辉", "cost": 6, "mode": 0, "shift": 0.56, "sat": 1.1, "val": 1.12, "tint": [0.82, 0.88, 1.15], "desc": "流转着星光温室的微光（花园收获/花种解锁）"},
	{"id": "coral", "name": "珊瑚", "cost": 6, "mode": 0, "shift": 0.94, "sat": 1.15, "val": 1.05, "tint": [1.08, 0.82, 0.8], "desc": "温暖明亮的珊瑚光泽（花园收获/花种解锁）"},
]

static func skin_def(id: String) -> Dictionary:
	for s in SKINS:
		if s["id"] == id:
			return s
	return SKINS[0]

# 关卡编辑器
const EDITOR_PESTS := ["snail", "ant", "aphid", "beetle", "caterpillar", "pillbug", "hopper", "moth", "ladybug", "dragonfly", "spider", "leafbug", "medic", "thief", "mole", "weevil",
	"strider", "diver", "cutworm", "hornet", "eggfly", "clicker", "tortoise", "slug", "cricket", "shepherd", "tiger", "rhino", "cicada", "termite", "stick", "dung", "mantis", "snowmoth", "balloon", "stag",
	"armadillo", "charger", "flea", "wasp", "tunnelworm", "broodfly", "drummer", "aegisbug", "dewthief", "mudspitter",
	"frostbeetle", "pyrobug", "sporesplit", "bombbeetle", "shadowmoth", "crystalcrab", "vinecutter", "mirrorbug", "leechslug", "goliath",
	"king", "longhorn", "termqueen", "boss_mantis", "boss_crab", "boss_moth", "boss_beetle", "boss_centipede"]
const EDITOR_MAX_WAVES := 12
const EDITOR_MAX_PER_WAVE := 30
const THEME_NAMES := ["清晨菜园", "午后花圃", "黄昏果园", "月夜温室", "大王巢穴", "荷塘水园", "雾夜竹林", "温室屋顶", "冬雪花园", "虫后深巢", "星光温室", "珊瑚溪畔", "云端露台"]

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
	var lv := {"id": "自制", "ch": clampi(int(c.get("ch", 0)), 0, CHAPTERS.size() - 1), "name": str(c.get("name", "我的关卡")), "custom": true,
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
		for bk in BOSSES:
			if w.has(bk):
				lv["boss_custom"] = true
	return lv

# 每日挑战：用日期做种子，随机场景、害虫组合和两条特殊规则
const DAILY_PESTS := [["snail", 0, 2], ["ant", 0, 2], ["aphid", 0, 2], ["beetle", 1, 2], ["caterpillar", 1, 2], ["pillbug", 1, 2], ["hopper", 1, 2], ["moth", 2, 2], ["ladybug", 2, 2], ["dragonfly", 2, 1], ["spider", 2, 2], ["leafbug", 2, 1], ["medic", 3, 1], ["thief", 3, 1], ["mole", 3, 1], ["weevil", 4, 1],
	["cutworm", 1, 2], ["clicker", 2, 1], ["slug", 2, 1], ["balloon", 2, 1], ["hornet", 3, 1], ["termite", 3, 1], ["stick", 3, 1], ["cricket", 3, 1], ["tiger", 4, 1], ["mantis", 4, 1]]
# v2.0：每日挑战也会抽到雾夜竹林、冬雪花园（不需要水生植物的新场景）
const DAILY_CHS := [0, 1, 2, 3, 4, 6, 8]
const DAILY_MODS := ["speed", "fog", "rows", "no_sky", "slots", "no_carts", "belt"]
const DAILY_NAMES := ["露珠与风", "花园奇遇", "今日来客", "小虫狂欢", "园丁的考验", "叶影迷踪", "午夜访客", "花开时分"]

static func make_daily(date: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("garden-guard-daily-" + date)
	var lv := {"id": "每日", "ch": DAILY_CHS[r.randi_range(0, DAILY_CHS.size() - 1)], "name": DAILY_NAMES[r.randi_range(0, DAILY_NAMES.size() - 1)], "daily": true,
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
	var bk := boss_key(lv)
	var bn: String = str(ENEMIES[bk]["name"]) if bk != "" else ""
	if lv.get("mini", false):
		r.append(["首领探路", "%s会来，打掉一部分血它就会逃走" % bn])
	elif bk != "":
		r.append(["首领战", "%s会在最后一波登场" % bn])
	if THEME_WATER.has(theme_of(lv)):
		r.append(["水路", "第 %s 行是水面，只能种水生植物；水面害虫只走水路" % ", ".join(Array(THEME_WATER[theme_of(lv)]).map(func(x): return str(int(x) + 1)))])
	if ROOF_THEMES.has(theme_of(lv)):
		r.append(["屋脊", "左边 %d 列的直线子弹会撞上屋脊，抛射不受影响" % ROOF_RIDGE_COL])
	if SNOW_THEMES.has(theme_of(lv)):
		r.append(["寒潮", "每隔一段时间寒风会冻住一行植物，炭火菊身边的不会"])
	if lv.has("sky_mul"):
		r.append(["露珠雨", "天上掉下的露珠是平时的 %s 倍" % str(lv["sky_mul"])])
	if lv.has("hp_mul"):
		r.append(["巨无霸", "害虫血量 ×%s" % str(lv["hp_mul"])])
	if lv.has("fixed") and not lv.get("custom", false):
		r.append(["固定阵容", "只能用指定的植物"])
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
	if rw.has("skin"):
		return "植物皮肤：" + str(skin_def(rw["skin"])["name"])
	if rw.has("seeds"):
		return "花种 +%d" % int(rw["seeds"])
	return ""

# 本关的首领（"" = 没有）
static func boss_key(lv: Dictionary) -> String:
	var b = lv.get("boss", false)
	if b is String:
		return b
	return "king" if b else ""

# 某植物在哪一关获得（-1 = 初始拥有）
static func plant_reward_level(id: String) -> int:
	for i in LEVELS.size():
		if Dictionary(LEVELS[i]["reward"]).get("plant", "") == id or LEVELS[i].get("grant", "") == id:
			return i
	return -1

# 某害虫第一次登场的关卡
static func pest_first_level(id: String) -> int:
	var key: String = {"caterpillar_small": "caterpillar", "slug_m": "slug", "slug_s": "slug", "maggot": "eggfly"}.get(id, id)
	for i in LEVELS.size():
		var lv: Dictionary = LEVELS[i]
		if BOSSES.has(key):
			if boss_key(lv) == key:
				return i
		else:
			for pe in lv["pool"]:
				if pe[0] == key:
					return i
	return 0

# ---------------- v2.5.0 全 60 种植物专属「黄金花蜜」大招定义 ----------------
const NECTAR_SKILLS := {
	"dew": {"name": "晨曦甘露喷泉", "desc": "喷涌 6 颗巨型金蓝露珠 (+210 露珠)，并缩短全场植物卡片冷却 30%"},
	"twin": {"name": "双星辉光洪流", "desc": "双花齐绽直接注入 +260 露珠，并给本行所有植物叠加 10 秒加速光环"},
	"honey": {"name": "蜂王黄金蜜潮", "desc": "产出 3 颗皇家巨蜜珠 (+240 露珠)，同时召唤 5 只黄金追踪蜜蜂围剿强敌"},
	"moss": {"name": "幽谷萤火复苏", "desc": "瞬间满级产 +180 露珠，驱散浓雾并唤醒全场所有夜间植物 15 秒"},
	"sunbell": {"name": "金铃鸣响协奏", "desc": "敲响全屏金色铃波产 +150 露珠，全场植物 10 秒攻速飙升"},
	"lotusbank": {"name": "九瓣聚宝莲灯", "desc": "磁力吸干场上全部露珠翻倍结算，再爆 4 颗大露珠 (+160) 并获满额护盾"},
	"glow": {"name": "月华星雨齐射", "desc": "无视昼夜向三行齐射 12 枚发光穿透月光孢子球并产 +50 露珠"},
	"burr": {"name": "巨型紫电刺球炮", "desc": "发射巨型旋转紫晶刺球重炮，穿透击退整行害虫并在终点爆裂 6 枚散刺"},
	"burrking": {"name": "王者三行棘轮风暴", "desc": "向本行与上下两行同时发射 3 枚巨型穿透紫电刺球重炮横扫三行"},
	"frost": {"name": "极寒冰棱贯穿阵", "desc": "沿整行地面升起晶莹冰棱柱贯穿打击，将整行害虫彻底冰封 4.5 秒"},
	"puff": {"name": "绒球空降轰炸雨", "desc": "向天空齐射 10 颗巨型绒球伞兵，精准砸向全场最密集害虫群并溅射"},
	"thistle": {"name": "天穹万箭齐发", "desc": "发射 14 根高速紫晶追踪天箭，优先秒杀全场飞虫并俯冲打击地面强敌"},
	"reed": {"name": "破甲龙枪贯日", "desc": "射出耀眼金白龙枪气浪无视护盾洞穿整行，直接震碎整行害虫护甲"},
	"cone": {"name": "巨型松果滚石碾压", "desc": "抛出超大号黄金松果沿本行弹跳碾压 3 次，每次落地触发震荡溅射"},
	"pome": {"name": "红玉集束爆裂弹", "desc": "抛射超级红玉石榴主炮，炸裂后分裂 5 次连环集束爆破覆盖 3×3"},
	"prism": {"name": "七彩超新星光束", "desc": "射出超宽七彩极光激光柱贯穿整行，瞬间熔化护盾并高额灼烧整行"},
	"acorn": {"name": "金橡果双连回旋镖", "desc": "掷出两枚黄金橡果回旋镖飞至最右端后折返，往返两遍切割整行害虫"},
	"puffball": {"name": "剧毒孢子沼泽云", "desc": "喷出大片紫绿剧毒孢子云笼罩前方，令害虫重度减速、剧毒掉血并显形"},
	"hyacinth": {"name": "碧波怒涛巨浪", "desc": "掀起晶莹透亮的超级潮汐巨浪席卷整行，击退所有地面与潜水害虫"},
	"netfern": {"name": "天罗地网囚笼", "desc": "朝全场撒出 6 张发光翡翠巨网，拽落全部飞虫并将前排害虫缠网定身 4 秒"},
	"ember": {"name": "烈焰火龙卷风", "desc": "召唤熊熊燃烧的烈焰火龙卷沿整行高速推进，点燃整行并融化所有冰冻"},
	"corona": {"name": "恒星耀斑天降", "desc": "召唤微缩太阳砸向最密集虫群，触发 3×3 超大范围炽热核爆并点燃四周"},
	"crossbow": {"name": "五向扇形散射箭雨", "desc": "朝前方 5 个扇形角度齐射两波共 10 支穿透翡翠劲箭清扫多行来敌"},
	"piercer": {"name": "翡翠穿云轨道炮", "desc": "蓄力射出极速翡翠竹光轨道炮洞穿整行破甲，对首领造成额外重创"},
	"ricochet": {"name": "狂暴金弹珠连环弹射", "desc": "射出 3 颗超级金弹珠在全场害虫间疯狂弹跳 10 次，每次弹跳伤害递增"},
	"mortar": {"name": "南瓜火炮饱和轰炸", "desc": "连射 5 枚巨型烈焰南瓜迫击炮弹，锁定全场最密集处实施地毯式轰炸"},
	"starflower": {"name": "星河陨石流星雨", "desc": "召唤 12 颗璀璨星光追踪流星从天而降，自动打击全场任意行的害虫"},
	"coralspike": {"name": "深海珊瑚旋涡齐射", "desc": "掀起深海荧光旋涡并齐射 8 枚双叉珊瑚水刺，连环穿刺水面与潜水虫"},
	"glowcap": {"name": "银河星尘折射阵", "desc": "向三行射出银河星尘光束，驱散全屏浓雾、令隐身虫显形并星光灼烧"},
	"bell": {"name": "九霄天雷风暴", "desc": "召唤 8 道粗壮蓝紫天雷劈向全场害虫并连锁跳跃麻痹眩晕"},
	"voltivy": {"name": "超载电磁脉冲", "desc": "释放覆盖全屏的高压电磁脉冲波，震碎全场护甲并令全部害虫麻痹 2.5 秒"},
	"bubble": {"name": "梦幻彩虹泡泡潮", "desc": "连续吐出 5 个巨型七彩大泡泡沿三行推进，将多只害虫封泡浮空并爆破"},
	"hive": {"name": "皇家蜂群总动员", "desc": "蜂巢全开派出 10 只暴走黄金战斗蜜蜂，自动巡航围剿全场害虫"},
	"mint": {"name": "极地薄荷冰风环", "desc": "爆发覆盖 5×5 范围的极地薄荷清凉冲击波，大范围深度减速并短暂冻结"},
	"crystal": {"name": "绝对零度碎冰爆", "desc": "保留自身不碎，释放全屏绝对零度寒潮冻结全场 5 秒并触发碎冰重伤"},
	"fan": {"name": "超级飓风大驱逐", "desc": "保留自身不碎，刮起全屏青翠超级飓风吹飞飞虫、散雾并将群虫吹退至最右"},
	"lantern": {"name": "圣光灯海净化", "desc": "绽放耀眼圣光驱散浓雾、令所有隐身虫显形致盲 3 秒，并治愈 3×3 植物"},
	"snare": {"name": "万古巨藤地牢", "desc": "召唤巨型翠绿根须覆盖前方整行，将整行害虫死死捆绑 4.5 秒并持续绞杀"},
	"gluepod": {"name": "黄金琥珀封存域", "desc": "抛射巨型液态琥珀炸弹，将 3×3 范围内害虫封入黄金琥珀定身 4 秒"},
	"gustreed": {"name": "暴风笛声聚怪涡", "desc": "吹出超级螺旋青风波将本行害虫强力击退聚堆至最右端并重创飞虫"},
	"charmorchid": {"name": "幻梦蝶舞迷魂阵", "desc": "喷洒粉紫迷魂花雾使前方 3×3 害虫陷入 5 秒混乱并自相残杀"},
	"frostbell": {"name": "暴雪铃音冰雹雨", "desc": "在全场害虫密集处召唤 5 颗巨型冰霜雪铃冰雹，落地形成连片冰封减速"},
	"aloe": {"name": "生命泉涌圣愈", "desc": "翡翠生命波纹覆盖全场，为全部植物回复 60% 血量并清除冰冻/蛛网/泥浆"},
	"marigold": {"name": "黄金狂热战歌", "desc": "奏响 5×5 黄金战歌，让大范围友方植物进入 12 秒黄金狂热攻速飙升状态"},
	"healbell": {"name": "青囊百草净世", "desc": "漫天治愈花瓣雨为全场植物回复 80% 血量解除负面，并震退近身害虫"},
	"warhorn": {"name": "冲锋号令全军突击", "desc": "吹响黄金号角让全场植物 10 秒攻速狂飙，并令 3×3 友方立刻额外免费齐射"},
	"shell": {"name": "黄金玄武圣甲", "desc": "回满血量并披上 +3000 黄金玄武重甲，同时爆发震地波将前方害虫震飞"},
	"bamboo": {"name": "青竹天壁剑阵", "desc": "回满血量并获 +2500 青竹金甲，同时向空中与前方射出 8 道青竹剑气"},
	"pear": {"name": "万针刺梨反伤风暴", "desc": "回满血量并获 +2200 金刺护甲，向四周 360° 爆射 16 根高伤黄金刺梨针"},
	"armor": {"name": "磐石古藤金钟罩", "desc": "为自身与周围 3×3 格内每一株植物都套上厚实黄金藤甲护盾强化防线"},
	"ironbark": {"name": "不朽神木震岳", "desc": "回满血量并获 +4000 铁木神甲，锤击大地引发 3×3 地震眩晕重创四周"},
	"shieldmoss": {"name": "翡翠圣盾矩阵", "desc": "为本行所有植物与周围 3×3 友方套上双层翡翠能量圣盾抵御猛攻"},
	"vine": {"name": "狂风千影连环鞭", "desc": "向前方 3 格高速挥出 5 连金光重鞭风暴，强力击退群虫并造成巨额近战伤害"},
	"chili": {"name": "赤炎十字大爆破", "desc": "保留自身不消失，引爆覆盖整行与整列的十字烈焰火海毁灭性清场"},
	"berry": {"name": "连锁爆浆地雷阵", "desc": "瞬间武装原地引爆超级冲击波，并在场上空地额外布下 3 颗已就绪爆浆莓"},
	"thump": {"name": "地动山摇三连震", "desc": "连续重跺引发整行裂地冲击波，将全场潜地害虫震出地面并高额震伤击退"},
	"caltrop": {"name": "深渊巨漩吞噬", "desc": "掀起水面深渊巨漩，瞬间将前方 3 格内最多 3 只非首领害虫拖入水底秒杀"},
	"nettle": {"name": "整行黄金荆棘阵", "desc": "沿整行地面瞬间涌出黄金荆棘地刺波，对整行地面害虫破甲扎伤并减速"},
	"snaptrap": {"name": "巨颚旋风吞噬", "desc": "瞬间结束咀嚼，真空吸扯吞噬前方 2.5 格多只害虫并喷出 +75 露珠"},
	"popcorn": {"name": "黄金爆米花嘉年华", "desc": "保留自身不碎，向全场随机害虫倾泻 14 颗炽热黄金爆米花炮弹连环爆破"},
}
