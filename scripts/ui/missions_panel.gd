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
	_daily_card()
	_operation_card()
	for i in dm.list.size():
		var m: Dictionary = dm.list[i]
		var done: bool = m.progress >= m.target
		var txt := "Pego" if m.claimed else ("Pegar" if done else "%d / %d" % [m.progress, m.target])
		var idx := i
		card(m.text, "Prêmio: %s + %d XP" % [UiKit.money(m.money), m.xp], txt, done and not m.claimed, func():
			Game.act(Game.state.claim_mission(idx), "coins2")
			refresh(), CardArt.new("mission", "mission"), Vector2i(mini(m.progress, m.target), m.target) if m.target <= 10 else Vector2i(-1, -1))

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
		refresh(), CardArt.new("star", "prison"))
	var ps := UiKit.style(Color("#5a2a7a"), 26, Color("#ffd447"), 3)
	ps.content_margin_left = 14
	ps.content_margin_right = 14
	ps.content_margin_top = 12
	ps.content_margin_bottom = 12
	b.get_parent().get_parent().add_theme_stylebox_override("panel", ps)

func _daily_card() -> void:
	var gs: GameState = Game.state
	var ok := gs.daily.available(Game.now(), gs.tz_seconds)
	var nxt := gs.daily.next_streak(Game.now(), gs.tz_seconds)
	var detail := "Dia %d de %d seguidos  •  %s" % [nxt, DailyBonus.MAX_STREAK, UiKit.money(DailyBonus.reward(nxt, gs.level))] if ok else "Volte amanhã: dia %d" % mini(gs.daily.streak + 1, DailyBonus.MAX_STREAK)
	card("Prêmio do dia", detail, "Pegar" if ok else "Pego", ok, func():
		var ev := Game.state.claim_daily(Game.now())
		Game.act("", "coins2")
		for e in ev:
			Game.game_event.emit(e)
		refresh(), CardArt.new("star", "mission"), Vector2i(nxt - 1 if ok else nxt, DailyBonus.MAX_STREAK))
