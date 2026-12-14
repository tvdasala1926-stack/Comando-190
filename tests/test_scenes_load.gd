extends "res://tests/test_case.gd"

func _load(path: String) -> Node:
	var ps: PackedScene = load(path)
	if ps == null:
		fail("não carregou " + path)
		return null
	var n := ps.instantiate()
	if n == null:
		fail("não instanciou " + path)
	return n

func test_cenas_principais() -> void:
	for p in ["res://scenes/main.tscn", "res://scenes/city_map.tscn", "res://scenes/balloon.tscn"]:
		var n := _load(p)
		if n:
			n.free()

func test_projecao_iso() -> void:
	assert_eq(MapPainter.tile_to_world(Vector2(0, 0)), Vector2(0, 0))
	assert_eq(MapPainter.tile_to_world(Vector2(1, 0)), Vector2(64, 32))
	assert_eq(MapPainter.tile_to_world(Vector2(0, 1)), Vector2(-64, 32))

func test_estrada() -> void:
	assert_true(MapPainter.is_road(4, 7))
	assert_true(not MapPainter.is_road(5, 7))

func _game_with_units() -> Node:
	var game = Engine.get_main_loop().root.get_node("Game")
	var gs := GameState.new(game.data, 3)
	gs.reset_clock(1000.0)
	gs.open_station(1)
	for c in ["P", "P", "V"]:
		gs.stations[1].add_unit(c)
	game.state = gs
	return game

func test_ficha_minimo_70() -> void:
	var game = _game_with_units()
	var uid: int = game.state.spawn_now(1, "briga_bar", Time.get_unix_time_from_system())
	var panel = _load("res://scenes/panels/occurrence_panel.tscn")
	Engine.get_main_loop().root.add_child(panel)
	panel.open(uid)
	panel.press_minimum()
	assert_eq(panel.chance_text(), "Chance de sucesso: 70%")
	panel.queue_free()

func test_ficha_sem_equipe_mostra_chance_baixa() -> void:
	var game = _game_with_units()
	var uid: int = game.state.spawn_now(1, "briga_bar", Time.get_unix_time_from_system())
	var panel = _load("res://scenes/panels/occurrence_panel.tscn")
	Engine.get_main_loop().root.add_child(panel)
	panel.open(uid)
	assert_eq(panel.chance_text(), "Chance de sucesso: 20%")
	panel.queue_free()

func test_hud_carrega() -> void:
	for p in ["res://scenes/hud/top_bar.tscn", "res://scenes/hud/banner.tscn", "res://scenes/hud/bottom_nav.tscn"]:
		var n := _load(p)
		if n:
			n.free()
