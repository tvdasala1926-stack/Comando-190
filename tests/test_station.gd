extends "res://tests/test_case.gd"

var data: GameData
var st: Station

func before_each() -> void:
	data = GameData.load_default()
	st = Station.new(1)

func test_capacidade_base() -> void:
	assert_eq(st.police_capacity(data), 4)
	assert_eq(st.vehicle_capacity(data), 2)

func test_capacidade_alojamento() -> void:
	st.apply_upgrade("alojamento")
	st.apply_upgrade("alojamento")
	assert_eq(st.police_capacity(data), 12)

func test_precisa_heliponto() -> void:
	assert_eq(st.can_buy("H", 10000000, 50, data), "Precisa de Heliponto")

func test_precisa_hangar() -> void:
	assert_eq(st.can_buy("A", 10000000, 50, data), "Precisa de Hangar")

func test_precisa_nivel() -> void:
	assert_eq(st.can_buy("T", 10000000, 1, data), "Precisa do nível 10")

func test_sem_dinheiro() -> void:
	assert_eq(st.can_buy("P", 10, 1, data), "Dinheiro insuficiente")

func test_sem_vaga_alojamento() -> void:
	for i in 4:
		st.add_unit("P")
	assert_eq(st.can_buy("P", 100000, 1, data), "Sem vaga no alojamento")

func test_sem_vaga_garagem() -> void:
	st.add_unit("V")
	st.add_unit("M")
	assert_eq(st.can_buy("V", 100000, 1, data), "Sem vaga na garagem")

func test_pode_comprar() -> void:
	assert_eq(st.can_buy("P", 1000, 1, data), "")

func test_reserva_e_libera() -> void:
	st.add_unit("P")
	st.add_unit("P")
	st.add_unit("V")
	assert_true(st.reserve({"P": 2, "V": 1}, 200, 100))
	assert_eq(st.free_counts(100).get("P", 0), 0)
	assert_true(not st.reserve({"P": 2, "V": 1}, 200, 100), "segunda reserva deveria falhar")
	assert_eq(st.free_counts(100).get("V", 0), 0)
	st.release_due(200)
	assert_eq(st.free_counts(200).get("P", 0), 2)

func test_reserva_falha_nao_muda_nada() -> void:
	st.add_unit("P")
	assert_true(not st.reserve({"P": 1, "V": 1}, 200, 100))
	assert_eq(st.free_counts(100).get("P", 0), 1)

func test_custo_melhoria() -> void:
	assert_eq(st.upgrade_cost("alojamento", data), 400)
	st.apply_upgrade("heliponto")
	assert_eq(st.upgrade_cost("heliponto", data), -1)

func test_ida_e_volta() -> void:
	st.add_unit("P")
	st.reserve({"P": 1}, 500, 100)
	st.apply_upgrade("garagem")
	var s2 := Station.from_dict(st.to_dict())
	assert_eq(s2.city_id, 1)
	assert_eq(s2.units.size(), 1)
	assert_eq(s2.units[0].busy_until, 500)
	assert_eq(s2.upgrades.get("garagem", 0), 1)
