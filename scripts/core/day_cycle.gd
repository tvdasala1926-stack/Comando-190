class_name DayCycle
extends RefCounted
## Dia e noite: ciclo de 10 min (6 de dia, 4 de noite).

const PERIOD := 600.0
const NIGHT_START := 360.0
const FADE := 30.0
const NIGHT_SPAWN := 0.7       # intervalo entre ocorrências à noite (×)
const NIGHT_WEIGHT := 1.5      # brigas e assaltos à noite
const NIGHT_KINDS := ["briga", "roubo", "assalto", "furto", "som_alto"]

static func phase(now: float) -> float:
	return fposmod(now, PERIOD)

static func is_night(now: float) -> bool:
	return phase(now) >= NIGHT_START

## 0 = dia pleno, 1 = noite plena, com transição suave.
static func darkness(now: float) -> float:
	var p := phase(now)
	if p < NIGHT_START:
		return clampf((p - (NIGHT_START - FADE)) / FADE, 0.0, 1.0)
	return clampf((PERIOD - p) / FADE, 0.0, 1.0)

static func night_boost(occ_id: String) -> bool:
	for k in NIGHT_KINDS:
		if occ_id.begins_with(k):
			return true
	return false
