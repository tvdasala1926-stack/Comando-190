extends "res://tests/test_case.gd"

const T0 := 1765700000.0 - fmod(1765700000.0, 600.0) + 10.0   # começo do dia no ciclo
var gs: GameState

func before_each() -> void:
	gs = GameState.new(GameData.load_default(), 42)
	gs.reset_clock(T0)
	gs.money = 100000
	gs.level = 30
	gs.open_station(1)

func _resolve_all(at: float) -> Array:
	return gs.tick(at)

func test_trote_descoberto_paga() -> void:
	var uid := gs.spawn_now(1, "briga_bar", T0, true)
	var before := gs.money
	var ev := gs.mark_prank(uid)
	assert_eq(ev[0].type, "prank_spotted")
	assert_true(gs.money > before)
	assert_true(gs.find_active(uid).is_empty())

func test_errar_trote_tira_reputacao() -> void:
	var uid := gs.spawn_now(1, "briga_bar", T0, false)
	var rep: float = gs.reputations[1].player
	var ev := gs.mark_prank(uid)
	assert_eq(ev[0].type, "prank_wrong")
	assert_true(gs.reputations[1].player < rep)

func test_trote_ignorado_sem_punicao() -> void:
	gs.spawn_now(1, "briga_bar", T0, true)
	var rep: float = gs.reputations[1].player
	gs.tick(T0 + 31)
	assert_almost(gs.reputations[1].player, rep)

func test_equipe_em_trote_volta_sem_nada() -> void:
	var uid := gs.spawn_now(1, "carro_mal_estacionado", T0, true)
	assert_eq(gs.dispatch(uid, {"P": 1, "V": 1}, T0), "")
	var before := gs.money
	var ev := gs.tick(T0 + 20)
	assert_true(ev.any(func(e): return e.type == "prank_wasted"))
	assert_eq(gs.money, before)

func test_ligacao_tem_texto() -> void:
	var uid := gs.spawn_now(1, "briga_bar", T0)
	assert_true(str(gs.find_active(uid).call).length() > 10)

func test_sucesso_conta_missao_e_cela() -> void:
	var uid := gs.spawn_now(1, "briga_bar", T0)
	gs.dispatch(uid, {"P": 2, "V": 1}, T0)
	var o := gs.find_active(uid)
	o.chance = 1.0
	gs.tick(T0 + 11)
	var st: Station = gs.stations[1]
	var total := 0
	for u in st.units:
		total += u.missions
	assert_eq(total, 2)
	var tired := st.units.filter(func(u): return u.fatigue > 0.0)
	assert_eq(tired.size(), 2)

func test_patente_aumenta_chance() -> void:
	var st: Station = gs.stations[1]
	for u in st.units:
		u.rank = 3
	var uid := gs.spawn_now(1, "briga_bar", T0)
	gs.dispatch(uid, {"P": 2, "V": 1}, T0)
	assert_true(gs.find_active(uid).chance > 0.7)

func test_cansado_demora_mais() -> void:
	var st: Station = gs.stations[1]
	for u in st.units:
		u.fatigue = 80.0
	var uid := gs.spawn_now(1, "carro_mal_estacionado", T0)
	gs.dispatch(uid, {"P": 1, "V": 1}, T0)
	assert_almost(gs.find_active(uid).ends_at - T0, 10.0 * GameState.TIRED_SLOWDOWN)

func test_central_atende_sozinha() -> void:
	gs.stations[1].upgrades["central"] = 1
	var uid := gs.spawn_now(1, "carro_mal_estacionado", T0)
	var ev := gs.tick(T0 + 1)
	assert_true(gs.find_active(uid).dispatched)
	assert_true(ev.any(func(e): return e.type == "auto"))

func test_renda_offline_com_central() -> void:
	assert_eq(gs.offline_income(3600.0), 0)
	gs.stations[1].upgrades["central"] = 2
	assert_true(gs.offline_income(3600.0) > 0)
	gs.tick(T0 + 1)
	var before := gs.money
	var ev := gs.tick(T0 + 1 + 3600)
	assert_true(ev.any(func(e): return e.type == "offline"))
	assert_true(gs.money > before)

func test_comprar_presidio() -> void:
	gs.level = 1
	assert_eq(gs.buy_prison(), "Precisa do nível %d" % Prison.UNLOCK_LEVEL)
	gs.level = 30
	assert_eq(gs.buy_prison(), "")
	assert_eq(gs.prison.level, 1)

func test_capitao_escolhe() -> void:
	var st: Station = gs.stations[1]
	st.pending_captains = [1]
	st.units[0].rank = 3
	assert_eq(gs.choose_captain(1, 1, true), "")
	assert_eq(st.units[0].code, "T")

func test_missao_do_dia_paga() -> void:
	gs.tick(T0 + 1)
	assert_eq(gs.missions.list.size(), 3)
	assert_eq(gs.claim_mission(0), "Missão não concluída")
	gs.missions.list[0].progress = gs.missions.list[0].target
	var before := gs.money
	assert_eq(gs.claim_mission(0), "")
	assert_true(gs.money > before)

func test_salva_e_carrega_v2() -> void:
	gs.prison.level = 2
	gs.tutorial_step = 3
	gs.events[1] = {"id": "carnaval", "until": T0 + 50}
	var uid := gs.spawn_now(1, "briga_bar", T0, true)
	gs.tick(T0 + 1)
	var g2 := SaveSystem.from_dict(JSON.parse_string(JSON.stringify(SaveSystem.to_dict(gs))), gs.data)
	assert_eq(g2.prison.level, 2)
	assert_eq(g2.tutorial_step, 3)
	assert_eq(g2.events[1].id, "carnaval")
	assert_eq(g2.find_active(uid).prank, true)
	assert_eq(g2.missions.list.size(), 3)

func test_save_antigo_pula_tutorial() -> void:
	var d := SaveSystem.to_dict(gs)
	d.version = 1
	d.erase("tutorial_step")
	assert_eq(SaveSystem.from_dict(d, gs.data).tutorial_step, 99)

func test_cadeia_gera_nova_ocorrencia() -> void:
	gs.open_station(1)
	var found := false
	for i in 40:
		var uid := gs.spawn_now(1, "briga_bar", T0)
		gs.find_active(uid).dispatched = true
		gs.find_active(uid).ends_at = T0
		gs.find_active(uid).chance = 1.0
		var ev := gs.tick(T0 + 0.1)
		gs.reset_clock(T0)
		if ev.any(func(e): return e.get("chain", false)):
			found = true
			break
	assert_true(found)

func test_evento_aumenta_frequencia() -> void:
	gs.events[1] = {"id": "carnaval", "until": T0 + 1000}
	assert_eq(gs.event_in(1, T0).id, "carnaval")
	assert_true(gs.event_in(1, T0 + 2000).is_empty())
