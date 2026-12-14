extends "res://tests/test_case.gd"

func _rep(rivals: Array) -> CityReputation:
	return CityReputation.new(rivals)

func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 42
	return r

func test_ignorar_gigante() -> void:
	var r := _rep(["Rival A"])
	var who := r.on_ignored("Gig", _rng())
	assert_eq(who, "Rival A")
	assert_almost(r.player, 30.0)
	assert_almost(r.rivals["Rival A"], 70.0)

func test_ignorar_sem_rival() -> void:
	var r := _rep([])
	assert_eq(r.on_ignored("P", _rng()), "")
	assert_almost(r.player, 49.0)

func test_limites() -> void:
	var r := _rep(["A"])
	for i in 10:
		r.on_ignored("Gig", _rng())
	assert_almost(r.player, 0.0)
	assert_almost(r.rivals["A"], 100.0)
	for i in 30:
		r.on_success("Gig")
	assert_almost(r.player, 100.0)

func test_sucesso_e_falha() -> void:
	var r := _rep(["A"])
	r.on_success("G")
	assert_almost(r.player, 54.0)
	r.on_failure("M")
	assert_almost(r.player, 52.5)

func test_divisao() -> void:
	assert_almost(_rep(["A"]).player_share(), 0.5)
	assert_almost(_rep([]).player_share(), 1.0)

func test_multiplicador_topo() -> void:
	var r := _rep(["A"])
	r.player = 100.0
	assert_almost(r.reward_multiplier(), 1.8)

func test_multiplicador_baixo() -> void:
	var r := _rep(["A"])
	r.player = 10.0
	assert_almost(r.reward_multiplier(), 0.435)

func test_drift() -> void:
	var r := _rep(["A"])
	r.drift(120.0)
	assert_almost(r.rivals["A"], 51.0)
	r.drift(100000.0)
	assert_almost(r.rivals["A"], 70.0)

func test_drift_nao_baixa_rival_alto() -> void:
	var r := _rep(["A"])
	r.rivals["A"] = 90.0
	r.drift(600.0)
	assert_almost(r.rivals["A"], 90.0)

func test_ranking() -> void:
	var r := _rep(["A", "B"])
	r.rivals["A"] = 80.0
	var rk := r.ranking()
	assert_eq(rk[0].name, "A")
	assert_true(rk[1].is_player)

func test_ida_e_volta() -> void:
	var r := _rep(["A"])
	r.on_success("M")
	var r2 := CityReputation.from_dict(r.to_dict())
	assert_almost(r2.player, r.player)
	assert_almost(r2.rivals["A"], 50.0)
