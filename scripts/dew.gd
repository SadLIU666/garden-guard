extends Node2D
# 露珠：游戏货币。从天上落下，或由晨露花/双生露花弹出来，点击（或自动）收集
# v1.1：更大更亮（光晕 + 深色描边 + 旋转星芒），从花里弹出并落地回弹，轻轻上下浮动，收集时带拖尾飞向计数器

const DU = preload("res://scripts/draw_util.gd")
const D = preload("res://scripts/data.gd")

var value := 25
var game = null
var t := 0.0
var fall_to := 0.0
var falling := false
var life := D.DEW_LIFE
var collected := false
var ground_t := 0.0          # 落地后经过的时间（自动收集用）
# 弹出动画
var pop_t := -1.0
var pop_from := Vector2.ZERO
var pop_to := Vector2.ZERO
const POP_TIME := 0.55
var land := 0.0              # 落地回弹（压扁）
var trail: Array = []

func pop_out(from: Vector2, to: Vector2) -> void:
	pop_from = from
	pop_to = to
	position = from
	pop_t = 0.0

func _process(delta: float) -> void:
	t += delta
	land = maxf(0.0, land - delta * 3.0)
	queue_redraw()
	if collected:
		trail.push_front(global_position)
		if trail.size() > 9:
			trail.pop_back()
		return
	if pop_t >= 0.0:
		pop_t += delta
		var k := clampf(pop_t / POP_TIME, 0.0, 1.0)
		position = pop_from.lerp(pop_to, k) - Vector2(0, sin(k * PI) * 46.0)
		if k >= 1.0:
			pop_t = -1.0
			land = 1.0
		return
	if falling:
		position.y += 70.0 * delta
		if position.y >= fall_to:
			position.y = fall_to
			falling = false
			land = 1.0
		return
	ground_t += delta
	life -= delta
	if life <= 0.0:
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
		tw.tween_callback(queue_free)
		collected = true
	elif life < 3.0:
		modulate.a = 0.55 + 0.45 * absf(cos(t * 6.0))

func can_auto() -> bool:
	return not collected and not falling and pop_t < 0.0 and ground_t > 0.45

func collect(to: Vector2) -> void:
	collected = true
	modulate.a = 1.0
	trail.clear()
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", to, 0.5)
	tw.parallel().tween_property(self, "scale", Vector2(0.65, 0.65), 0.5)
	tw.tween_callback(func():
		if game != null:
			game.add_dew(value)
			game.spawn_fx("sparkle", to, Color(0.7, 0.95, 1.0))
		queue_free())

func _draw() -> void:
	# 收集时的拖尾
	for i in trail.size():
		var p: Vector2 = (trail[i] as Vector2) - global_position
		var k := 1.0 - float(i) / float(trail.size())
		draw_circle(p / scale.x + Vector2(0, -6), 14.0 * k, Color(0.65, 0.92, 1.0, 0.35 * k))
	var bob := 0.0 if (falling or pop_t >= 0.0 or collected) else sin(t * 3.2) * 3.0
	var c := Vector2(0, -8 + bob)
	var s := 1.0 + sin(t * 4.0) * 0.05
	var sq := Vector2(1.0 + land * 0.22, 1.0 - land * 0.2)
	# 地面上的落点影子，帮助看清位置
	if not collected:
		DU.ellipse(self, Vector2(0, 16), 18, 6, Color(0, 0, 0, 0.22 if pop_t < 0.0 and not falling else 0.12))
	# 外圈光晕（多层，亮青色）
	draw_circle(c, 44 * s, Color(0.55, 0.9, 1.0, 0.10))
	draw_circle(c, 34 * s, Color(0.6, 0.92, 1.0, 0.18))
	draw_circle(c, 26 * s, Color(0.75, 0.97, 1.0, 0.25))
	# 旋转的星芒
	for i in 4:
		var a := t * 0.9 + float(i) * PI * 0.5
		var dir := Vector2(cos(a), sin(a))
		var len := 30.0 + sin(t * 5.0 + float(i)) * 5.0
		draw_line(c + dir * 14.0, c + dir * len, Color(1, 1, 1, 0.55), 2.5, true)
	# 深色描边，让露珠在任何地面上都有轮廓
	draw_set_transform(c, 0.0, sq)
	draw_circle(Vector2.ZERO, 20.5 * s, Color(0.05, 0.25, 0.45, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 3D 渲染的露珠
	var xf := Transform2D(0.0, sq, 0.0, Vector2.ZERO)
	xf.origin = c - xf.basis_xform(c)
	draw_set_transform_matrix(xf)
	G.draw_spr(self, "proj_dew", 0, Vector2(0, -6 + bob), 1.5 * s)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 闪烁的小亮点
	var tw := 0.5 + 0.5 * sin(t * 7.0)
	draw_circle(c + Vector2(-7, -8), 3.5 + tw * 1.5, Color(1, 1, 1, 0.9))
	if value > 25:
		draw_string(G.font_bold, c + Vector2(-14, 34), "+%d" % value, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.9))
