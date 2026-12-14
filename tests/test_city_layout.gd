extends "res://tests/test_case.gd"

var data: GameData
var cat: AssetCatalog

func before_each() -> void:
	data = GameData.load_default()
	cat = AssetCatalog.load_default()

func test_ruas_orientadas_cidade() -> void:
	var l := CityLayout.build(data.city(3))
	assert_eq(l.cells[Vector2i(4, 4)].ground, cat.ground.city_cross.path)
	assert_eq(l.cells[Vector2i(6, 4)].ground, cat.ground.city_road_x.path)
	assert_eq(l.cells[Vector2i(4, 6)].ground, cat.ground.city_road_y.path)

func test_vila_usa_terreno() -> void:
	var l := CityLayout.build(data.city(1))
	assert_eq(l.style, "land")
	assert_eq(l.cells[Vector2i(4, 4)].ground, cat.ground.land_cross.path)
	assert_eq(l.cells[Vector2i(6, 4)].ground, cat.ground.land_road_x.path)

func test_delegacia_tem_peca_propria() -> void:
	for c in data.cities:
		var l := CityLayout.build(c)
		for loc in c.locations:
			if loc.kind == "delegacia":
				var b: Dictionary = l.cells[Vector2i(int(loc.x), int(loc.y))].building
				assert_eq(b.base, cat.special_bases.delegacia, "cidade %d" % c.id)

func test_locais_com_predio() -> void:
	var l := CityLayout.build(data.city(5))
	for loc in data.city(5).locations:
		if cat.special_bases.has(loc.kind):
			assert_true(not l.cells[Vector2i(int(loc.x), int(loc.y))].building.is_empty(), loc.name)

func test_andares_por_cidade() -> void:
	for c in data.cities:
		var l := CityLayout.build(c)
		var hi := int(c.floors[1])
		for k in l.cells:
			var b: Dictionary = l.cells[k].building
			if not b.is_empty():
				assert_true(b.floors.size() + 1 <= maxi(hi, 2) + 2, "cidade %d andares %d" % [c.id, b.floors.size() + 1])

func test_vila_casas_com_telhado() -> void:
	var l := CityLayout.build(data.city(1))
	var houses := 0
	var roofs := 0
	for k in l.cells:
		var b: Dictionary = l.cells[k].building
		if not b.is_empty():
			houses += 1
			if b.roof != "":
				roofs += 1
	assert_true(houses > 10, "poucas casas: %d" % houses)
	assert_true(roofs * 2 > houses, "vila deveria ter telhados")

func test_deterministico() -> void:
	var a := CityLayout.build(data.city(4))
	var b := CityLayout.build(data.city(4))
	for k in a.cells:
		assert_eq(a.cells[k].ground, b.cells[k].ground)
		assert_eq(a.cells[k].building, b.cells[k].building)

func test_rua_nunca_tem_predio() -> void:
	var l := CityLayout.build(data.city(5))
	for k in l.cells:
		if CityLayout.is_road(k.x, k.y):
			assert_true(l.cells[k].building.is_empty(), str(k))
