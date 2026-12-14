class_name Progression
extends RefCounted
## Curva de experiência do chefe.

static func xp_to_next(level: int) -> int:
	return int(round(100.0 * pow(level, 1.5)))
