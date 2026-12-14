extends ManagePanel
## Ranking de reputação da cidade atual.

func _title() -> String:
	return "Ranking"

func _build() -> void:
	var rep: CityReputation = Game.state.reputations.get(Game.current_city)
	var city := Game.data.city(Game.current_city)
	if rep == null:
		info_l.text = "Abra uma delegacia em %s para entrar no ranking." % city.name
		return
	info_l.text = "%s — quem atende mais, manda na cidade." % city.name
	if rep.rivals.is_empty():
		info_l.text += "\nAqui ainda não há concorrência."
	var pos := 1
	for r in rep.ranking():
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UiKit.style(Color("#2f5fb3") if r.is_player else UiKit.CARD, 24))
		list.add_child(p)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		p.add_child(h)
		var pl := UiKit.label("%dº" % pos, 30, UiKit.ACCENT)
		pl.custom_minimum_size.x = 50
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(pl)
		var face := RivalFaces.new()
		face.rival = r.name
		face.is_player = r.is_player
		h.add_child(face)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tv)
		tv.add_child(UiKit.label(Game.state.station_name if r.is_player and Game.state.station_name != "" else r.name, 24))
		tv.add_child(UiKit.label((Game.state.chief.name + " (você)") if r.is_player else RivalFaces.chief(r.name), 19, Color(1, 1, 1, 0.65)))
		h.add_child(UiKit.label("Rep %d" % int(round(r.rep)), 26))
		pos += 1
