class_name Station
extends RefCounted
## Delegacia do jogador numa cidade: unidades, vagas e melhorias.

const BASE_POLICE := 4
const BASE_VEHICLES := 2
const UPGRADE_NAMES := {"heliponto": "Heliponto", "hangar": "Hangar"}

var city_id := 0
var units: Array = []          # {id:int, code:String, busy_until:int}
var upgrades := {}             # id -> nível
var _next_id := 1

func _init(p_city_id: int = 0) -> void:
	city_id = p_city_id

func police_capacity(data: GameData) -> int:
	return BASE_POLICE + int(upgrades.get("alojamento", 0)) * data.upgrade("alojamento").effect_per_level

func vehicle_capacity(data: GameData) -> int:
	return BASE_VEHICLES + int(upgrades.get("garagem", 0)) * data.upgrade("garagem").effect_per_level

func count_kind(kind: String, data: GameData) -> int:
	var n := 0
	for u in units:
		if data.unit(u.code).get("kind", "") == kind:
			n += 1
	return n

func count_code(code: String) -> int:
	var n := 0
	for u in units:
		if u.code == code:
			n += 1
	return n

func can_buy(code: String, money: int, chief_level: int, data: GameData) -> String:
	var u := data.unit(code)
	if u.is_empty():
		return "Unidade desconhecida"
	if chief_level < u.requires_level:
		return "Precisa do nível %d" % u.requires_level
	var need: String = u.requires_upgrade
	if need != "" and int(upgrades.get(need, 0)) < 1:
		return "Precisa de " + UPGRADE_NAMES.get(need, need)
	if u.kind == "police" and count_kind("police", data) >= police_capacity(data):
		return "Sem vaga no alojamento"
	if u.kind == "vehicle" and count_kind("vehicle", data) >= vehicle_capacity(data):
		return "Sem vaga na garagem"
	if money < u.price:
		return "Dinheiro insuficiente"
	return ""

func add_unit(code: String) -> void:
	units.append({"id": _next_id, "code": code, "busy_until": 0})
	_next_id += 1

func free_counts(now: int) -> Dictionary:
	var out := {}
	for u in units:
		if u.busy_until <= now:
			out[u.code] = out.get(u.code, 0) + 1
	return out

## Marca unidades livres como ocupadas até `until`. Tudo ou nada.
func reserve(sent: Dictionary, until: int, now: int) -> bool:
	var free := free_counts(now)
	for code in sent:
		if int(sent[code]) > free.get(code, 0):
			return false
	for code in sent:
		var left := int(sent[code])
		for u in units:
			if left == 0:
				break
			if u.code == code and u.busy_until <= now:
				u.busy_until = until
				left -= 1
	return true

func release_due(now: int) -> void:
	for u in units:
		if u.busy_until != 0 and u.busy_until <= now:
			u.busy_until = 0

func upgrade_cost(id: String, data: GameData) -> int:
	var g := data.upgrade(id)
	var lvl := int(upgrades.get(id, 0))
	if g.is_empty() or lvl >= g.max_level:
		return -1
	return g.costs[lvl]

func apply_upgrade(id: String) -> void:
	upgrades[id] = int(upgrades.get(id, 0)) + 1

func to_dict() -> Dictionary:
	return {"city_id": city_id, "units": units.duplicate(true), "upgrades": upgrades.duplicate(), "next_id": _next_id}

static func from_dict(d: Dictionary) -> Station:
	var s := Station.new(int(d.get("city_id", 0)))
	for u in d.get("units", []):
		s.units.append({"id": int(u.id), "code": str(u.code), "busy_until": int(u.busy_until)})
	var up: Dictionary = d.get("upgrades", {})
	for k in up:
		s.upgrades[k] = int(up[k])
	s._next_id = int(d.get("next_id", s.units.size() + 1))
	return s
