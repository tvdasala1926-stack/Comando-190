extends PanelContainer
## Barra de baixo com os painéis de gestão.

signal nav(id: String)

const ITEMS := [["team", "Equipe", "multiplayer", "#2f6fd6"], ["fleet", "Frota", "wrench", "#1f9aa8"], ["station", "Base", "home", "#7a4fd0"], ["missions", "Missões", "target", "#e0782a"], ["ranking", "Ranking", "trophy", "#d9a21b"], ["cities", "Cidades", "menuGrid", "#2a9a55"]]

func _ready() -> void:
	var bg := UiKit.style(Color("#0b1530"), 30, Color("#4a6bb5"), 3)
	bg.corner_radius_bottom_left = 0
	bg.corner_radius_bottom_right = 0
	bg.content_margin_top = 12
	bg.content_margin_left = 10
	bg.content_margin_right = 10
	add_theme_stylebox_override("panel", bg)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	add_child(h)
	for it in ITEMS:
		var b := UiKit.button(it[1], Color(it[3]), 17, it[2])
		b.add_theme_color_override("icon_normal_color", Color.WHITE)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 40)
		b.custom_minimum_size.y = 104
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): nav.emit(it[0]))
		h.add_child(b)
