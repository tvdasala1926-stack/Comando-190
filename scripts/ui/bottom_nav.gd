extends PanelContainer
## Barra de baixo com os painéis de gestão.

signal nav(id: String)

const ITEMS := [["team", "Equipe"], ["fleet", "Frota"], ["station", "Delegacia"], ["ranking", "Ranking"], ["cities", "Cidades"]]

func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.BG, 0))
	var h := HBoxContainer.new()
	add_child(h)
	for it in ITEMS:
		var b := UiKit.button(it[1], UiKit.PANEL, 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): nav.emit(it[0]))
		h.add_child(b)
