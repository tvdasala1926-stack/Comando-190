extends "res://tests/test_case.gd"
## Câmeras, imprensa, prêmio diário, delegado e reforço entre cidades.

var gs: GameState
const T0 := 1000000.0

func before_each() -> void:
	gs = GameState.new(GameData.load_default(), 11)
	gs.reset_clock(T0)
	gs.money = 100000000
	gs.level = 40

func test_camera_da_mais_tempo() -> void:
	gs.open_station(1)
	var a := gs.find_active(gs.spawn_now(1, "briga_bar", T0))
	var base: float = a.expires_at - T0
	gs.stations[1].upgrades["cameras"] = 2
	var b := gs.find_active(gs.spawn_now(1, "briga_bar", T0))
	assert_almost(b.expires_at - T0, base * 1.2)

func test_imprensa_em_ocorrencia_grande() -> void:
	gs.open_station(1)
	var st: Station = gs.stations[1]
	for i in 20:
		st.units.append({"id": 100 + i, "code": "P", "busy_until": 0, "fatigue": 0.0, "missions": 0, "rank": 0, "captain_stays": false})
	for i in 10:
		st.units.append({"id": 200 + i, "code": "V", "busy_until": 0, "fatigue": 0.0, "missions": 0, "rank": 0, "captain_stays": false})
	var uid := gs.spawn_now(1, "briga_torcida", T0)
	var o := gs.find_active(uid)
	o.dispatched = true
	o.ends_at = T0 + 1
	o.chance = 1.0
	var rep_before: float = gs.reputations[1].player
	var ev := gs.tick(T0 + 2)
	var press := ev.filter(func(e): return e.type == "press")
	assert_eq(press.size(), 1)
	assert_true(press[0].headline.length() > 10)
	assert_true(gs.reputations[1].player > rep_before + Press.REP_BONUS - 0.01)

func test_premio_diario_sequencia() -> void:
	var day := 86400.0
	var t := day * 20000.0
	var m0 := gs.money
	assert_eq(gs.claim_daily(t).size(), 1)
	assert_eq(gs.daily.streak, 1)
	assert_eq(gs.claim_daily(t + 60).size(), 0)
	gs.claim_daily(t + day)
	assert_eq(gs.daily.streak, 2)
	gs.claim_daily(t + day * 3)
	assert_eq(gs.daily.streak, 1)
	assert_true(gs.money > m0)

func test_premio_diario_maximo_7() -> void:
	var t := 86400.0 * 20000.0
	for i in 10:
		gs.claim_daily(t + i * 86400.0)
	assert_eq(gs.daily.streak, 7)

func test_delegado_nome_e_rosto() -> void:
	gs.chief.set_name("  Silva  ")
	assert_eq(gs.chief.name, "Silva")
	gs.chief.cycle("female")
	assert_true(gs.chief.female)
	assert_true(not gs.chief.mustache)
	var back := SaveSystem.from_dict(SaveSystem.to_dict(gs), gs.data)
	assert_eq(back.chief.name, "Silva")

func test_reforco_de_outra_cidade() -> void:
	gs.open_station(1)
	gs.open_station(2)
	var uid := gs.spawn_now(1, "roubo_supermercado", T0)  # precisa 3 P e 3 V
	var offer := gs.reinforce_offer(uid, {"P": 2, "V": 1}, T0)
	assert_eq(offer.get("P", 0), 1)
	assert_eq(offer.get("V", 0), 1)
	assert_eq(gs.dispatch(uid, {"P": 2, "V": 1}, T0, offer), "")
	var o := gs.find_active(uid)
	assert_eq(o.sent.P, 3)
	assert_eq(o.borrowed.size(), 1)
	assert_eq(gs.stations[2].free_counts(int(T0) + 1).get("P", 0), 1)
	var back := SaveSystem.from_dict(SaveSystem.to_dict(gs), gs.data)
	assert_eq(back.find_active(uid).borrowed[0].city_id, 2)

func test_sem_reforco_sem_outra_cidade() -> void:
	gs.open_station(1)
	var uid := gs.spawn_now(1, "roubo_supermercado", T0)
	assert_true(gs.reinforce_offer(uid, {}, T0).is_empty())

func test_nome_da_delegacia_salva() -> void:
	gs.station_name = "1ª DP Esperança"
	var back := SaveSystem.from_dict(SaveSystem.to_dict(gs), gs.data)
	assert_eq(back.station_name, "1ª DP Esperança")
