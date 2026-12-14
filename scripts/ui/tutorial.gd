class_name Tutorial
extends PanelContainer
## Tutorial da primeira vez. Cada passo avança sozinho ou com "Entendi". Pode pular.

const DONE := 99
const STEPS := [
	{"text": "Bem-vindo, chefe! Abra sua primeira delegacia na Vila Esperança.", "wait": "station"},
	{"text": "Ocorrências viram balões no mapa e avisos no topo. Toque num balão.", "wait": "panel"},
	{"text": "Leia a ligação 190. Toque em Mínimo e depois ENVIAR.", "wait": "dispatch"},
	{"text": "Cuidado com TROTES! Pistas: risadas ao fundo, história absurda, endereço que não existe, desligou quando pediram o nome. Achou trote? Toque em \"É trote!\".", "wait": ""},
	{"text": "Nas cidades grandes as pistas ficam difíceis: detalhes que não batem, barulho de TV. Ligação real tem testemunha, nome e endereço certinho.", "wait": ""},
	{"text": "Contrate policiais em Equipe, compre veículos em Frota e melhore a Base. Policiais sobem de patente e cansam: alojamento melhor = descanso mais rápido.", "wait": ""},
	{"text": "Veja as Missões do dia e o Ranking. Quanto maior a ocorrência, mais força precisa. Boa sorte!", "wait": ""},
]

var main
var _label: Label
var _ok: Button
var _shown := -1

func _ready() -> void:
	var sb := UiKit.style(Color("#0f1a33").lerp(UiKit.BLUE, 0.25), 26, UiKit.ACCENT, 3)
	add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UiKit.label("Tutorial", 24, UiKit.ACCENT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var skip := UiKit.button("Pular", UiKit.GREY, 20)
	skip.custom_minimum_size = Vector2(110, 64)
	skip.pressed.connect(func(): _go(DONE))
	head.add_child(skip)
	_label = UiKit.label("", 23)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_label)
	_ok = UiKit.button("Entendi", UiKit.OK, 22)
	_ok.pressed.connect(func(): _go(Game.state.tutorial_step + 1))
	v.add_child(_ok)
	visible = false

func _go(step: int) -> void:
	Game.state.tutorial_step = DONE if step >= STEPS.size() else step
	Game.act("")

func _process(_d: float) -> void:
	var step: int = Game.state.tutorial_step
	if step >= STEPS.size():
		visible = false
		return
	var s: Dictionary = STEPS[step]
	match s.wait:
		"station":
			if not Game.state.stations.is_empty():
				_go(step + 1)
				return
		"panel":
			if main != null and main.occ_panel.visible:
				_go(step + 1)
				return
		"dispatch":
			if Game.state.active.any(func(o): return o.dispatched):
				_go(step + 1)
				return
	# Some quando um painel cobre a tela (exceto o passo da ficha).
	var covered: bool = main != null and (main.panels.values().any(func(p): return p.visible) or main.flagrante.visible or main.chase.visible)
	visible = not covered or s.wait == "station"
	if main != null and main.occ_panel.visible and s.wait != "dispatch":
		visible = false
	if _shown != step:
		_shown = step
		_label.text = s.text
		_ok.visible = s.wait == ""
		UiKit.slide_in(self)
