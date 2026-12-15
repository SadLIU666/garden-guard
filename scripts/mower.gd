extends Node2D
# 喷水小车：每行一辆的最后防线，害虫靠近时冲出去

const DU = preload("res://scripts/draw_util.gd")
const D = preload("res://scripts/data.gd")

var game = null
var row := 0
var running := false
var t := 0.0

func trigger() -> void:
	if running:
		return
	running = true
	G.play("mower")
	if game != null:
		game.add_shake(0.3, 7.0)
		game.spawn_fx("splash", position + Vector2(41, -12))
	G.hitstop(0.05)

func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if not running:
		return
	position.x += D.MOWER_SPEED * delta
	game.mower_sweep(self)
	if position.x > 1360.0:
		queue_free()

func _draw() -> void:
	var b := sin(t * (30.0 if running else 2.0)) * (1.5 if running else 0.6)
	var feet := Vector2(0, 40)
	G.draw_shadow(self, feet + Vector2(2, -1), 36, 11, 0.42)
	var tilt := -0.04 if running else 0.0
	draw_set_transform(feet + Vector2(0, b), tilt, Vector2(1.08, 1.08))
	G.draw_spr(self, "cart", 0, Vector2.ZERO, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if running:
		var nz := Vector2(41, -12 + b)   # 喷嘴（模型上的出水口）
		for i in 12:
			var k := fmod(t * 3.0 + float(i) * 0.083, 1.0)
			var p := nz + Vector2(k * 80.0, sin(float(i) * 3.0) * 10.0 * k + k * k * 34.0)
			draw_circle(p, 3.0 + k * 4.0, Color(0.6, 0.85, 1.0, 1.0 - k))
