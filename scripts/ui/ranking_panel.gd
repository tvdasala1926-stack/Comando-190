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
		p.add_theme_stylebox_override("panel", UiKit.style(Color("#2f5fb3") if r.is_player else UiKit.BG, 18))
		list.add_child(p)
		var h := HBoxContainer.new()
		p.add_child(h)
		h.add_child(UiKit.label("%dº" % pos, 30, UiKit.ACCENT))
		var n := UiKit.label(r.name, 26)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		h.add_child(UiKit.label("Rep %d" % int(round(r.rep)), 26))
		pos += 1
