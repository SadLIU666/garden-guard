extends RefCounted
# 图鉴数据：介绍文字、克制关系。
# 所有数值都从 data.gd 读取；文字里用 {标记} 占位，显示时再代入，所以改了数值图鉴会自动跟着变。

const D = preload("res://scripts/data.gd")
const EnemyS = preload("res://scripts/enemy.gd")

const TABS := [["plant", "植物"], ["pest", "害虫"], ["boss", "首领"], ["item", "道具"], ["counter", "克制总览"]]
const PEST_IDS := ["snail", "ant", "beetle", "caterpillar", "caterpillar_small", "hopper", "moth", "ladybug", "spider", "weevil", "aphid", "pillbug", "dragonfly", "medic", "thief", "leafbug", "mole",
	"strider", "diver", "balloon", "tortoise", "slug", "hornet", "cutworm", "eggfly", "maggot", "clicker", "cricket", "shepherd", "tiger", "rhino", "cicada", "mantis", "stick", "termite", "dung", "snowmoth", "stag",
	"armadillo", "charger", "flea", "wasp", "tunnelworm", "broodfly", "drummer", "aegisbug", "dewthief", "mudspitter",
	"frostbeetle", "pyrobug", "sporesplit", "bombbeetle", "shadowmoth", "crystalcrab", "vinecutter", "mirrorbug", "leechslug", "goliath"]
const BOSS_IDS := ["king", "longhorn", "termqueen", "boss_mantis", "boss_crab", "boss_moth", "boss_beetle", "boss_centipede"]
const ITEM_IDS := ["cart", "dewdrop", "shovel"]
const ITEM_NAMES := {"cart": "喷水小车", "dewdrop": "露珠", "shovel": "铲子"}
const SHOT_NAMES := {"seed": "刺球藤的尖刺", "ice": "冰霜蕨的冰晶", "bubble": "泡泡莲的泡泡"}

