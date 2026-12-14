class_name FlagranteGame
extends Control
## Minijogo do flagrante: toque em PRENDER quando o marcador estiver na faixa verde.

const TIME := 4.5

var uid := 0
var _t := 0.0
var _pos := 0.0
var _dir := 1.0
var _speed := 1.2
var _zone := Vector2(0.4, 0.58)
var _done := false
var _bar: Control
var _title: Label
var _info: Label

func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, 34, UiKit.BAD, 4))
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.custom_minimum_size = Vector2(640, 0)
	card.offset_left = -320
	card.offset_right = 320
	card.offset_top = -230
	card.offset_bottom = 230
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	_title = UiKit.label("FLAGRANTE!", 44, UiKit.BAD)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	_info = UiKit.label("", 22)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_info)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, 70)
	_bar.draw.connect(_draw_bar)
	v.add_child(_bar)
	var b := UiKit.button("PRENDER!", UiKit.BAD, 34)
	b.custom_minimum_size.y = 110
	b.button_down.connect(_hit)
	v.add_child(b)

func start(p_uid: int) -> void:
	var o := Game.state.find_active(p_uid)
	if o.is_empty():
		return
	uid = p_uid
	var occ := Game.data.occurrence(o.occ_id)
	_info.text = "A equipe chegou em %s. Toque em PRENDER quando o marcador estiver no verde: +25%% de chance!" % o.location.name
	var sizes := {"P": 1.0, "M": 1.25, "G": 1.5, "Gig": 1.8}
	_speed = float(sizes.get(occ.size, 1.0))
	var w: float = 0.2 / float(sizes.get(occ.size, 1.0))
	var start_x := randf_range(0.1, 0.9 - w)
	_zone = Vector2(start_x, start_x + w)
	_t = 0.0
	_pos = 0.0
	_dir = 1.0
	_done = false
	_title.text = "FLAGRANTE!"
	visible = true
	UiKit.play("siren")

func _process(delta: float) -> void:
	if not visible or _done:
		return
	_t += delta
	_pos += _dir * _speed * delta
	if _pos > 1.0:
		_pos = 1.0
		_dir = -1.0
	elif _pos < 0.0:
		_pos = 0.0
		_dir = 1.0
	_bar.queue_redraw()
	if _t >= TIME:
		_finish(false)

func _hit() -> void:
	if _done:
		return
	_finish(_pos >= _zone.x and _pos <= _zone.y)

func _finish(hit: bool) -> void:
	_done = true
	Game.state.resolve_flagrante(uid, hit)
	_title.text = "PRESO EM FLAGRANTE!" if hit else "Escapou dessa vez..."
	_title.add_theme_color_override("font_color", UiKit.OK if hit else UiKit.BAD)
	UiKit.play("punch1" if hit else "failure")
	if hit:
		UiKit.play("success")
	Game.act("")
	await get_tree().create_timer(1.0).timeout
	_title.remove_theme_color_override("font_color")
	_title.add_theme_color_override("font_color", UiKit.BAD)
	visible = false

func _draw_bar() -> void:
	var w := _bar.size.x
	var h := _bar.size.y
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.4)
	sb.set_corner_radius_all(20)
	_bar.draw_style_box(sb, Rect2(0, 10, w, h - 20))
	var z := StyleBoxFlat.new()
	z.bg_color = UiKit.OK
	z.set_corner_radius_all(12)
	_bar.draw_style_box(z, Rect2(w * _zone.x, 14, w * (_zone.y - _zone.x), h - 28))
	var x := w * _pos
	_bar.draw_rect(Rect2(x - 6, 0, 12, h), Color.WHITE)
	_bar.draw_rect(Rect2(x - 6, 0, 12, h), UiKit.ACCENT, false, 3)
