class_name GameData
extends RefCounted
## Dados fixos do jogo, lidos dos JSON em res://data.

var cities: Array = []
var occurrences: Array = []
var units: Array = []
var upgrades: Array = []
var calls: Dictionary = {}
var rivals_info: Dictionary = {}

var _occ_by_id := {}
var _unit_by_code := {}
var _upgrade_by_id := {}

static var _default: GameData

static func load_default() -> GameData:
	if _default == null:
		_default = GameData.new()
		_default.cities = _read("res://data/cities.json")
		_default.occurrences = _read("res://data/occurrences.json")
		_default.units = _read("res://data/units.json")
		_default.upgrades = _read("res://data/upgrades.json")
		_default.calls = _read_dict("res://data/calls.json")
		_default.rivals_info = _read_dict("res://data/rivals.json")
		_default._index()
	return _default

static func _read(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Não abriu " + path)
		return []
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Array else []

static func _read_dict(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}

## Multiplicador de dinheiro por tamanho (jogo mais generoso).
const REWARD_MULT := {"P": 4.0, "M": 3.5, "G": 2.5, "Gig": 2.0}

func _index() -> void:
	for o in occurrences:
		# JSON lê números como float; mínimos são inteiros.
		var req := {}
		for k in o.required:
			req[k] = int(o.required[k])
		o.required = req
		o.reward_money = int(o.reward_money * REWARD_MULT.get(o.size, 1.0))
		o.reward_xp = int(o.reward_xp)
		_occ_by_id[o.id] = o
	for u in units:
		u.price = int(u.price)
		u.requires_level = int(u.requires_level)
		_unit_by_code[u.code] = u
	for g in upgrades:
		g.max_level = int(g.max_level)
		g.effect_per_level = int(g.effect_per_level)
		var costs: Array = []
		for c in g.costs:
			costs.append(int(c))
		g.costs = costs
		_upgrade_by_id[g.id] = g
	for c in cities:
		c.id = int(c.id)
		c.size = int(c.size)
		c.unlock_level = int(c.unlock_level)
		c.unlock_cost = int(c.unlock_cost)

func city(id: int) -> Dictionary:
	for c in cities:
		if c.id == id:
			return c
	return {}

func occurrence(id: String) -> Dictionary:
	return _occ_by_id.get(id, {})

func occurrences_for_city(city_id: int) -> Array:
	var out: Array = []
	for o in occurrences:
		if o.rarity.has(str(city_id)):
			out.append(o)
	return out

func unit(code: String) -> Dictionary:
	return _unit_by_code.get(code, {})

func upgrade(id: String) -> Dictionary:
	return _upgrade_by_id.get(id, {})
