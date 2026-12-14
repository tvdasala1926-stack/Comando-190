extends "res://tests/test_case.gd"

const T0 := 1765700000.0 - fmod(1765700000.0, 600.0) + 10.0
var gs: GameState

func before_each() -> void:
	gs = GameState.new(GameData.load_default(), 11)
	gs.reset_clock(T0)
	gs.money = 10000000
	gs.level = 30
	gs.open_station(1)
	for i in 6:
		gs.buy_unit(1, "P")

func test_flagrante_aparece_as_vezes_ao_chegar() -> void:
	var offered := 0
	for i in 40:
		var uid := gs.spawn_now(1, "briga_bar", T0)
		gs.dispatch(uid, {"P": 1}, T0)
		var o := gs.find_active(uid)
		var ev := gs.tick(T0 + (o.arrive_at - T0) + 0.01)
		gs.reset_clock(T0)
		if ev.any(func(e): return e.type == "flagrante" and e.uid == uid):
			offered += 1
		gs.active.clear()
		for u in gs.stations[1].units:
			u.busy_until = 0
			u.fatigue = 0.0
	assert_true(offered > 3 and offered < 30, "ofertas: %d" % offered)

func test_flagrante_acertado_aumenta_chance() -> void:
	var uid := gs.spawn_now(1, "briga_bar", T0)
	gs.dispatch(uid, {"P": 2, "V": 1}, T0)
	var o := gs.find_active(uid)
	o.flag = "offered"
	var before: float = o.chance
	assert_eq(gs.resolve_flagrante(uid, true), "")
	assert_almost(o.chance, minf(1.0, before + GameState.FLAGRANTE_BONUS))
	assert_eq(gs.resolve_flagrante(uid, true), "Sem flagrante")

func test_perseguicao_vencida_garante_e_paga_mais() -> void:
	gs.open_station(1)
	var uid := gs.spawn_now(1, "perseguicao", T0)
	assert_true(gs.can_chase(uid))
	gs.dispatch(uid, {"P": 1, "V": 1}, T0)
	assert_true(not gs.can_chase(uid))
	assert_eq(gs.resolve_chase(uid, true), "")
	var o := gs.find_active(uid)
	assert_almost(o.chance, 1.0)
	o.flag = "skip"
	var before := gs.money
	var ev := gs.tick(o.ends_at + 0.1)
	var s: Array = ev.filter(func(e): return e.type == "success")
	assert_eq(s.size(), 1)
	assert_true(gs.money - before >= s[0].money)

func test_briga_nao_tem_perseguicao() -> void:
	var uid := gs.spawn_now(1, "briga_bar", T0)
	assert_true(not gs.can_chase(uid))
