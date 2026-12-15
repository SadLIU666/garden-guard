# 标题画面用的 3D 渲染：清晨菜园场景，低机位正面视角
import bpy, os, sys, math
from mathutils import Vector
OUT = "/workspace/garden-guard-3d"
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
loc = Vector(tuple(float(x) for x in argv[0].split(","))) if argv else Vector((0, -21, 7.5))
tgt = Vector(tuple(float(x) for x in argv[1].split(","))) if len(argv) > 1 else Vector((0, 1, 0.5))
lens = float(argv[2]) if len(argv) > 2 else 30
res = int(argv[3]) if len(argv) > 3 else 100
outp = argv[4] if len(argv) > 4 else os.path.join(OUT, "game_assets", "title.png")
bpy.ops.wm.open_mainfile(filepath=os.path.join(OUT, "scenes", "level1_morning.blend"))
sc = bpy.context.scene
cam = sc.camera
cam.location = loc
cam.rotation_euler = (tgt - loc).to_track_quat('-Z', 'Y').to_euler()
cam.data.lens = lens
cam.data.shift_y = 0.0
sc.render.resolution_x, sc.render.resolution_y = 1920, 1080
sc.render.resolution_percentage = res
sc.cycles.samples = int(os.environ.get("GG_SAMPLES", "48"))
sc.view_settings.exposure = sc.view_settings.exposure - 0.25
sc.render.filepath = outp
bpy.ops.render.render(write_still=True)
