extends ManagePanel
## Melhorias da delegacia da cidade atual.

func _title() -> String:
	return "Delegacia"

func _build() -> void:
	if no_station_notice():
		return
	var st := station()
	info_l.text = "Delegacia de %s  •  Cela: %d / %d presos" % [Game.data.city(Game.current_city).name, st.prisoners.size(), st.cell_capacity(Game.data)]
	if st.cell_full(Game.data):
		info_l.text += "\nCela cheia! Pagamento cai 30%. Melhore a carceragem ou abra o presídio."
	_prison_card()
	for g in Game.data.upgrades:
		var lvl := int(st.upgrades.get(g.id, 0))
		var cost := st.upgrade_cost(g.id, Game.data)
		var detail: String = g.desc
		var txt := "Máximo"
		var ok := false
		if cost >= 0:
			ok = Game.state.money >= cost
			txt = ("Melhorar\n" if lvl > 0 else "Construir\n") + UiKit.money(cost) if ok else "Faltam\n" + UiKit.money(cost - Game.state.money)
		var id: String = g.id
		card(g.name, detail, txt, ok, func():
			Game.act(Game.state.buy_upgrade(Game.current_city, id), "coins2")
			refresh(), CardArt.new(id, "upgrade"), Vector2i(lvl, g.max_level))

func _prison_card() -> void:
	var pr: Prison = Game.state.prison
	var cost := pr.next_cost()
	var accepted := []
	for size in ["P", "M", "G", "Gig"]:
		if pr.accepts(size):
			accepted.append({"P": "pequenos", "M": "médios", "G": "grandes", "Gig": "gigantes"}[size])
	var detail := "Opcional. Recebe presos das celas e paga por cada um."
	if pr.level > 0:
		detail = "Nível %d  •  %d / %d presos  •  aceita crimes %s" % [pr.level, pr.inmates.size(), pr.capacity(), ", ".join(accepted)]
	var txt := "Máximo"
	var ok := false
	if cost >= 0:
		if Game.state.level < Prison.UNLOCK_LEVEL:
			txt = "Nível %d" % Prison.UNLOCK_LEVEL
		else:
			ok = Game.state.money >= cost
			txt = ("Melhorar " if pr.level > 0 else "Abrir\n") + UiKit.money(cost) if ok else "Faltam\n" + UiKit.money(cost - Game.state.money)
	card("Presídio", detail, txt, ok, func():
		Game.act(Game.state.buy_prison(), "unlock")
		refresh(), CardArt.new("presidio", "prison"), Vector2i(pr.level, Prison.COSTS.size()))
