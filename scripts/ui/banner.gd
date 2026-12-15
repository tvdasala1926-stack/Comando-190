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
	var city_name: String = Game.data.city(int(ev.get("city_id", 1))).get("name", "")
	var text := ""
	var color := UiKit.PANEL
	match ev.type:
		"spawned":
			text = ("Fugiu! %s — %s" if ev.get("chain", false) else ("K9 farejou! %s — %s" if ev.get("k9", false) else "%s — %s")) % [occ.name, ev.place]
			color = Color("#b3261e")
			if ev.get("camera", false) and not ev.get("chain", false) and not ev.get("k9", false):
				text = "Câmera flagrou! " + text
		"k9_found":
			text = "K9 achou %s! +%s" % [ev.what, UiKit.money(ev.money)]
			color = Color("#1f7a3a")
		"operation":
			text = ("%s foi um sucesso! +%s" if ev.success else "%s falhou. Ganhou só %s") % [ev.name, UiKit.money(ev.money)]
			color = Color("#1f7a3a") if ev.success else Color("#7a1f1f")
		"rain":
			text = "Começou a chover! Menos ocorrências e trânsito lento."
			color = Color("#3a5a7a")
		"prank_spotted":
			text = "Era trote mesmo! +%s" % UiKit.money(ev.money)
			color = Color("#1f7a3a")
		"prank_wrong":
			text = "Não era trote: %s" % occ.name
			color = Color("#7a1f1f")
		"prank_wasted":
			text = "Era trote! A equipe perdeu tempo."
			color = Color("#7a3a1a")
		"promoted":
			var u := Game.data.unit(ev.code)
			text = "%s promovido a %s!" % [u.get("name", "Policial"), Station.RANKS[ev.rank]]
			color = Color("#8a6a00")
		"auto":
			text = "Central despachou: %s" % occ.name
			color = Color("#2f5fb3")
		"prison":
			text = "Presídio recebeu %d presos  +%s" % [ev.count, UiKit.money(ev.money)]
			color = Color("#4a5670")
		"offline":
			text = "Enquanto você estava fora: +%s" % UiKit.money(ev.money)
			color = Color("#1f7a3a")
		"event":
			text = "%s em %s! Muitas ocorrências!" % [ev.name, city_name]
			color = Color("#9b2fd6")
		"taunt":
			text = "%s: \"%s\"" % [RivalFaces.chief(ev.rival), RivalFaces.line(ev.rival, true)]
			color = Color("#5a4a7a")
		"rival_defeat":
			text = "Você passou %s! \"%s\"" % [RivalFaces.chief(ev.rival), RivalFaces.line(ev.rival, false)]
			color = Color("#1f7a3a")
		"rival_took":
			if occ.get("size", "P") == "P":
				return  # ocorrências pequenas dos rivais não viram aviso (evita excesso)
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
		"daily":
			text = "Prêmio do dia %d: +%s" % [ev.streak, UiKit.money(ev.money)]
			color = Color("#1f7a3a")
		"press":
			text = "Saiu no jornal! +%d de reputação" % int(Press.REP_BONUS)
			color = Color("#4a5670")
		"gate_done":
			text = "Missão vencida! %s liberada para compra." % ev.name
			color = Color("#1f7a3a")
		"gate_failed":
			text = "Missão especial falhou. Tente de novo em Cidades."
			color = Color("#7a1f1f")
		"level_up":
			text = "Você subiu para o nível %d!" % ev.level
			color = Color("#8a6a00")
		_:
			return
	var icons := {"k9_found": "target", "prank_spotted": "checkmark", "prank_wrong": "cross", "prank_wasted": "cross", "promoted": "medal1", "auto": "target", "prison": "locked", "offline": "star", "event": "star", "taunt": "exclamation", "rival_defeat": "trophy", "spawned": "warning", "success": "checkmark", "failure": "cross", "level_up": "star", "rival_took": "exclamation", "expired": "exclamation", "daily": "star", "press": "information", "gate_done": "trophy", "gate_failed": "cross"}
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
	var snd := {"operation": "level_up", "k9_found": "bark", "rain": "", "spawned": "radio", "success": "success", "failure": "failure", "level_up": "level_up", "promoted": "level_up", "offline": "coins2", "prison": "door", "event": "unlock", "rival_defeat": "success", "taunt": "error"}
	if _current.ev.get("k9", false):
		UiKit.play("bark")
	if snd.has(_current.ev.type) and snd[_current.ev.type] != "":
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
