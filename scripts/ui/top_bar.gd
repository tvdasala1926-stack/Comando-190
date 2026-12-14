extends PanelContainer
## Barra de cima: dinheiro, nível/XP, cidade (◀ ▶), reputação e ajustes.

signal city_step(dir: int)
signal settings_pressed

var money_l: Label
var level_l: Label
var xp_bar: ProgressBar
var city_l: Label
var rep_l: Label
var _last_money := -1
var avatar: RivalFaces

func _ready() -> void:
	var bg := UiKit.style(UiKit.BG, 30)
	bg.corner_radius_top_left = 0
	bg.corner_radius_top_right = 0
	bg.content_margin_left = 14
	bg.content_margin_right = 14
	bg.content_margin_bottom = 14
	add_theme_stylebox_override("panel", bg)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	v.add_child(row1)
	# Seu delegado (toque abre os ajustes).
	var av := Button.new()
	av.flat = true
	av.custom_minimum_size = Vector2(84, 84)
	av.focus_mode = Control.FOCUS_NONE
	avatar = RivalFaces.new()
	avatar.is_player = true
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.add_child(avatar)
	avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	av.pressed.connect(func(): settings_pressed.emit())
	row1.add_child(av)
	# Dinheiro numa "pílula" com moeda.
	var mp := PanelContainer.new()
	var ms := UiKit.style(Color("#0b1530"), 30, Color("#ffcf3a", 0.6), 3)
	ms.content_margin_left = 8
	mp.add_theme_stylebox_override("panel", ms)
	mp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_child(mp)
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 8)
	mp.add_child(mh)
	var coin := CoinIcon.new(46)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mh.add_child(coin)
	money_l = UiKit.title("$ 0", 32, Color("#ffd447"))
	money_l.clip_text = true
	money_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mh.add_child(money_l)
	# Nível com estrela e barra de XP.
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", UiKit.style(Color("#0b1530"), 30, Color("#7fd6ff", 0.5), 3))
	row1.add_child(lp)
	var lh := HBoxContainer.new()
	lp.add_child(lh)
	var star := TextureRect.new()
	star.texture = UiKit.icon("star")
	star.modulate = UiKit.ACCENT
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.custom_minimum_size = Vector2(40, 40)
	lh.add_child(star)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	lh.add_child(lv)
	level_l = UiKit.title("Nível 1", 22, Color.WHITE)
	lv.add_child(level_l)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(120, 14)
	xp_bar.show_percentage = false
	var fill := UiKit.style(Color("#7fd6ff"), 7)
	fill.shadow_size = 0
	fill.content_margin_top = 0
	fill.content_margin_bottom = 0
	var back := UiKit.style(Color(1, 1, 1, 0.15), 7)
	back.shadow_size = 0
	back.content_margin_top = 0
	back.content_margin_bottom = 0
	xp_bar.add_theme_stylebox_override("fill", fill)
	xp_bar.add_theme_stylebox_override("background", back)
	lv.add_child(xp_bar)
	var gear := UiKit.button("", UiKit.CARD, 24, "gear")
	gear.custom_minimum_size = Vector2(76, 76)
	gear.pressed.connect(func(): settings_pressed.emit())
	row1.add_child(gear)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	v.add_child(row2)
	var prev := UiKit.button("", UiKit.CARD, 26, "arrowLeft")
	prev.custom_minimum_size = Vector2(76, 76)
	prev.pressed.connect(func(): city_step.emit(-1))
	row2.add_child(prev)
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", UiKit.style(Color(1, 1, 1, 0.08), 26))
	cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(cp)
	var ch := HBoxContainer.new()
	cp.add_child(ch)
	city_l = UiKit.title("", 28, Color.WHITE)
	city_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	city_l.clip_text = true
	ch.add_child(city_l)
	rep_l = UiKit.label("", 22)
	rep_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rep_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rep_l.size_flags_vertical = Control.SIZE_FILL
	ch.add_child(rep_l)
	var next := UiKit.button("", UiKit.CARD, 26, "arrowRight")
	next.custom_minimum_size = Vector2(76, 76)
	next.pressed.connect(func(): city_step.emit(1))
	row2.add_child(next)

func refresh() -> void:
	var s: GameState = Game.state
	if _last_money >= 0 and s.money > _last_money:
		var from := _last_money
		create_tween().tween_method(func(v: float): money_l.text = UiKit.money(int(v)), float(from), float(s.money), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		money_l.text = UiKit.money(s.money)
	if _last_money >= 0 and s.money > _last_money:
		money_l.pivot_offset = money_l.size / 2.0
		var tw := create_tween()
		tw.tween_property(money_l, "scale", Vector2(1.12, 1.12), 0.08)
		tw.tween_property(money_l, "scale", Vector2.ONE, 0.15)
	_last_money = s.money
	level_l.text = "Nível %d" % s.level
	if avatar:
		avatar.queue_redraw()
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
