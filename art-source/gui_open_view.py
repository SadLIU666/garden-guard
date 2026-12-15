import bpy
def setup():
    for win in bpy.context.window_manager.windows:
        for area in win.screen.areas:
            if area.type == 'VIEW_3D':
                sp = area.spaces.active
                sp.shading.type = 'SOLID'
                sp.shading.color_type = 'MATERIAL'
                sp.shading.light = 'STUDIO'
                sp.shading.show_shadows = True
                sp.shading.show_cavity = True
                sp.overlay.show_floor = False
                sp.region_3d.view_perspective = 'CAMERA'
                with bpy.context.temp_override(window=win, area=area, region=[r for r in area.regions if r.type == 'WINDOW'][0]):
                    bpy.ops.view3d.view_center_camera()
    return None
bpy.app.timers.register(setup, first_interval=1.5)
