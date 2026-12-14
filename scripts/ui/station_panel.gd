extends ManagePanel
## Melhorias da delegacia da cidade atual.

func _title() -> String:
	return "Delegacia"

func _build() -> void:
	if no_station_notice():
		return
	var st := station()
	info_l.text = "Delegacia de %s" % Game.data.city(Game.current_city).name
	for g in Game.data.upgrades:
		var lvl := int(st.upgrades.get(g.id, 0))
		var cost := st.upgrade_cost(g.id, Game.data)
		var detail := "%s  •  nível %d / %d" % [g.desc, lvl, g.max_level]
		var txt := "Máximo"
		var ok := false
		if cost >= 0:
			ok = Game.state.money >= cost
			txt = ("Melhorar " if lvl > 0 else "Construir ") + UiKit.money(cost) if ok else "Faltam " + UiKit.money(cost - Game.state.money)
		var id: String = g.id
		card(g.name, detail, txt, ok, func():
			Game.act(Game.state.buy_upgrade(Game.current_city, id), "coins2")
			refresh())
