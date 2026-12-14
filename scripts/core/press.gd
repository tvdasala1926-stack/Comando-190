class_name Press
extends RefCounted
## Manchetes de jornal quando a polícia resolve algo grande. Dão reputação.

const REP_BONUS := 3.0
const SIZES := ["G", "Gig"]
const PAPERS := ["Diário de %s", "Gazeta de %s", "Jornal de %s", "Folha de %s"]
const LINES := [
	"Polícia de %s resolve %s e é aplaudida!",
	"%s: delegacia age rápido contra %s",
	"Moradores de %s elogiam polícia após %s",
	"Operação relâmpago em %s acaba com %s",
	"%s mais segura: polícia encerra %s",
]

static func applies(size: String) -> bool:
	return size in SIZES

static func make(city_name: String, occ_name: String, rng: RandomNumberGenerator) -> Dictionary:
	var line: String = LINES[rng.randi() % LINES.size()]
	return {"paper": PAPERS[rng.randi() % PAPERS.size()] % city_name, "headline": line % [city_name, occ_name.to_lower()]}
