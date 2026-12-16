# 美术源脚本

这些 Blender Python 脚本用于程序化建模并渲染游戏中的全部植物、害虫、关卡背景和标题图（Blender 4.x / 5.x，Cycles）。
主要入口：gg_models.py（v1 模型）、gg_models_v2.py + gg_assets_v2.py（v2.0 新增 20 种植物、21 种害虫和 2 个首领）、gg_game_assets.py（渲染游戏贴图：`-- v2sprites` 逐帧精灵、`-- bg <关卡>` 背景）、gg_scenes.py + gg_scenes_v2.py（10 个关卡场景，其中荷塘水园、雾夜竹林、温室屋顶、冬雪花园、虫后深巢为 v2.0 新增）、gg_title.py（标题图）。
