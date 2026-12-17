# 花园守卫战 Garden Guard

![版本](https://img.shields.io/badge/版本-v2.1.1-5a9e3a) ![引擎](https://img.shields.io/badge/Godot-4.8-478cbf) ![许可](https://img.shields.io/badge/许可-MIT-yellow) ![平台](https://img.shields.io/badge/平台-Windows%20|%20Android%20|%20网页%20|%20Linux-8a5a2b)

一款原创的草坪塔防小游戏：害虫军团来袭！种下各种奇妙植物，收集清晨的露珠，守护你的花园。

![标题画面](docs/screenshots/title.jpg)

## 下载 / 在线玩

| 平台 | 下载 | 大小 |
| --- | --- | --- |
| 🪟 Windows 安装包 | [GardenGuard-2.1.1-Windows-Setup.exe](https://github.com/SadLIU666/garden-guard/releases/download/v2.1.1/GardenGuard-2.1.1-Windows-Setup.exe) | 约 83 MB |
| 🪟 Windows 免安装版 | [GardenGuard-2.1.1-Windows-Portable.zip](https://github.com/SadLIU666/garden-guard/releases/download/v2.1.1/GardenGuard-2.1.1-Windows-Portable.zip) | 约 93 MB |
| 🤖 安卓 APK（64 位，推荐） | [GardenGuard-2.1.1-Android.apk](https://github.com/SadLIU666/garden-guard/releases/download/v2.1.1/GardenGuard-2.1.1-Android.apk) | 约 84 MB |
| 🤖 安卓 APK（32 位旧手机） | [GardenGuard-2.1.1-Android-armv7-32bit.apk](https://github.com/SadLIU666/garden-guard/releases/download/v2.1.1/GardenGuard-2.1.1-Android-armv7-32bit.apk) | 约 85 MB |
| 🐧 Linux | [GardenGuard-2.1.1-Linux-x86_64.zip](https://github.com/SadLIU666/garden-guard/releases/download/v2.1.1/GardenGuard-2.1.1-Linux-x86_64.zip) | 约 86 MB |
| 🌐 网页版（直接在浏览器里玩） | **https://sadliu666.github.io/garden-guard/** | 首次加载约 70 MB |

所有文件都在 [Releases 页面](https://github.com/SadLIU666/garden-guard/releases)。

> - Windows 安装包没有数字签名，第一次运行时如果出现「Windows 已保护你的电脑」，点「更多信息 → 仍要运行」即可。
> - 安卓需要在系统设置里允许「安装未知来源应用」。支持 Android 7.0 及以上，横屏游玩。v2.1.1 与旧版使用同一签名，可以直接覆盖安装，存档保留。
> - 网页版建议用电脑或平板上的 Chrome / Edge / Firefox / Safari 打开。

## v2.1.1 修复

- **修复倍速在大多数关卡无效**：从「下一关」「再玩一次」或重开进入战斗时，上一场战斗延迟释放时会把倍速重置为 ×1，并关闭倍速开关，导致按钮显示的倍速不生效。现在只有真正离开战斗回到菜单时才复位，所有章节关卡、每日/每周挑战、无尽、编辑器试玩和天气大乱斗都会按所选倍速运行；暂停/继续、弹窗之后倍速保持不变，回到菜单后恢复 ×1。
- **修复图鉴文字被木框遮挡**：图鉴左右两个木框面板和「克制总览」的内边距加大到 40px 以上，详情里的「数值」标题和属性名称、搜索框提示文字、底部「克制关系」「小贴士」都不再压在木框上。已在 1280×720、1920×1080、2400×1080（20:9）、2560×1080、4:3 和触屏模式下逐个分页检查。

## v2.1 新内容

- **全图鉴公开**：40 种植物、38 种害虫和 3 个首领从一开始就能在图鉴里看到模型、数值和介绍。还没解锁的角色带挂锁标记，并写明「第几章 第几关解锁 / 登场」。想上场还是要一关关解锁，但可以提前知道接下来会遇到什么。植物皮肤、植物升级界面也一样，可以先看再解锁。
- **趣味模式**（标题画面 →「趣味模式」）：4 个原创小玩法，每个都有规则卡、三星评价和花种奖励（每拿到一颗新星 +2 花种）：
  - **翻牌护花园**：翻开两张一样的植物卡，把它种进花盆自动打害虫；露珠、冰霜、辣椒是特殊卡。撑过 3 轮翻牌就赢。
  - **露珠节拍**：露珠跟着音乐的节拍落下，在碰到花的瞬间按 D F J K（手机直接点）接住它。
  - **小蜜蜂授粉**：操控小蜜蜂飞向发光的花授粉，金色的花算 3 次；躲开吊丝蜘蛛、巡逻胡蜂和蛛网。
  - **天气大乱斗**：固定阵容守 9 波，天气每 22 秒一变——晴天多掉露珠、大风吹退害虫、雷雨劈害虫、寒潮减速害虫但会冻住植物、花粉季卡片冷却加倍快。
- 新增 2 首配乐、12 个音效、5 个 3D 渲染天气图标和 5 个趣味模式成就。
- **列表滑动更跟手**：图鉴、皮肤、升级、成就等列表，按住任意位置拖动就能滚动，手指 1:1 跟随，松手有惯性，拖动时不会误触卡片。滚动条加宽并换成木色主题，滚轮每格滚得更多。
- **温室屋顶**章节换成真正的玻璃温室屋顶场景（磨砂玻璃格、铝框、屋脊通风窗、检修走道）。
- 修复：寒潮等提示文字不再压住卡片栏，改为卡片栏下方居中的小气泡。

## v2.0 新内容

- **74 个关卡、10 个章节**：在原来 5 章 24 关之后新增 5 章 50 关——荷塘水园（水路）、雾夜竹林（浓雾+夜晚）、温室屋顶（屋脊挡住直线子弹）、冬雪花园（寒潮冻住植物）、虫后深巢（终章）。还有传送带、露珠雨小游戏、固定阵容谜题、首领探路等关卡玩法；每通过一关都有奖励（新植物、卡槽、开局露珠、花种或皮肤）。
- **20 种新植物**（共 40 种）：水葫芦、菱刺、蜜罐花、粘网蕨、橡果投手、石榴炮、鼓舞金盏、刺梨盾、藤编甲、蒲扇叶、萤光苔、灯笼果、孢雾菇、荨麻毯、缠根草、棱镜花、刺球王、冰晶果、日冕花、炭火菊。
- **21 种新害虫 + 2 个多阶段首领**：踏水黾、潜水龙虱、地老虎、大胡蜂、播卵飞蝇、叩头虫、龟甲虫、大蛞蝓（会分裂）、鼓舞蟋蟀、牧蚜蚁、虎甲、犀牛甲、鸣蝉、白蚁、竹节虫、推雪球甲虫、隐身螳螂、雪蛾、蒲公英蚜、锹甲、蛆宝宝（播卵飞蝇丢下来的）；首领 **天牛将军**（重甲召唤 → 甲壳碎裂起飞轰炸 → 落地狂暴）和 **白蚁女王**（召唤 → 钻地换行 → 狂暴产卵）。
- 全部新角色都是 Blender 程序化建模、逐帧渲染的原创 3D 卡通形象；5 个新场景同样是 3D 建模渲染。
- **图鉴**扩展到 40 种植物、38 种害虫和 3 个首领，支持搜索；「克制总览」矩阵可以横向拖动/滚动。
- 每章新配乐（共 10 首章节曲），新增 51 个柔和音效；首领转阶段、大波来袭都有横幅和音效。
- 无尽模式和每日挑战会出现新害虫；关卡编辑器可以使用全部新植物、新害虫和新场景。
- 修复：每周特别关「铁甲周 + 没有小车」组合会在第 2–3 波必输的问题。

## 游戏特色

- **40 种植物、38 种害虫 + 3 个首领**：每种害虫都有对应的克制方法，打不过就去图鉴里看看克制关系。
- **新手教学**：第一关手把手教你收集露珠、种植、使用铲子，第一次遇到新植物或新害虫时会弹出介绍卡。
- **三星评价**：通关、不用喷水小车、不损失植物各得一颗星。
- **植物升级**：用「花种」把植物升到 3 级（攻击/产出速度 +12%/级，生命 +15%/级）。
- **每日挑战 / 每周特别关 / 无尽模式**（本地前 10 名排行榜）。
- **趣味模式**：翻牌护花园、露珠节拍、小蜜蜂授粉、天气大乱斗。
- **38 个成就**、**战斗倍速** ×1 / ×1.5 / ×2 / ×3（按钮或 F 键）、**难度选择**（简单 / 普通 / 困难）。
- **植物皮肤**：秋叶、樱语、月白、金辉，以及 v2.0 关卡奖励的翡翠、炭红、夜紫、冰晶。
- **关卡编辑器**：自己编排害虫波次、可用植物、场景与规则，保存并试玩。
- **原创音乐与音效**：每个章节、首领战和无尽模式都有自己的柔和循环配乐，音乐和音效音量分开调节。

## 截图

| 趣味模式 | 翻牌护花园 |
| --- | --- |
| ![趣味模式](docs/screenshots/fun_menu.jpg) | ![翻牌护花园](docs/screenshots/fun_memory.jpg) |
| 露珠节拍 | 小蜜蜂授粉 |
| ![露珠节拍](docs/screenshots/fun_rhythm.jpg) | ![小蜜蜂授粉](docs/screenshots/fun_bee.jpg) |
| 天气大乱斗（雷雨） | 全公开图鉴（未解锁角色） |
| ![天气大乱斗](docs/screenshots/fun_weather.jpg) | ![图鉴](docs/screenshots/almanac_locked.jpg) |

| 荷塘水园 | 雾夜竹林 |
| --- | --- |
| ![荷塘水园](docs/screenshots/pond.jpg) | ![雾夜竹林](docs/screenshots/fog.jpg) |
| 温室屋顶（大波来袭） | 冬雪花园 |
| ![温室屋顶](docs/screenshots/roof.jpg) | ![冬雪花园](docs/screenshots/snow.jpg) |
| 虫后深巢 | 首领：天牛将军 |
| ![虫后深巢](docs/screenshots/lair.jpg) | ![天牛将军](docs/screenshots/boss_longhorn.jpg) |
| 新植物与新害虫 | 夜晚的新角色 |
| ![新角色](docs/screenshots/new_units.jpg) | ![夜晚新角色](docs/screenshots/new_units_night.jpg) |
| 关卡地图 | 图鉴 |
| ![选关](docs/screenshots/select.jpg) | ![图鉴](docs/screenshots/almanac.jpg) |
| 白天战斗（第 2 章） | 成就 |
| ![白天战斗](docs/screenshots/battle.jpg) | ![成就](docs/screenshots/achievements.jpg) |

## 怎么玩

1. 点击天上落下的**露珠**收集，露珠是种植物的货币。
2. 点击上方的**植物卡片**，再点击草坪上的格子把它种下。
3. 先多种**晨露花**发展经济，再用**刺球藤**等攻击植物守住每一行。
4. 害虫走到最左边时，**喷水小车**会冲出去清空整行，但每行只能用一次；小车用完后再被突破就失败了。
5. 撑过所有波次就胜利！不同害虫有不同的克星，打不过就去**图鉴**里看看克制关系。

## 操作

| 操作 | 电脑 | 手机 / 平板 |
| --- | --- | --- |
| 收集露珠、选卡、种植 | 鼠标左键 | 点击 |
| 取消选择 | 鼠标右键 | 再点一次卡片 |
| 铲除植物 | 点铲子，再点植物 | 同左 |
| 暂停 | Esc 或右上角按钮 | 右上角按钮 |

## 从源码运行

1. 安装 [Godot 4.8](https://godotengine.org/download)（标准版即可）。
2. 克隆本仓库，用 Godot 打开 `project.godot`，按 F5 运行。
3. 导出：项目已包含 Windows / Linux / Web / Android 导出预设（安卓签名请使用你自己的密钥，通过环境变量 `GODOT_ANDROID_KEYSTORE_RELEASE_PATH` 等传入，不要提交到仓库）。

`art-source/` 里是用来生成全部 3D 美术的 Blender Python 脚本，`tools/` 里是音乐（compose_music.py）/音效（make_sfx2.py）合成脚本、平衡测试脚本和 Windows 安装包脚本。

## 反馈

遇到问题或有建议？欢迎在 [Issues](https://github.com/SadLIU666/garden-guard/issues) 里告诉我们（游戏的标题画面和设置里也有「反馈」按钮）。

## 许可

代码以 [MIT 许可](LICENSE) 发布。游戏中的全部角色、美术、音乐和音效均为原创，同样以 MIT 许可发布；音乐和部分音效用 [FluidR3_GM](https://member.keymusician.com/Member/FluidR3_GM/index.html) 音色库（Frank Wen，MIT 许可）渲染。字体使用思源黑体 / Noto Sans CJK 的子集（SIL Open Font License 1.1，见 `fonts/OFL.txt`）。
