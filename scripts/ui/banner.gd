extends Button
## Faixa de aviso que desce do topo. Tocar num aviso de ocorrência leva até ela.

signal occurrence_tapped(ev: Dictionary)

const SHOW_TIME := 3.0

var _queue: Array = []
var _current: Dictionary = {}
var _timer := 0.0

func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(0, 88)
	add_theme_font_size_override("font_size", 26)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		add_theme_color_override(st, Color.WHITE)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pressed.connect(_on_pressed)

## Recebe um evento do jogo e decide se vira aviso.
func push_event(ev: Dictionary) -> void:
	var occ := Game.data.occurrence(ev.get("occ_id", ""))
	var text := ""
	var color := UiKit.PANEL
	match ev.type:
		"spawned":
			text = "%s — %s" % [occ.name, ev.place]
			color = Color("#b3261e")
		"rival_took":
			text = "%s pegou: %s" % [ev.rival, occ.name]
			color = Color("#5a4a7a")
		"expired":
			text = ("%s atendeu no seu lugar: %s" % [ev.rival, occ.name]) if ev.rival != "" else "Ocorrência perdida: %s" % occ.name
			color = Color("#7a3a1a")
		"success":
			text = "Sucesso: %s  +%s" % [occ.name, UiKit.money(ev.money)]
			color = Color("#1f7a3a")
		"failure":
			text = "Falhou: %s" % occ.name
			color = Color("#7a1f1f")
		"level_up":
			text = "Você subiu para o nível %d!" % ev.level
			color = Color("#8a6a00")
		_:
			return
	var icons := {"spawned": "warning", "success": "checkmark", "failure": "cross", "level_up": "star", "rival_took": "exclamation", "expired": "exclamation"}
	_queue.append({"ev": ev, "text": text, "color": color, "icon": icons.get(ev.type, "")})
	if _current.is_empty():
		_next()

func _next() -> void:
	if _queue.is_empty():
		_current = {}
		visible = false
		return
	_current = _queue.pop_front()
	text = _current.text
	icon = UiKit.icon(_current.icon) if _current.icon != "" else null
	expand_icon = false
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := UiKit.style(_current.color, 26, Color(1, 1, 1, 0.35), 2)
		sb.content_margin_left = 20
		add_theme_stylebox_override(st, sb)
	visible = true
	_timer = SHOW_TIME
	modulate.a = 0.0
	pivot_offset = Vector2(size.x / 2.0, 0)
	scale = Vector2(0.9, 0.9)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 1.0, 0.15)
	tw.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var snd := {"spawned": "radio", "success": "success", "failure": "failure", "level_up": "level_up"}
	if snd.has(_current.ev.type):
		UiKit.play(snd[_current.ev.type])
	if _current.ev.type == "spawned" and str(_current.ev.get("occ_id", "")).begins_with("briga"):
		UiKit.play("crowd")
		UiKit.play("punch%d" % (randi() % 3 + 1))

func _process(delta: float) -> void:
	if _current.is_empty():
		return
	_timer -= delta
	if _timer <= 0.0:
		_next()

func _on_pressed() -> void:
	if not _current.is_empty() and _current.ev.type == "spawned":
		occurrence_tapped.emit(_current.ev)
	_next()
