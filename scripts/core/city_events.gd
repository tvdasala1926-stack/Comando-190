class_name CityEvents
extends RefCounted
## Eventos da cidade (Carnaval, futebol, show): mais ocorrências por um tempo.

const ROLL_EVERY := 300.0
const CHANCE := 0.25
const DURATION := 120.0
const SPAWN_MULT := 0.5        # intervalo entre ocorrências (×)
const REWARD_MULT := 1.5
const EVENTS := [
	{"id": "carnaval", "name": "Carnaval", "min_city": 1, "boost": ["briga_rua", "briga_bar", "som_alto", "furto_bicicleta"]},
	{"id": "futebol", "name": "Jogo de futebol", "min_city": 3, "boost": ["briga_torcida", "briga_rua", "acidente_transito"]},
	{"id": "show", "name": "Show na praça", "min_city": 2, "boost": ["furto_bicicleta", "roubo_loja_celular", "som_alto", "briga_rua"]},
]

static func by_id(id: String) -> Dictionary:
	for e in EVENTS:
		if e.id == id:
			return e
	return {}

## Sorteia um evento para a cidade (ou {}).
static func roll(city_id: int, rng: RandomNumberGenerator) -> Dictionary:
	if rng.randf() >= CHANCE:
		return {}
	var opts: Array = EVENTS.filter(func(e): return city_id >= e.min_city)
	return opts[rng.randi() % opts.size()]