# id: [定位, 一句话背景, 小贴士]
const LORE := {
	"dew": ["经济 · 辅助", "每天清晨第一个醒来的花，花心的小露珠总是笑眯眯的。", "尽早多种几株，露珠充足才有底气放大招。它自己不会攻击，要靠别的植物保护。"],
	"burr": ["远程 · 直线输出", "脾气有点扎手，吐出的种子带着小尖刺。", "最基础的输出手段。遇到举盾的害虫要换别的植物帮忙。"],
	"shell": ["护墙 · 防御", "又硬又憨，被啃的时候还在打瞌睡。", "放在最前排拖住害虫，但会飞的和会跳的害虫能绕过它。"],
	"frost": ["远程 · 减速", "住在北坡的蕨类，叶尖凝着永不融化的冰晶。", "给凶猛的近战害虫降速，让所有火力多输出一会儿。"],
	"chili": ["爆发 · 范围", "性子最急，引信一点就炸，炸完自己也消失。", "留给扎堆的重甲害虫，别浪费在单个小怪身上。害虫不会把它当成障碍。"],
	"puff": ["远程 · 抛射", "把绒球当炮弹抛出去，落点又轻又准。", "抛射能越过护盾，是对付举盾瓢虫的好帮手。"],
	"vine": ["近战 · 范围击退", "一根长鞭挥得虎虎生风，谁靠近就抽谁。", "慢速害虫的天敌；对成群的小怪一鞭多中。"],
	"bell": ["连锁 · 无视护盾", "铃铛里装着一团小雷云，一摇就噼啪作响。", "害虫扎堆时收益最高，闪电还能跨行跳跃。"],
	"bubble": ["控制", "吹出的泡泡会把害虫轻轻托起，让它们飘一会儿。", "拿来困住最危险的那一只，为其他植物争取输出时间。"],
	"hive": ["追踪 · 全场", "树洞里住着勤劳的小蜜蜂，哪里有害虫就飞向哪里。", "不挑行数，适合补防线的漏洞。"],
	"bamboo": ["高墙 · 防跳防飞", "一节一节往上长，长得比谁都高，站得比谁都直。", "比石壳瓜更贵更厚，而且蝗虫跳不过、夜蛾飞不过、切叶蚁也搬不动。"],
	"berry": ["陷阱 · 一次性", "埋在土里装睡的小浆果，一被踩就“啪”地炸开。", "种下后要等 {BERRY_ARM} 秒才会鼓起来。地下钻过来的掘土蝼蛄也会被炸出来。"],
	"thistle": ["对空 · 追踪", "浑身是刺的紫色小蓟，专门盯着天上飞的家伙。", "有空中目标时射出追踪尖刺（{THISTLE_AIR_DMG} 点），没有时只能吐小刺球，地面火力很弱。"],
	"mint": ["光环 · 减速", "清凉的香气一阵阵飘出来，害虫闻了腿都发软。", "不用瞄准，周围一圈的害虫都会变慢，连空中的蜻蜓也躲不掉。"],
	"aloe": ["治疗 · 辅助", "胖乎乎的芦荟，叶子里的凝胶能把伤口抹平。", "放在护墙后面，让高墙竹和石壳瓜撑得更久。"],
	"reed": ["穿透 · 无视护盾", "细长的芦苇叶是天生的长枪，一枪扎穿一整排。", "长枪会穿过护盾和所有挡在路上的害虫，排成一队的害虫最怕它。"],
	"glow": ["夜间 · 便宜", "只在月光下醒来的小蘑菇，白天就呼呼大睡。", "只有 25 露珠，夜晚关卡里非常划算；白天关卡别带它。射程只有 {GLOW_RANGE} 格。"],
	"twin": ["经济 · 双倍", "两朵并蒂的晨露花，一次能产出两颗露珠。", "比晨露花贵，但回本快，适合在安全的后排多种几株。"],
	"cone": ["抛射 · 溅射", "松果攒了一整个秋天，砸下去会碎成好几块。", "抛射越过护盾，还会溅射周围的害虫；但叶伞椿象的叶子伞会挡住。"],
	"thump": ["近战 · 震地", "一跺脚地面就嗡嗡发抖，躲在土里的也待不住。", "唯一能持续对付地下害虫的植物，把掘土蝼蛄震出地面。"],
	"aphid": ["成群 · 脆皮", "绿豆大小的小家伙，从来不单独出门。", "每次 {APHID_GROUP} 只一起来，血很少，用范围攻击或长枪一次清掉。"],
	"pillbug": ["滚动 · 冲撞", "缩成一颗球就能骨碌碌地滚过来。", "滚动时只受 {PILL_ARMOR_PCT}% 伤害，撞上第一株植物才会展开。前排放便宜的植物挡一下。"],
	"dragonfly": ["高空飞行", "透明的翅膀闪着蓝光，飞得太高，普通子弹根本够不着。", "只有天蓟、蜜蜂、雷铃花、薄荷草、辣椒和小车能对付它。"],
	"medic": ["治疗 · 辅助", "背着红十字药箱，哪里有伤员就往哪里跑。", "每 {MEDIC_RATE} 秒给周围害虫回 {MEDIC_HEAL} 血，优先解决它。"],
	"thief": ["偷窃 · 逃跑", "力气是身体的几十倍，最爱把植物整株搬回家。", "会偷走遇到的第一株植物然后逃跑。石壳瓜和高墙竹太重，搬不动。"],
	"leafbug": ["叶伞 · 防抛射", "背上撑着一片大叶子，下雨天出门也不怕。", "叶子伞挡住从天而降的绒球和松果，换直线子弹或长枪打它。"],
	"mole": ["地下潜行", "前爪像两把小铲子，在土里钻来钻去。", "在地下时大多数攻击都打不到它，靠近最左边才钻出来。用爆浆莓或跺跺菇逼它出来。"],
	"snail": ["慢速 · 入门", "背着螺旋壳慢慢爬，急什么，反正总会到的。", "很好对付，不用在它身上浪费大招。"],
	"ant": ["高速 · 脆皮", "队伍里的短跑冠军，一眨眼就冲到你面前。", "血少跑得快，减速最管用。"],
	"beetle": ["重甲 · 耐打", "闪亮的青黑壳是它最得意的盔甲。", "血量比较厚，用爆发或者减速来处理。"],
	"caterpillar": ["分裂", "肚子里藏着两只小宝宝，倒下时才会钻出来。", "范围、连锁、鞭打都比单体子弹合适。"],
	"caterpillar_small": ["快速 · 脆皮", "刚出生就闲不住，一路小跑。", "血很少，一次范围攻击就能清掉。"],
	"hopper": ["跳跃", "弹跳力惊人，一蹦就越过最前面的障碍。", "不要只靠一堵墙，后排也要有输出。"],
	"moth": ["飞行", "绒毛上带着月光般的磷粉，悄悄飞过防线。", "第一株植物拦不住它，后排也要有火力。"],
	"ladybug": ["举盾 · 防直射", "圆盾是祖传的，花纹比谁都漂亮。", "别用直线子弹硬磕盾牌，换抛射、闪电、蜜蜂或爆炸。"],
	"spider": ["控制 · 远程", "手脚麻利的织网高手，吐出的网又粘又韧。", "尽快困住或解决它；前排放石壳瓜可以替后排挡网。"],
	"weevil": ["重甲 · 高伤害", "披着铆钉铁甲，长长的鼻子专啃植物根。", "最危险的普通害虫，别让它靠近植物，用爆发或控制解决。"],
	"king": ["首领 · 召唤", "头戴金冠、披着红斗篷的害虫军团首领。", "血厚伤害高。减速、爆发和小车一起上，才能耗光它的血。"],
	# ---- v2.0 第四批植物 ----
	"hyacinth": ["水生 · 直线输出", "浮在水面上的紫色水葫芦，喝饱了池水就往外喷。", "只能种在水面上；水花能打到潜在水下的龙虱。"],
	"caltrop": ["水生 · 一次性陷阱", "长着四只尖角的菱角，静静漂在水面等猎物。", "第一只碰到它的害虫会被拖进水里；对首领造成 {CALTROP_BOSS} 点伤害。"],
	"honey": ["经济 · 大额", "罐子里攒满了花蜜，攒够了就倒出一大勺。", "第一次产出要等 {HONEY_FIRST} 秒，之后每 {HONEY_RATE} 秒产出 {HONEY_VALUE} 露珠，适合长关卡。"],
	"netfern": ["对空 · 击落", "叶子卷成小网兜，专门兜住天上飞的。", "射出粘网把飞虫打下来，落地后普通子弹就能打到；蒲公英蚜会直接被打掉种子。"],
	"acorn": ["抛射 · 便宜", "戴着小帽子的橡果，扔起东西来又稳又准。", "屋顶关卡的主力：抛射不怕屋脊，也能越过护盾。"],
	"pome": ["抛射 · 溅射", "石榴籽一颗颗挤在一起，砸下去会四处飞溅。", "落点附近 3 行都会被溅到，适合压制成群的害虫。"],
	"marigold": ["光环 · 加速", "金盏花一鼓劲，身边的植物都跟着精神起来。", "周围 3×3 格的植物攻击和产出速度 ×{MARIGOLD_PCT}%。"],
	"pear": ["护墙 · 反伤", "满身尖刺的仙人掌果，谁啃谁疼。", "生命 {PEAR_HP}，啃它的害虫每秒受到 {PEAR_THORN} 点反伤。"],
	"armor": ["叠种 · 护甲", "用老藤编成的护甲，能套在任何植物外面。", "种在已有的植物上，先替它挨 {ARMOR_HP} 点伤害。"],
	"fan": ["一次性 · 吹风", "一扇就起风，吹得满天的虫子找不着北。", "吹走场上所有飞虫，把地面害虫往后推，还会暂时吹散雾气。"],
	"moss": ["夜间 · 便宜经济", "夜里会发光的小苔藓，越长越亮。", "只要 25 露珠；刚种下产出小露珠，长大后产出普通露珠。白天会睡觉。"],
	"lantern": ["照明 · 辅助", "暖洋洋的灯笼果，一亮就照透了浓雾。", "照亮周围 3×3 格：雾散开，隐身螳螂也藏不住。"],
	"puffball": ["夜间 · 范围毒雾", "一捏就噗地喷出一团紫色孢子雾。", "夜晚喷出 {PUFFBALL_RANGE} 格长的毒雾，雾里的害虫都会受伤。白天会睡觉。"],
	"nettle": ["地毯 · 持续伤害", "贴着地面长的荨麻，叶背全是细毛刺。", "害虫会从上面走过去，不会啃它；但碾压型的犀牛甲和推雪球甲虫会把它压扁。"],
	"snare": ["控制 · 缠绕", "地下伸出一把细根，缠住就不放。", "缠住前方 {SNARE_RANGE} 格内最近的害虫 {SNARE_TIME} 秒。"],
	"prism": ["穿透 · 光束", "透明的晶体花，阳光穿过就变成一道彩虹。", "光束穿透整行所有害虫；会被屋脊挡住，但能射穿推雪球甲虫的雪球。"],
	"burrking": ["叠种 · 三行输出", "老刺球藤长出了紫色的王冠，一次能吐三颗刺。", "只能种在刺球藤上，同时向上中下三行射击。"],
	"crystal": ["一次性 · 全屏冻结", "一颗冰透的果子，咔嚓一声满园结霜。", "冻住场上所有害虫 {CRYSTAL_FREEZE} 秒（首领时间缩短）。"],
	"corona": ["蓄力 · 重炮", "把正午的阳光攒在花心里，憋足了才发射。", "每 {CORONA_CHARGE} 秒抛出一颗日球，造成 {CORONA_DMG} 点范围伤害并点燃害虫。"],
	"ember": ["燃烧 · 暖意", "花瓣像跳动的火苗，身边总是暖烘烘的。", "火种会让害虫持续燃烧，对龟甲虫的壳 ×{DOME_FIRE}；周围 3×3 的植物不会被寒潮冻住。"],
	# ---- v2.0 第四批害虫 ----
	"strider": ["水面 · 快速", "细长的腿踩着水面滑行，连水花都不溅。", "只在水面行出现，跑得快但很脆。"],
	"diver": ["水下潜行", "背着一个小气泡潜在水下，等靠近了才冒头。", "在水下时只有水葫芦的水花打得到；它咬住植物时会浮上来。"],
	"balloon": ["飘浮 · 越过防线", "抓着一朵蒲公英，风往哪儿吹就往哪儿飘。", "飘在高空越过植物；对空攻击把种子打掉后，蚜虫会掉下来。"],
	"tortoise": ["甲壳 · 全防", "背着一口小锅似的硬壳，缩进去谁都打不着。", "硬壳挡住几乎所有攻击；火焰和日球对壳造成双倍伤害。"],
	"slug": ["分裂 · 两次", "黏糊糊的大蛞蝓，一碰就分成两半。", "大蛞蝓 → 2 只中蛞蝓 → 各 2 只小蛞蝓，范围攻击最好用。"],
	"hornet": ["空中 · 悬停蜇刺", "黑黄条纹的大胡蜂，悬在半空专蜇植物。", "停在植物上方蜇它，普通子弹打不到；用对空攻击或粘网蕨。"],
	"cutworm": ["地下啃根", "躲在土里的灰色大虫，专啃植物的根。", "在地下也能啃植物；荨麻毯和跺跺菇能伤到地下的它。"],
	"eggfly": ["空中 · 下蛋", "绿莹莹的小蝇，飞过时往地里丢卵。", "边飞边丢下白色蛆虫，尽快用对空攻击打下来。"],
	"maggot": ["小怪 · 成群", "刚孵出来的白色小蛆，扭来扭去往前拱。", "血很少，但数量多；范围攻击清理。"],
	"clicker": ["连跳", "背一弓就能“咔”地弹起来。", "能连续跳过 {CLICK_HOPS} 株植物；高墙竹拦得住它。"],
	"cricket": ["鼓舞", "一唱歌，周围的害虫都兴奋起来。", "定期鸣叫让周围害虫加速，优先处理。"],
	"shepherd": ["召唤 · 牧蚜", "养蚜虫的蚂蚁，走到哪儿都带着一群。", "定期放出蚜虫，越拖越多。"],
	"tiger": ["冲刺", "跑起来像一道绿光，撞到植物才停。", "前半程速度极快，撞上第一株植物后变慢。"],
	"rhino": ["冲撞 · 碾压", "头顶一只大角，一头撞上去植物都发抖。", "第一下冲撞造成 {RHINO_RAM} 点伤害，还会压扁地上的荨麻毯。"],
	"cicada": ["尖鸣 · 眩晕", "一张嘴就是震耳的长鸣，植物都被吵晕了。", "定期让附近的植物晕 {CICADA_STUN} 秒，停止工作。"],
	"mantis": ["隐身", "绿得和竹叶一模一样，站着不动就看不见。", "雾里隐身时打不到；灯笼果照亮或蒲扇叶吹散雾后现形。"],
	"stick": ["撑竿跳", "像根树枝，关键时刻还能当撑竿。", "第一次遇到植物会撑竿跳过去，之后变慢；高墙竹拦得住它。"],
	"termite": ["蛀蚀 · 破墙", "白白胖胖，专挑最硬的木头啃。", "啃护墙类植物（石壳瓜、高墙竹、刺梨盾、藤编甲）时伤害 ×{TERMITE_MUL}。"],
	"dung": ["推雪球 · 碾压", "推着一颗大雪球，滚到哪儿压到哪儿。", "雪球直接压扁第一株植物（重型植物只受 {SNOWBALL_CRUSH} 伤害）；棱镜光束能射穿雪球。"],
	"snowmoth": ["空中 · 冻结", "翅膀上落满白霜，飞过之处一片冰凉。", "飞过植物时把它冻住 {FROST_TIME} 秒；炭火菊身边的植物不会被冻。"],
	"stag": ["重甲 · 大颚", "一对大颚像钳子，夹住了就不松口。", "血厚、啃咬凶，用减速和爆发处理。"],
	"longhorn": ["首领 · 三阶段", "长长的触角像两根鞭子，铠甲上全是铆钉。", "一阶段铠甲减伤并召唤；二阶段甲碎后飞起来投弹，只有抛射和对空攻击打得到；三阶段落地狂暴。"],
	"termqueen": ["首领 · 三阶段", "白蚁之国的女王，肚子里装满了卵。", "一阶段召唤白蚁；二阶段钻地换行；三阶段狂暴产卵。准备好范围攻击。"],

	# ---- v2.3 新增 20 植物 ----
	"sunbell": ["经济 · 加速光环", "叮当作响的金铃花，既产露珠又能鼓舞邻居。", "放在主输出和产露花之间，同时兼顾经济与攻速加成。"],
	"lotusbank": ["水陆 · 蓄露经济", "荷叶上托着一颗越滚越大的露珠宝珠。", "蓄满后一次爆出 3 颗露珠，水面与陆地都能种。"],
	"crossbow": ["远程 · 三线输出", "拉满枝条弓弦，三支尖刺同时覆盖三条战线。", "种在中间行收益最大，能同时压制三行害虫。"],
	"piercer": ["远程 · 高伤穿透", "竹笋蓄力射出凌厉竹箭，一箭穿整行。", "无视前方护盾并穿透整行，对付镜背虫与晶壳蟹极佳。"],
	"ricochet": ["远程 · 弹射输出", "弹性十足的坚果弹，碰到一个就弹向下一个。", "害虫扎堆时伤害翻倍，最多连续弹射 3 次。"],
	"mortar": ["远程 · 超远迫击炮", "瞄准最远处的害虫高抛巨弹，落地范围溅射。", "专打后排辅助害虫（如战鼓甲、泥浆蠹、急救甲虫）。"],
	"starflower": ["远程 · 全场追踪", "星芒闪耀的奇妙花朵，星光弹会自动拐弯追敌。", "全屏任意行和空中飞虫都跑不掉，适合拦截贪露蜂与影翼蛾。"],
	"voltivy": ["远程 · 链式麻痹", "缠满铜圈的电流藤蔓，电弧在害虫群里噼啪乱跳。", "一次连锁最多 4 只害虫并造成短暂麻痹。"],
	"gluepod": ["远程 · 定身控场", "鼓鼓的琥珀豆荚，射出的树脂能把害虫粘在原地。", "定身 1.8 秒外加减速，是克制冲锋角蝉和高速虫的利器。"],
	"gustreed": ["控场 · 强风击退", "吹起悦耳风笛，一阵强风把前方害虫吹得东倒西歪。", "大幅击退前方 3 格害虫，并对飞行害虫造成额外风伤。"],
	"charmorchid": ["控场 · 迷香混乱", "优雅的紫色兰花，喷出的花香让害虫晕头转向。", "使前方害虫混乱停顿并撞伤身边的同伴。"],
	"frostbell": ["远程 · 范围冰霜", "抛射晶莹冰霜花苞，炸开后冰冻减速 3×3 范围。", "适合在集群推进时大面积控场，但寒冰甲免疫减速。"],
	"ironbark": ["护墙 · 反伤回甲", "包着铁箍的古木桩，既硬朗又能扎伤啃它的害虫。", "被啃时反弹伤害，且每 12 秒自动恢复一层护甲。"],
	"shieldmoss": ["辅助 · 护盾守护", "圆滚滚的翠绿护盾苔，爱给邻居套上亮晶晶的罩子。", "定期为自身及前后相邻植物提供护盾，抵消爆发伤害。"],
	"healbell": ["辅助 · 治疗净化", "背着十字标记的青囊草，飘散温暖的治愈花粉。", "恢复周围 3×3 植物血量，并立刻解除冰冻、蛛网与泥浆减速。"],
	"warhorn": ["辅助 · 攻速光环", "吹响冲锋号角，让周围 3×3 格植物进入亢奋状态。", "提升周围植物 30% 攻速，配合高伤输出植物效果极佳。"],
	"snaptrap": ["近战 · 巨伤吞咬", "大口一张直接咬碎近身害虫，就是咀嚼需要一点时间。", "对单个重甲精英造成超高爆发伤害，咀嚼 12 秒后再次就绪。"],
	"popcorn": ["爆发 · 一次性", "热腾腾的爆米花穗，落地瞬间向四周爆出 6 枚炽热爆粒。", "3×3 范围高额多段爆发，危急时刻用来救场。"],
	"coralspike": ["水面 · 双发连射", "鲜艳的珊瑚小花，只能种在水面，连发两枚水刺。", "能命中水下潜水的龙虱和晶壳蟹，水路主力输出。"],
	"glowcap": ["全能 · 穿透照明", "星光点点的蓝帽夜伞，白天夜晚都精神饱满。", "自带照亮浓雾效果，射出穿透星尘光球。"],

	# ---- v2.3 新增 20 害虫 + 5 首领 ----
	"armadillo": ["重甲 · 分段加速", "披着银灰铠甲节片的潮虫，打碎外甲后反而跑得更快。", "先用穿透或破甲火力剥掉护甲，再迅速收尾。"],
	"charger": ["冲锋 · 重击", "顶着金角的急脾气角蝉，一进场就闷头猛冲。", "用琥珀豆定身或坚硬护墙挡下它的第一波冲锋。"],
	"flea": ["连跳 · 敏捷", "后腿像弹簧一样，一蹦就能越过矮植物。", "用高墙竹拦住，或者用范围/追踪植物收割。"],
	"wasp": ["飞行 · 远程毒针", "低空盘旋的黄蜂，会远远朝植物射毒针。", "用天蓟、星芒草或风笛苇优先击落。"],
	"tunnelworm": ["潜地 · 偷袭后排", "戴着安全帽的钻地专家，专门绕到防线中段钻出。", "用跺跺菇、爆浆莓或后排护盾苔防备偷袭。"],
	"broodfly": ["飞行 · 召唤", "背着绿囊的飞蝇，边飞边放出小蚜虫骚扰。", "尽早用对空火力点杀，别让小虫越积越多。"],
	"drummer": ["辅助 · 群体加速", "背着大鼓的红甲虫，鼓点一响周围害虫全提速。", "优先用南瓜臼或范围爆发秒掉它。"],
	"aegisbug": ["辅助 · 群体加盾", "举着蓝色晶盾的蝽虫，不停给同伴套盾。", "用穿透（箭竹笋/棱镜花）或连锁电弧绕开护盾。"],
	"dewthief": ["飞行 · 偷露珠", "背着水囊的小飞贼，专盯场上的露珠。", "开自动收露珠或用星芒草快速击落。"],
	"mudspitter": ["远程 · 泥浆减速", "嘴里鼓鼓囊囊，远程吐泥让植物动作变慢。", "青囊草能净化泥浆减速，南瓜臼可远程点杀。"],
	"frostbeetle": ["精英 · 抗冰", "背上长满冰晶，完全不怕冰冻与减速。", "别靠冰霜蕨拖它，直接用高伤直射或火焰输出。"],
	"pyrobug": ["精英 · 抗火灼伤", "红彤彤的赤焰瓢虫，火焰炸不动它，死前还会烫伤近身植物。", "用冰霜控场和水刺/直线子弹远程击杀。"],
	"sporesplit": ["分裂 · 紫孢", "紫莹莹的孢子虫，被打倒后会裂成两只高速小毛虫。", "留好电光蔓或弹珠果清理分裂出来的小虫。"],
	"bombbeetle": ["精英 · 自爆", "背上冒着火星的危险甲虫，靠近植物或濒死就会炸开。", "尽早远程击杀，别让它贴近主输出阵地。"],
	"shadowmoth": ["飞行 · 半隐身", "紫翼如夜色，间歇进入半隐身躲避普通直射。", "夜星伞、星芒草或范围攻击能稳定命中它。"],
	"crystalcrab": ["水陆 · 折射减伤", "背着水晶棱柱的小红蟹，水路陆路都能横行。", "正面直线子弹会被折射减伤，用抛射或穿透克制。"],
	"vinecutter": ["精英 · 双倍破墙", "一对钢剪般的大颚，专克石壳瓜与高墙竹。", "别指望单靠护墙硬扛，用琥珀豆定身加高伤集火。"],
	"mirrorbug": ["精英 · 晶镜护盾", "正面扛着闪亮镜盾，能吸收大量正面伤害。", "箭竹笋、棱镜花、抛射与闪电均可有效破盾。"],
	"leechslug": ["精英 · 啃咬回血", "每次咬到植物都会吸取汁液回复自身血量。", "用击退、定身和远程火力避免它贴近啃咬。"],
	"goliath": ["重装 · 巨角精英", "体型硕大的重甲兜虫，推进势不可挡。", "集火控制加夹子草/爆米花穗爆发处理。"],
	"boss_mantis": ["首领 · 三阶段", "头戴金冠、双镰闪耀翡翠光芒的星光温室之主。", "一阶段召唤影翼蛾；二阶段跨行换路并发动镰风斩；三阶段狂暴连斩。"],
	"boss_crab": ["首领 · 三阶段", "背负珊瑚丛的溪畔霸主，挥舞金钳掀起巨浪。", "一阶段召唤水军；二阶段潮汐巨浪减速整行植物；三阶段双钳狂砸。"],
	"boss_moth": ["首领 · 三阶段", "振翅洒下星尘与极光的空中女皇。", "一阶段空中召唤飞虫；二阶段幻影鳞粉加速全场；三阶段极光风暴。"],
	"boss_beetle": ["首领 · 三阶段", "身披熔岩裂甲的云端先锋，抗火且破坏力惊人。", "一阶段抗火推进；二阶段熔岩陨石轰炸后排；三阶段熔岩护盾震地。"],
	"boss_centipede": ["终极首领 · 三阶段", "盘踞云巅的古老虫皇，百足踏过之处草木震颤。", "一阶段召唤古虫大军；二阶段掘地换路并喷吐毒雾；三阶段终极虫潮震地。"],
	"cart": ["最后防线", "每一行都有一辆，小车里的水箱永远是满的。", "每行只能用一次，别让害虫太早把它逼出来。"],
	"dewdrop": ["货币", "天上掉下来的小水珠，植物们最爱的零钱。", "点击就能收集；放太久会消失。"],
	"shovel": ["工具", "园丁的老伙计，种错了就铲掉重来。", "铲掉植物不会退还露珠，放之前想清楚。"],
}

