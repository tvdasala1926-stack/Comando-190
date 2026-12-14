extends "res://tests/test_case.gd"

const PANELS := ["team", "fleet", "station", "cities", "ranking"]

func _game(money: int) -> Node:
	var game = Engine.get_main_loop().root.get_node("Game")
	var gs := GameState.new(game.data, 11)
	gs.reset_clock(Time.get_unix_time_from_system())
	gs.open_station(1)
	gs.money = money
	game.state = gs
	game.current_city = 1
	return game

func _panel(id: String) -> Node:
	var ps: PackedScene = load("res://scenes/panels/%s_panel.tscn" % id)
	if ps == null:
		fail("sem painel " + id)
		return null
	var p := ps.instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func test_todos_abrem() -> void:
	_game(1000)
	for id in PANELS:
		var p := _panel(id)
		if p:
			p.open()
			assert_true(p.visible, id)
			p.queue_free()

func test_equipe_sem_dinheiro() -> void:
	_game(0)
	var p := _panel("team")
	if p == null:
		return
	p.open()
	var b: Button = p.buy_buttons["P"]
	assert_true(b.disabled, "botão deveria estar desativado")
	assert_eq(b.text, "Dinheiro insuficiente")
	p.queue_free()

func test_comprar_pela_tela() -> void:
	var game = _game(5000)
	var p := _panel("team")
	if p == null:
		return
	p.open()
	p.buy_buttons["P"].pressed.emit()
	assert_eq(game.state.money, 4700)
	assert_eq(game.state.stations[1].count_code("P"), 3)
	p.queue_free()

func test_cidades_abre_e_vai() -> void:
	var game = _game(20000)
	game.state.level = 5
	var p := _panel("cities")
	if p == null:
		return
	p.open()
	p.action_buttons[2].pressed.emit()
	assert_true(game.state.stations.has(2))
	assert_eq(game.current_city, 2)
	p.queue_free()

func test_partida_curta_da_lucro() -> void:
	var game = _game(5000)
	var gs: GameState = game.state
	var t := Time.get_unix_time_from_system()
	gs.buy_unit(1, "P")
	var uid := gs.spawn_now(1, "briga_bar", t)
	var before := gs.money
	assert_eq(gs.dispatch(uid, {"P": 3, "V": 1}, t), "")
	gs.tick(gs.find_active(uid).ends_at + 0.5)
	assert_true(gs.money > before, "dinheiro %d não passou de %d" % [gs.money, before])
