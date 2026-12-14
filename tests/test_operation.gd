extends "res://tests/test_case.gd"

const T0 := 1765700000.0
var gs: GameState

func before_each() -> void:
	gs = GameState.new(GameData.load_default(), 5)
	gs.reset_clock(T0)
	gs.money = 999999999
	gs.level = 30
	gs.open_station(1)
	gs.open_station(2)
	for i in 4:
		gs.buy_unit(1, "P")
		gs.buy_unit(2, "P")

func test_junta_unidades_de_varias_cidades() -> void:
	assert_eq(gs.launch_operation(T0), "")
	assert_true(gs.operation.units.has(1) and gs.operation.units.has(2))
	assert_eq(gs.stations[1].free_counts(int(T0)).get("P", 0), 0)
	assert_true(gs.operation.chance < 0.5)
	assert_eq(gs.launch_operation(T0 + 1), "Operação em andamento")

func test_termina_e_paga_uma_vez_por_semana() -> void:
	gs.launch_operation(T0)
	gs.operation.chance = 1.0
	var before := gs.money
	var ev := gs.tick(T0 + Operation.DURATION + 1)
	assert_true(ev.any(func(e): return e.type == "operation" and e.success))
	assert_eq(gs.money - before >= Operation.reward(30).money, true)
	assert_eq(gs.launch_operation(T0 + Operation.DURATION + 2), "Já feita esta semana")
	gs.reset_clock(T0 + 8 * 86400.0)
	gs.tick(T0 + 8 * 86400.0 + 1)
	assert_eq(gs.operation.status, "ready")

func test_nivel_minimo() -> void:
	gs.level = 5
	assert_eq(gs.launch_operation(T0), "Precisa do nível %d" % Operation.UNLOCK_LEVEL)

func test_salva() -> void:
	gs.launch_operation(T0)
	var g2 := SaveSystem.from_dict(JSON.parse_string(JSON.stringify(SaveSystem.to_dict(gs))), gs.data)
	assert_eq(g2.operation.status, "running")
	assert_eq(g2.operation.units.keys().size(), 2)
