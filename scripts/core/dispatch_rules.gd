class_name DispatchRules
extends RefCounted
## Regras de envio: chance de sucesso, tempo limite e duração da missão (spec seção 5).

const TIME_LIMIT := {"P": 30.0, "M": 45.0, "G": 90.0, "Gig": 120.0}
const BASE_MISSION := {"P": 10.0, "M": 20.0, "G": 40.0, "Gig": 60.0}
const NO_VEHICLE_SPEED := 0.5
## Mandar exatamente o mínimo: 90%. Mais que o mínimo: 100%.
const MIN_CHANCE := 0.9
const FLOOR_CHANCE := 0.1

static func success_chance(required: Dictionary, sent: Dictionary) -> float:
	var deficit := 0
	for code in required:
		deficit += maxi(0, int(required[code]) - int(sent.get(code, 0)))
	if deficit == 0:
		return 1.0 if _total(sent) > _total(required) else MIN_CHANCE
	return maxf(FLOOR_CHANCE, 0.75 - 0.15 * (deficit - 1))

static func time_limit(size: String) -> float:
	return TIME_LIMIT.get(size, 30.0)

static func mission_seconds(size: String, sent: Dictionary, data: GameData) -> float:
	var slowest := INF
	for code in sent:
		if int(sent[code]) <= 0:
			continue
		var u := data.unit(code)
		if u.get("kind", "") == "vehicle":
			slowest = minf(slowest, float(u.speed))
	if slowest == INF:
		slowest = NO_VEHICLE_SPEED
	return BASE_MISSION.get(size, 10.0) / slowest

static func _total(d: Dictionary) -> int:
	var t := 0
	for k in d:
		t += int(d[k])
	return t