# [胜方, 负方, 原因]：胜方对负方有优势。图鉴里两边都会读这一张表，保证说法一致。
# 每一条都对照过游戏代码（见 plant.gd / enemy.gd / game.gd / projectile.gd）。
const PAIRS := [
	["bubble", "spider", "泡泡困住它 {BUBBLE_TRAP} 秒：不能前进，也没法吐网"],
	["bubble", "weevil", "被困 {BUBBLE_TRAP} 秒无法啃咬，压住它每秒 {WEEVIL_DPS} 点的高伤害"],
	["bubble", "moth", "飞行中的夜蛾也会被泡泡困住 {BUBBLE_TRAP} 秒，没法飞越植物"],
	["bell", "caterpillar", "闪电一次连跳 {BELL_N} 只，对付毛虫和分裂出的小毛虫"],
	["bell", "ladybug", "闪电直接命中本体，无视前方护盾"],
	["puff", "ladybug", "绒球抛物线越过护盾，直接砸在瓢虫身上"],
	["hive", "ladybug", "蜜蜂从空中绕过护盾，直接叮到瓢虫"],
	["hive", "moth", "蜜蜂追踪所有行，飞越防线的夜蛾也追得上"],
	["chili", "weevil", "{CHILI_DMG} 点爆炸一击带走 {WEEVIL_HP} 血的象鼻虫"],
	["chili", "beetle", "{CHILI_DMG} 点爆炸远超甲虫的 {BEETLE_HP} 点血量"],
	["chili", "hopper", "{CHILI_DMG} 点爆炸一击秒杀（蝗虫只有 {HOPPER_HP} 血）"],
	["chili", "ladybug", "爆炸是范围伤害，不会被护盾挡住"],
	["chili", "caterpillar_small", "只有 {SMALL_HP} 血的小毛虫，成群也扛不住一次爆炸"],
	["vine", "snail", "每次鞭打击退 {VINE_KB} 像素，比蜗牛 {VINE_RATE} 秒爬的 {SNAIL_STEP} 像素还多"],
	["vine", "caterpillar", "一鞭打中前方 {VINE_RANGE} 格内的所有毛虫"],
	["vine", "caterpillar_small", "一鞭打中前方 {VINE_RANGE} 格内的所有小毛虫"],
	["frost", "ant", "减速 {SLOW_PCT}%：最快的蚂蚁跑得慢，咬得也轻"],
	["frost", "weevil", "减速后啃咬也减半：象鼻虫的 {WEEVIL_DPS} 点/秒降到 {WEEVIL_DPS_SLOW}"],
	["frost", "king", "减速 {SLOW_PCT}%：大王走得慢，咬得也轻"],
	["shell", "ant", "{SHELL_HP} 点血的护墙，蚂蚁要啃约 {SHELL_ANT_SEC} 秒"],
	["shell", "snail", "{SHELL_HP} 点血的护墙，蜗牛要啃约 {SHELL_SNAIL_SEC} 秒"],
	["shell", "spider", "蜘蛛的网先吐向离它最近的植物，前排石壳瓜替后排挡网"],
	["burr", "snail", "蜗牛每秒只爬 {SNAIL_SPEED} 像素，在射程内要挨很多发尖刺"],
	["ladybug", "burr", "护盾挡住直线飞行的尖刺：先要打掉 {SHIELD} 点护盾（约 {SHIELD_SEEDS} 发）"],
	["ladybug", "frost", "冰晶也被护盾挡下，既不伤害也无法减速"],
	["ladybug", "bubble", "泡泡被护盾挡下，困不住瓢虫"],
	["spider", "burr", "被网住 {WEB_TIME} 秒无法射击（蜘蛛每 {WEB_RATE} 秒吐一次网）"],
	["spider", "frost", "被网住 {WEB_TIME} 秒无法射击"],
	["spider", "vine", "被网住的藤鞭草 {WEB_TIME} 秒内挥不出鞭子"],
	["spider", "bell", "被网住时雷铃花无法蓄力放电"],
	["hopper", "shell", "会跳过遇到的第一株植物，挡在最前的石壳瓜形同虚设"],
	["moth", "shell", "飞越遇到的第一株植物，挡在最前的石壳瓜拦不住它"],
	["weevil", "shell", "每秒 {WEEVIL_DPS} 点啃咬，约 {SHELL_WEEVIL_SEC} 秒就能啃穿石壳瓜"],
	["king", "shell", "每秒 {KING_DPS} 点啃咬，石壳瓜约 {SHELL_KING_SEC} 秒就被吃掉"],
	["king", "bubble", "体型太大，泡泡困不住大王，只能造成一点小伤害"],
	["king", "vine", "大王只受 {KING_KB_PCT}% 的击退，鞭子推不动它"],
	["king", "chili", "{CHILI_DMG} 点爆炸只能打掉大王约 {CHILI_KING_PCT}% 的血"],
	["bamboo", "hopper", "高墙竹太高了，蝗虫跳不过去，只能停下来啃"],
	["bamboo", "moth", "夜蛾飞不过高墙竹，只能落下来啃它"],
	["bamboo", "thief", "{BAMBOO_HP} 点血的高墙竹太重，切叶蚁搬不动"],
	["shell", "thief", "石壳瓜太重，切叶蚁搬不动，只能慢慢啃"],
	["berry", "mole", "地下的掘土蝼蛄也会踩响陷阱，{BERRY_DMG} 点一击炸飞"],
	["berry", "weevil", "{BERRY_DMG} 点爆炸带走 {WEEVIL_HP} 血的象鼻虫，只要 25 露珠"],
	["thump", "mole", "震地把地下的蝼蛄震出地面，同时造成 {THUMP_DMG} 点伤害"],
	["thump", "aphid", "震地打中前方 {THUMP_RANGE} 格内所有蚜虫"],
	["thistle", "dragonfly", "追踪尖刺专打空中目标，每发 {THISTLE_AIR_DMG} 点"],
	["thistle", "moth", "飞行中的夜蛾也会被追踪尖刺盯上"],
	["mint", "aphid", "光环同时减速周围一圈的蚜虫群"],
	["mint", "dragonfly", "香气也能飘到天上，蜻蜓同样会被减速"],
	["reed", "ladybug", "长枪无视护盾，直接扎中瓢虫"],
	["reed", "aphid", "一枪穿透整行，排成一队的蚜虫一起中招"],
	["reed", "medic", "长枪穿过前排，扎到躲在后面的急救甲虫"],
	["hive", "dragonfly", "蜜蜂能飞上高空，追得上蜻蜓"],
	["bell", "dragonfly", "闪电会跳到空中的蜻蜓身上"],
	["bell", "aphid", "闪电一次连跳 {BELL_N} 只，蚜虫群一扫而空"],
	["vine", "aphid", "一鞭打中前方所有蚜虫"],
	["chili", "pillbug", "{CHILI_DMG} 点爆炸，就算缩成球减伤也扛不住"],
	["leafbug", "cone", "叶子伞挡住松果，连溅射也没用"],
	["burr", "leafbug", "直线尖刺从正面飞来，叶子伞挡不住"],
	["glow", "leafbug", "孢子直线飞行，叶子伞挡不住；夜里只要 25 露珠"],
	["leafbug", "puff", "叶子伞挡住从天而降的绒球"],
	["dragonfly", "burr", "飞得太高，直线子弹全部从下面穿过"],
	["dragonfly", "shell", "从高空飞过，护墙完全拦不住"],
	["thief", "dew", "晨露花轻轻一搬就被偷走"],
	["thief", "twin", "双生露花被整株偷走，损失更大"],
	["medic", "burr", "每 {MEDIC_RATE} 秒给周围害虫回 {MEDIC_HEAL} 血，单发小子弹的伤害被抵消"],
	["pillbug", "burr", "滚动时只受 {PILL_ARMOR_PCT}% 伤害，尖刺几乎打不动"],
	["mole", "dew", "从地下钻过整片防线，钻出来时就在后排的晨露花旁边"],
	["mole", "burr", "在地下时尖刺打不到它"],
	["caterpillar", "burr", "单体子弹每打倒一只就分裂成 {SPLIT} 只小毛虫，越打越多"],
	# ---- v2.0 ----
	["hyacinth", "diver", "水花能打到潜在水下的龙虱"],
	["caltrop", "rhino", "一口把冲过来的犀牛甲拖进水里"],
	["netfern", "hornet", "粘网把悬停的大胡蜂打下来"],
	["netfern", "balloon", "粘网直接打掉蒲公英种子"],
	["netfern", "eggfly", "在它下蛋之前把它网下来"],
	["thistle", "snowmoth", "追踪尖刺打得到高空的雪蛾"],
	["ember", "tortoise", "火种对龟甲虫的壳造成 ×{DOME_FIRE} 伤害"],
	["ember", "snowmoth", "暖意让身边的植物不会被冻住"],
	["corona", "tortoise", "日球对硬壳双倍伤害，还会点燃本体"],
	["prism", "dung", "光束直接射穿雪球打到本体"],
	["lantern", "mantis", "照亮后隐身螳螂无处可藏"],
	["fan", "balloon", "一阵风把所有飘着的害虫吹出场外"],
	["bamboo", "clicker", "太高了，叩头虫跳不过去"],
	["bamboo", "stick", "竹节虫的撑竿也越不过高墙竹"],
	["pome", "slug", "溅射一次打到分裂出来的一群小蛞蝓"],
	["puffball", "maggot", "毒雾一次熏倒一排小蛆"],
	["nettle", "cutworm", "地下的地老虎也会被荨麻扎到"],
	["snare", "tiger", "缠住冲刺中的虎甲虫"],
	["pear", "stag", "锹甲啃得越狠，扎得越疼"],
	["crystal", "cricket", "冻住整群被鼓舞的害虫"],
	["termite", "shell", "啃护墙伤害 ×{TERMITE_MUL}"],
	["termite", "pear", "刺梨盾也是护墙，挡不住白蚁"],
	["dung", "shell", "雪球直接碾过护墙"],
	["rhino", "nettle", "犀牛甲直接压扁荨麻毯"],
	["cicada", "burr", "尖鸣让附近的植物晕 {CICADA_STUN} 秒"],
	["tortoise", "burr", "直线子弹全被硬壳挡下"],
	["hornet", "burr", "悬停在高处，地面子弹打不到"],
	["diver", "reed", "潜在水下时长枪也扎不到"],
	["mantis", "burr", "隐身时子弹直接穿过去"],
	["snowmoth", "frost", "被冻住的植物一段时间不能攻击"],
	["longhorn", "burr", "飞起来以后直线子弹打不到"],
	["acorn", "longhorn", "抛射能砸到低飞的天牛将军"],
	["chili", "termqueen", "女王狂暴前用爆发压掉一大截血"],
]

