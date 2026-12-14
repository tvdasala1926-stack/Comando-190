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
	_operation_card()
	for i in dm.list.size():
		var m: Dictionary = dm.list[i]
		var done: bool = m.progress >= m.target
		var txt := "Pego" if m.claimed else ("Pegar" if done else "%d / %d" % [m.progress, m.target])
		var idx := i
		card(m.text, "Prêmio: %s + %d XP" % [UiKit.money(m.money), m.xp], txt, done and not m.claimed, func():
			Game.act(Game.state.claim_mission(idx), "coins2")
			refresh())

func _operation_card() -> void:
	var gs: GameState = Game.state
	var op: Operation = gs.operation
	op.ensure(Game.now())
	var req := Operation.required(gs.level)
	var plan := gs.operation_plan(Game.now())
	var need := []
	for c in req:
		need.append("%s %d/%d" % [Game.data.unit(c).name, plan.get(c, 0), req[c]])
	var rw := Operation.reward(gs.level)
	var detail := "Junta policiais de TODAS as suas cidades. Precisa: %s.  Prêmio: %s" % [", ".join(need), UiKit.money(rw.money)]
	var txt := ""
	var ok := false
	if gs.level < Operation.UNLOCK_LEVEL:
		txt = "Nível %d" % Operation.UNLOCK_LEVEL
	elif op.status == "running":
		txt = "Em andamento %ds" % int(maxf(0.0, op.ends_at - Game.now()))
	elif op.status == "done":
		txt = "Feita! Volta semana que vem"
	else:
		var ch := DispatchRules.success_chance(req, plan)
		txt = "Lançar (%d%%)" % int(round(ch * 100))
		ok = true
	var b := card("Operação da semana: %s" % op.name(), detail, txt, ok, func():
		Game.act(Game.state.launch_operation(Game.now()), "siren")
		refresh())
	b.get_parent().get_parent().add_theme_stylebox_override("panel", UiKit.style(Color("#5a2a7a"), 24))
