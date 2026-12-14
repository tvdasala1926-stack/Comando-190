extends "res://tests/test_case.gd"

var data: GameData
var rng: RandomNumberGenerator

func before_each() -> void:
	data = GameData.load_default()
	rng = RandomNumberGenerator.new()
	rng.seed = 7

func test_so_ocorrencias_da_cidade() -> void:
	var allowed := {}
	for o in data.occurrences_for_city(1):
		allowed[o.id] = true
	for i in 10000:
		var o := OccurrenceSpawner.pick(1, data, rng)
		if not allowed.has(o.id):
			fail("veio %s na cidade 1" % o.id)
			return

func test_banco_grande_raro() -> void:
	var n := 0
	for i in 10000:
		if OccurrenceSpawner.pick(5, data, rng).id == "roubo_banco_grande":
			n += 1
	assert_true(n >= 10 and n <= 200, "banco grande saiu %d vezes" % n)

func test_local_do_tipo() -> void:
	var city := data.city(3)
	for i in 50:
		assert_eq(OccurrenceSpawner.pick_location(city, "banco", rng).kind, "banco")
