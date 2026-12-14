extends PanelContainer
## Barra de cima: dinheiro, nível/XP, cidade (◀ ▶) e reputação.

signal city_step(dir: int)

var money_l: Label
var level_l: Label
var xp_bar: ProgressBar
var city_l: Label
var rep_l: Label

func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.BG, 0))
	var v := VBoxContainer.new()
	add_child(v)
	var row1 := HBoxContainer.new()
	v.add_child(row1)
	money_l = UiKit.label("$ 0", 34, UiKit.ACCENT)
	money_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(money_l)
	var lv := VBoxContainer.new()
	row1.add_child(lv)
	level_l = UiKit.label("Nível 1", 24)
	level_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lv.add_child(level_l)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(200, 14)
	xp_bar.show_percentage = false
	xp_bar.add_theme_stylebox_override("fill", UiKit.style(UiKit.ACCENT, 6))
	xp_bar.add_theme_stylebox_override("background", UiKit.style(Color(1, 1, 1, 0.15), 6))
	lv.add_child(xp_bar)
	var row2 := HBoxContainer.new()
	v.add_child(row2)
	var prev := UiKit.button("◀", UiKit.PANEL)
	prev.pressed.connect(func(): city_step.emit(-1))
	row2.add_child(prev)
	city_l = UiKit.label("", 28)
	city_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	city_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row2.add_child(city_l)
	var next := UiKit.button("▶", UiKit.PANEL)
	next.pressed.connect(func(): city_step.emit(1))
	row2.add_child(next)
	rep_l = UiKit.label("", 24)
	rep_l.custom_minimum_size.x = 150
	rep_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row2.add_child(rep_l)

func refresh() -> void:
	var s: GameState = Game.state
	money_l.text = UiKit.money(s.money)
	level_l.text = "Nível %d" % s.level
	xp_bar.max_value = Progression.xp_to_next(s.level)
	xp_bar.value = s.xp
	city_l.text = Game.data.city(Game.current_city).name
	var rep: CityReputation = s.reputations.get(Game.current_city)
	if rep == null:
		rep_l.text = "Sem delegacia"
		rep_l.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	else:
		rep_l.text = "Rep %d" % int(round(rep.player))
		var c := UiKit.OK if rep.player >= 60 else (UiKit.ACCENT if rep.player >= 20 else UiKit.BAD)
		rep_l.add_theme_color_override("font_color", c)
