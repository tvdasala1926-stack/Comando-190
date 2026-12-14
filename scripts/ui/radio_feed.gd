class_name RadioFeed
extends PanelContainer
## Rádio da polícia: frases curtas na parte de baixo do mapa, digitando letra por letra.

const SHOW_FOR := 4.0
const CPS := 45.0

var _label: Label
var _queue: Array = []
var _text := ""
var _shown := 0.0
var _left := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiKit.style(Color(0.05, 0.08, 0.12, 0.85), 18, Color("#3fbf5f"), 2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	var dot := UiKit.label("● RÁDIO", 17, Color("#3fbf5f"))
	h.add_child(dot)
	_label = UiKit.label("", 19, Color("#c8f7d2"))
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.clip_text = true
	_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(_label)
	modulate.a = 0.0
	Game.game_event.connect(_on_event)

func say(text: String) -> void:
	if _queue.size() < 4:
		_queue.append(text)

func _on_event(ev: Dictionary) -> void:
	if int(ev.get("city_id", Game.current_city)) != Game.current_city:
		return
	var occ := Game.data.occurrence(ev.get("occ_id", ""))
	var name: String = occ.get("name", "ocorrência").to_lower()
	match ev.type:
		"spawned":
			var pre := "Câmera 3 flagrou" if ev.get("camera", false) else _pick(["Central para viaturas", "Atenção, todas as viaturas", "190 informa"])
			say("%s: %s em %s. QAP?" % [pre, name, ev.get("place", "")])
		"dispatched":
			if ev.get("reinforce", false):
				say("QSL, reforço de outra cidade a caminho. %d unidades." % ev.units)
			else:
				say(_pick(["QSL, central. %d unidades a caminho.", "Viatura deslocando, %d no total. Sirene ligada!", "Copiado. Equipe de %d saindo agora."]) % ev.units)
		"success":
			say(_pick(["Ocorrência encerrada, central. Tudo sob controle.", "QRV de volta à base. Suspeito detido.", "Situação resolvida. Bom trabalho, equipe!"]))
		"failure":
			say(_pick(["Central, o suspeito fugiu. Retornando.", "Negativo, perdemos ele de vista..."]))
		"k9_found":
			say("Equipe K9: o cão sinalizou! Achamos %s." % ev.get("what", "algo"))
		"flagrante":
			say("Central, chegando no local. Flagrante em andamento!")

func _pick(a: Array) -> String:
	return a[_rng.randi() % a.size()]

func _process(dt: float) -> void:
	if _text == "" and not _queue.is_empty():
		_text = _queue.pop_front()
		_shown = 0.0
		_left = SHOW_FOR
	if _text == "":
		modulate.a = move_toward(modulate.a, 0.0, dt * 3.0)
		return
	modulate.a = move_toward(modulate.a, 1.0, dt * 5.0)
	_shown += dt * CPS
	_label.text = _text.substr(0, int(_shown))
	if _shown >= _text.length():
		_left -= dt
		if _left <= 0.0:
			_text = ""
