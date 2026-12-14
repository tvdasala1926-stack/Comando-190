class_name Celebration
extends Control
## Comemoração em tela cheia: texto grande pulando e confete caindo.

const COLORS := [Color("#ffd447"), Color("#3fbf5f"), Color("#3f8cff"), Color("#e0392f"), Color("#ffffff"), Color("#b44be0")]

var _parts: Array = []
var _label: Label
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", UiKit.FONT)
	_label.add_theme_font_size_override("font_size", 88)
	_label.add_theme_constant_override("outline_size", 22)
	_label.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.18))
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.modulate.a = 0.0
	add_child(_label)
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_label.grow_vertical = Control.GROW_DIRECTION_BOTH

func show_text(text: String, color: Color, confetti := true) -> void:
	_label.text = text
	_label.add_theme_color_override("font_color", color)
	_label.reset_size()
	_label.position = (size - _label.size) / 2.0 + Vector2(0, -size.y * 0.12)
	_label.pivot_offset = _label.size / 2.0
	_label.scale = Vector2(0.2, 0.2)
	_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_label, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(_label, "modulate:a", 0.0, 0.4)
	if confetti:
		for i in 90:
			_parts.append({
				"pos": Vector2(_rng.randf_range(0, size.x), _rng.randf_range(-size.y * 0.4, -10)),
				"vel": Vector2(_rng.randf_range(-60, 60), _rng.randf_range(260, 520)),
				"rot": _rng.randf() * TAU, "spin": _rng.randf_range(-8, 8),
				"col": COLORS[_rng.randi() % COLORS.size()], "w": _rng.randf_range(10, 18)})

func _process(dt: float) -> void:
	if _parts.is_empty():
		return
	for p in _parts:
		p.pos += p.vel * dt
		p.vel.x += sin(p.rot) * 40.0 * dt
		p.rot += p.spin * dt
	_parts = _parts.filter(func(p): return p.pos.y < size.y + 40)
	queue_redraw()

func _draw() -> void:
	for p in _parts:
		var w: float = p.w
		var h: float = w * 0.55 * absf(cos(p.rot))
		draw_set_transform(p.pos, p.rot * 0.3, Vector2.ONE)
		draw_rect(Rect2(-w / 2, -h / 2, w, maxf(2.0, h)), p.col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
