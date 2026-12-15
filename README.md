# 花园守卫战 Garden Guard

![版本](https://img.shields.io/badge/版本-v1.2.1-5a9e3a) ![引擎](https://img.shields.io/badge/Godot-4.8-478cbf) ![许可](https://img.shields.io/badge/许可-MIT-yellow) ![平台](https://img.shields.io/badge/平台-Windows%20|%20Android%20|%20网页%20|%20Linux-8a5a2b)

一款原创的草坪塔防小游戏：害虫军团来袭！种下各种奇妙植物，收集清晨的露珠，守护你的花园。

![标题画面](docs/screenshots/title.jpg)

## 下载 / 在线玩

| 平台 | 下载 |
| --- | --- |
| 🪟 Windows 安装包 | [GardenGuard-1.2.1-Windows-Setup.exe](https://github.com/SadLIU666/garden-guard/releases/download/v1.2.1/GardenGuard-1.2.1-Windows-Setup.exe) |
| 🪟 Windows 免安装版 | [GardenGuard-1.2.1-Windows-Portable.zip](https://github.com/SadLIU666/garden-guard/releases/download/v1.2.1/GardenGuard-1.2.1-Windows-Portable.zip) |
| 🤖 安卓 APK（64 位，推荐） | [GardenGuard-1.2.1-Android.apk](https://github.com/SadLIU666/garden-guard/releases/download/v1.2.1/GardenGuard-1.2.1-Android.apk) |
| 🤖 安卓 APK（32 位旧手机） | [GardenGuard-1.2.1-Android-armv7-32bit.apk](https://github.com/SadLIU666/garden-guard/releases/download/v1.2.1/GardenGuard-1.2.1-Android-armv7-32bit.apk) |
| 🐧 Linux | [GardenGuard-1.2.1-Linux-x86_64.zip](https://github.com/SadLIU666/garden-guard/releases/download/v1.2.1/GardenGuard-1.2.1-Linux-x86_64.zip) |
| 🌐 网页版（直接在浏览器里玩） | **https://sadliu666.github.io/garden-guard/** |

所有文件都在 [Releases 页面](https://github.com/SadLIU666/garden-guard/releases)。

> - Windows 安装包没有数字签名，第一次运行时如果出现「Windows 已保护你的电脑」，点「更多信息 → 仍要运行」即可。
> - 安卓需要在系统设置里允许「安装未知来源应用」。支持 Android 7.0 及以上，横屏游玩。
> - 网页版建议用电脑或平板上的 Chrome / Edge / Firefox / Safari 打开，第一次加载需要下载约 30 MB。

## 游戏特色

- **24 个关卡、5 个章节**：清晨菜园 → 午后花圃 → 黄昏果园 → 月夜温室 → 大王巢穴，每章都有新的玩法（浓雾、夜晚、水淹行、传送带、迷你首领……），最后挑战蝗虫大王。
- **20 种植物、17 种害虫 + 首领**：每通过一关解锁新植物，每种害虫都有对应的克制方法。
- **新手教学**：第一关手把手教你收集露珠、种植、使用铲子，第一次遇到新植物或新害虫时会弹出介绍卡。
- **三星评价**：通关、不用喷水小车、不损失植物各得一颗星。
- **植物升级**：用「花种」把植物升到 3 级（攻击/产出速度 +12%/级，生命 +15%/级）。拿星星、完成每日挑战和达成成就都能获得花种。
- **每日挑战**：每天一关随机挑战，害虫组合和 2 条特殊规则由日期决定。
- **成就系统**：24 个成就，达成时弹出提示。
- **无尽模式**：通关后开启，本地排行榜记录你的前 10 名成绩。
- **战斗倍速**：战斗中可切换 ×1 / ×1.5 / ×2 / ×3（按钮或 F 键）。
- **难度选择**：设置里可选简单 / 普通 / 困难。
- **每周特别关**：每周一关固定的特别关卡，每周首次通关奖励花种。
- **植物皮肤**：秋叶、樱语、月白、金辉四套配色，用花种解锁。
- **关卡编辑器**：自己编排害虫波次、可用植物与规则，保存并试玩。
- **精细模型与逐帧特效**：植物有叶脉、多层花瓣，害虫有触角、关节和分节甲壳；爆炸、震地、闪电为 Blender 逐帧特效。
- **图鉴**：查看所有植物和害虫的数值、克制关系和获得方式。
- **原创音乐与音效**：每个章节、首领战和无尽模式都有自己的柔和循环配乐（长笛、竖琴、马林巴、拨弦等原声乐器）；每种植物的发射/技能和每种伤害类型的命中都有专属音效，音乐和音效音量分开调节。
- **设置**：难度、全屏/窗口、窗口大小、垂直同步、屏幕震动、伤害数字、新角色提示开关，可重置进度。

## 截图

| 白天战斗 | 夜晚战斗 |
| --- | --- |
| ![白天战斗](docs/screenshots/battle.jpg) | ![夜晚战斗](docs/screenshots/battle_night.jpg) |
| 新手教学 | 战斗特效 |
| ![教学](docs/screenshots/tutorial.jpg) | ![特效](docs/screenshots/effects.jpg) |
| 植物升级 | 成就 |
| ![升级](docs/screenshots/upgrades.jpg) | ![成就](docs/screenshots/achievements.jpg) |
| 关卡地图 | 图鉴 |
| ![选关](docs/screenshots/select.jpg) | ![图鉴](docs/screenshots/almanac.jpg) |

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