static var _vars: Dictionary = {}

static func _n(v: float) -> String:
	if absf(v - roundf(v)) < 0.05:
		return str(int(roundf(v)))
	return "%.1f" % v

static func vars() -> Dictionary:
	if not _vars.is_empty():
		return _vars
	var E: Dictionary = D.ENEMIES
	var P: Dictionary = D.PLANTS
	var v := {}
	v["BUBBLE_TRAP"] = _n(D.BUBBLE_TRAP)
	v["SLOW_TIME"] = _n(D.SLOW_TIME)
	v["SLOW_PCT"] = _n((1.0 - D.SLOW_FACTOR) * 100.0)
	var shield := float(E["ladybug"]["shield"])
	v["SHIELD"] = _n(shield)
	v["SHIELD_SEEDS"] = str(int(ceil(shield / D.SEED_DMG)))
	v["WEB_TIME"] = _n(D.WEB_TIME)
	v["WEB_RATE"] = _n(D.WEB_RATE)
	v["CHILI_DMG"] = _n(D.CHILI_DMG)
	v["WEEVIL_DPS"] = _n(float(E["weevil"]["dps"]))
	v["WEEVIL_DPS_SLOW"] = _n(float(E["weevil"]["dps"]) * D.SLOW_FACTOR)
	v["WEEVIL_HP"] = _n(float(E["weevil"]["hp"]))
	v["BEETLE_HP"] = _n(float(E["beetle"]["hp"]))
	v["HOPPER_HP"] = _n(float(E["hopper"]["hp"]))
	v["SMALL_HP"] = _n(float(E["caterpillar_small"]["hp"]))
	var shell_hp := float(P["shell"]["hp"])
	v["SHELL_HP"] = _n(shell_hp)
	v["SHELL_WEEVIL_SEC"] = str(int(roundf(shell_hp / float(E["weevil"]["dps"]))))
	v["SHELL_KING_SEC"] = str(int(roundf(shell_hp / float(E["king"]["dps"]))))
	v["SHELL_ANT_SEC"] = str(int(roundf(shell_hp / float(E["ant"]["dps"]))))
	v["SHELL_SNAIL_SEC"] = str(int(roundf(shell_hp / float(E["snail"]["dps"]))))
	v["KING_DPS"] = _n(float(E["king"]["dps"]))
	v["KING_KB_PCT"] = _n(D.KING_KB_RESIST * 100.0)
	v["CHILI_KING_PCT"] = _n(D.CHILI_DMG / float(E["king"]["hp"]) * 100.0)
	v["VINE_KB"] = _n(D.VINE_KB)
	v["VINE_RATE"] = _n(D.VINE_RATE)
	v["VINE_RANGE"] = _n(D.VINE_RANGE)
	v["SNAIL_SPEED"] = _n(float(E["snail"]["speed"]))
	v["SNAIL_STEP"] = _n(float(E["snail"]["speed"]) * D.VINE_RATE)
	v["BELL_N"] = str(D.BELL_DMG.size())
	v["SPLIT"] = str(D.CATERPILLAR_SPLIT)
	v["BAMBOO_HP"] = _n(float(P["bamboo"]["hp"]))
	v["BERRY_ARM"] = _n(D.BERRY_ARM)
	v["BERRY_DMG"] = _n(D.BERRY_DMG)
	v["THISTLE_AIR_DMG"] = _n(D.THISTLE_AIR_DMG)
	v["THUMP_DMG"] = _n(D.THUMP_DMG)
	v["THUMP_RANGE"] = _n(D.THUMP_RANGE)
	v["GLOW_RANGE"] = _n(D.GLOW_RANGE)
	v["APHID_GROUP"] = str(D.APHID_GROUP)
	v["PILL_ARMOR_PCT"] = _n(D.PILL_ARMOR * 100.0)
	v["MEDIC_RATE"] = _n(D.MEDIC_RATE)
	v["MEDIC_HEAL"] = _n(D.MEDIC_HEAL)
	v["CALTROP_BOSS"] = _n(D.CALTROP_BOSS_DMG)
	v["HONEY_FIRST"] = _n(D.HONEY_FIRST)
	v["HONEY_RATE"] = _n(D.HONEY_RATE)
	v["HONEY_VALUE"] = str(D.HONEY_VALUE)
	v["MARIGOLD_PCT"] = _n(D.MARIGOLD_BOOST * 100.0)
	v["PEAR_HP"] = _n(float(P["pear"]["hp"]))
	v["PEAR_THORN"] = _n(D.PEAR_THORN)
	v["ARMOR_HP"] = _n(float(P["armor"]["hp"]))
	v["PUFFBALL_RANGE"] = _n(D.PUFFBALL_RANGE)
	v["SNARE_RANGE"] = _n(D.SNARE_RANGE)
	v["SNARE_TIME"] = _n(D.SNARE_TIME)
	v["CRYSTAL_FREEZE"] = _n(D.CRYSTAL_FREEZE)
	v["CORONA_CHARGE"] = _n(D.CORONA_CHARGE)
	v["CORONA_DMG"] = _n(D.CORONA_DMG)
	v["DOME_FIRE"] = _n(D.DOME_FIRE_MUL)
	v["CLICK_HOPS"] = str(D.CLICK_HOPS)
	v["RHINO_RAM"] = _n(D.RHINO_RAM)
	v["CICADA_STUN"] = _n(D.CICADA_STUN)
	v["TERMITE_MUL"] = _n(D.TERMITE_MUL)
	v["SNOWBALL_CRUSH"] = _n(D.SNOWBALL_CRUSH)
	v["FROST_TIME"] = _n(D.FROST_TIME)
	v["HYA_DMG"] = _n(D.HYACINTH_DMG)
	v["NET_DMG"] = _n(D.NETFERN_DMG)
	v["ACORN_DMG"] = _n(D.ACORN_DMG)
	v["POME_DMG"] = _n(D.POME_DMG)
	v["POME_SPLASH"] = _n(D.POME_SPLASH)
	v["MOSS_RATE"] = _n(D.MOSS_RATE)
	v["MOSS_SMALL"] = str(D.MOSS_SMALL)
	v["PUFFBALL_DMG"] = _n(D.PUFFBALL_DMG)
	v["NETTLE_DMG"] = _n(D.NETTLE_DMG)
	v["PRISM_DMG"] = _n(D.PRISM_DMG)
	v["SEED_DMG"] = _n(D.SEED_DMG)
	v["EMBER_DMG"] = _n(D.EMBER_DMG)
	_vars = v
	return v

