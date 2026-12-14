extends Button
## Faixa de aviso que desce do topo. Tocar num aviso de ocorrência leva até ela.

signal occurrence_tapped(ev: Dictionary)

const SHOW_TIME := 3.0

var _queue: Array = []
var _current: Dictionary = {}
var _timer := 0.0

func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(0, 96)
	add_theme_font_size_override("font_size", 26)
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
			text = "🚨 %s — %s" % [occ.name, ev.place]
			color = Color("#b3261e")
		"rival_took":
			text = "%s pegou: %s" % [ev.rival, occ.name]
			color = Color("#5a4a7a")
		"expired":
			text = ("%s atendeu no seu lugar: %s" % [ev.rival, occ.name]) if ev.rival != "" else "Ocorrência perdida: %s" % occ.name
			color = Color("#7a3a1a")
		"success":
			text = "✔ Sucesso: %s  +%s" % [occ.name, UiKit.money(ev.money)]
			color = Color("#1f7a3a")
		"failure":
			text = "✖ Falhou: %s" % occ.name
			color = Color("#7a1f1f")
		"level_up":
			text = "⭐ Você subiu para o nível %d!" % ev.level
			color = Color("#8a6a00")
		_:
			return
	_queue.append({"ev": ev, "text": text, "color": color})
	if _current.is_empty():
		_next()

func _next() -> void:
	if _queue.is_empty():
		_current = {}
		visible = false
		return
	_current = _queue.pop_front()
	text = _current.text
	for st in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(st, UiKit.style(_current.color, 14))
	visible = true
	_timer = SHOW_TIME
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)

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
