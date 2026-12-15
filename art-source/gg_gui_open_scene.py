import bpy

def setup():
    sc = bpy.context.scene
    try:
        sc.cycles.preview_samples = 48
        sc.cycles.use_preview_denoising = True
    except Exception:
        pass
    for win in bpy.context.window_manager.windows:
        for area in win.screen.areas:
            if area.type == 'VIEW_3D':
                sp = area.spaces.active
                sp.overlay.show_overlays = False
                sp.region_3d.view_perspective = 'CAMERA'
                sp.shading.type = 'RENDERED'
                sp.show_gizmo = False
                reg = [r for r in area.regions if r.type == 'WINDOW'][0]
                with bpy.context.temp_override(window=win, area=area, region=reg):
                    try: bpy.ops.screen.screen_full_area(use_hide_panels=True)
                    except Exception as e: print("fullarea", e)
                for a2 in win.screen.areas:
                    if a2.type == 'VIEW_3D':
                        reg = [r for r in a2.regions if r.type == 'WINDOW'][0]
                        with bpy.context.temp_override(window=win, area=a2, region=reg):
                            bpy.ops.view3d.view_center_camera()
    return None
bpy.app.timers.register(setup, first_interval=2.0)
