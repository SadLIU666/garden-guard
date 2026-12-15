extends Node2D
# 露珠：游戏货币。从天上落下，或由晨露花产出，点击收集

const DU = preload("res://scripts/draw_util.gd")
const D = preload("res://scripts/data.gd")

var value := 25
var game = null
var t := 0.0
var fall_to := 0.0
var falling := false
var life := D.DEW_LIFE
var collected := false

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if collected:
		return
	if falling:
		position.y += 70.0 * delta
		if position.y >= fall_to:
			position.y = fall_to
			falling = false
	else:
		life -= delta
		if life <= 0.0:
			var tw := create_tween()
			tw.tween_property(self, "modulate:a", 0.0, 0.3)
			tw.tween_callback(queue_free)
			collected = true
		elif life < 3.0:
			modulate.a = 0.5 + 0.5 * absf(cos(t * 6.0))

func collect(to: Vector2) -> void:
	collected = true
	modulate.a = 1.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", to, 0.45)
	tw.parallel().tween_property(self, "scale", Vector2(0.6, 0.6), 0.45)
	tw.tween_callback(func():
		if game != null:
			game.add_dew(value)
		queue_free())

func _draw() -> void:
	var s := 1.0 + sin(t * 4.0) * 0.06
	draw_circle(Vector2(0, -6), 30 * s, Color(0.6, 0.9, 1.0, 0.18))
	draw_circle(Vector2(0, -6), 23 * s, Color(0.6, 0.9, 1.0, 0.22))
	# 3D 渲染的露珠
	G.draw_spr(self, "proj_dew", 0, Vector2(0, -4), 1.15 * s)
