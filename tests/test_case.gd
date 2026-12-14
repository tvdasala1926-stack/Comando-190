extends RefCounted
## Base para testes. Métodos test_* são executados por run_tests.gd.

var failures: Array[String] = []

func fail(msg: String) -> void:
	failures.append(msg)

func assert_eq(a, b, msg := "") -> void:
	if typeof(a) != typeof(b) and not (_is_num(a) and _is_num(b)):
		fail("esperado %s (%s), veio %s (%s) %s" % [str(b), type_string(typeof(b)), str(a), type_string(typeof(a)), msg])
	elif a != b:
		fail("esperado %s, veio %s %s" % [str(b), str(a), msg])

func assert_true(c, msg := "") -> void:
	if not c:
		fail("esperado verdadeiro %s" % msg)

func assert_almost(a: float, b: float, eps := 0.001, msg := "") -> void:
	if absf(a - b) > eps:
		fail("esperado ~%s, veio %s %s" % [str(b), str(a), msg])

func _is_num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
