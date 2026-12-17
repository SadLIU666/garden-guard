extends RefCounted
# 成就列表。stat: 累计统计达到 need 自动解锁；其余由游戏事件直接解锁

const SEEDS := 2

const LIST := [
	{"id": "tutorial", "name": "园丁入门", "desc": "完成新手教学"},
	{"id": "first_win", "name": "第一次胜利", "desc": "守住任意一关"},
	{"id": "perfect", "name": "完美防守", "desc": "在一关中拿到 3 颗星"},
	{"id": "ch1", "name": "清晨守护者", "desc": "通关第一章「清晨菜园」"},
	{"id": "ch2", "name": "花圃守护者", "desc": "通关第二章「午后花圃」"},
	{"id": "ch3", "name": "果园守护者", "desc": "通关第三章「黄昏果园」"},
	{"id": "ch4", "name": "温室守护者", "desc": "通关第四章「月夜温室」"},
	{"id": "ch5", "name": "大王终结者", "desc": "击败蝗虫大王"},
	{"id": "stars_30", "name": "星星收藏家", "desc": "累计获得 30 颗星"},
	{"id": "stars_all", "name": "满天繁星", "desc": "所有关卡都拿到 3 颗星"},
	{"id": "all_plants", "name": "植物大全", "desc": "收集全部 40 种植物"},
	{"id": "ch6", "name": "荷塘守护者", "desc": "通关第五章「荷塘水园」"},
	{"id": "ch7", "name": "竹林守夜人", "desc": "通关第六章「雾夜竹林」"},
	{"id": "ch8", "name": "屋顶将军", "desc": "通关第七章「温室屋顶」，击败天牛将军"},
	{"id": "ch9", "name": "踏雪寻花", "desc": "通关第八章「冬雪花园」"},
	{"id": "ch10", "name": "花园之王", "desc": "击败白蚁女王，通关全部章节"},
	{"id": "fan_3", "name": "一扇了之", "desc": "一片蒲扇叶吹走 3 只飞虫"},
	{"id": "freeze_8", "name": "冰封万里", "desc": "一颗冰晶果冻住 8 只以上害虫"},
	{"id": "caltrop_boss", "name": "水下暗器", "desc": "用菱刺拖住一只大块头"},
	{"id": "honey_20", "name": "甜蜜事业", "desc": "累计让蜜罐花产出 20 次蜜露", "stat": "honey", "need": 20},
	{"id": "kill_500", "name": "害虫克星", "desc": "累计打倒 500 只害虫", "stat": "kills", "need": 500},
	{"id": "kill_3000", "name": "花园传奇", "desc": "累计打倒 3000 只害虫", "stat": "kills", "need": 3000},
	{"id": "dew_10000", "name": "露珠富翁", "desc": "累计收集 10000 露珠", "stat": "dew", "need": 10000},
	{"id": "chili_5", "name": "一锅端", "desc": "一颗辣椒炮炸倒 5 只害虫"},
	{"id": "berry_mole", "name": "地雷专家", "desc": "用爆浆莓炸飞掘土蝼蛄"},
	{"id": "thief_stop", "name": "失物招领", "desc": "在切叶蚁带着植物逃跑前打倒它"},
	{"id": "boss_nocart", "name": "徒手屠龙", "desc": "不用喷水小车击败蝗虫大王"},
	{"id": "endless_10", "name": "无尽之始", "desc": "无尽模式坚持到第 10 波"},
	{"id": "endless_30", "name": "永不凋零", "desc": "无尽模式坚持到第 30 波"},
	{"id": "daily_1", "name": "今日挑战", "desc": "完成一次每日挑战", "stat": "daily_wins", "need": 1},
	{"id": "daily_7", "name": "坚持不懈", "desc": "累计完成 7 次每日挑战", "stat": "daily_wins", "need": 7},
	{"id": "fun_memory", "name": "过目不忘", "desc": "通关趣味模式「翻牌护花园」"},
	{"id": "fun_rhythm", "name": "露珠乐手", "desc": "通关趣味模式「露珠节拍」"},
	{"id": "fun_bee", "name": "勤劳小蜜蜂", "desc": "通关趣味模式「小蜜蜂授粉」"},
	{"id": "fun_weather", "name": "呼风唤雨", "desc": "通关趣味模式「天气大乱斗」"},
	{"id": "fun_all", "name": "游乐园园长", "desc": "四个趣味模式全部拿到三星"},
	{"id": "upgrade_max", "name": "精心栽培", "desc": "把一种植物升到满级"},
	{"id": "upgrade_10", "name": "园艺大师", "desc": "累计升级植物 10 次", "stat": "upgrades", "need": 10},
]

static func by_id(id: String) -> Dictionary:
	for a in LIST:
		if a["id"] == id:
			return a
	return {}
