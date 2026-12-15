extends "res://tests/test_case.gd"
## Missão especial antes de comprar a cidade + cutscene só na 1ª visita.

func _rich(seed_value := 7) -> GameState:
	var s := GameState.new(null, seed_value)
	s.require_gates = true
	s.money = 10_000_000
	s.level = 30
	s.open_station(1)
	return s

func test_cidade_2_bloqueada_sem_missao() -> void:
	var s := _rich()
	assert_eq(s.open_station(2), "Vença a missão especial primeiro")

func test_missao_existe_para_cidades_2_a_8() -> void:
	var s := _rich()
	for cid in range(2, 9):
		assert_true(not s.gate_occ(cid).is_empty(), "missão %d" % cid)

func test_iniciar_missao_cria_ocorrencia_longa() -> void:
	var s := _rich()
	s.reset_clock(1000.0)
	assert_eq(s.start_gate(2, 1000.0), "")
	var o := s.active_gate()
	assert_eq(int(o.gate), 2)
	assert_eq(int(o.city_id), 1)
	assert_true(o.expires_at >= 1000.0 + GameState.GATE_TIME - 0.1)
	assert_eq(s.start_gate(3, 1000.0), "Já tem uma missão especial em andamento")

func test_vencer_libera_compra() -> void:
	var s := _rich()
	s.reset_clock(1000.0)
	s.start_gate(2, 1000.0)
	var o := s.active_gate()
	o.chance = 1.0
	var ev := s._resolve(o)
	var types := ev.map(func(e): return e.type)
	assert_true("gate_done" in types)
	assert_true(s.gate_done(2))
	assert_eq(s.open_station(2), "")

func test_perder_permite_tentar_de_novo() -> void:
	var s := _rich()
	s.reset_clock(1000.0)
	s.start_gate(2, 1000.0)
	var ev: Array = []
	var t := 1000.0
	while t < 1000.0 + GameState.GATE_TIME + 5.0:
		t += 20.0
		ev.append_array(s.tick(t))
	assert_true("gate_failed" in ev.map(func(e): return e.type))
	assert_true(not (s.gate_done(2)))
	assert_eq(s.start_gate(2, t), "")

func test_save_guarda_portoes_e_visitas() -> void:
	var s := _rich()
	s.gates[2] = true
	assert_true(s.mark_visited(1))
	assert_true(not (s.mark_visited(1)))
	var t := SaveSystem.from_dict(SaveSystem.to_dict(s), s.data)
	assert_true(t.gates.has(2))
	assert_true(t.visited.has(1))
