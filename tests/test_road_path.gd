extends "res://tests/test_case.gd"

func test_rua_mais_proxima() -> void:
	assert_eq(RoadPath.nearest_road(Vector2i(4, 4), 13), Vector2i(4, 4))
	var r := RoadPath.nearest_road(Vector2i(2, 2), 13)
	assert_true(CityLayout.is_road(r.x, r.y))
	assert_eq(absi(r.x - 2) + absi(r.y - 2), 2)

func test_rota_so_por_ruas_e_vizinhos() -> void:
	var p := RoadPath.route(Vector2i(2, 2), Vector2i(9, 10), 13)
	assert_true(p.size() > 2)
	for i in p.size():
		assert_true(CityLayout.is_road(p[i].x, p[i].y))
		if i > 0:
			assert_eq(absi(p[i].x - p[i - 1].x) + absi(p[i].y - p[i - 1].y), 1)
	assert_eq(p[0], RoadPath.nearest_road(Vector2i(2, 2), 13))
	assert_eq(p[-1], RoadPath.nearest_road(Vector2i(9, 10), 13))

func test_direcao() -> void:
	assert_eq(RoadPath.dir_name(Vector2i(1, 0)), "SE")
	assert_eq(RoadPath.dir_name(Vector2i(-1, 0)), "NW")
	assert_eq(RoadPath.dir_name(Vector2i(0, 1)), "SW")
	assert_eq(RoadPath.dir_name(Vector2i(0, -1)), "NE")

func test_posicao_no_caminho() -> void:
	var p: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	var a := RoadPath.sample(p, 0.0)
	var m := RoadPath.sample(p, 0.5)
	var z := RoadPath.sample(p, 1.0)
	assert_eq(a.pos, MapPainter.tile_center(0, 0))
	assert_eq(m.pos, MapPainter.tile_center(1, 0))
	assert_eq(z.pos, MapPainter.tile_center(2, 0))
	assert_eq(m.dir, "SE")
