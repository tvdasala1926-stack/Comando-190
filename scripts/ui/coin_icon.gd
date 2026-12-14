class_name CoinIcon
extends Control
## Moeda dourada desenhada (para o dinheiro do topo).

func _init(sz := 44.0) -> void:
	custom_minimum_size = Vector2(sz, sz)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 1.0
	draw_circle(c + Vector2(0, 2), r, Color("#a86b00"))
	draw_circle(c, r, Color("#ffcf3a"))
	draw_circle(c, r * 0.72, Color("#f5b800"))
	draw_arc(c, r * 0.72, 0, TAU, 24, Color("#ffe58a"), 2.0)
	draw_string(UiKit.FONT, c + Vector2(-r * 0.32, r * 0.42), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 1.2), Color("#a86b00"))
	draw_circle(c + Vector2(-r * 0.45, -r * 0.45), r * 0.18, Color(1, 1, 1, 0.6))
