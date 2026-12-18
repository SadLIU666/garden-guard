extends RefCounted
# 成就列表。stat: 累计统计达到 need 自动解锁；其余由游戏事件直接解锁
# v2.4：扩充至 50 项，附带分级花种奖励与称号/皮肤里程碑奖励，支持成就页一键领取

const SEEDS := 2

const LIST := [
	{"id": "tutorial", "name": "园丁入门", "desc": "完成新手教学", "seeds": 2},
	{"id": "first_win", "name": "第一次胜利", "desc": "守住任意一关", "seeds": 2},
	{"id": "perfect", "name": "完美防守", "desc": "在一关中拿到 3 颗星", "seeds": 2},
	{"id": "ch1", "name": "清晨守护者", "desc": "通关第一章「清晨菜园」", "seeds": 3},
	{"id": "ch2", "name": "花圃守护者", "desc": "通关第二章「午后花圃」", "seeds": 3},
	{"id": "ch3", "name": "果园守护者", "desc": "通关第三章「黄昏果园」", "seeds": 3},
	{"id": "ch4", "name": "温室守护者", "desc": "通关第四章「月夜温室」", "seeds": 3},
	{"id": "ch5", "name": "大王终结者", "desc": "击败蝗虫大王", "seeds": 4},
	{"id": "stars_30", "name": "星星收藏家", "desc": "累计获得 30 颗星", "seeds": 3},
	{"id": "stars_100", "name": "百星园丁", "desc": "累计获得 100 颗星", "seeds": 5},
	{"id": "stars_all", "name": "满天繁星", "desc": "所有关卡都拿到 3 颗星", "seeds": 10, "bonus": "限定称号「星海守护神」"},
	{"id": "all_plants", "name": "植物百科", "desc": "收集 40 种以上植物", "seeds": 5},
	{"id": "all_plants_60", "name": "全图鉴植物师", "desc": "收集全部 60 种原创植物", "seeds": 10, "bonus": "限定称号「万物园丁」"},
	{"id": "ch6", "name": "荷塘守护者", "desc": "通关第六章「荷塘水园」", "seeds": 3},
	{"id": "ch7", "name": "竹林守夜人", "desc": "通关第七章「雾夜竹林」", "seeds": 3},
	{"id": "ch8", "name": "屋顶将军", "desc": "通关第八章「温室屋顶」，击败天牛将军", "seeds": 4},
	{"id": "ch9", "name": "踏雪寻花", "desc": "通关第九章「冬雪花园」", "seeds": 3},
	{"id": "ch10", "name": "地底克星", "desc": "通关第十章「虫巢深处」，击败白蚁女王", "seeds": 5},
	{"id": "ch11", "name": "星光守护者", "desc": "通关第十一章「星光温室」，击败翡翠螳螂王", "seeds": 5},
	{"id": "ch12", "name": "珊瑚弄潮儿", "desc": "通关第十二章「珊瑚溪畔」，击败星光巨蛾后", "seeds": 5},
	{"id": "ch13", "name": "云端之巅", "desc": "通关第十三章「云端露台」，击败百足古虫皇", "seeds": 8, "bonus": "限定称号「云端守望者」"},
	{"id": "boss_all_8", "name": "八王克星", "desc": "击败全部 8 位首领级 BOSS", "seeds": 10, "bonus": "限定称号「首领终结者」"},
	{"id": "nectar_1", "name": "黄金爆发", "desc": "首次使用黄金花蜜触发植物大招", "stat": "nectar_used", "need": 1, "seeds": 3},
	{"id": "nectar_20", "name": "花蜜大师", "desc": "累计释放 20 次黄金花蜜爆发", "stat": "nectar_used", "need": 20, "seeds": 5},
	{"id": "garden_water_10", "name": "勤劳浇灌", "desc": "在花园养成中累计浇水 10 次", "stat": "garden_water", "need": 10, "seeds": 3},
	{"id": "bonsai_3", "name": "盆栽收藏家", "desc": "在花园中收集 3 款稀有盆栽", "stat": "bonsai_count", "need": 3, "seeds": 5},
	{"id": "sandbox_try", "name": "演武试阵", "desc": "进入自由沙盒演武场排兵布阵", "seeds": 2},
	{"id": "editor_play", "name": "关卡设计师", "desc": "使用关卡编辑器试玩自制关卡", "seeds": 3},
	{"id": "fan_3", "name": "一扇了之", "desc": "一片蒲扇叶吹走 3 只飞虫", "seeds": 2},
	{"id": "freeze_8", "name": "冰封万里", "desc": "一颗冰晶果冻住 8 只以上害虫", "seeds": 2},
	{"id": "caltrop_boss", "name": "水下暗器", "desc": "用菱刺拖住一只大块头", "seeds": 2},
	{"id": "honey_20", "name": "甜蜜事业", "desc": "累计让蜜罐花产出 20 次蜜露", "stat": "honey", "need": 20, "seeds": 3},
	{"id": "kill_500", "name": "害虫克星", "desc": "累计打倒 500 只害虫", "stat": "kills", "need": 500, "seeds": 3},
	{"id": "kill_3000", "name": "花园传奇", "desc": "累计打倒 3000 只害虫", "stat": "kills", "need": 3000, "seeds": 6},
	{"id": "dew_10000", "name": "露珠富翁", "desc": "累计收集 10000 露珠", "stat": "dew", "need": 10000, "seeds": 4},
	{"id": "chili_5", "name": "一锅端", "desc": "一颗辣椒炮炸倒 5 只害虫", "seeds": 2},
	{"id": "berry_mole", "name": "地雷专家", "desc": "用爆浆莓炸飞掘土蝼蛄", "seeds": 2},
	{"id": "thief_stop", "name": "失物招领", "desc": "在切叶蚁带着植物逃跑前打倒它", "seeds": 2},
	{"id": "boss_nocart", "name": "徒手屠龙", "desc": "不用喷水小车击败首领", "seeds": 5},
	{"id": "endless_10", "name": "无尽之始", "desc": "无尽模式坚持到第 10 波", "seeds": 3},
	{"id": "endless_30", "name": "永不凋零", "desc": "无尽模式坚持到第 30 波", "seeds": 6},
	{"id": "daily_1", "name": "今日挑战", "desc": "完成一次每日挑战", "stat": "daily_wins", "need": 1, "seeds": 3},
	{"id": "daily_7", "name": "坚持不懈", "desc": "累计完成 7 次每日挑战", "stat": "daily_wins", "need": 7, "seeds": 6},
	{"id": "fun_memory", "name": "过目不忘", "desc": "通关趣味模式「翻牌护花园」", "seeds": 2},
	{"id": "fun_rhythm", "name": "露珠乐手", "desc": "通关趣味模式「露珠节拍」", "seeds": 2},
	{"id": "fun_bee", "name": "勤劳小蜜蜂", "desc": "通关趣味模式「小蜜蜂授粉」", "seeds": 2},
	{"id": "fun_weather", "name": "呼风唤雨", "desc": "通关趣味模式「天气大乱斗」", "seeds": 2},
	{"id": "fun_all", "name": "游乐园园长", "desc": "全部趣味模式均拿到三星", "seeds": 8},
	{"id": "upgrade_max", "name": "精心栽培", "desc": "把一种植物升到满级", "seeds": 3},
	{"id": "upgrade_10", "name": "园艺大师", "desc": "累计升级植物 10 次", "stat": "upgrades", "need": 10, "seeds": 4},
]

static func by_id(id: String) -> Dictionary:
	for a in LIST:
		if a["id"] == id:
			return a
	return {}

static func reward_seeds(a: Dictionary) -> int:
	return int(a.get("seeds", SEEDS))
