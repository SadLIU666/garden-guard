
import bpy, os, sys, math
from mathutils import Vector
OUT = "/workspace/garden-guard-3d"
_src = open(os.path.join(OUT, "scripts", "gg_models.py"), encoding="utf-8").read()
_src = _src[:_src.index("argv = sys.argv")]
GM = {"__name__": "gg_models_lib"}
exec(compile(_src, "gg_models.py", "exec"), GM)
for key in GM["CHARS"]:
    GM["reset"]()
    root = GM["build"](key)
    bpy.context.view_layer.update()
    pts = []
    names = {}
    for o in root.children_recursive:
        if o.type == 'MESH':
            pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
        n = o.name[len(key)+1:].split(".")[0]
        names[n] = names.get(n, 0) + 1
    mn = [min(p[i] for p in pts) for i in range(3)]; mx = [max(p[i] for p in pts) for i in range(3)]
    print("CHAR", key, "bbox", [round(x,2) for x in mn], [round(x,2) for x in mx], "parts", len(list(root.children_recursive)))
    print("  ", " ".join("%s:%d" % kv for kv in sorted(names.items())))
