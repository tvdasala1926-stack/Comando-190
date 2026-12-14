extends "res://tests/test_case.gd"

var gs: GameState
const T0 := 1000000.0

func before_each() -> void:
	gs = GameState.new(GameData.load_default(), 123)
	gs.reset_clock(T0)

func _vila_com_equipe() -> Station:
	gs.open_station(1)
	var st: Station = gs.stations[1]
	st.units.clear()
	for c in ["P", "P", "P", "V", "V"]:
		st.add_unit(c)
	return st

func test_abrir_vila() -> void:
	assert_eq(gs.open_station(1), "")
	assert_eq(gs.money, 1000)
	assert_true(gs.stations.has(1))

func test_kit_inicial_da_vila() -> void:
	gs.open_station(1)
	var free: Dictionary = gs.stations[1].free_counts(int(T0))
	assert_eq(free.get("P", 0), 2)
	assert_eq(free.get("V", 0), 1)

func test_abrir_duas_vezes() -> void:
	gs.open_station(1)
	assert_eq(gs.open_station(1), "Delegacia já aberta")

func test_cidade2_bloqueada() -> void:
	gs.open_station(1)
	assert_true(gs.open_station(2).contains("nível 5"))

func test_expira_uma_vez() -> void:
	_vila_com_equipe()
	var uid := gs.spawn_now(1, "briga_bar", T0)
	var exp: float = gs.find_active(uid).expires_at
	var rep_before: float = gs.reputations[1].player
	var ev := gs.tick(exp + 1.0)
	assert_eq(_count(ev, "expired"), 1)
	assert_eq(_count(gs.tick(exp + 2.0), "expired"), 0)
	assert_almost(gs.reputations[1].player, rep_before - 1.0)

func test_despachada_nao_expira() -> void:
	_vila_com_equipe()
	var uid := gs.spawn_now(1, "roubo_supermercado", T0)
	assert_eq(gs.dispatch(uid, {"P": 3, "V": 2}, T0 + 40.0), "")
	var exp: float = gs.find_active(uid).expires_at
	var ev := gs.tick(exp + 1.0)
	assert_eq(_count(ev, "expired"), 0)

func test_sucesso_paga() -> void:
	_vila_com_equipe()
	var uid := gs.spawn_now(1, "briga_bar", T0)
	var money_before := gs.money
	assert_eq(gs.dispatch(uid, {"P": 3, "V": 1}, T0), "")
	var occ: Dictionary = gs.find_active(uid)
	assert_almost(occ.chance, 1.0)
	var ev := gs.tick(occ.ends_at + 0.1)
	assert_eq(_count(ev, "success"), 1)
	assert_eq(gs.money, money_before + 322)  # 280 x 1.15 (reputação inicial)
	assert_eq(gs.stations[1].free_counts(int(occ.ends_at + 1)).get("P", 0), 3)
	assert_true(gs.find_active(uid).is_empty())

func test_unidade_ocupada() -> void:
	_vila_com_equipe()
	var a := gs.spawn_now(1, "briga_bar", T0)
	var b := gs.spawn_now(1, "briga_rua", T0)
	assert_eq(gs.dispatch(a, {"P": 3, "V": 1}, T0), "")
	assert_eq(gs.dispatch(b, {"P": 1, "V": 1}, T0), "Equipe insuficiente livre")

func test_enviar_menos_que_minimo_permitido() -> void:
	_vila_com_equipe()
	var a := gs.spawn_now(1, "briga_bar", T0)
	assert_eq(gs.dispatch(a, {"P": 1, "V": 1}, T0), "")
	assert_almost(gs.find_active(a).chance, 0.75)

func test_nao_envia_vazio() -> void:
	_vila_com_equipe()
	var a := gs.spawn_now(1, "briga_bar", T0)
	assert_eq(gs.dispatch(a, {}, T0), "Escolha a equipe")

func test_nao_envia_depois_do_tempo() -> void:
	_vila_com_equipe()
	var a := gs.spawn_now(1, "briga_bar", T0)
	assert_eq(gs.dispatch(a, {"P": 2, "V": 1}, T0 + 31.0), "Tempo esgotado")

func test_dinheiro_nunca_negativo() -> void:
	gs.open_station(1)
	gs.buy_upgrade(1, "alojamento")
	for i in 50:
		gs.buy_unit(1, "P")
	assert_true(gs.money >= 0)
	assert_true(gs.buy_unit(1, "P") != "")

func test_sobe_nivel() -> void:
	var ev := gs.gain_xp(100)
	assert_eq(_count(ev, "level_up"), 1)
	assert_eq(gs.level, 2)

func test_nasce_ocorrencia_com_tempo() -> void:
	gs.open_station(1)
	var ev := gs.tick(T0 + OccurrenceSpawner.SPAWN_INTERVAL + 0.1)
	assert_eq(_count(ev, "spawned"), 1)
	assert_eq(gs.active.size(), 1)

func test_rival_rouba_quando_reputacao_zero() -> void:
	gs.money = 100000000
	gs.level = 40
	gs.open_station(2)
	gs.reputations[2].player = 0.0
	var ev := gs.tick(T0 + OccurrenceSpawner.SPAWN_INTERVAL + 0.1)
	assert_eq(_count(ev, "rival_took"), 1)

func test_app_fechado_nao_gera_punicao() -> void:
	gs.open_station(1)
	var ev := gs.tick(T0 + 3600.0)
	assert_eq(_count(ev, "spawned"), 0)
	assert_eq(_count(ev, "expired"), 0)

func _count(ev: Array, type: String) -> int:
	var n := 0
	for e in ev:
		if e.type == type:
			n += 1
	return n
