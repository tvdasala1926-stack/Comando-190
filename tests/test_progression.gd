extends "res://tests/test_case.gd"

func test_curva() -> void:
	assert_eq(Progression.xp_to_next(1), 100)
	assert_eq(Progression.xp_to_next(4), 800)
