extends UnitsPanel
## Equipe: escolha de capitão, contratação e lista de policiais com patente e cansaço.

func _init() -> void:
	kind = "police"

func _title() -> String:
	return "Equipe"

func _build() -> void:
	var st := station()
	if st != null:
		for id in st.pending_captains.duplicate():
			_captain_card(st, id)
	super._build()
	if st == null:
		return
	list.add_child(UiKit.label("Seus policiais", 28, UiKit.ACCENT))
	var now := int(Game.now())
	for u in st.units:
		if Game.data.unit(u.code).kind != "police":
			continue
		_unit_row(u, now)

func _captain_card(st: Station, id: int) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.style(Color("#8a6a00"), 24))
	list.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	var l := UiKit.label("Novo Capitão! Para onde ele vai?", 26)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var h := HBoxContainer.new()
	v.add_child(h)
	var t := UiKit.button("Força Tática", UiKit.BAD, 22)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.pressed.connect(func(): Game.act(Game.state.choose_captain(Game.current_city, id, true), "level_up"); refresh())
	h.add_child(t)
	var n := UiKit.button("Fica na patrulha (+5%)", UiKit.BLUE, 22)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.pressed.connect(func(): Game.act(Game.state.choose_captain(Game.current_city, id, false), "level_up"); refresh())
	h.add_child(n)

func _unit_row(u: Dictionary, now: int) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.style(UiKit.CARD, 20))
	list.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var medal := TextureRect.new()
	medal.texture = UiKit.icon("medal1" if u.rank >= 2 else "medal2")
	medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	medal.custom_minimum_size = Vector2(44, 44)
	medal.modulate = [Color(0.6, 0.6, 0.6), Color("#cd7f32"), Color("#c0c0c0"), UiKit.ACCENT][u.rank]
	h.add_child(medal)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tv)
	var name := "%s %s #%d" % [Station.RANKS[u.rank], Game.data.unit(u.code).name, u.id]
	tv.add_child(UiKit.label(name, 22))
	var status := "Em missão" if u.busy_until > now else ("Exausto" if u.fatigue >= Station.EXHAUSTED else ("Cansado" if u.fatigue >= Station.TIRED else "Pronto"))
	var nxt := ""
	if u.rank < Station.RANKS.size() - 1:
		nxt = "  •  %d/%d missões" % [u.missions, Station.RANK_AT[u.rank + 1]]
	tv.add_child(UiKit.label(status + nxt, 18, Color(1, 1, 1, 0.65)))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(130, 16)
	bar.show_percentage = false
	bar.max_value = 100
	bar.value = u.fatigue
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var col := UiKit.OK if u.fatigue < 40 else (UiKit.ACCENT if u.fatigue < Station.TIRED else UiKit.BAD)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(8)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.35)
	back.set_corner_radius_all(8)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	var bv := VBoxContainer.new()
	bv.add_child(UiKit.label("Cansaço", 16, Color(1, 1, 1, 0.6)))
	bv.add_child(bar)
	h.add_child(bv)
