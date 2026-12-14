extends "res://tests/test_case.gd"

func _load(path: String) -> Node:
	var ps: PackedScene = load(path)
	if ps == null:
		fail("não carregou " + path)
		return null
	var n := ps.instantiate()
	if n == null:
		fail("não instanciou " + path)
	return n

func test_cenas_principais() -> void:
	for p in ["res://scenes/main.tscn", "res://scenes/city_map.tscn", "res://scenes/balloon.tscn"]:
		var n := _load(p)
		if n:
			n.free()

func test_projecao_iso() -> void:
	assert_eq(MapPainter.tile_to_world(Vector2(0, 0)), Vector2(0, 0))
	assert_eq(MapPainter.tile_to_world(Vector2(1, 0)), Vector2(64, 32))
	assert_eq(MapPainter.tile_to_world(Vector2(0, 1)), Vector2(-64, 32))

func test_estrada() -> void:
	assert_true(MapPainter.is_road(4, 7))
	assert_true(not MapPainter.is_road(5, 7))
