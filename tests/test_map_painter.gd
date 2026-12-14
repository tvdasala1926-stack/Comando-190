extends "res://tests/test_case.gd"

func test_operacoes_todas_cidades() -> void:
	var data := GameData.load_default()
	for c in data.cities:
		var ops := MapPainter.draw_ops(CityLayout.build(c))
		assert_true(ops.size() > c.size * c.size, "cidade %d: %d ops" % [c.id, ops.size()])
		for op in ops:
			if not (op.tex is Texture2D):
				fail("textura nula na cidade %d" % c.id)
				return

func test_projecao() -> void:
	assert_eq(MapPainter.tile_to_world(Vector2(1, 0)), Vector2(66, 33))
	assert_eq(MapPainter.tile_to_world(Vector2(0, 1)), Vector2(-66, 33))

func test_topo_do_predio_mais_alto_na_metropole() -> void:
	var data := GameData.load_default()
	var vila := CityLayout.build(data.city(1))
	var metro := CityLayout.build(data.city(5))
	var loc1: Dictionary = data.city(1).locations[0]
	var loc5: Dictionary = data.city(5).locations[0]
	var h1 := MapPainter.building_top_offset(vila.cells[Vector2i(int(loc1.x), int(loc1.y))])
	var h5 := MapPainter.building_top_offset(metro.cells[Vector2i(int(loc5.x), int(loc5.y))])
	assert_true(h5 > h1, "metrópole %f vila %f" % [h5, h1])
