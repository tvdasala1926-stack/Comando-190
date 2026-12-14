extends "res://tests/test_case.gd"

const T0 := 1765700000.0 - fmod(1765700000.0, 600.0) + 10.0
var gs: GameState

func before_each() -> void:
	gs = GameState.new(GameData.load_default(), 7)
	gs.reset_clock(T0)
	gs.money = 10000000
	gs.level = 30
	gs.open_station(1)

func test_cao_precisa_canil_e_vaga() -> void:
	var st: Station = gs.stations[1]
	assert_eq(st.can_buy("K9", gs.money, 30, gs.data), "Precisa de Canil K9")
	st.upgrades["canil"] = 1
	assert_eq(gs.buy_unit(1, "K9"), "")
	assert_eq(gs.buy_unit(1, "K9"), "")
	assert_eq(st.can_buy("K9", gs.money, 30, gs.data), "Sem vaga no canil")

func test_sem_dupla_nao_procura() -> void:
	var st: Station = gs.stations[1]
	st.upgrades["canil"] = 1
	gs.buy_unit(1, "K9")
	assert_almost(st.k9_rate(), 0.0)
	gs.buy_unit(1, "Ad")
	assert_true(st.k9_rate() > 0.0)

func test_canil_melhor_procura_mais_rapido() -> void:
	var st: Station = gs.stations[1]
	st.upgrades["canil"] = 1
	gs.buy_unit(1, "K9")
	gs.buy_unit(1, "Ad")
	var r1 := st.k9_rate()
	st.upgrades["canil"] = 3
	assert_true(st.k9_rate() > r1)

func test_barra_enche_e_acha() -> void:
	var st: Station = gs.stations[1]
	st.upgrades["canil"] = 5
	for i in 3:
		gs.buy_unit(1, "K9")
		gs.buy_unit(1, "Ad")
	var found := []
	var t := T0
	for i in 400:
		t += 5.0
		for e in gs.tick(t):
			if e.type == "k9_found" or e.get("k9", false):
				found.append(e)
	assert_true(found.size() >= 2, "achados: %d" % found.size())
	assert_true(st.k9_progress < 100.0)

func test_salva_progresso() -> void:
	gs.stations[1].k9_progress = 42.0
	var s2 := Station.from_dict(JSON.parse_string(JSON.stringify(gs.stations[1].to_dict())))
	assert_almost(s2.k9_progress, 42.0)