static func fmt(text: String) -> String:
	var v := vars()
	for k in v.keys():
		text = text.replace("{%s}" % k, str(v[k]))
	return text

# ---------------- 基本信息 ----------------
static func kind_of(id: String) -> String:
	if D.PLANTS.has(id):
		return "plant"
	if D.BOSSES.has(id):
		return "boss"
	if D.ENEMIES.has(id):
		return "pest"
	return "item"

static func ids_of(tab: String) -> Array:
	match tab:
		"plant": return D.PLANT_ORDER.duplicate()
		"pest": return PEST_IDS.duplicate()
		"boss": return BOSS_IDS.duplicate()
		"item": return ITEM_IDS.duplicate()
	return []

static func name_of(id: String) -> String:
	if D.PLANTS.has(id):
		return str(D.PLANTS[id]["name"])
	if D.ENEMIES.has(id):
		return str(D.ENEMIES[id]["name"])
	return str(ITEM_NAMES.get(id, id))

static func sprite_key(id: String) -> String:
	match id:
		"caterpillar_small": return "caterpillar"
		"dewdrop": return "proj_dew"
		"shovel": return ""
	return id

static func role_of(id: String) -> String:
	return str(LORE[id][0]) if LORE.has(id) else ""

static func flavor_of(id: String) -> String:
	return str(LORE[id][1]) if LORE.has(id) else ""

