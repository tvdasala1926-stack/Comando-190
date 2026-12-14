extends "res://tests/test_case.gd"

func test_comprar_e_equipar() -> void:
	var gs := GameState.new(GameData.load_default(), 1)
	gs.money = 30000
	assert_eq(gs.use_cosmetic("paint", "noturna"), "Dinheiro insuficiente")
	assert_eq(gs.use_cosmetic("paint", "azul"), "")
	assert_eq(gs.money, 10000)
	assert_eq(gs.cosmetics.paint, "azul")
	assert_eq(gs.use_cosmetic("paint", "classica"), "")
	assert_eq(gs.use_cosmetic("paint", "azul"), "")
	assert_eq(gs.money, 10000)
	assert_eq(gs.use_cosmetic("uniform", "preta"), "Dinheiro insuficiente")
	var g2 := SaveSystem.from_dict(JSON.parse_string(JSON.stringify(SaveSystem.to_dict(gs))), gs.data)
	assert_eq(g2.cosmetics.paint, "azul")
	assert_true(g2.cosmetics.is_owned("paint", "azul"))

func test_chuva_deixa_missao_mais_lenta() -> void:
	var gs := GameState.new(GameData.load_default(), 1)
	gs.reset_clock(1000.0)
	gs.money = 100000
	gs.open_station(1)
	gs.rain_until = 2000.0
	assert_true(gs.is_raining(1500.0))
	var uid := gs.spawn_now(1, "carro_mal_estacionado", 1000.0)
	gs.dispatch(uid, {"P": 1, "V": 1}, 1000.0)
	assert_almost(gs.find_active(uid).ends_at - 1000.0, 10.0 * GameState.RAIN_SLOW)
