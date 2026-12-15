extends ManagePanel
## As 5 cidades: abrir delegacia ou ir até ela.

signal city_chosen(city_id: int)
signal gate_started(uid: int)

var action_buttons := {}

func _title() -> String:
	return "Cidades"

func _build() -> void:
	action_buttons.clear()
	var s: GameState = Game.state
	info_l.text = "Bem-vindo, chefe! Abra sua primeira delegacia para começar." if s.stations.is_empty() else "Expanda sua força pelas cidades."
	for c in Game.data.cities:
		var id: int = c.id
		var rivals := "sem concorrência" if c.rivals.is_empty() else "%d delegacia(s) rival(is)" % c.rivals.size()
		if s.stations.has(id):
			var rep := int(round(s.reputations[id].player))
			action_buttons[id] = card(c.name, "Sua delegacia  •  Rep %d  •  %s" % [rep, rivals], "Ir", true, func(): _go(id), CardArt.new("city%d" % id, "city"))
		else:
			var why := ""
			if s.level >= c.unlock_level and not s.gate_done(id):
				_gate_card(c)
				continue
			if s.level < c.unlock_level:
				why = "Nível %d" % c.unlock_level
			elif s.money < c.unlock_cost:
				why = "Faltam " + UiKit.money(c.unlock_cost - s.money)
			var detail := "Abrir: %s  •  nível %d  •  %s" % [UiKit.money(c.unlock_cost), c.unlock_level, rivals]
			action_buttons[id] = card(c.name, detail, "Abrir delegacia" if why == "" else why, why == "", func(): _open_city(id), CardArt.new("city%d" % id, "city"))

func _gate_card(c: Dictionary) -> void:
	var s: GameState = Game.state
	var id: int = c.id
	var occ := s.gate_occ(id)
	var parts: Array = []
	for code in occ.required:
		parts.append("%d %s" % [int(occ.required[code]), Game.data.unit(code).get("name", code)])
	var detail := "MISSÃO ESPECIAL: %s\nPrecisa: %s  •  3 min" % [occ.name, ", ".join(parts)]
	var g := s.active_gate()
	if not g.is_empty() and int(g.gate) == id:
		action_buttons[id] = card(c.name, detail, "Ver missão", true, func(): _see_gate(int(g.uid)), CardArt.new("city%d" % id, "city"))
	elif not g.is_empty():
		action_buttons[id] = card(c.name, detail, "Outra missão ativa", false, func(): pass, CardArt.new("city%d" % id, "city"))
	else:
		action_buttons[id] = card(c.name, detail, "Começar missão", true, func(): _start_gate(id), CardArt.new("city%d" % id, "city"))

func _start_gate(id: int) -> void:
	if Game.act(Game.state.start_gate(id, Game.now()), "siren") == "":
		_see_gate(int(Game.state.active_gate().uid))

func _see_gate(uid: int) -> void:
	visible = false
	gate_started.emit(uid)

func _open_city(id: int) -> void:
	if Game.act(Game.state.open_station(id), "unlock") == "":
		_go(id)

func _go(id: int) -> void:
	Game.current_city = id
	visible = false
	city_chosen.emit(id)