static func tip_of(id: String) -> String:
	return str(LORE[id][2]) if LORE.has(id) else ""

static func desc_of(id: String) -> String:
	if D.PLANTS.has(id):
		return str(D.PLANTS[id]["desc"])
	if D.ENEMIES.has(id):
		return str(D.ENEMIES[id]["desc"])
	match id:
		"cart": return "每行一辆。害虫一走到最左端，小车自动冲出去，把整行的害虫冲走。"
		"dewdrop": return "购买植物用的货币，从天上掉落，或由晨露花产出，点击收集。"
		"shovel": return "点击铲子再点击植物，把它铲掉，腾出格子。"
	return ""

# 植物：拿到才解锁；害虫：遇到过才解锁
static func is_unlocked(id: String) -> bool:
	if G.has_arg("--force-unlock") or kind_of(id) == "item":
		return true
	if D.PLANTS.has(id):
		return G.has_plant(id)
	var key := "caterpillar" if id == "caterpillar_small" else id
	return G.seen_pests.has(key)

static func _lv_tag(li: int) -> String:
	var lid := str(D.LEVELS[li]["id"])
	return "第%s章 %s" % [lid.split("-")[0], lid]

# v2.1：未解锁的角色也公开资料，这里给出“怎么获得”的说明
static func lock_hint(id: String) -> String:
	if D.PLANTS.has(id):
		var li := D.plant_reward_level(id)
		return "%s 通关解锁" % _lv_tag(li) if li >= 0 else "特殊方式获得"
	var key := "caterpillar" if id == "caterpillar_small" else id
	var fl := D.pest_first_level(key)
	return "%s 首次登场" % _lv_tag(fl) if fl >= 0 else "隐藏角色"

static func short_hint(id: String) -> String:
	if D.PLANTS.has(id):
		var li := D.plant_reward_level(id)
		return "%s 解锁" % D.LEVELS[li]["id"] if li >= 0 else "特殊获得"
	var key := "caterpillar" if id == "caterpillar_small" else id
	var fl := D.pest_first_level(key)
	return "%s 登场" % D.LEVELS[fl]["id"] if fl >= 0 else "隐藏"

static func levels_text(id: String) -> String:
	if D.PLANTS.has(id):
		if D.START_PLANTS.has(id):
			return "初始拥有"
		var li := D.plant_reward_level(id)
		return "通关第 %s 关获得" % D.LEVELS[li]["id"] if li >= 0 else "—"
	var key := "caterpillar" if id == "caterpillar_small" else id
	var parts := PackedStringArray()
	for lv in D.LEVELS:
		if D.BOSSES.has(key):
			if D.boss_key(lv) == key:
				parts.append(str(lv["id"]))
			continue
		for pe in lv["pool"]:
			if pe[0] == key:
				parts.append(str(lv["id"]))
				break
	if parts.is_empty():
		return "—"
	if parts.size() > 6:
		return "第 %s 关起登场（共 %d 关）" % [parts[0], parts.size()]
	return "第 %s 关" % "、".join(parts)

# ---------------- 克制 ----------------
static func counters(id: String) -> Dictionary:
	var wins := []
	var loses := []
	for pr in PAIRS:
		if pr[0] == id:
			wins.append([pr[1], fmt(pr[2])])
		elif pr[1] == id:
			loses.append([pr[0], fmt(pr[2])])
	return {"wins": wins, "loses": loses}

# 植物 vs 害虫：返回 {"win": "plant"/"pest"/"", "reason": ""}
static func pair_between(plant: String, pest: String) -> Dictionary:
	for pr in PAIRS:
		if pr[0] == plant and pr[1] == pest:
			return {"win": "plant", "reason": fmt(pr[2])}
		if pr[0] == pest and pr[1] == plant:
			return {"win": "pest", "reason": fmt(pr[2])}
	return {"win": "", "reason": ""}

# ---------------- 数值 ----------------
static func row(label: String, text: String, bar: float = -1.0, col: Color = Color(0.45, 0.72, 0.3)) -> Dictionary:
	return {"label": label, "text": text, "bar": bar, "col": col}

static func plant_dps(id: String) -> float:
	match id:
		"burr": return D.SEED_DMG / D.SEED_RATE
		"frost": return D.ICE_DMG / D.ICE_RATE
		"puff": return D.PUFF_DMG / D.PUFF_RATE
		"vine": return D.VINE_DMG / D.VINE_RATE
		"bell": return float(D.BELL_DMG[0]) / D.BELL_RATE
		"bubble": return D.BUBBLE_DMG / D.BUBBLE_RATE
		"hive": return float(D.HIVE_BEES) * D.BEE_DMG / D.HIVE_RATE
		"hyacinth": return D.HYACINTH_DMG / D.HYACINTH_RATE
		"acorn": return D.ACORN_DMG / D.ACORN_RATE
		"pome": return D.POME_DMG / D.POME_RATE
		"prism": return D.PRISM_DMG / D.PRISM_RATE
		"puffball": return D.PUFFBALL_DMG / D.PUFFBALL_RATE
		"netfern": return D.NETFERN_DMG / D.NETFERN_RATE
		"nettle": return D.NETTLE_DMG / D.NETTLE_RATE
		"ember": return D.EMBER_DMG / D.EMBER_RATE + D.BURN_DPS
		"snare": return D.SNARE_DMG / D.SNARE_RATE
		"corona": return D.CORONA_DMG / D.CORONA_CHARGE
		"burrking": return 3.0 * D.SEED_DMG / D.SEED_RATE
	return 0.0

static func _max_plant(key: String) -> float:
	var m := 1.0
	for id in D.PLANTS:
		if id == "chili" and key == "hp":
			continue
		m = maxf(m, float(D.PLANTS[id][key]))
	return m

static func _max_dps() -> float:
	var m := 1.0
	for id in D.PLANTS:
		m = maxf(m, plant_dps(id))
	return m

