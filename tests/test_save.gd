extends "res://tests/test_case.gd"

const T0 := 2000000.0
const PATH := "user://test_save.json"

func _game() -> GameState:
	var gs := GameState.new(GameData.load_default(), 9)
	gs.reset_clock(T0)
	gs.open_station(1)
	gs.stations[1].add_unit("P")
	return gs

func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

func test_ida_e_volta() -> void:
	var gs := _game()
	var uid := gs.spawn_now(1, "briga_bar", T0)
	gs.dispatch(uid, {"P": 2, "V": 1}, T0)
	gs.xp = 42
	gs.reputations[1].player = 61.0
	var g2 := SaveSystem.from_dict(SaveSystem.to_dict(gs), GameData.load_default())
	assert_eq(g2.money, gs.money)
	assert_eq(g2.xp, 42)
	assert_eq(g2.level, 1)
	assert_almost(g2.reputations[1].player, 61.0)
	assert_eq(g2.stations[1].units.size(), 4)
	assert_eq(g2.active.size(), 1)
	assert_true(g2.active[0].dispatched)
	assert_eq(g2.stations[1].free_counts(int(T0)).get("P", 0), 1)
	assert_eq(g2.next_uid, gs.next_uid)

func test_arquivo() -> void:
	var gs := _game()
	SaveSystem.save(gs, PATH)
	var g2 := SaveSystem.load_or_new(GameData.load_default(), PATH)
	assert_eq(g2.money, gs.money)
	assert_true(g2.stations.has(1))

func test_corrompido_vira_novo() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{isso não é json")
	f.close()
	var g2 := SaveSystem.load_or_new(GameData.load_default(), PATH)
	assert_eq(g2.money, GameState.START_MONEY)
	assert_true(g2.stations.is_empty())

func test_missao_termina_com_app_fechado() -> void:
	var gs := _game()
	var uid := gs.spawn_now(1, "briga_bar", T0)
	gs.dispatch(uid, {"P": 3, "V": 1}, T0)
	var g2 := SaveSystem.from_dict(SaveSystem.to_dict(gs), GameData.load_default())
	var ev := g2.tick(T0 + 7200.0)
	var resolved := 0
	for e in ev:
		if e.type == "success" or e.type == "failure":
			resolved += 1
	assert_eq(resolved, 1)
	assert_eq(g2.stations[1].free_counts(int(T0 + 7200.0)).get("P", 0), 3)
