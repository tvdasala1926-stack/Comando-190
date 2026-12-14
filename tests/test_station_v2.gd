extends "res://tests/test_case.gd"

var data: GameData
var st: Station

func before_each() -> void:
	data = GameData.load_default()
	st = Station.new(1)

func test_reserva_devolve_ids_e_soma_cansaco() -> void:
	st.add_unit("P")
	st.add_unit("P")
	st.add_unit("V")
	var ids: Array = st.reserve({"P": 1, "V": 1}, 200, 100, "G")
	assert_eq(ids.size(), 2)
	assert_eq(st.unit_by_id(ids[0]).fatigue, 30.0)

func test_escolhe_menos_cansado_e_ignora_exausto() -> void:
	st.add_unit("P")
	st.add_unit("P")
	st.units[0].fatigue = 100.0
	assert_eq(st.free_counts(0).get("P", 0), 1)
	var ids: Array = st.reserve({"P": 1}, 50, 0, "P")
	assert_eq(ids, [2])
	assert_true(st.reserve({"P": 1}, 50, 0, "P").is_empty())

func test_descanso_depende_do_alojamento() -> void:
	st.add_unit("P")
	st.units[0].fatigue = 50.0
	st.rest(10.0, 0)
	assert_almost(st.units[0].fatigue, 46.0)
	st.upgrades["alojamento"] = 2
	st.rest(10.0, 0)
	assert_almost(st.units[0].fatigue, 38.0)

func test_ocupado_nao_descansa() -> void:
	st.add_unit("P")
	st.units[0].fatigue = 50.0
	st.units[0].busy_until = 100
	st.rest(10.0, 50)
	assert_almost(st.units[0].fatigue, 50.0)

func test_algum_cansado() -> void:
	st.add_unit("P")
	st.add_unit("P")
	st.units[1].fatigue = 75.0
	assert_true(st.any_tired([1, 2]))
	assert_true(not st.any_tired([1]))

func test_patentes_e_escolha_de_capitao() -> void:
	st.add_unit("P")
	var ev: Array = []
	for i in 15:
		ev.append_array(st.complete_mission([1], data))
	assert_eq(st.units[0].rank, 3)
	assert_eq(Station.RANKS[st.units[0].rank], "Capitão")
	assert_eq(st.pending_captains, [1])
	var kinds := ev.map(func(e): return e.type)
	assert_eq(kinds.count("promoted"), 3)
	st.choose_captain(1, true)
	assert_eq(st.units[0].code, "T")
	assert_eq(st.pending_captains, [])

func test_capitao_fica_na_patrulha() -> void:
	st.add_unit("P")
	st.units[0].missions = 14
	st.units[0].rank = 2
	st.complete_mission([1], data)
	st.choose_captain(1, false)
	assert_eq(st.units[0].code, "P")
	assert_true(st.units[0].captain_stays)

func test_bonus_de_patente() -> void:
	st.add_unit("P")
	st.add_unit("P")
	st.units[0].rank = 2
	st.units[1].rank = 3
	st.units[1].captain_stays = true
	assert_almost(st.rank_bonus([1, 2]), 0.06 + 0.09 + 0.05)

func test_veiculo_nao_ganha_patente() -> void:
	st.add_unit("V")
	for i in 5:
		st.complete_mission([1], data)
	assert_eq(st.units[0].rank, 0)

func test_cela() -> void:
	assert_eq(st.cell_capacity(data), 4)
	st.upgrades["carceragem"] = 1
	assert_eq(st.cell_capacity(data), 6)
	assert_eq(st.add_prisoners("G", 2, data), 2)
	assert_eq(st.add_prisoners("M", 9, data), 4)
	assert_true(st.cell_full(data))

func test_salva_campos_novos() -> void:
	st.add_unit("P")
	st.units[0].fatigue = 33.0
	st.units[0].rank = 2
	st.units[0].missions = 9
	st.prisoners = ["M", "G"]
	st.pending_captains = [1]
	var s2 := Station.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	assert_almost(s2.units[0].fatigue, 33.0)
	assert_eq(s2.units[0].rank, 2)
	assert_eq(s2.units[0].missions, 9)
	assert_eq(s2.prisoners, ["M", "G"])
	assert_eq(s2.pending_captains, [1])

func test_tatica_precisa_academia() -> void:
	assert_eq(st.can_buy("T", 999999, 99, data), "Precisa de Academia")