static func plant_stats(id: String) -> Array:
	var p: Dictionary = D.PLANTS[id]
	var CW := D.CELL_W
	var rows := []
	var cost := float(p["cost"])
	rows.append(row("花费", "%s 露珠" % _n(cost), cost / _max_plant("cost"), Color(0.3, 0.6, 0.9)))
	rows.append(row("冷却", "%s 秒（种下后多久能再种）" % _n(float(p["cd"])), float(p["cd"]) / _max_plant("cd"), Color(0.55, 0.55, 0.8)))
	if D.INSTANT.has(id):
		rows.append(row("生命", "不会被啃（用完就消失）"))
	else:
		var hp := float(p["hp"])
		rows.append(row("生命", _n(hp), sqrt(hp) / sqrt(_max_plant("hp")), Color(0.4, 0.75, 0.3)))
	var dps := plant_dps(id)
	var dbar := dps / _max_dps()
	match id:
		"dew":
			rows.append(row("产出", "每 %s 秒 +%d 露珠（第一次需要 %s 秒）" % [_n(D.DEW_RATE), D.DEW_VALUE, _n(D.DEW_FIRST)]))
			rows.append(row("收益", "约每分钟 %s 露珠" % _n(float(D.DEW_VALUE) / D.DEW_RATE * 60.0)))
		"burr":
			rows.append(row("伤害", "%s / 发" % _n(D.SEED_DMG)))
			rows.append(row("攻击间隔", "%s 秒" % _n(D.SEED_RATE)))
			rows.append(row("秒伤", "%s" % _n(dps), dbar, Color(0.95, 0.6, 0.2)))
			rows.append(row("射程", "同一行整行，直线飞行（会被护盾挡住）"))
		"frost":
			rows.append(row("伤害", "%s / 发" % _n(D.ICE_DMG)))
			rows.append(row("攻击间隔", "%s 秒" % _n(D.ICE_RATE)))
			rows.append(row("秒伤", "%s" % _n(dps), dbar, Color(0.95, 0.6, 0.2)))
			rows.append(row("减速", "移动和啃咬速度 -%s%%，持续 %s 秒" % [_n((1.0 - D.SLOW_FACTOR) * 100.0), _n(D.SLOW_TIME)]))
			rows.append(row("射程", "同一行整行，直线飞行（会被护盾挡住）"))
		"shell":
			rows.append(row("特点", "只防守不攻击；受伤会出现裂纹"))
		"chili":
			rows.append(row("伤害", "%s（一次性爆炸）" % _n(D.CHILI_DMG), 1.0, Color(0.95, 0.35, 0.2)))
			rows.append(row("引信", "%s 秒后爆炸" % _n(D.CHILI_FUSE)))
			rows.append(row("范围", "上下各 %d 行、左右各 %s 格（共 %d 行 × %s 格）" % [D.CHILI_ROWS, _n(D.CHILI_COLS), D.CHILI_ROWS * 2 + 1, _n(D.CHILI_COLS * 2.0)]))
			rows.append(row("特点", "害虫不会把它当障碍；无视护盾"))
		"puff":
			rows.append(row("伤害", "%s / 发" % _n(D.PUFF_DMG)))
			rows.append(row("攻击间隔", "%s 秒" % _n(D.PUFF_RATE)))
			rows.append(row("秒伤", "%s" % _n(dps), dbar, Color(0.95, 0.6, 0.2)))
			rows.append(row("射程", "同一行最前面的害虫，抛物线越过护盾"))
		"vine":
			rows.append(row("伤害", "%s / 只（范围内全部命中）" % _n(D.VINE_DMG)))
			rows.append(row("攻击间隔", "%s 秒" % _n(D.VINE_RATE)))
			rows.append(row("秒伤", "每只 %s" % _n(dps), dbar, Color(0.95, 0.6, 0.2)))
			rows.append(row("射程", "前方 %s 格内的所有害虫（近战）" % _n(D.VINE_RANGE)))
			rows.append(row("击退", "每次 %s 像素（对大王只有 %s%%）" % [_n(D.VINE_KB), _n(D.KING_KB_RESIST * 100.0)]))
		"bell":
			var parts := PackedStringArray()
			var sum := 0.0
			for dv in D.BELL_DMG:
				parts.append(_n(float(dv)))
				sum += float(dv)
			rows.append(row("伤害", "%s（依次命中）" % " / ".join(parts)))
			rows.append(row("连锁", "最多 %d 只，每次跳跃不超过 %s 格（可跨行）" % [D.BELL_DMG.size(), _n(D.BELL_JUMP / CW)]))
			rows.append(row("攻击间隔", "%s 秒" % _n(D.BELL_RATE)))
			rows.append(row("秒伤", "%s（打满 %d 只共 %s）" % [_n(dps), D.BELL_DMG.size(), _n(sum / D.BELL_RATE)], dbar, Color(0.95, 0.6, 0.2)))
			rows.append(row("特点", "无视护盾；先打同一行最前的害虫"))
		"bubble":
			rows.append(row("伤害", "%s / 发" % _n(D.BUBBLE_DMG)))
			rows.append(row("控制", "困住 %s 秒（对大王无效，被护盾挡住时无效）" % _n(D.BUBBLE_TRAP)))
			rows.append(row("攻击间隔", "%s 秒" % _n(D.BUBBLE_RATE)))
			rows.append(row("射程", "同一行整行，泡泡飞得比较慢"))
		"hive":
			rows.append(row("伤害", "%d 只蜜蜂 × %s" % [D.HIVE_BEES, _n(D.BEE_DMG)]))
			rows.append(row("攻击间隔", "%s 秒" % _n(D.HIVE_RATE)))
			rows.append(row("秒伤", "%s" % _n(dps), dbar, Color(0.95, 0.6, 0.2)))
			rows.append(row("射程", "全场：追踪离它最近的害虫，不限行数，无视护盾"))
		_:
			if V2_STATS.has(id):
				for kv in V2_STATS[id]:
					rows.append(row(kv[0], fmt(kv[1])))
				if dps > 0.0:
					rows.append(row("秒伤", "%s" % _n(dps), dbar, Color(0.95, 0.6, 0.2)))
	if D.INSTANT.has(id):
		rows.append(row("升级", "一次性植物，不能升级"))
	else:
		var tr := G.upg_tier(id)
		if tr > 0:
			rows.append(row("升级", "%d / %d 级：攻击/产出速度 +%d%%，生命 +%d%%" % [tr, G.UPG_MAX, int(round((G.upg_rate(id) - 1.0) * 100.0)), int(round((G.upg_hp(id) - 1.0) * 100.0))], float(tr) / float(G.UPG_MAX), Color(0.95, 0.75, 0.2)))
		else:
			rows.append(row("升级", "未升级（在主菜单「植物升级」里用花种升级）"))
	rows.append(row("获得方式", levels_text(id)))
	return rows

const V2_STATS := {
	"hyacinth": [["伤害", "{HYA_DMG} / 发"], ["位置", "只能种在水面上"], ["特点", "水花能打到潜在水下的龙虱"]],
	"caltrop": [["效果", "把第一只碰到它的害虫拖进水里（首领受到 {CALTROP_BOSS} 点伤害）"], ["位置", "只能种在水面上"]],
	"honey": [["产出", "每 {HONEY_RATE} 秒 +{HONEY_VALUE} 露珠（第一次需要 {HONEY_FIRST} 秒）"]],
	"netfern": [["伤害", "粘网 {NET_DMG}，没有飞虫时吐小刺球"], ["效果", "把飞虫打下来变成地面害虫"]],
	"acorn": [["伤害", "{ACORN_DMG} / 发"], ["射程", "抛射，不怕屋脊和护盾"]],
	"pome": [["伤害", "{POME_DMG} / 发，周围 3 行溅射 {POME_SPLASH}"], ["射程", "抛射，不怕屋脊和护盾"]],
	"marigold": [["光环", "周围 3×3 格植物攻击/产出速度 ×{MARIGOLD_PCT}%"]],
	"pear": [["反伤", "啃它的害虫每秒受到 {PEAR_THORN} 伤害"]],
	"armor": [["护甲", "{ARMOR_HP} 点，替里面的植物挨打"], ["种法", "种在已有的植物上（一次性、即时植物和地毯除外）"]],
	"fan": [["效果", "吹走所有飞虫，地面害虫后退一格，吹散雾气 15 秒"]],
	"moss": [["产出", "每 {MOSS_RATE} 秒产出露珠（长大前 {MOSS_SMALL}，长大后 25）"], ["时间", "只在夜晚工作"]],
	"lantern": [["照明", "照亮周围 3×3 格，驱散雾气、让隐身螳螂现形"]],
	"puffball": [["伤害", "{PUFFBALL_DMG} / 次，前方 {PUFFBALL_RANGE} 格内全部命中"], ["时间", "只在夜晚工作"]],
	"nettle": [["伤害", "每秒 {NETTLE_DMG}，地下的害虫也算"], ["特点", "害虫会从上面走过去；会被犀牛甲、推雪球甲虫压扁"]],
	"snare": [["控制", "缠住前方 {SNARE_RANGE} 格内最近的害虫 {SNARE_TIME} 秒（首领时间缩短）"]],
	"prism": [["伤害", "{PRISM_DMG}，穿透整行"], ["特点", "屋顶上会被屋脊挡住"]],
	"burrking": [["伤害", "三行各 {SEED_DMG} / 发"], ["种法", "只能种在刺球藤上"]],
	"crystal": [["效果", "冻住全场害虫 {CRYSTAL_FREEZE} 秒，并造成少量伤害"]],
	"corona": [["伤害", "{CORONA_DMG} 范围伤害 + 燃烧"], ["蓄力", "{CORONA_CHARGE} 秒"]],
	"ember": [["伤害", "{EMBER_DMG} / 发 + 燃烧"], ["暖意", "周围 3×3 的植物不会被寒潮和雪蛾冻住"]],
}

static func _max_pest(key: String) -> float:
	var m := 1.0
	for id in D.ENEMIES:
		if D.BOSSES.has(id):
			continue
		m = maxf(m, float(D.ENEMIES[id][key]))
	return m

