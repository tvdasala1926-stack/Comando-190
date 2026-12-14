class_name OccurrenceSpawner
extends RefCounted
## Sorteia ocorrências por raridade e escolhe o local no mapa.

const WEIGHTS := {"comum": 60.0, "incomum": 25.0, "rara": 4.0, "muito_rara": 1.0}
const SPAWN_INTERVAL := 22.0
## Máximo de ocorrências esperando atendimento por cidade.
const MAX_ACTIVE := 2

## `boost`: occ_id -> multiplicador de peso (noite, eventos).
static func pick(city_id: int, data: GameData, rng: RandomNumberGenerator, boost := {}) -> Dictionary:
	var list := data.occurrences_for_city(city_id)
	var key := str(city_id)
	# Peso de cada raridade é dividido entre as ocorrências dela, para que
	# "rara" signifique rara mesmo com muitas ocorrências comuns.
	var per_rarity := {}
	for o in list:
		var r: String = o.rarity[key]
		per_rarity[r] = per_rarity.get(r, 0) + 1
	var total := 0.0
	for o in list:
		var r: String = o.rarity[key]
		total += WEIGHTS.get(r, 1.0) / per_rarity[r] * boost.get(o.id, 1.0)
	var roll := rng.randf() * total
	for o in list:
		var r: String = o.rarity[key]
		roll -= WEIGHTS.get(r, 1.0) / per_rarity[r] * boost.get(o.id, 1.0)
		if roll <= 0.0:
			return o
	return list[-1]

static func pick_location(city: Dictionary, kind: String, rng: RandomNumberGenerator) -> Dictionary:
	var opts: Array = []
	for l in city.locations:
		if l.kind == kind:
			opts.append(l)
	if opts.is_empty():
		return city.locations[0]
	return opts[rng.randi() % opts.size()]
