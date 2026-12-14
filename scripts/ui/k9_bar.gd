class_name K9Bar
extends PanelContainer
## Barrinha da unidade K9: enche sozinha enquanto os cães procuram.

var _label: Label
var _bar: ProgressBar

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := UiKit.style(Color(0.05, 0.09, 0.2, 0.85), 22)
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	_label = UiKit.label("K9", 20, UiKit.ACCENT)
	_label.custom_minimum_size.x = 250
	h.add_child(_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 100
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.custom_minimum_size.y = 18
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#c98a3a")
	fill.set_corner_radius_all(9)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.15)
	back.set_corner_radius_all(9)
	_bar.add_theme_stylebox_override("fill", fill)
	_bar.add_theme_stylebox_override("background", back)
	h.add_child(_bar)
	visible = false

func _process(_d: float) -> void:
	var st: Station = Game.state.stations.get(Game.current_city)
	if st == null or st.k9_rate() <= 0.0:
		visible = false
		return
	visible = true
	_bar.value = st.k9_progress
	var dots := ".".repeat(int(Time.get_ticks_msec() / 400) % 4)
	_label.text = "Cães farejando%s %d%%" % [dots, int(st.k9_progress)]