const V2_PEST_STATS := {
	"strider": [["路线", "只走水面行"]],
	"diver": [["路线", "只走水面行，潜在水下"], ["弱点", "水葫芦的水花"]],
	"balloon": [["飞行", "高空飘过所有植物"], ["落地", "种子被打掉后变成一只蚜虫"]],
	"tortoise": [["硬壳", "壳挡住几乎所有攻击，火焰 ×{DOME_FIRE}"]],
	"slug": [["分裂", "大 → 2 中 → 4 小"]],
	"hornet": [["飞行", "悬停在植物上方蜇它"]],
	"cutworm": [["地下", "在地下也能啃植物"]],
	"eggfly": [["下蛋", "飞行中定期丢下蛆虫"]],
	"clicker": [["连跳", "最多跳过 {CLICK_HOPS} 株植物"]],
	"cricket": [["鼓舞", "周围害虫加速"]],
	"shepherd": [["召唤", "定期放出蚜虫"]],
	"tiger": [["冲刺", "撞上第一株植物前非常快"]],
	"rhino": [["冲撞", "第一下 {RHINO_RAM} 伤害；压扁荨麻毯"]],
	"cicada": [["尖鸣", "附近植物晕 {CICADA_STUN} 秒"]],
	"mantis": [["隐身", "雾里没被照亮时打不到"]],
	"stick": [["撑竿跳", "第一次遇到植物会跳过去"]],
	"termite": [["破墙", "啃护墙 ×{TERMITE_MUL}"]],
	"dung": [["雪球", "压扁第一株植物（重型植物受 {SNOWBALL_CRUSH}）"]],
	"snowmoth": [["冻结", "飞过的植物被冻 {FROST_TIME} 秒"]],
	"longhorn": [["阶段", "60% 血甲碎起飞、25% 血落地狂暴"], ["召唤", "定期召唤甲虫、蚂蚁和虎甲"], ["投弹", "飞行时向植物投弹"]],
	"termqueen": [["阶段", "66% 血开始钻地换行、33% 血狂暴产卵"], ["召唤", "定期召唤白蚁和蛆虫"]],
	"armadillo": [["护甲", "护甲破碎前减伤，破甲后提速"]],
	"charger": [["冲锋", "入场高速冲刺，首次撞击造成爆发伤害"]],
	"flea": [["连跳", "可跳过前方矮植物"]],
	"wasp": [["飞行", "低空飞行并远程发射毒针"]],
	"tunnelworm": [["潜地", "潜行至草坪中段钻出偷袭"]],
	"broodfly": [["召唤", "飞行中定期召唤小蚜虫"]],
	"drummer": [["战鼓", "周围 3×3 害虫加速 40%"]],
	"aegisbug": [["护盾", "定期给同伴附加临时护盾"]],
	"dewthief": [["偷露", "吸走场上露珠后高速逃逸"]],
	"mudspitter": [["吐泥", "远程减速植物 4 秒"]],
	"frostbeetle": [["抗冰", "免疫冰冻与减速"]],
	"pyrobug": [["抗火", "减免火焰爆炸伤害，死亡灼伤周围"]],
	"sporesplit": [["分裂", "死亡时分裂成 2 只高速小毛虫"]],
	"bombbeetle": [["自爆", "死亡或贴身时爆炸伤害周围植物"]],
	"shadowmoth": [["隐身", "间歇半隐身，靠近植物显形"]],
	"crystalcrab": [["折射", "水陆双栖，减免直线子弹伤害"]],
	"vinecutter": [["破墙", "对护墙植物造成双倍伤害"]],
	"mirrorbug": [["镜盾", "正面高额晶镜护盾"]],
	"leechslug": [["吸血", "啃咬植物时回复自身生命"]],
	"goliath": [["重装", "超高血量重甲推进"]],
	"boss_mantis": [["阶段", "65% 血换路镰风斩、30% 血狂暴连斩"], ["召唤", "召唤影翼蛾与护卫"]],
	"boss_crab": [["阶段", "65% 血潮汐巨浪减速、30% 血双钳重砸"], ["召唤", "召唤晶壳蟹与水军"]],
	"boss_moth": [["阶段", "65% 血幻影鳞粉、30% 血极光风暴"], ["召唤", "召唤巡航黄蜂与影翼蛾"]],
	"boss_beetle": [["阶段", "65% 血熔岩陨石、30% 血护盾震地"], ["抗性", "熔岩重甲抗火"]],
	"boss_centipede": [["阶段", "65% 血掘地换路毒雾、30% 血终极虫潮"], ["召唤", "召唤钻地蚓、战鼓甲与精英"]],
}

static func pest_stats(id: String) -> Array:
	var e: Dictionary = D.ENEMIES[id]
	var rows := []
	var hp := float(e["hp"])
	var sp := float(e["speed"])
	var dps := float(e["dps"])
	rows.append(row("生命", _n(hp), minf(1.0, sqrt(hp) / sqrt(_max_pest("hp"))), Color(0.85, 0.35, 0.3)))
	var cross := D.CELL_W * float(D.COLS) / sp
	rows.append(row("速度", "每秒 %s 像素，约 %s 秒走完整片草坪" % [_n(sp), _n(cross)], minf(1.0, sp / _max_pest("speed")), Color(0.3, 0.6, 0.9)))
	var dew_hp := float(D.PLANTS["dew"]["hp"])
	rows.append(row("啃咬", "每秒 %s 点（啃光一株 %s 血的植物约 %s 秒）" % [_n(dps), _n(dew_hp), _n(dew_hp / dps)], minf(1.0, dps / _max_pest("dps")), Color(0.95, 0.6, 0.2)))
	match id:
		"hopper":
			rows.append(row("跳跃", "遇到第一株植物会跳过去（一跳约 %s 格），只跳一次" % _n(D.HOP_DIST / D.CELL_W)))
		"moth":
			rows.append(row("飞行", "飞越遇到的第一株植物，落在它后面才开始啃咬"))
		"caterpillar":
			var sm: Dictionary = D.ENEMIES["caterpillar_small"]
			rows.append(row("分裂", "被打倒后变成 %d 只小毛虫（各 %s 血，速度 %s）" % [D.CATERPILLAR_SPLIT, _n(float(sm["hp"])), _n(float(sm["speed"]))]))
		"caterpillar_small":
			rows.append(row("来源", "分裂毛虫被打倒后出现；自己不会再分裂"))
		"ladybug":
			var names := PackedStringArray()
			for k in EnemyS.STRAIGHT:
				names.append(str(SHOT_NAMES.get(k, k)))
			rows.append(row("护盾", "前方护盾 %s 点，挡住 %s" % [_n(float(e["shield"])), "、".join(names)], 1.0, Color(0.6, 0.8, 0.95)))
			rows.append(row("绕过护盾", "抛射、闪电、鞭打、蜜蜂、爆炸都不受影响"))
		"spider":
			rows.append(row("吐网", "每 %s 秒向 %s 格内最近的植物吐网，网住 %s 秒" % [_n(D.WEB_RATE), _n(D.WEB_RANGE_COLS), _n(D.WEB_TIME)]))
		"weevil":
			rows.append(row("特点", "全身铁甲，啃咬是普通害虫里最凶的"))
		"king":
			rows.append(row("击退", "只受 %s%% 的击退" % _n(D.KING_KB_RESIST * 100.0)))
			rows.append(row("召唤", "每 %s 秒召唤一只疾行蚂蚁" % _n(D.KING_SUMMON)))
			rows.append(row("跺地", "周期性停下来跺地（震屏），这时它不会前进"))
			rows.append(row("弱点", "泡泡困不住它；小车只能造成 %s 点伤害（约 %s%%）" % [_n(D.MOWER_KING_DMG), _n(D.MOWER_KING_DMG / hp * 100.0)]))
	if V2_PEST_STATS.has(id):
		for kv in V2_PEST_STATS[id]:
			rows.append(row(kv[0], fmt(kv[1])))
	rows.append(row("出现关卡", levels_text(id)))
	var stars := ""
	for i in 4:
		stars += "★" if i < int(e["cost"]) else "☆"
	if not D.BOSSES.has(id):
		rows.append(row("危险度", stars))
	return rows

static func item_stats(id: String) -> Array:
	var rows := []
	match id:
		"cart":
			rows.append(row("触发", "害虫走到草坪最左端时自动冲出"))
			rows.append(row("速度", "每秒 %s 像素，沿整行冲过去" % _n(D.MOWER_SPEED)))
			rows.append(row("伤害", "普通害虫一击必杀；对蝗虫大王只有 %s 点" % _n(D.MOWER_KING_DMG)))
			rows.append(row("次数", "每行 1 辆，用完就没了；没有小车时害虫闯进去就输了"))
		"dewdrop":
			rows.append(row("价值", "%d 露珠" % D.DEW_VALUE))
			rows.append(row("来源", "天空每 %s~%s 秒掉落一颗（夜晚 %s~%s 秒），晨露花也会产出" % [_n(D.SKY_DEW_GAP[0]), _n(D.SKY_DEW_GAP[1]), _n(D.SKY_DEW_GAP_NIGHT[0]), _n(D.SKY_DEW_GAP_NIGHT[1])]))
			rows.append(row("保质期", "落地后 %s 秒内不收集就会消失" % _n(D.DEW_LIFE)))
		"shovel":
			rows.append(row("用法", "点击铲子，再点击要铲掉的植物"))
			rows.append(row("代价", "不退还露珠，铲掉后可以立刻重新种植"))
	return rows

static func stats(id: String) -> Array:
	match kind_of(id):
		"plant": return plant_stats(id)
		"pest", "boss": return pest_stats(id)
	return item_stats(id)

# 铲子图标（代码绘制，和游戏里的一致）
static func draw_shovel(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_line(c + Vector2(-18, -18) * s, c + Vector2(6, 6) * s, Color(0.55, 0.35, 0.15), 6.0 * s)
	ci.draw_line(c + Vector2(-22, -22) * s, c + Vector2(-14, -22) * s, Color(0.4, 0.25, 0.1), 6.0 * s)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(2, 10) * s, c + Vector2(10, 2) * s, c + Vector2(26, 14) * s, c + Vector2(24, 24) * s, c + Vector2(14, 26) * s]), Color(0.7, 0.72, 0.78))

# 把一个条目画进 rect：卡片、图标、舞台共用。locked 时画成黑色剪影。返回可见范围
static func draw_entry(ci: CanvasItem, id: String, rect: Rect2, phase: float, locked: bool, atk: int = -1, extra: float = 1.0) -> Rect2:
	var key := sprite_key(id)
	var mod := Color(0.06, 0.1, 0.05, 0.92) if locked else Color.WHITE
	if key == "":
		var c := rect.get_center()
		var s := minf(rect.size.x, rect.size.y) / 62.0 * extra
		if locked:
			ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# v2.5.7：图鉴里的铲子也换成 3D 软胶小铲子
		if ResourceLoader.exists("res://art/ui/shovel_icon.png"):
			var isz := 62.0 * s * 1.2
			preload("res://scripts/game.gd").draw_shovel_icon(ci, c, isz, 0.0, Vector2.ONE, mod)
		else:
			draw_shovel(ci, c + Vector2(-2, 0) * s, s * 1.2)
		return Rect2(c - Vector2(30, 30) * s, Vector2(60, 60) * s)
	if id == "caterpillar_small":
		extra *= 0.62
	return G.draw_spr_fit(ci, key, rect, phase, mod, atk, extra)
