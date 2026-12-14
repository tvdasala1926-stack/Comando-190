extends "res://tests/test_case.gd"

var data: GameData

func before_each() -> void:
	data = GameData.load_default()

func test_dados_novos_carregam() -> void:
	assert_true(data.calls.has("prank_clues"))
	assert_true(data.rivals_info.chiefs.has("Distrito Sul"))
	assert_eq(data.upgrade("central").max_level, 3)
	assert_eq(data.unit("T").requires_upgrade, "academia")
	for o in data.occurrences:
		for c in o.get("chain", []):
			assert_true(not data.occurrence(c.to).is_empty(), c.to)

func test_presidio_aceita_por_nivel() -> void:
	var p := Prison.new()
	assert_true(not p.accepts("P"))
	p.level = 1
	assert_true(p.accepts("M") and not p.accepts("G"))
	p.level = 3
	assert_true(p.accepts("Gig"))

func test_presidio_transfere_e_paga() -> void:
	var p := Prison.new()
	p.level = 1
	var st := Station.new(1)
	st.prisoners = ["P", "G", "M"]
	var r := p.process({1: st}, 1000.0, 10.0)
	assert_eq(r.count, 0)
	r = p.process({1: st}, 1030.0, 25.0)
	assert_eq(r.count, 2)
	assert_eq(r.money, 60 + 150)
	assert_eq(st.prisoners, ["G"])
	p.process({1: st}, 1030.0 + Prison.SENTENCE + 1, 1.0)
	assert_eq(p.inmates.size(), 0)

func test_dia_e_noite() -> void:
	assert_true(not DayCycle.is_night(100.0))
	assert_true(DayCycle.is_night(400.0))
	assert_almost(DayCycle.darkness(100.0), 0.0)
	assert_almost(DayCycle.darkness(450.0), 1.0)
	assert_true(DayCycle.night_boost("briga_bar"))
	assert_true(not DayCycle.night_boost("animal_solto"))

func test_evento_respeita_cidade() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for i in 200:
		var e := CityEvents.roll(1, rng)
		if not e.is_empty():
			assert_eq(e.id, "carnaval")

func test_missoes_do_dia() -> void:
	var dm := DailyMissions.new()
	assert_true(dm.ensure(1765700000.0, 5))
	assert_eq(dm.list.size(), 3)
	assert_true(not dm.ensure(1765700100.0, 5))
	var kinds := dm.list.map(func(m): return m.kind)
	assert_eq(kinds.size(), 3)
	dm.list[0] = {"kind": "resolve", "text": "x", "target": 2, "progress": 0, "money": 100, "xp": 10, "claimed": false}
	assert_true(dm.claim(0).is_empty())
	dm.on_event({"type": "success", "occ_id": "briga_bar", "money": 40}, data)
	dm.on_event({"type": "success", "occ_id": "briga_bar", "money": 40}, data)
	assert_eq(dm.claim(0), {"money": 100, "xp": 10})
	assert_true(dm.claim(0).is_empty())
	var d2 := DailyMissions.from_dict(JSON.parse_string(JSON.stringify(dm.to_dict())))
	assert_eq(d2.list[0].claimed, true)

func test_texto_do_trote_tem_pista_da_cidade() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var occ := data.occurrence("briga_bar")
	var t := Calls.make_text(occ, "Bar do Zé", 1, true, rng, data.calls)
	var found := false
	for c in data.calls.prank_clues["1"]:
		if t.ends_with(c):
			found = true
	assert_true(found, t)
	assert_true(t.contains("Bar do Zé"))
