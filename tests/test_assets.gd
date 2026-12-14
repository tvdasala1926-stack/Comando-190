extends "res://tests/test_case.gd"

func test_catalogo_carrega() -> void:
	var cat := AssetCatalog.load_default()
	assert_true(cat.ground.size() >= 10, "poucos tiles de chão")
	for key in cat.ground:
		assert_true(cat.texture(cat.ground[key].path) != null, "tile " + key)
	for p in cat.building_bases + cat.building_floors + cat.roofs:
		assert_true(cat.texture(p) != null, p)
	for d in ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]:
		assert_true(cat.texture(cat.police(d)) != null, "viatura " + d)

func test_icones_e_fonte() -> void:
	for n in ["gear", "home", "trophy", "multiplayer", "star", "musicOn", "musicOff", "audioOn", "audioOff", "warning"]:
		assert_true(load(AssetCatalog.icon(n)) is Texture2D, "ícone " + n)
	assert_true(load(AssetCatalog.FONT) is FontFile, "fonte")

func test_sons() -> void:
	for n in AssetCatalog.SOUNDS:
		assert_true(load(AssetCatalog.SOUNDS[n]) is AudioStream, "som " + n)
