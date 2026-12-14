extends "res://tests/test_case.gd"

func test_plano_de_avisos() -> void:
	var N = load("res://scripts/autoload/notifier.gd")
	var gs := GameState.new(GameData.load_default(), 1)
	assert_eq(N.plan(gs, 1000.0), [])
	gs.money = 100000
	gs.open_station(1)
	gs.stations[1].units[0].busy_until = 1200
	var p: Array = N.plan(gs, 1000.0)
	var ids := p.map(func(n): return n.id)
	assert_true(ids.has(1) and ids.has(2) and not ids.has(3))
	assert_eq(p[0].delay, 200)
	gs.stations[1].upgrades["central"] = 1
	assert_true(N.plan(gs, 1000.0).map(func(n): return n.id).has(3))
