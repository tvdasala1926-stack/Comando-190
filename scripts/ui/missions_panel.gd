class_name MissionsPanel
extends ManagePanel
## Missões do dia, com barra de progresso e botão Pegar.

func _title() -> String:
	return "Missões do dia"

func _build() -> void:
	var dm: DailyMissions = Game.state.missions
	dm.ensure(Game.now(), Game.state.level)
	info_l.text = "Novas missões todo dia."
	var ev := Game.state.event_in(Game.current_city, Game.now())
	if not ev.is_empty():
		info_l.text += "\nAgora: %s em %s! Ocorrências pagam 50%% a mais." % [ev.name, Game.data.city(Game.current_city).name]
	info_l.text += "\nAgora é %s." % ("noite: mais brigas e assaltos" if DayCycle.is_night(Game.now()) else "dia")
	for i in dm.list.size():
		var m: Dictionary = dm.list[i]
		var done: bool = m.progress >= m.target
		var txt := "Pego" if m.claimed else ("Pegar" if done else "%d / %d" % [m.progress, m.target])
		var idx := i
		card(m.text, "Prêmio: %s + %d XP" % [UiKit.money(m.money), m.xp], txt, done and not m.claimed, func():
			Game.act(Game.state.claim_mission(idx), "coins2")
			refresh())
