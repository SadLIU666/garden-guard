extends Node2D
# 通用绘制节点：把 _draw 交给回调

var draw_cb: Callable

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if draw_cb.is_valid():
		draw_cb.call(self)
