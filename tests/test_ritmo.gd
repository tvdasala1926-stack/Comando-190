extends "res://tests/test_case.gd"
## Ritmo: no máximo 2 ocorrências esperando por cidade; recompensas maiores.

var gs: GameState
const T0 := 1000000.0

func before_each() -> void:
	gs = GameState.new(GameData.load_default(), 7)
	gs.reset_clock(T0)

func test_no_maximo_duas_esperando() -> void:
	gs.open_station(1)
	var t := T0
	for i in 40:
		t += 5.0
		gs.tick(t)
		var waiting := 0
		for o in gs.active:
			if o.city_id == 1 and not o.dispatched:
				waiting += 1
		assert_true(waiting <= 2, "esperando=%d" % waiting)

func test_ocorrencia_pequena_paga_pelo_menos_100() -> void:
	for o in gs.data.occurrences:
		assert_true(o.reward_money >= 100, "%s paga %d" % [o.id, o.reward_money])

func test_intervalo_mais_calmo() -> void:
	assert_true(OccurrenceSpawner.SPAWN_INTERVAL >= 20.0)
