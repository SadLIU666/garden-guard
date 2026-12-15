extends RefCounted
# 绘图小工具：椭圆、水滴、星形等（全部用代码绘制的原创图形）

static func ellipse_pts(c: Vector2, rx: float, ry: float, rot: float = 0.0, n: int = 28) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * float(i) / float(n)
		var p := Vector2(cos(a) * rx, sin(a) * ry).rotated(rot)
		pts.append(c + p)
	return pts

static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, rot: float = 0.0) -> void:
	ci.draw_colored_polygon(ellipse_pts(c, rx, ry, rot), col)

static func ellipse_outline(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, w: float = 2.0, rot: float = 0.0) -> void:
	var pts := ellipse_pts(c, rx, ry, rot)
	pts.append(pts[0])
	ci.draw_polyline(pts, col, w, true)

static func drop(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	# 水滴：下半圆 + 上方尖角
	var pts := PackedVector2Array()
	pts.append(c + Vector2(0, -r * 2.0))
	for i in 17:
		var a := -PI * 0.1 + PI * 1.2 * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * r, sin(a) * r))
	ci.draw_colored_polygon(pts, col)

static func star(ci: CanvasItem, c: Vector2, r1: float, r2: float, n: int, col: Color, rot: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for i in n * 2:
		var r := r1 if i % 2 == 0 else r2
		var a := rot + PI * float(i) / float(n) - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(pts, col)

static func eyes(ci: CanvasItem, c: Vector2, gap: float, r: float, look: Vector2 = Vector2(-1, 0), angry: bool = false) -> void:
	for s in [-1.0, 1.0]:
		var e: Vector2 = c + Vector2(gap * s, 0)
		ci.draw_circle(e, r, Color.WHITE)
		ci.draw_circle(e + look * r * 0.35, r * 0.55, Color(0.1, 0.08, 0.08))
		ci.draw_circle(e + look * r * 0.35 + Vector2(-r * 0.2, -r * 0.25), r * 0.18, Color.WHITE)
		if angry:
			ci.draw_line(e + Vector2(-r * 1.1, -r * 1.3 + (s * r * 0.5)), e + Vector2(r * 1.1, -r * 1.3 - (s * r * 0.5)), Color(0.15, 0.08, 0.05), 2.5)

static func shade(col: Color, f: float) -> Color:
	return col.darkened(f) if f > 0.0 else col.lightened(-f)
