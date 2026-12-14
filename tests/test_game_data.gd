extends "res://tests/test_case.gd"

var data: GameData

func before_each() -> void:
	data = GameData.load_default()

func test_cinco_cidades() -> void:
	assert_eq(data.cities.size(), 5)
	assert_eq(data.city(1).rivals.size(), 0)
	assert_eq(data.city(2).rivals.size(), 1)
	assert_eq(data.city(5).rivals.size(), 4)

func test_cidades_herdam() -> void:
	for n in range(1, 5):
		var next_ids := {}
		for o in data.occurrences_for_city(n + 1):
			next_ids[o.id] = true
		for o in data.occurrences_for_city(n):
			assert_true(next_ids.has(o.id), "%s da cidade %d falta na %d" % [o.id, n, n + 1])

func test_minimos_do_spec() -> void:
	assert_eq(data.occurrence("roubo_supermercado").required, {"P": 3, "V": 3})
	assert_eq(data.occurrence("roubo_banco_grande").required, {"P": 15, "T": 5, "V": 10, "B": 2, "H": 1})
	assert_eq(data.occurrence("fuga_aviao").size, "Gig")

func test_joalheria_comum_na_4() -> void:
	assert_eq(data.occurrence("assalto_joalheria").rarity["4"], "comum")

func test_locais_existem() -> void:
	for c in data.cities:
		var kinds := {}
		for l in c.locations:
			kinds[l.kind] = true
		assert_true(kinds.has("delegacia"), "cidade %d sem delegacia" % c.id)
		for o in data.occurrences_for_city(c.id):
			assert_true(kinds.has(o.location_kind), "cidade %d sem local %s" % [c.id, o.location_kind])

func test_unidades_e_melhorias() -> void:
	assert_eq(data.unit("H").requires_upgrade, "heliponto")
	assert_eq(data.unit("T").requires_level, 10)
	assert_almost(data.unit("VR").speed, 1.5)
	assert_eq(data.upgrade("alojamento").effect_per_level, 4)
