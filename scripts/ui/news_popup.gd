class_name NewsPopup
extends Control
## Jornal que aparece quando a polícia resolve algo grande.

var _card: PanelContainer
var _paper: Label
var _headline: Label
var _queue: Array = []
var _timer: SceneTreeTimer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_card = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#f4ecd8")
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 8)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 18
	sb.content_margin_bottom = 22
	_card.add_theme_stylebox_override("panel", sb)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.gui_input.connect(func(e): if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed: _hide())
	add_child(_card)
	_card.custom_minimum_size = Vector2(620, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_card.add_child(v)
	_paper = _lbl(34, Color("#1b1b1b"))
	_paper.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_paper)
	var line := ColorRect.new()
	line.color = Color("#1b1b1b")
	line.custom_minimum_size.y = 4
	v.add_child(line)
	var tag := _lbl(18, Color("#b3261e"))
	tag.text = "EXTRA! EXTRA!"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tag)
	_headline = _lbl(32, Color("#1b1b1b"))
	_headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_headline)
	var rep := _lbl(22, Color("#1f7a3a"))
	rep.text = "+%d de reputação" % int(Press.REP_BONUS)
	rep.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rep)

func _lbl(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", UiKit.FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func show_news(ev: Dictionary) -> void:
	_queue.append(ev)
	if not visible:
		_next()

func _next() -> void:
	if _queue.is_empty():
		visible = false
		return
	var ev: Dictionary = _queue.pop_front()
	_paper.text = str(ev.paper).to_upper()
	_headline.text = ev.headline
	visible = true
	await get_tree().process_frame
	_card.size = _card.get_combined_minimum_size()
	_card.position = (size - _card.size) / 2.0 + Vector2(0, -80)
	_card.pivot_offset = _card.size / 2.0
	_card.rotation = -0.5
	_card.scale = Vector2(0.1, 0.1)
	var tw := create_tween().set_parallel()
	tw.tween_property(_card, "rotation", -0.04, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	UiKit.play("unlock")
	_timer = get_tree().create_timer(4.0)
	var t := _timer
	t.timeout.connect(func(): if _timer == t: _hide())

func _hide() -> void:
	_timer = null
	var tw := create_tween()
	tw.tween_property(_card, "scale", Vector2(0.1, 0.1), 0.2)
	tw.tween_callback(_next)
