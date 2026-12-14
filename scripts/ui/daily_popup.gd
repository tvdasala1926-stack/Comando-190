class_name DailyPopup
extends Control
## Prêmio do dia: 7 caixinhas, a de hoje brilhando. Tocar em PEGAR.

var _days: HBoxContainer
var _info: Label
var _btn: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, 30, UiKit.ACCENT, 4))
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.custom_minimum_size = Vector2(660, 0)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	card.add_child(v)
	var t := UiKit.label("Prêmio do dia!", 44, UiKit.ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_info = UiKit.label("", 24)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_info)
	_days = HBoxContainer.new()
	_days.alignment = BoxContainer.ALIGNMENT_CENTER
	_days.add_theme_constant_override("separation", 8)
	v.add_child(_days)
	_btn = UiKit.button("PEGAR", UiKit.OK, 34)
	_btn.custom_minimum_size.y = 96
	_btn.pressed.connect(_claim)
	v.add_child(_btn)

func try_open() -> void:
	var gs: GameState = Game.state
	if not gs.daily.available(Game.now(), gs.tz_seconds) or gs.stations.is_empty():
		return
	var nxt := gs.daily.next_streak(Game.now(), gs.tz_seconds)
	_info.text = "Entre todo dia: o prêmio cresce até o 7º dia.\nHoje: dia %d  •  %s" % [nxt, UiKit.money(DailyBonus.reward(nxt, gs.level))]
	for c in _days.get_children():
		c.queue_free()
	for d in range(1, DailyBonus.MAX_STREAK + 1):
		var box := PanelContainer.new()
		var col := UiKit.OK if d < nxt else (UiKit.ACCENT if d == nxt else Color(0, 0, 0, 0.3))
		box.add_theme_stylebox_override("panel", UiKit.style(col, 14))
		box.custom_minimum_size = Vector2(80, 96)
		var l := UiKit.label("Dia\n%d" % d, 22, Color("#1b1b1b") if d <= nxt else Color(1, 1, 1, 0.6))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(l)
		_days.add_child(box)
		if d == nxt:
			box.pivot_offset = box.custom_minimum_size / 2.0
			var tw := box.create_tween().set_loops()
			tw.tween_property(box, "scale", Vector2(1.08, 1.08), 0.45)
			tw.tween_property(box, "scale", Vector2.ONE, 0.45)
	visible = true

func _claim() -> void:
	var ev: Array = Game.state.claim_daily(Game.now())
	visible = false
	if ev.is_empty():
		return
	Game.act("", "coins2")
	for e in ev:
		Game.game_event.emit(e)
