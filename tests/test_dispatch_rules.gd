extends "res://tests/test_case.gd"

func test_minimo_exato() -> void:
	assert_almost(DispatchRules.success_chance({"P": 3, "V": 3}, {"P": 3, "V": 3}), 0.9)

func test_acima() -> void:
	assert_almost(DispatchRules.success_chance({"P": 3, "V": 3}, {"P": 4, "V": 3}), 1.0)

func test_extra_de_outro_tipo_conta() -> void:
	assert_almost(DispatchRules.success_chance({"P": 3, "V": 3}, {"P": 3, "V": 3, "M": 1}), 1.0)

func test_falta_um() -> void:
	assert_almost(DispatchRules.success_chance({"P": 3, "V": 3}, {"P": 2, "V": 3}), 0.75)

func test_falta_tres() -> void:
	assert_almost(DispatchRules.success_chance({"P": 3, "V": 3}, {"P": 1, "V": 2}), 0.45)

func test_piso() -> void:
	assert_almost(DispatchRules.success_chance({"P": 15, "T": 5, "V": 10, "B": 2, "H": 1}, {}), 0.1)

func test_tempo_limite() -> void:
	assert_almost(DispatchRules.time_limit("P"), 30.0)
	assert_almost(DispatchRules.time_limit("M"), 45.0)
	assert_almost(DispatchRules.time_limit("G"), 90.0)
	assert_almost(DispatchRules.time_limit("Gig"), 120.0)

func test_duracao_helicoptero() -> void:
	var d := GameData.load_default()
	assert_almost(DispatchRules.mission_seconds("G", {"P": 6, "V": 4, "H": 1}, d), 40.0)

func test_duracao_sem_veiculo() -> void:
	var d := GameData.load_default()
	assert_almost(DispatchRules.mission_seconds("P", {"P": 1}, d), 20.0)
