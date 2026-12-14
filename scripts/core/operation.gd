class_name Operation
extends RefCounted
## Operação especial da semana: uma ocorrência gigante que junta policiais de todas as cidades.

const UNLOCK_LEVEL := 15
const DURATION := 300.0
const NAMES := ["Operação Tempestade", "Operação Muralha", "Operação Raio-X", "Operação Lince", "Operação Trovão", "Operação Sentinela"]
const BASE_REQ := {"P": 20, "T": 6, "V": 10, "B": 2, "H": 1}

var week := -1
var status := "ready"          # ready | running | done
var ends_at := 0.0
var chance := 0.0
var units := {}                # city_id -> [ids]

static func week_of(now: float) -> int:
	return int(floor((now / 86400.0 + 3.0) / 7.0))

func name() -> String:
	return NAMES[posmod(week, NAMES.size())]

## Exigência cresce com o nível do chefe.
static func required(chief_level: int) -> Dictionary:
	var k := minf(2.5, 1.0 + maxf(0.0, chief_level - UNLOCK_LEVEL) / 60.0)
	var out := {}
	for c in BASE_REQ:
		out[c] = int(round(BASE_REQ[c] * k))
	return out

static func reward(chief_level: int) -> Dictionary:
	return {"money": 40000 * chief_level, "xp": 150 * chief_level}

## Nova semana: libera de novo.
func ensure(now: float) -> void:
	var w := week_of(now)
	if w != week and status != "running":
		week = w
		status = "ready"

func to_dict() -> Dictionary:
	var u := {}
	for k in units:
		u[str(k)] = units[k]
	return {"week": week, "status": status, "ends_at": ends_at, "chance": chance, "units": u}

static func from_dict(d: Dictionary) -> Operation:
	var o := Operation.new()
	o.week = int(d.get("week", -1))
	o.status = str(d.get("status", "ready"))
	o.ends_at = float(d.get("ends_at", 0.0))
	o.chance = float(d.get("chance", 0.0))
	var u: Dictionary = d.get("units", {})
	for k in u:
		o.units[int(k)] = u[k].map(func(x): return int(x))
	return o
